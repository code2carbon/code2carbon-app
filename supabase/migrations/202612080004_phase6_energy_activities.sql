-- ============================================================================
-- Phase 6 (Category 1/7): Energy Activities Table (#8) & RLS
-- Independent CarbonTrack mobile_app schema
-- Note: Diesel generator consumption is strictly excluded from this table.
-- ============================================================================

CREATE TABLE public.energy_activities (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  institution_id uuid NOT NULL REFERENCES public.institutions(id) ON DELETE RESTRICT,
  reporting_period_id uuid NOT NULL REFERENCES public.reporting_periods(id) ON DELETE RESTRICT,
  created_by uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  updated_by uuid NULL REFERENCES auth.users(id) ON DELETE SET NULL,
  energy_source text NOT NULL CHECK (
    energy_source IN (
      'purchased-grid',
      'coal-power',
      'natural-gas',
      'solar-power',
      'wind-power'
    )
  ),
  meter_number text NOT NULL CHECK (char_length(trim(meter_number)) > 0),
  monthly_consumption_kwh numeric(14, 2) NOT NULL CHECK (monthly_consumption_kwh >= 0),
  reporting_month date NOT NULL CHECK (
    reporting_month = date_trunc('month', reporting_month)::date
  ),
  notes text NOT NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_energy_activities_inst_period
  ON public.energy_activities(institution_id, reporting_period_id);
CREATE INDEX idx_energy_activities_inst_month
  ON public.energy_activities(institution_id, reporting_month);
CREATE INDEX idx_energy_activities_created_by
  ON public.energy_activities(created_by);

CREATE TRIGGER trg_energy_activities_updated_at
  BEFORE UPDATE ON public.energy_activities
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE TRIGGER trg_energy_activities_integrity
  BEFORE INSERT OR UPDATE ON public.energy_activities
  FOR EACH ROW
  EXECUTE FUNCTION public.validate_activity_period_and_audit();

GRANT SELECT, INSERT, UPDATE, DELETE ON public.energy_activities TO authenticated;

ALTER TABLE public.energy_activities ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authorized members can view energy activities"
  ON public.energy_activities
  FOR SELECT
  TO authenticated
  USING (public.can_access_module(institution_id, 'energy', 'view'));

CREATE POLICY "Authorized members can create energy activities"
  ON public.energy_activities
  FOR INSERT
  TO authenticated
  WITH CHECK (
    created_by = auth.uid()
    AND public.can_access_module(institution_id, 'energy', 'create')
  );

CREATE POLICY "Authorized members can update energy activities"
  ON public.energy_activities
  FOR UPDATE
  TO authenticated
  USING (public.can_access_module(institution_id, 'energy', 'update'))
  WITH CHECK (public.can_access_module(institution_id, 'energy', 'update'));

CREATE POLICY "Authorized members can delete energy activities"
  ON public.energy_activities
  FOR DELETE
  TO authenticated
  USING (public.can_access_module(institution_id, 'energy', 'delete'));

NOTIFY pgrst, 'reload schema';

