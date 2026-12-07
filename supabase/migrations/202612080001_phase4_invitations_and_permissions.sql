-- ============================================================================
-- Phase 4: Staff Invitations, Secure Token Acceptance & Permissions RPCs
-- Independent CarbonTrack mobile_app schema
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;

-- ----------------------------------------------------------------------------
-- 1. Effective module permissions matrix for the current signed-in user
-- Combines role defaults with explicit rows in `institution_member_permissions`.
-- ----------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.get_my_module_permissions(
  p_institution_id uuid
)
RETURNS TABLE (
  module text,
  can_view boolean,
  can_create boolean,
  can_update boolean,
  can_delete boolean
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_module text;
  v_modules text[] := ARRAY[
    'vehicles',
    'energy',
    'generators',
    'lpg',
    'paper',
    'solar',
    'trees',
    'waste',
    'reports',
    'attachments',
    'members'
  ];
BEGIN
  IF auth.uid() IS NULL OR NOT public.is_active_member(p_institution_id) THEN
    RETURN;
  END IF;

  FOREACH v_module IN ARRAY v_modules LOOP
    module := v_module;
    can_view := public.can_access_module(p_institution_id, v_module, 'view');
    can_create := public.can_access_module(p_institution_id, v_module, 'create');
    can_update := public.can_access_module(p_institution_id, v_module, 'update');
    can_delete := public.can_access_module(p_institution_id, v_module, 'delete');
    RETURN NEXT;
  END LOOP;
END;
$$;

-- ----------------------------------------------------------------------------
-- 2. Secure member directory for an active institution
-- Joins `institution_members`, `profiles`, and `auth.users` (email only)
-- strictly for active members authorized to view the `members` module.
-- ----------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.get_institution_members_details(
  p_institution_id uuid
)
RETURNS TABLE (
  membership_id uuid,
  institution_id uuid,
  user_id uuid,
  role text,
  status text,
  joined_at timestamptz,
  invited_by uuid,
  full_name text,
  email text
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  IF NOT public.can_access_module(p_institution_id, 'members', 'view') THEN
    RAISE EXCEPTION 'You do not have permission to view members of this institution';
  END IF;

  RETURN QUERY
  SELECT
    m.id AS membership_id,
    m.institution_id,
    m.user_id,
    m.role,
    m.status,
    m.joined_at,
    m.invited_by,
    COALESCE(NULLIF(trim(p.full_name), ''), split_part(COALESCE(u.email::text, ''), '@', 1), 'Member') AS full_name,
    COALESCE(u.email::text, '') AS email
  FROM public.institution_members m
  LEFT JOIN public.profiles p ON p.id = m.user_id
  LEFT JOIN auth.users u ON u.id = m.user_id
  WHERE m.institution_id = p_institution_id
  ORDER BY
    CASE m.status WHEN 'active' THEN 0 ELSE 1 END,
    CASE m.role
      WHEN 'owner' THEN 0
      WHEN 'admin' THEN 1
      WHEN 'editor' THEN 2
      ELSE 3
    END,
    m.joined_at ASC;
END;
$$;

-- ----------------------------------------------------------------------------
-- 3. Server-side Staff Invitation Creation
-- Generates cryptographically secure random token, stores ONLY SHA-256 hash,
-- verifies inviter role/permissions, and returns raw token once to caller.
-- ----------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.create_staff_invitation(
  p_institution_id uuid,
  p_email text,
  p_role text,
  p_expires_in_days integer DEFAULT 7
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_user_id uuid;
  v_email text;
  v_raw_token text;
  v_token_hash text;
  v_expires_days integer;
  v_inv public.institution_invitations;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  v_email := lower(trim(COALESCE(p_email, '')));
  IF v_email = '' OR position('@' IN v_email) <= 1 THEN
    RAISE EXCEPTION 'A valid staff email address is required';
  END IF;

  IF p_role NOT IN ('admin', 'editor', 'viewer') THEN
    RAISE EXCEPTION 'Invalid invitation role. Allowed roles: admin, editor, viewer';
  END IF;

  -- Authorization check: owners can invite admin/editor/viewer;
  -- admins can invite editor/viewer only; editors/viewers cannot invite.
  IF public.has_role(p_institution_id, ARRAY['owner']) THEN
    NULL;
  ELSIF public.has_role(p_institution_id, ARRAY['admin']) AND p_role IN ('editor', 'viewer') THEN
    NULL;
  ELSE
    RAISE EXCEPTION 'You do not have permission to invite a user with role "%"', p_role;
  END IF;

  v_expires_days := LEAST(GREATEST(COALESCE(p_expires_in_days, 7), 1), 30);

  -- Reject if email already belongs to an active member of this institution
  IF EXISTS (
    SELECT 1
    FROM public.institution_members m
    JOIN auth.users u ON u.id = m.user_id
    WHERE m.institution_id = p_institution_id
      AND m.status = 'active'
      AND lower(trim(COALESCE(u.email::text, ''))) = v_email
  ) THEN
    RAISE EXCEPTION 'A user with email % is already an active member of this institution', v_email;
  END IF;

  -- Mark any expired pending invitations for this email as expired
  UPDATE public.institution_invitations
  SET status = 'expired'
  WHERE institution_id = p_institution_id
    AND email = v_email
    AND status = 'pending'
    AND expires_at <= now();

  -- Reject duplicate active pending invitation
  IF EXISTS (
    SELECT 1
    FROM public.institution_invitations
    WHERE institution_id = p_institution_id
      AND email = v_email
      AND status = 'pending'
      AND expires_at > now()
  ) THEN
    RAISE EXCEPTION 'A pending invitation already exists for %. Revoke it first to send a new one.', v_email;
  END IF;

  v_raw_token := encode(extensions.gen_random_bytes(24), 'hex');
  v_token_hash := encode(extensions.digest(convert_to(v_raw_token, 'UTF8'), 'sha256'), 'hex');

  INSERT INTO public.institution_invitations (
    institution_id,
    email,
    role,
    token_hash,
    invited_by,
    status,
    expires_at
  )
  VALUES (
    p_institution_id,
    v_email,
    p_role,
    v_token_hash,
    v_user_id,
    'pending',
    now() + make_interval(days => v_expires_days)
  )
  RETURNING * INTO v_inv;

  RETURN jsonb_build_object(
    'invitation', to_jsonb(v_inv) - 'token_hash',
    'invite_token', v_raw_token
  );
END;
$$;

-- ----------------------------------------------------------------------------
-- 4. Server-side Single-Use Invitation Acceptance
-- Only the authenticated account matching the invited email can accept.
-- Role is read strictly from the stored invitation row.
-- ----------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.accept_institution_invitation(
  p_token text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_user_id uuid;
  v_user_email text;
  v_clean_token text;
  v_token_hash text;
  v_inv public.institution_invitations;
  v_membership public.institution_members;
  v_institution public.institutions;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required to accept an invitation';
  END IF;

  SELECT lower(trim(COALESCE(u.email::text, '')))
  INTO v_user_email
  FROM auth.users u
  WHERE u.id = v_user_id;

  IF v_user_email IS NULL OR v_user_email = '' THEN
    RAISE EXCEPTION 'Authenticated account email not found';
  END IF;

  v_clean_token := trim(COALESCE(p_token, ''));
  IF v_clean_token = '' THEN
    RAISE EXCEPTION 'Invitation token is required';
  END IF;

  v_token_hash := encode(extensions.digest(convert_to(v_clean_token, 'UTF8'), 'sha256'), 'hex');

  SELECT *
  INTO v_inv
  FROM public.institution_invitations
  WHERE token_hash = v_token_hash
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Invalid invitation token';
  END IF;

  IF v_inv.status = 'accepted' THEN
    RAISE EXCEPTION 'This invitation has already been used';
  ELSIF v_inv.status = 'revoked' THEN
    RAISE EXCEPTION 'This invitation has been revoked';
  ELSIF v_inv.status = 'expired' THEN
    RAISE EXCEPTION 'This invitation has expired';
  ELSIF v_inv.status <> 'pending' THEN
    RAISE EXCEPTION 'Invitation is no longer valid';
  END IF;

  IF v_inv.expires_at <= now() THEN
    UPDATE public.institution_invitations
    SET status = 'expired'
    WHERE id = v_inv.id;
    RAISE EXCEPTION 'This invitation has expired';
  END IF;

  IF lower(trim(v_inv.email)) <> v_user_email THEN
    RAISE EXCEPTION 'This invitation was issued for %, but you are signed in as %',
      v_inv.email, v_user_email;
  END IF;

  IF v_inv.role NOT IN ('admin', 'editor', 'viewer') THEN
    RAISE EXCEPTION 'Invalid invitation role';
  END IF;

  -- Check if user already has a membership row (active or previously deactivated)
  SELECT *
  INTO v_membership
  FROM public.institution_members
  WHERE institution_id = v_inv.institution_id
    AND user_id = v_user_id
  FOR UPDATE;

  IF FOUND THEN
    IF v_membership.status = 'active' THEN
      RAISE EXCEPTION 'You are already an active member of this institution';
    END IF;

    UPDATE public.institution_members
    SET
      role = v_inv.role,
      status = 'active',
      invited_by = v_inv.invited_by,
      joined_at = now()
    WHERE id = v_membership.id
    RETURNING * INTO v_membership;
  ELSE
    INSERT INTO public.institution_members (
      institution_id,
      user_id,
      role,
      status,
      invited_by
    )
    VALUES (
      v_inv.institution_id,
      v_user_id,
      v_inv.role,
      'active',
      v_inv.invited_by
    )
    RETURNING * INTO v_membership;
  END IF;

  UPDATE public.institution_invitations
  SET
    status = 'accepted',
    accepted_at = now()
  WHERE id = v_inv.id;

  SELECT *
  INTO v_institution
  FROM public.institutions
  WHERE id = v_inv.institution_id;

  RETURN jsonb_build_object(
    'institution', to_jsonb(v_institution),
    'membership', to_jsonb(v_membership)
  );
END;
$$;

-- ----------------------------------------------------------------------------
-- 5. Pending invitations notice for signed-in user (never exposes token_hash)
-- ----------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.get_my_pending_invitations()
RETURNS TABLE (
  id uuid,
  institution_id uuid,
  institution_name text,
  role text,
  expires_at timestamptz,
  created_at timestamptz
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_email text;
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN;
  END IF;

  SELECT lower(trim(COALESCE(u.email::text, '')))
  INTO v_user_email
  FROM auth.users u
  WHERE u.id = auth.uid();

  IF v_user_email IS NULL OR v_user_email = '' THEN
    RETURN;
  END IF;

  RETURN QUERY
  SELECT
    inv.id,
    inv.institution_id,
    i.name AS institution_name,
    inv.role,
    inv.expires_at,
    inv.created_at
  FROM public.institution_invitations inv
  JOIN public.institutions i ON i.id = inv.institution_id
  WHERE inv.email = v_user_email
    AND inv.status = 'pending'
    AND inv.expires_at > now()
  ORDER BY inv.created_at DESC;
END;
$$;

REVOKE ALL ON FUNCTION public.get_my_module_permissions(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_institution_members_details(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.create_staff_invitation(uuid, text, text, integer) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.accept_institution_invitation(text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_my_pending_invitations() FROM PUBLIC;

GRANT EXECUTE ON FUNCTION public.get_my_module_permissions(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_institution_members_details(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.create_staff_invitation(uuid, text, text, integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.accept_institution_invitation(text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_my_pending_invitations() TO authenticated;

NOTIFY pgrst, 'reload schema';

