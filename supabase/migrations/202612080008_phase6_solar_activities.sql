-- ============================================================================
-- Phase 6 (Category 5/7): Solar PV Offset Activities Table (#12) & RLS
-- Independent CarbonTrack mobile_app schema
-- ============================================================================

CREATE TABLE public.solar_activities (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  institution_id uuid NOT NULL REFERENCES public.institutions(id) ON DELETE RESTRICT,
  reporting_period_id uuid NOT NULL REFERENCES public.reporting_periods(id) ON DELETE RESTRICT,
  created_by uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  updated_by uuid NULL REFERENCES auth.users(id) ON DELETE SET NULL,
  array_name text NOT NULL CHECK (char_length(trim(array_name)) > 0),
  capacity_kw numeric(10, 2) NOT NULL CHECK (capacity_kw >= 0),
  monthly_generation_kwh numeric(14, 2) NOT NULL CHECK (
    monthly_generation_kwh >= 0
  ),
  reporting_month date NOT NULL CHECK (
    reporting_month = date_trunc('month', reporting_month)::date
  ),
  notes text NOT NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_solar_activities_inst_period
  ON public.solar_activities(institution_id, reporting_period_id);
CREATE INDEX idx_solar_activities_inst_month
  ON public.solar_activities(institution_id, reporting_month);
CREATE INDEX idx_solar_activities_created_by
  ON public.solar_activities(created_by);

CREATE TRIGGER trg_solar_activities_updated_at
  BEFORE UPDATE ON public.solar_activities
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE TRIGGER trg_solar_activities_integrity
  BEFORE INSERT OR UPDATE ON public.solar_activities
  FOR EACH ROW
  EXECUTE FUNCTION public.validate_activity_period_and_audit();

GRANT SELECT, INSERT, UPDATE, DELETE ON public.solar_activities TO authenticated;

ALTER TABLE public.solar_activities ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authorized members can view solar activities"
  ON public.solar_activities
  FOR SELECT
  TO authenticated
  USING (public.can_access_module(institution_id, 'solar', 'view'));

CREATE POLICY "Authorized members can create solar activities"
  ON public.solar_activities
  FOR INSERT
  TO authenticated
  WITH CHECK (
    created_by = auth.uid()
    AND public.can_access_module(institution_id, 'solar', 'create')
  );

CREATE POLICY "Authorized members can update solar activities"
  ON public.solar_activities
  FOR UPDATE
  TO authenticated
  USING (public.can_access_module(institution_id, 'solar', 'update'))
  WITH CHECK (public.can_access_module(institution_id, 'solar', 'update'));

CREATE POLICY "Authorized members can delete solar activities"
  ON public.solar_activities
  FOR DELETE
  TO authenticated
  USING (public.can_access_module(institution_id, 'solar', 'delete'));

NOTIFY pgrst, 'reload schema';

