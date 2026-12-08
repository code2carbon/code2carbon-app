-- ============================================================================
-- Phase 6 (Category 7/7): Waste Recycling Offset Activities Table (#14) & RLS
-- Independent CarbonTrack mobile_app schema
-- ============================================================================

CREATE TABLE public.waste_activities (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  institution_id uuid NOT NULL REFERENCES public.institutions(id) ON DELETE RESTRICT,
  reporting_period_id uuid NOT NULL REFERENCES public.reporting_periods(id) ON DELETE RESTRICT,
  created_by uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  updated_by uuid NULL REFERENCES auth.users(id) ON DELETE SET NULL,
  material_key text NOT NULL DEFAULT 'organic' CHECK (
    material_key IN (
      'paper',
      'plastic',
      'organic',
      'metal',
      'glass',
      'ewaste',
      'battery',
      'biomedical',
      'hazardous'
    )
  ),
  monthly_recycled_kg numeric(14, 2) NOT NULL CHECK (
    monthly_recycled_kg >= 0
  ),
  reporting_month date NOT NULL CHECK (
    reporting_month = date_trunc('month', reporting_month)::date
  ),
  notes text NOT NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_waste_activities_inst_period
  ON public.waste_activities(institution_id, reporting_period_id);
CREATE INDEX idx_waste_activities_inst_month
  ON public.waste_activities(institution_id, reporting_month);
CREATE INDEX idx_waste_activities_created_by
  ON public.waste_activities(created_by);

CREATE TRIGGER trg_waste_activities_updated_at
  BEFORE UPDATE ON public.waste_activities
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE TRIGGER trg_waste_activities_integrity
  BEFORE INSERT OR UPDATE ON public.waste_activities
  FOR EACH ROW
  EXECUTE FUNCTION public.validate_activity_period_and_audit();

GRANT SELECT, INSERT, UPDATE, DELETE ON public.waste_activities TO authenticated;

ALTER TABLE public.waste_activities ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authorized members can view waste activities"
  ON public.waste_activities
  FOR SELECT
  TO authenticated
  USING (public.can_access_module(institution_id, 'waste', 'view'));

CREATE POLICY "Authorized members can create waste activities"
  ON public.waste_activities
  FOR INSERT
  TO authenticated
  WITH CHECK (
    created_by = auth.uid()
    AND public.can_access_module(institution_id, 'waste', 'create')
  );

CREATE POLICY "Authorized members can update waste activities"
  ON public.waste_activities
  FOR UPDATE
  TO authenticated
  USING (public.can_access_module(institution_id, 'waste', 'update'))
  WITH CHECK (public.can_access_module(institution_id, 'waste', 'update'));

CREATE POLICY "Authorized members can delete waste activities"
  ON public.waste_activities
  FOR DELETE
  TO authenticated
  USING (public.can_access_module(institution_id, 'waste', 'delete'));

NOTIFY pgrst, 'reload schema';

