-- ============================================================================
-- Phase 6 (Category 2/7): Generator Activities Table (#9) & RLS
-- Independent CarbonTrack mobile_app schema
-- ============================================================================

CREATE TABLE public.generator_activities (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  institution_id uuid NOT NULL REFERENCES public.institutions(id) ON DELETE RESTRICT,
  reporting_period_id uuid NOT NULL REFERENCES public.reporting_periods(id) ON DELETE RESTRICT,
  created_by uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  updated_by uuid NULL REFERENCES auth.users(id) ON DELETE SET NULL,
  generator_type text NOT NULL CHECK (char_length(trim(generator_type)) > 0),
  fuel_type text NOT NULL DEFAULT 'diesel' CHECK (
    fuel_type IN ('diesel', 'petrol', 'natural-gas')
  ),
  monthly_fuel_consumption_litres numeric(14, 2) NOT NULL CHECK (
    monthly_fuel_consumption_litres >= 0
  ),
  reporting_month date NOT NULL CHECK (
    reporting_month = date_trunc('month', reporting_month)::date
  ),
  notes text NOT NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_generator_activities_inst_period
  ON public.generator_activities(institution_id, reporting_period_id);
CREATE INDEX idx_generator_activities_inst_month
  ON public.generator_activities(institution_id, reporting_month);
CREATE INDEX idx_generator_activities_created_by
  ON public.generator_activities(created_by);

CREATE TRIGGER trg_generator_activities_updated_at
  BEFORE UPDATE ON public.generator_activities
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE TRIGGER trg_generator_activities_integrity
  BEFORE INSERT OR UPDATE ON public.generator_activities
  FOR EACH ROW
  EXECUTE FUNCTION public.validate_activity_period_and_audit();

GRANT SELECT, INSERT, UPDATE, DELETE ON public.generator_activities TO authenticated;

ALTER TABLE public.generator_activities ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authorized members can view generator activities"
  ON public.generator_activities
  FOR SELECT
  TO authenticated
  USING (public.can_access_module(institution_id, 'generators', 'view'));

CREATE POLICY "Authorized members can create generator activities"
  ON public.generator_activities
  FOR INSERT
  TO authenticated
  WITH CHECK (
    created_by = auth.uid()
    AND public.can_access_module(institution_id, 'generators', 'create')
  );

CREATE POLICY "Authorized members can update generator activities"
  ON public.generator_activities
  FOR UPDATE
  TO authenticated
  USING (public.can_access_module(institution_id, 'generators', 'update'))
  WITH CHECK (public.can_access_module(institution_id, 'generators', 'update'));

CREATE POLICY "Authorized members can delete generator activities"
  ON public.generator_activities
  FOR DELETE
  TO authenticated
  USING (public.can_access_module(institution_id, 'generators', 'delete'));

NOTIFY pgrst, 'reload schema';

