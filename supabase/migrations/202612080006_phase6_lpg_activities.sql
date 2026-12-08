-- ============================================================================
-- Phase 6 (Category 3/7): LPG Dining & Kitchen Activities Table (#10) & RLS
-- Independent CarbonTrack mobile_app schema
-- ============================================================================

CREATE TABLE public.lpg_activities (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  institution_id uuid NOT NULL REFERENCES public.institutions(id) ON DELETE RESTRICT,
  reporting_period_id uuid NOT NULL REFERENCES public.reporting_periods(id) ON DELETE RESTRICT,
  created_by uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  updated_by uuid NULL REFERENCES auth.users(id) ON DELETE SET NULL,
  location_key text NOT NULL DEFAULT 'canteen' CHECK (
    location_key IN (
      'boys-hostel-mess',
      'girls-hostel-mess',
      'canteen',
      'faculty-dining',
      'other'
    )
  ),
  custom_location text NOT NULL DEFAULT '' CHECK (
    location_key <> 'other' OR char_length(trim(custom_location)) > 0
  ),
  cylinder_count numeric(12, 2) NOT NULL CHECK (cylinder_count >= 0),
  cylinder_weight_kg numeric(10, 2) NOT NULL DEFAULT 19.0 CHECK (
    cylinder_weight_kg > 0
  ),
  reporting_month date NOT NULL CHECK (
    reporting_month = date_trunc('month', reporting_month)::date
  ),
  notes text NOT NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_lpg_activities_inst_period
  ON public.lpg_activities(institution_id, reporting_period_id);
CREATE INDEX idx_lpg_activities_inst_month
  ON public.lpg_activities(institution_id, reporting_month);
CREATE INDEX idx_lpg_activities_created_by
  ON public.lpg_activities(created_by);

CREATE TRIGGER trg_lpg_activities_updated_at
  BEFORE UPDATE ON public.lpg_activities
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE TRIGGER trg_lpg_activities_integrity
  BEFORE INSERT OR UPDATE ON public.lpg_activities
  FOR EACH ROW
  EXECUTE FUNCTION public.validate_activity_period_and_audit();

GRANT SELECT, INSERT, UPDATE, DELETE ON public.lpg_activities TO authenticated;

ALTER TABLE public.lpg_activities ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authorized members can view lpg activities"
  ON public.lpg_activities
  FOR SELECT
  TO authenticated
  USING (public.can_access_module(institution_id, 'lpg', 'view'));

CREATE POLICY "Authorized members can create lpg activities"
  ON public.lpg_activities
  FOR INSERT
  TO authenticated
  WITH CHECK (
    created_by = auth.uid()
    AND public.can_access_module(institution_id, 'lpg', 'create')
  );

CREATE POLICY "Authorized members can update lpg activities"
  ON public.lpg_activities
  FOR UPDATE
  TO authenticated
  USING (public.can_access_module(institution_id, 'lpg', 'update'))
  WITH CHECK (public.can_access_module(institution_id, 'lpg', 'update'));

CREATE POLICY "Authorized members can delete lpg activities"
  ON public.lpg_activities
  FOR DELETE
  TO authenticated
  USING (public.can_access_module(institution_id, 'lpg', 'delete'));

NOTIFY pgrst, 'reload schema';

