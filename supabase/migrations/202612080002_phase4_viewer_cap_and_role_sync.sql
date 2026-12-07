-- ============================================================================
-- Phase 4 Fix: Cap Viewer Role to Read-Only & Clear Stale Overrides on Role Change
-- ============================================================================

-- 1. Ensure a 'viewer' can never receive create/update/delete via stale overrides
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

  IF v_role = 'owner' THEN
    RETURN true;
  END IF;

  -- Viewers are strictly read-only regardless of any override row
  IF v_role = 'viewer' AND p_action <> 'view' THEN
    RETURN false;
  END IF;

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

-- 2. Automatically clear custom module overrides when a member's role changes
-- so old Editor permissions do not linger after switching someone to Viewer.
CREATE OR REPLACE FUNCTION public.reset_member_overrides_on_role_change()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NEW.role IS DISTINCT FROM OLD.role THEN
    DELETE FROM public.institution_member_permissions
    WHERE membership_id = NEW.id;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_reset_permissions_on_role_change ON public.institution_members;
CREATE TRIGGER trg_reset_permissions_on_role_change
  AFTER UPDATE OF role ON public.institution_members
  FOR EACH ROW
  EXECUTE FUNCTION public.reset_member_overrides_on_role_change();

-- 3. Clean up any existing write overrides on current viewer memberships
DELETE FROM public.institution_member_permissions imp
USING public.institution_members m
WHERE imp.membership_id = m.id
  AND m.role = 'viewer'
  AND (imp.can_create OR imp.can_update OR imp.can_delete);

NOTIFY pgrst, 'reload schema';

