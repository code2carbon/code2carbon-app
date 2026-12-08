-- ============================================================================
-- Phase 6 (Category 6/7): Native Tree Carbon Sinks Table (#13) & RLS
-- Independent CarbonTrack mobile_app schema
-- ============================================================================

CREATE TABLE public.tree_activities (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  institution_id uuid NOT NULL REFERENCES public.institutions(id) ON DELETE RESTRICT,
  reporting_period_id uuid NOT NULL REFERENCES public.reporting_periods(id) ON DELETE RESTRICT,
  created_by uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  updated_by uuid NULL REFERENCES auth.users(id) ON DELETE SET NULL,
  species_key text NOT NULL CHECK (char_length(trim(species_key)) > 0),
  custom_species_name text NOT NULL DEFAULT '' CHECK (
    species_key <> 'other' OR char_length(trim(custom_species_name)) > 0
  ),
  tree_count integer NOT NULL CHECK (tree_count >= 0),
  custom_absorption_rate_kg numeric(10, 2) NULL CHECK (
    custom_absorption_rate_kg IS NULL OR custom_absorption_rate_kg > 0
  ),
  notes text NOT NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT chk_tree_other_rate_required CHECK (
    species_key <> 'other' OR custom_absorption_rate_kg IS NOT NULL
  )
);

CREATE INDEX idx_tree_activities_inst_period
  ON public.tree_activities(institution_id, reporting_period_id);
CREATE INDEX idx_tree_activities_created_by
  ON public.tree_activities(created_by);

CREATE TRIGGER trg_tree_activities_updated_at
  BEFORE UPDATE ON public.tree_activities
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE TRIGGER trg_tree_activities_integrity
  BEFORE INSERT OR UPDATE ON public.tree_activities
  FOR EACH ROW
  EXECUTE FUNCTION public.validate_activity_period_and_audit();

GRANT SELECT, INSERT, UPDATE, DELETE ON public.tree_activities TO authenticated;

ALTER TABLE public.tree_activities ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authorized members can view tree activities"
  ON public.tree_activities
  FOR SELECT
  TO authenticated
  USING (public.can_access_module(institution_id, 'trees', 'view'));

CREATE POLICY "Authorized members can create tree activities"
  ON public.tree_activities
  FOR INSERT
  TO authenticated
  WITH CHECK (
    created_by = auth.uid()
    AND public.can_access_module(institution_id, 'trees', 'create')
  );

CREATE POLICY "Authorized members can update tree activities"
  ON public.tree_activities
  FOR UPDATE
  TO authenticated
  USING (public.can_access_module(institution_id, 'trees', 'update'))
  WITH CHECK (public.can_access_module(institution_id, 'trees', 'update'));

CREATE POLICY "Authorized members can delete tree activities"
  ON public.tree_activities
  FOR DELETE
  TO authenticated
  USING (public.can_access_module(institution_id, 'trees', 'delete'));

NOTIFY pgrst, 'reload schema';

