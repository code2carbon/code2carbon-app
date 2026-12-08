-- ============================================================================
-- Phase 6 (Category 4/7): Paper Usage Activities Table (#11) & RLS
-- Independent CarbonTrack mobile_app schema
-- ============================================================================

CREATE TABLE public.paper_activities (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  institution_id uuid NOT NULL REFERENCES public.institutions(id) ON DELETE RESTRICT,
  reporting_period_id uuid NOT NULL REFERENCES public.reporting_periods(id) ON DELETE RESTRICT,
  created_by uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  updated_by uuid NULL REFERENCES auth.users(id) ON DELETE SET NULL,
  department_name text NOT NULL CHECK (char_length(trim(department_name)) > 0),
  ream_count numeric(12, 2) NOT NULL CHECK (ream_count >= 0),
  ream_weight_kg numeric(8, 2) NOT NULL DEFAULT 2.5 CHECK (
    ream_weight_kg > 0
  ),
  reporting_month date NOT NULL CHECK (
    reporting_month = date_trunc('month', reporting_month)::date
  ),
  notes text NOT NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_paper_activities_inst_period
  ON public.paper_activities(institution_id, reporting_period_id);
CREATE INDEX idx_paper_activities_inst_month
  ON public.paper_activities(institution_id, reporting_month);
CREATE INDEX idx_paper_activities_created_by
  ON public.paper_activities(created_by);

CREATE TRIGGER trg_paper_activities_updated_at
  BEFORE UPDATE ON public.paper_activities
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE TRIGGER trg_paper_activities_integrity
  BEFORE INSERT OR UPDATE ON public.paper_activities
  FOR EACH ROW
  EXECUTE FUNCTION public.validate_activity_period_and_audit();

GRANT SELECT, INSERT, UPDATE, DELETE ON public.paper_activities TO authenticated;

ALTER TABLE public.paper_activities ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authorized members can view paper activities"
  ON public.paper_activities
  FOR SELECT
  TO authenticated
  USING (public.can_access_module(institution_id, 'paper', 'view'));

CREATE POLICY "Authorized members can create paper activities"
  ON public.paper_activities
  FOR INSERT
  TO authenticated
  WITH CHECK (
    created_by = auth.uid()
    AND public.can_access_module(institution_id, 'paper', 'create')
  );

CREATE POLICY "Authorized members can update paper activities"
  ON public.paper_activities
  FOR UPDATE
  TO authenticated
  USING (public.can_access_module(institution_id, 'paper', 'update'))
  WITH CHECK (public.can_access_module(institution_id, 'paper', 'update'));

CREATE POLICY "Authorized members can delete paper activities"
  ON public.paper_activities
  FOR DELETE
  TO authenticated
  USING (public.can_access_module(institution_id, 'paper', 'delete'));

NOTIFY pgrst, 'reload schema';

