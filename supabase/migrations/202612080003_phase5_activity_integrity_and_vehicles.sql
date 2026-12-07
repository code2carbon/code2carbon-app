-- ============================================================================
-- Phase 5: Common Activity Integrity Trigger & Vehicle Activities Table (#7)
-- Independent CarbonTrack mobile_app schema
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. Shared Activity Integrity Trigger Function (reusable across tables 7-14)
-- Enforces:
--   - reporting_period_id belongs to NEW.institution_id
--   - closed reporting periods cannot be modified
--   - reporting_month (when present) falls inside the period's month range
--   - created_by / updated_by are stamped from auth.uid()
--   - institution_id, reporting_period_id, created_by are immutable on UPDATE
-- ----------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.validate_activity_period_and_audit()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_period public.reporting_periods;
  v_has_reporting_month boolean := false;
  v_reporting_month date;
BEGIN
  IF TG_OP = 'UPDATE' THEN
    IF NEW.institution_id IS DISTINCT FROM OLD.institution_id THEN
      RAISE EXCEPTION 'Cannot change institution_id on an existing activity record';
    END IF;
    IF NEW.reporting_period_id IS DISTINCT FROM OLD.reporting_period_id THEN
      RAISE EXCEPTION 'Cannot change reporting_period_id on an existing activity record';
    END IF;
    IF NEW.created_by IS DISTINCT FROM OLD.created_by THEN
      RAISE EXCEPTION 'Cannot change created_by on an existing activity record';
    END IF;
  END IF;

  SELECT *
  INTO v_period
  FROM public.reporting_periods
  WHERE id = NEW.reporting_period_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Reporting period not found';
  END IF;

  IF v_period.institution_id <> NEW.institution_id THEN
    RAISE EXCEPTION 'Reporting period does not belong to the specified institution';
  END IF;

  IF v_period.status = 'closed' THEN
    RAISE EXCEPTION 'Cannot create or modify activity records in a closed reporting period';
  END IF;

  -- Check reporting_month bounds when column exists on the target table
  SELECT EXISTS (
    SELECT 1
    FROM information_schema.columns
    WHERE table_schema = TG_TABLE_SCHEMA
      AND table_name = TG_TABLE_NAME
      AND column_name = 'reporting_month'
  ) INTO v_has_reporting_month;

  IF v_has_reporting_month THEN
    v_reporting_month := (to_jsonb(NEW)->>'reporting_month')::date;
    IF v_reporting_month IS NULL THEN
      RAISE EXCEPTION 'reporting_month is required';
    END IF;
    IF v_reporting_month < date_trunc('month', v_period.start_date)::date
       OR v_reporting_month > date_trunc('month', v_period.end_date)::date THEN
      RAISE EXCEPTION 'reporting_month (%) falls outside reporting period (% to %)',
        v_reporting_month, v_period.start_date, v_period.end_date;
    END IF;
  END IF;

  IF TG_OP = 'INSERT' THEN
    IF auth.uid() IS NOT NULL THEN
      NEW.created_by := auth.uid();
      NEW.updated_by := auth.uid();
    END IF;
  ELSIF TG_OP = 'UPDATE' THEN
    IF auth.uid() IS NOT NULL THEN
      NEW.updated_by := auth.uid();
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

-- ----------------------------------------------------------------------------
-- 2. Table #7: public.vehicle_activities
-- Stores raw vehicle & commuter measurements separately from emission factors.
-- ----------------------------------------------------------------------------

CREATE TABLE public.vehicle_activities (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  institution_id uuid NOT NULL REFERENCES public.institutions(id) ON DELETE RESTRICT,
  reporting_period_id uuid NOT NULL REFERENCES public.reporting_periods(id) ON DELETE RESTRICT,
  created_by uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  updated_by uuid NULL REFERENCES auth.users(id) ON DELETE SET NULL,
  vehicle_type text NOT NULL CHECK (
    vehicle_type IN ('car', 'bus', 'van', 'bike', 'truck', 'auto-rickshaw')
  ),
  fuel_type text NOT NULL CHECK (
    fuel_type IN ('petrol', 'diesel', 'cng', 'electric')
  ),
  ownership_type text NOT NULL CHECK (
    ownership_type IN ('institute-owned', 'staff-owned', 'student-owned', 'other')
  ),
  vehicle_count integer NOT NULL CHECK (vehicle_count >= 0),
  distance_km_per_day numeric(12, 2) NOT NULL CHECK (distance_km_per_day >= 0),
  operating_days_per_month integer NOT NULL DEFAULT 20 CHECK (
    operating_days_per_month >= 0 AND operating_days_per_month <= 31
  ),
  reporting_month date NOT NULL CHECK (
    reporting_month = date_trunc('month', reporting_month)::date
  ),
  notes text NOT NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_vehicle_activities_inst_period
  ON public.vehicle_activities(institution_id, reporting_period_id);
CREATE INDEX idx_vehicle_activities_inst_month
  ON public.vehicle_activities(institution_id, reporting_month);
CREATE INDEX idx_vehicle_activities_created_by
  ON public.vehicle_activities(created_by);

CREATE TRIGGER trg_vehicle_activities_updated_at
  BEFORE UPDATE ON public.vehicle_activities
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE TRIGGER trg_vehicle_activities_integrity
  BEFORE INSERT OR UPDATE ON public.vehicle_activities
  FOR EACH ROW
  EXECUTE FUNCTION public.validate_activity_period_and_audit();

GRANT SELECT, INSERT, UPDATE, DELETE ON public.vehicle_activities TO authenticated;

ALTER TABLE public.vehicle_activities ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authorized members can view vehicle activities"
  ON public.vehicle_activities
  FOR SELECT
  TO authenticated
  USING (public.can_access_module(institution_id, 'vehicles', 'view'));

CREATE POLICY "Authorized members can create vehicle activities"
  ON public.vehicle_activities
  FOR INSERT
  TO authenticated
  WITH CHECK (
    created_by = auth.uid()
    AND public.can_access_module(institution_id, 'vehicles', 'create')
  );

CREATE POLICY "Authorized members can update vehicle activities"
  ON public.vehicle_activities
  FOR UPDATE
  TO authenticated
  USING (public.can_access_module(institution_id, 'vehicles', 'update'))
  WITH CHECK (public.can_access_module(institution_id, 'vehicles', 'update'));

CREATE POLICY "Authorized members can delete vehicle activities"
  ON public.vehicle_activities
  FOR DELETE
  TO authenticated
  USING (public.can_access_module(institution_id, 'vehicles', 'delete'));

NOTIFY pgrst, 'reload schema';

