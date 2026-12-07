-- ============================================================================
-- Phase 1: RLS Helper Functions, Security Policies & Institution Creation RPC
-- Independent CarbonTrack mobile_app schema
-- ============================================================================

-- ----------------------------------------------------------------------------
-- SECURITY DEFINER Helper Functions (explicit search_path to avoid recursion)
-- ----------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.is_active_member(p_institution_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.institution_members m
    WHERE m.institution_id = p_institution_id
      AND m.user_id = auth.uid()
      AND m.status = 'active'
  );
$$;

CREATE OR REPLACE FUNCTION public.has_role(p_institution_id uuid, p_roles text[])
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.institution_members m
    WHERE m.institution_id = p_institution_id
      AND m.user_id = auth.uid()
      AND m.status = 'active'
      AND m.role = ANY(p_roles)
  );
$$;

CREATE OR REPLACE FUNCTION public.shares_active_institution(p_target_user_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.institution_members m_self
    JOIN public.institution_members m_target
      ON m_self.institution_id = m_target.institution_id
    WHERE m_self.user_id = auth.uid()
      AND m_self.status = 'active'
      AND m_target.user_id = p_target_user_id
      AND m_target.status = 'active'
  );
$$;

CREATE OR REPLACE FUNCTION public.can_access_module(
  p_institution_id uuid,
  p_module text,
  p_action text
)
RETURNS boolean
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_membership_id uuid;
  v_role text;
  v_override record;
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN false;
  END IF;

  IF p_action NOT IN ('view', 'create', 'update', 'delete') THEN
    RETURN false;
  END IF;

  SELECT m.id, m.role
  INTO v_membership_id, v_role
  FROM public.institution_members m
  WHERE m.institution_id = p_institution_id
    AND m.user_id = auth.uid()
    AND m.status = 'active';

  IF v_membership_id IS NULL THEN
    RETURN false;
  END IF;

  -- Owner always has full access
  IF v_role = 'owner' THEN
    RETURN true;
  END IF;

  -- Check custom override row first
  SELECT can_view, can_create, can_update, can_delete
  INTO v_override
  FROM public.institution_member_permissions imp
  WHERE imp.membership_id = v_membership_id
    AND imp.module = p_module;

  IF FOUND THEN
    RETURN CASE p_action
      WHEN 'view' THEN v_override.can_view
      WHEN 'create' THEN v_override.can_create
      WHEN 'update' THEN v_override.can_update
      WHEN 'delete' THEN v_override.can_delete
      ELSE false
    END;
  END IF;

  -- Role-based defaults when no explicit override exists
  IF v_role = 'admin' THEN
    RETURN true;
  ELSIF v_role = 'editor' THEN
    IF p_module = 'members' THEN
      RETURN p_action = 'view';
    END IF;
    RETURN p_action IN ('view', 'create', 'update');
  ELSIF v_role = 'viewer' THEN
    RETURN p_action = 'view';
  END IF;

  RETURN false;
END;
$$;

CREATE OR REPLACE FUNCTION public.can_manage_member_permissions(
  p_membership_id uuid,
  p_module text
)
RETURNS boolean
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_institution_id uuid;
  v_target_role text;
BEGIN
  SELECT m.institution_id, m.role
  INTO v_institution_id, v_target_role
  FROM public.institution_members m
  WHERE m.id = p_membership_id;

  IF v_institution_id IS NULL THEN
    RETURN false;
  END IF;

  IF public.has_role(v_institution_id, ARRAY['owner']) THEN
    RETURN true;
  END IF;

  -- Admins can configure module permissions only for editors/viewers (excluding 'members' module)
  IF public.has_role(v_institution_id, ARRAY['admin'])
     AND v_target_role IN ('editor', 'viewer')
     AND p_module <> 'members' THEN
    RETURN true;
  END IF;

  RETURN false;
END;
$$;

-- Secure atomic RPC for creating an institution without bypassing institutions SELECT RLS
CREATE OR REPLACE FUNCTION public.create_institution(
  p_name text,
  p_institution_type text DEFAULT 'educational',
  p_address text DEFAULT '',
  p_city text DEFAULT '',
  p_state text DEFAULT '',
  p_country text DEFAULT 'India',
  p_pincode text DEFAULT '',
  p_contact_email text DEFAULT '',
  p_contact_phone text DEFAULT '',
  p_website text DEFAULT NULL,
  p_campus_area numeric DEFAULT NULL,
  p_built_up_area numeric DEFAULT NULL,
  p_student_count integer DEFAULT NULL,
  p_faculty_count integer DEFAULT NULL,
  p_total_population integer DEFAULT NULL
)
RETURNS public.institutions
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_id uuid;
  v_institution public.institutions;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required to create an institution';
  END IF;

  INSERT INTO public.institutions (
    name,
    institution_type,
    address,
    city,
    state,
    country,
    pincode,
    contact_email,
    contact_phone,
    website,
    campus_area,
    built_up_area,
    student_count,
    faculty_count,
    total_population,
    created_by
  )
  VALUES (
    p_name,
    COALESCE(NULLIF(trim(p_institution_type), ''), 'educational'),
    COALESCE(p_address, ''),
    COALESCE(p_city, ''),
    COALESCE(p_state, ''),
    COALESCE(NULLIF(trim(p_country), ''), 'India'),
    COALESCE(p_pincode, ''),
    COALESCE(p_contact_email, ''),
    COALESCE(p_contact_phone, ''),
    NULLIF(trim(COALESCE(p_website, '')), ''),
    p_campus_area,
    p_built_up_area,
    p_student_count,
    p_faculty_count,
    p_total_population,
    v_user_id
  )
  RETURNING * INTO v_institution;

  RETURN v_institution;
END;
$$;

REVOKE ALL ON FUNCTION public.is_active_member(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.has_role(uuid, text[]) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.shares_active_institution(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.can_access_module(uuid, text, text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.can_manage_member_permissions(uuid, text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.create_institution(
  text, text, text, text, text, text, text, text, text, text,
  numeric, numeric, integer, integer, integer
) FROM PUBLIC;

GRANT EXECUTE ON FUNCTION public.is_active_member(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.has_role(uuid, text[]) TO authenticated;
GRANT EXECUTE ON FUNCTION public.shares_active_institution(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.can_access_module(uuid, text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.can_manage_member_permissions(uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.create_institution(
  text, text, text, text, text, text, text, text, text, text,
  numeric, numeric, integer, integer, integer
) TO authenticated;

-- ----------------------------------------------------------------------------
-- Enable RLS on all Phase 1 tables
-- ----------------------------------------------------------------------------

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.institutions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.institution_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.institution_invitations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.institution_member_permissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reporting_periods ENABLE ROW LEVEL SECURITY;

-- ----------------------------------------------------------------------------
-- 1. profiles policies
-- ----------------------------------------------------------------------------

CREATE POLICY "Users can view own or co-member profiles"
  ON public.profiles
  FOR SELECT
  TO authenticated
  USING (
    id = auth.uid()
    OR public.shares_active_institution(id)
  );

CREATE POLICY "Users can insert own profile"
  ON public.profiles
  FOR INSERT
  TO authenticated
  WITH CHECK (id = auth.uid());

CREATE POLICY "Users can update own profile"
  ON public.profiles
  FOR UPDATE
  TO authenticated
  USING (id = auth.uid())
  WITH CHECK (id = auth.uid());

-- ----------------------------------------------------------------------------
-- 2. institutions policies
-- ----------------------------------------------------------------------------

CREATE POLICY "Active members can view institution"
  ON public.institutions
  FOR SELECT
  TO authenticated
  USING (public.is_active_member(id));

CREATE POLICY "Authenticated users can create institution"
  ON public.institutions
  FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() IS NOT NULL AND created_by = auth.uid());

CREATE POLICY "Owners and admins can update institution"
  ON public.institutions
  FOR UPDATE
  TO authenticated
  USING (public.has_role(id, ARRAY['owner', 'admin']))
  WITH CHECK (public.has_role(id, ARRAY['owner', 'admin']));

CREATE POLICY "Owners can delete institution"
  ON public.institutions
  FOR DELETE
  TO authenticated
  USING (public.has_role(id, ARRAY['owner']));

-- ----------------------------------------------------------------------------
-- 3. institution_members policies
-- Direct client INSERT and DELETE are intentionally omitted:
--   - Creation happens via handle_new_institution() or server-side invite acceptance.
--   - Removal happens by setting status = 'inactive' via UPDATE.
-- ----------------------------------------------------------------------------

CREATE POLICY "Active members can view institution members"
  ON public.institution_members
  FOR SELECT
  TO authenticated
  USING (public.is_active_member(institution_id));

CREATE POLICY "Owners and authorized admins can update members"
  ON public.institution_members
  FOR UPDATE
  TO authenticated
  USING (
    public.has_role(institution_id, ARRAY['owner'])
    OR (
      public.has_role(institution_id, ARRAY['admin'])
      AND role IN ('editor', 'viewer')
    )
  )
  WITH CHECK (
    public.has_role(institution_id, ARRAY['owner'])
    OR (
      public.has_role(institution_id, ARRAY['admin'])
      AND role IN ('editor', 'viewer')
    )
  );

-- ----------------------------------------------------------------------------
-- 4. institution_invitations policies
-- ----------------------------------------------------------------------------

CREATE POLICY "Owners and admins can view institution invitations"
  ON public.institution_invitations
  FOR SELECT
  TO authenticated
  USING (public.has_role(institution_id, ARRAY['owner', 'admin']));

CREATE POLICY "Owners and authorized admins can create invitations"
  ON public.institution_invitations
  FOR INSERT
  TO authenticated
  WITH CHECK (
    invited_by = auth.uid()
    AND (
      public.has_role(institution_id, ARRAY['owner'])
      OR (
        public.has_role(institution_id, ARRAY['admin'])
        AND role IN ('editor', 'viewer')
      )
    )
  );

CREATE POLICY "Owners and authorized admins can update invitations"
  ON public.institution_invitations
  FOR UPDATE
  TO authenticated
  USING (
    public.has_role(institution_id, ARRAY['owner'])
    OR (
      public.has_role(institution_id, ARRAY['admin'])
      AND role IN ('editor', 'viewer')
    )
  )
  WITH CHECK (
    public.has_role(institution_id, ARRAY['owner'])
    OR (
      public.has_role(institution_id, ARRAY['admin'])
      AND role IN ('editor', 'viewer')
    )
  );

-- ----------------------------------------------------------------------------
-- 5. institution_member_permissions policies
-- ----------------------------------------------------------------------------

CREATE POLICY "Members can view own permissions and admins can view team permissions"
  ON public.institution_member_permissions
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1
      FROM public.institution_members m
      WHERE m.id = membership_id
        AND m.status = 'active'
        AND (
          m.user_id = auth.uid()
          OR public.has_role(m.institution_id, ARRAY['owner', 'admin'])
        )
    )
  );

CREATE POLICY "Owners and authorized admins can insert permissions"
  ON public.institution_member_permissions
  FOR INSERT
  TO authenticated
  WITH CHECK (public.can_manage_member_permissions(membership_id, module));

CREATE POLICY "Owners and authorized admins can update permissions"
  ON public.institution_member_permissions
  FOR UPDATE
  TO authenticated
  USING (public.can_manage_member_permissions(membership_id, module))
  WITH CHECK (public.can_manage_member_permissions(membership_id, module));

CREATE POLICY "Owners and authorized admins can delete permissions"
  ON public.institution_member_permissions
  FOR DELETE
  TO authenticated
  USING (public.can_manage_member_permissions(membership_id, module));

-- ----------------------------------------------------------------------------
-- 6. reporting_periods policies
-- ----------------------------------------------------------------------------

CREATE POLICY "Active members can view reporting periods"
  ON public.reporting_periods
  FOR SELECT
  TO authenticated
  USING (public.is_active_member(institution_id));

CREATE POLICY "Owners and admins can create reporting periods"
  ON public.reporting_periods
  FOR INSERT
  TO authenticated
  WITH CHECK (
    created_by = auth.uid()
    AND public.has_role(institution_id, ARRAY['owner', 'admin'])
  );

CREATE POLICY "Owners and admins can update non-closed reporting periods"
  ON public.reporting_periods
  FOR UPDATE
  TO authenticated
  USING (
    public.has_role(institution_id, ARRAY['owner'])
    OR (
      public.has_role(institution_id, ARRAY['admin'])
      AND status <> 'closed'
    )
  )
  WITH CHECK (public.has_role(institution_id, ARRAY['owner', 'admin']));

CREATE POLICY "Owners can delete draft reporting periods"
  ON public.reporting_periods
  FOR DELETE
  TO authenticated
  USING (
    status = 'draft'
    AND public.has_role(institution_id, ARRAY['owner'])
  );

