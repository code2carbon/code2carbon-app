-- ============================================================================
-- Phase 1: Core User, Institution, Membership, Permission & Period Tables
-- Independent CarbonTrack mobile_app schema (Tables 1-6)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Shared Trigger Functions
-- ----------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.set_created_by_from_auth()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  IF auth.uid() IS NOT NULL THEN
    NEW.created_by := auth.uid();
  END IF;
  RETURN NEW;
END;
$$;

-- ----------------------------------------------------------------------------
-- 1. profiles
-- Application-level profile linked 1:1 with auth.users. No passwords stored.
-- ----------------------------------------------------------------------------

CREATE TABLE public.profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name text NOT NULL DEFAULT '',
  phone text NULL,
  avatar_url text NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TRIGGER trg_profiles_updated_at
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_full_name text;
BEGIN
  v_full_name := COALESCE(
    NULLIF(trim(NEW.raw_user_meta_data->>'full_name'), ''),
    NULLIF(split_part(COALESCE(NEW.email, ''), '@', 1), ''),
    'CarbonTrack User'
  );

  INSERT INTO public.profiles (id, full_name)
  VALUES (NEW.id, v_full_name)
  ON CONFLICT (id) DO NOTHING;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_user();

-- ----------------------------------------------------------------------------
-- 2. institutions
-- Shared workspace for educational institutions.
-- ----------------------------------------------------------------------------

CREATE TABLE public.institutions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL CHECK (char_length(trim(name)) > 0),
  institution_type text NOT NULL DEFAULT 'educational',
  address text NOT NULL DEFAULT '',
  city text NOT NULL DEFAULT '',
  state text NOT NULL DEFAULT '',
  country text NOT NULL DEFAULT 'India',
  pincode text NOT NULL DEFAULT '',
  contact_email text NOT NULL DEFAULT '',
  contact_phone text NOT NULL DEFAULT '',
  website text NULL,
  campus_area numeric(12, 2) NULL CHECK (campus_area IS NULL OR campus_area >= 0),
  built_up_area numeric(12, 2) NULL CHECK (built_up_area IS NULL OR built_up_area >= 0),
  student_count integer NULL CHECK (student_count IS NULL OR student_count >= 0),
  faculty_count integer NULL CHECK (faculty_count IS NULL OR faculty_count >= 0),
  total_population integer NULL CHECK (total_population IS NULL OR total_population >= 0),
  created_by uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_institutions_created_by ON public.institutions(created_by);

CREATE TRIGGER trg_institutions_set_created_by
  BEFORE INSERT ON public.institutions
  FOR EACH ROW
  EXECUTE FUNCTION public.set_created_by_from_auth();

CREATE TRIGGER trg_institutions_updated_at
  BEFORE UPDATE ON public.institutions
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- ----------------------------------------------------------------------------
-- 3. institution_members
-- Links individual auth users to institutions with roles and active status.
-- ----------------------------------------------------------------------------

CREATE TABLE public.institution_members (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  institution_id uuid NOT NULL REFERENCES public.institutions(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  role text NOT NULL CHECK (role IN ('owner', 'admin', 'editor', 'viewer')),
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'inactive')),
  joined_at timestamptz NOT NULL DEFAULT now(),
  invited_by uuid NULL REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT uq_institution_members_inst_user UNIQUE (institution_id, user_id)
);

CREATE INDEX idx_institution_members_institution_id
  ON public.institution_members(institution_id);
CREATE INDEX idx_institution_members_user_id
  ON public.institution_members(user_id);
CREATE INDEX idx_institution_members_active_lookup
  ON public.institution_members(institution_id, user_id)
  WHERE status = 'active';

CREATE TRIGGER trg_institution_members_updated_at
  BEFORE UPDATE ON public.institution_members
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- Prevent changing institution_id or user_id on an existing membership row
CREATE OR REPLACE FUNCTION public.prevent_membership_reassignment()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  IF NEW.institution_id IS DISTINCT FROM OLD.institution_id THEN
    RAISE EXCEPTION 'Cannot reassign institution_id on an existing membership';
  END IF;
  IF NEW.user_id IS DISTINCT FROM OLD.user_id THEN
    RAISE EXCEPTION 'Cannot reassign user_id on an existing membership';
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_institution_members_immutable_keys
  BEFORE UPDATE ON public.institution_members
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_membership_reassignment();

-- Ensure every institution always retains at least one active owner
-- (Skipped automatically if the parent institution itself is being deleted)
CREATE OR REPLACE FUNCTION public.ensure_at_least_one_active_owner()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_inst_exists boolean;
  v_other_owners integer;
BEGIN
  IF OLD.role = 'owner' AND OLD.status = 'active' THEN
    IF TG_OP = 'UPDATE' AND NEW.role = 'owner' AND NEW.status = 'active' THEN
      RETURN NULL;
    END IF;

    SELECT EXISTS (
      SELECT 1 FROM public.institutions WHERE id = OLD.institution_id
    ) INTO v_inst_exists;

    IF NOT v_inst_exists THEN
      RETURN NULL;
    END IF;

    SELECT count(*)
    INTO v_other_owners
    FROM public.institution_members
    WHERE institution_id = OLD.institution_id
      AND id <> OLD.id
      AND role = 'owner'
      AND status = 'active';

    IF v_other_owners = 0 THEN
      RAISE EXCEPTION 'Institution % must retain at least one active owner', OLD.institution_id;
    END IF;
  END IF;

  RETURN NULL;
END;
$$;

CREATE CONSTRAINT TRIGGER trg_ensure_active_owner
  AFTER UPDATE OR DELETE ON public.institution_members
  DEFERRABLE INITIALLY DEFERRED
  FOR EACH ROW
  EXECUTE FUNCTION public.ensure_at_least_one_active_owner();

-- Automatically make the creator an active owner whenever an institution is created
CREATE OR REPLACE FUNCTION public.handle_new_institution()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.institution_members (
    institution_id,
    user_id,
    role,
    status,
    invited_by
  )
  VALUES (
    NEW.id,
    NEW.created_by,
    'owner',
    'active',
    NULL
  )
  ON CONFLICT (institution_id, user_id) DO NOTHING;

  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_institutions_auto_owner
  AFTER INSERT ON public.institutions
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_institution();

-- ----------------------------------------------------------------------------
-- 4. institution_invitations
-- Single-use, expiring, hashed-token staff invitations. 'owner' cannot be invited.
-- ----------------------------------------------------------------------------

CREATE TABLE public.institution_invitations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  institution_id uuid NOT NULL REFERENCES public.institutions(id) ON DELETE CASCADE,
  email text NOT NULL CHECK (email = lower(trim(email)) AND char_length(email) > 3),
  role text NOT NULL CHECK (role IN ('admin', 'editor', 'viewer')),
  token_hash text NOT NULL UNIQUE,
  invited_by uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'accepted', 'revoked', 'expired')),
  expires_at timestamptz NOT NULL CHECK (expires_at > created_at),
  accepted_at timestamptz NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_institution_invitations_institution_id
  ON public.institution_invitations(institution_id);
CREATE INDEX idx_institution_invitations_email_status
  ON public.institution_invitations(email, status);
CREATE UNIQUE INDEX uq_pending_invitation_per_email
  ON public.institution_invitations(institution_id, email)
  WHERE status = 'pending';

CREATE OR REPLACE FUNCTION public.normalize_invitation_email()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.email := lower(trim(NEW.email));
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_institution_invitations_normalize_email
  BEFORE INSERT OR UPDATE ON public.institution_invitations
  FOR EACH ROW
  EXECUTE FUNCTION public.normalize_invitation_email();

CREATE TRIGGER trg_institution_invitations_updated_at
  BEFORE UPDATE ON public.institution_invitations
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- ----------------------------------------------------------------------------
-- 5. institution_member_permissions
-- Fine-grained per-module overrides on top of role defaults.
-- ----------------------------------------------------------------------------

CREATE TABLE public.institution_member_permissions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  membership_id uuid NOT NULL REFERENCES public.institution_members(id) ON DELETE CASCADE,
  module text NOT NULL CHECK (
    module IN (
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
    )
  ),
  can_view boolean NOT NULL DEFAULT false,
  can_create boolean NOT NULL DEFAULT false,
  can_update boolean NOT NULL DEFAULT false,
  can_delete boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT uq_member_permissions_membership_module UNIQUE (membership_id, module)
);

CREATE INDEX idx_member_permissions_membership_id
  ON public.institution_member_permissions(membership_id);

CREATE TRIGGER trg_institution_member_permissions_updated_at
  BEFORE UPDATE ON public.institution_member_permissions
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- ----------------------------------------------------------------------------
-- 6. reporting_periods
-- Non-overlapping accounting periods per institution.
-- ----------------------------------------------------------------------------

CREATE TABLE public.reporting_periods (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  institution_id uuid NOT NULL REFERENCES public.institutions(id) ON DELETE CASCADE,
  name text NOT NULL CHECK (char_length(trim(name)) > 0),
  start_date date NOT NULL,
  end_date date NOT NULL CHECK (end_date > start_date),
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('draft', 'active', 'closed')),
  created_by uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_reporting_periods_institution_id
  ON public.reporting_periods(institution_id);
CREATE INDEX idx_reporting_periods_inst_dates
  ON public.reporting_periods(institution_id, start_date, end_date);

CREATE TRIGGER trg_reporting_periods_set_created_by
  BEFORE INSERT ON public.reporting_periods
  FOR EACH ROW
  EXECUTE FUNCTION public.set_created_by_from_auth();

CREATE TRIGGER trg_reporting_periods_updated_at
  BEFORE UPDATE ON public.reporting_periods
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE OR REPLACE FUNCTION public.prevent_overlapping_reporting_periods()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  IF TG_OP = 'UPDATE' AND NEW.institution_id IS DISTINCT FROM OLD.institution_id THEN
    RAISE EXCEPTION 'Cannot change institution_id on an existing reporting period';
  END IF;

  -- Serialize period checks per institution to avoid concurrent overlap races
  PERFORM 1 FROM public.institutions WHERE id = NEW.institution_id FOR UPDATE;

  IF EXISTS (
    SELECT 1
    FROM public.reporting_periods rp
    WHERE rp.institution_id = NEW.institution_id
      AND rp.id <> NEW.id
      AND daterange(rp.start_date, rp.end_date, '[]')
          && daterange(NEW.start_date, NEW.end_date, '[]')
  ) THEN
    RAISE EXCEPTION 'Reporting period dates overlap an existing period for this institution';
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_reporting_periods_no_overlap
  BEFORE INSERT OR UPDATE ON public.reporting_periods
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_overlapping_reporting_periods();

