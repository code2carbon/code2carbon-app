-- ============================================================================
-- Phase 3 Fix: Atomic Institution + Initial Reporting Period RPC & Trigger Fix
-- ============================================================================

-- Ensure authenticated role has explicit table & sequence privileges on public schema
GRANT USAGE ON SCHEMA public TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.profiles TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.institutions TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.institution_members TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.institution_invitations TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.institution_member_permissions TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.reporting_periods TO authenticated;

-- Make overlap trigger SECURITY DEFINER so FOR UPDATE row lock on institutions
-- never fails due to caller RLS nuances.
CREATE OR REPLACE FUNCTION public.prevent_overlapping_reporting_periods()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF TG_OP = 'UPDATE' AND NEW.institution_id IS DISTINCT FROM OLD.institution_id THEN
    RAISE EXCEPTION 'Cannot change institution_id on an existing reporting period';
  END IF;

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

-- Atomic RPC to create institution + owner membership + initial reporting period
-- in a single PostgreSQL transaction (prevents orphaned institutions without periods).
CREATE OR REPLACE FUNCTION public.create_institution_with_period(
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
  p_total_population integer DEFAULT NULL,
  p_period_name text DEFAULT 'FY 2026-27',
  p_period_start_date date DEFAULT DATE '2026-04-01',
  p_period_end_date date DEFAULT DATE '2027-03-31'
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_id uuid;
  v_institution public.institutions;
  v_period public.reporting_periods;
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

  -- Ensure owner membership exists (trg_institutions_auto_owner also inserts it)
  INSERT INTO public.institution_members (
    institution_id,
    user_id,
    role,
    status,
    invited_by
  )
  VALUES (
    v_institution.id,
    v_user_id,
    'owner',
    'active',
    NULL
  )
  ON CONFLICT (institution_id, user_id) DO NOTHING;

  INSERT INTO public.reporting_periods (
    institution_id,
    name,
    start_date,
    end_date,
    status,
    created_by
  )
  VALUES (
    v_institution.id,
    p_period_name,
    p_period_start_date,
    p_period_end_date,
    'active',
    v_user_id
  )
  RETURNING * INTO v_period;

  RETURN jsonb_build_object(
    'institution', to_jsonb(v_institution),
    'period', to_jsonb(v_period)
  );
END;
$$;

REVOKE ALL ON FUNCTION public.create_institution_with_period(
  text, text, text, text, text, text, text, text, text, text,
  numeric, numeric, integer, integer, integer, text, date, date
) FROM PUBLIC;

GRANT EXECUTE ON FUNCTION public.create_institution_with_period(
  text, text, text, text, text, text, text, text, text, text,
  numeric, numeric, integer, integer, integer, text, date, date
) TO authenticated;

-- Force PostgREST to reload its schema cache immediately
NOTIFY pgrst, 'reload schema';

