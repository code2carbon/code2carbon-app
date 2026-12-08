-- ============================================================================
-- Phase 10: PDF Reports Archive & Report History Table (#18)
-- Independent CarbonTrack mobile_app schema
-- ============================================================================

CREATE TABLE public.institution_reports (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  institution_id uuid NOT NULL REFERENCES public.institutions(id) ON DELETE RESTRICT,
  reporting_period_id uuid NOT NULL REFERENCES public.reporting_periods(id) ON DELETE RESTRICT,
  calculation_snapshot_id uuid NULL REFERENCES public.calculation_snapshots(id) ON DELETE RESTRICT,
  report_title text NOT NULL CHECK (char_length(trim(report_title)) > 0),
  version_number integer NOT NULL DEFAULT 1 CHECK (version_number >= 1),
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'finalized')),
  bucket_id text NOT NULL DEFAULT 'reports' CHECK (bucket_id = 'reports'),
  storage_path text NOT NULL UNIQUE CHECK (
    char_length(trim(storage_path)) > 0
    AND storage_path LIKE (institution_id::text || '/%')
  ),
  file_name text NOT NULL CHECK (char_length(trim(file_name)) > 0),
  file_size_bytes bigint NOT NULL CHECK (
    file_size_bytes > 0 AND file_size_bytes <= 20971520
  ),
  factor_version text NOT NULL DEFAULT 'v1.0.0',
  calculation_version text NOT NULL DEFAULT 'calc-v1.0.0',
  summary_json jsonb NOT NULL DEFAULT '{}'::jsonb,
  generated_by uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  finalized_by uuid NULL REFERENCES auth.users(id) ON DELETE SET NULL,
  finalized_at timestamptz NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (institution_id, reporting_period_id, version_number)
);

CREATE INDEX idx_institution_reports_inst_period
  ON public.institution_reports(institution_id, reporting_period_id, version_number DESC);
CREATE INDEX idx_institution_reports_created
  ON public.institution_reports(institution_id, created_at DESC);

-- Enforce version sequencing, snapshot linkage, and immutable finalized reports
CREATE OR REPLACE FUNCTION public.validate_institution_report_rules()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_period public.reporting_periods;
  v_snapshot public.calculation_snapshots;
  v_next_version integer;
BEGIN
  IF TG_OP = 'INSERT' THEN
    SELECT * INTO v_period FROM public.reporting_periods WHERE id = NEW.reporting_period_id;
    IF NOT FOUND OR v_period.institution_id <> NEW.institution_id THEN
      RAISE EXCEPTION 'Reporting period does not belong to the specified institution';
    END IF;

    IF NEW.calculation_snapshot_id IS NOT NULL THEN
      SELECT * INTO v_snapshot FROM public.calculation_snapshots WHERE id = NEW.calculation_snapshot_id;
      IF NOT FOUND
         OR v_snapshot.institution_id <> NEW.institution_id
         OR v_snapshot.reporting_period_id <> NEW.reporting_period_id THEN
        RAISE EXCEPTION 'Calculation snapshot does not match institution and reporting period';
      END IF;
    END IF;

    -- Lock parent period row to assign monotonic report version cleanly
    PERFORM 1 FROM public.reporting_periods WHERE id = NEW.reporting_period_id FOR UPDATE;
    SELECT COALESCE(MAX(version_number), 0) + 1
    INTO v_next_version
    FROM public.institution_reports
    WHERE institution_id = NEW.institution_id
      AND reporting_period_id = NEW.reporting_period_id;

    NEW.version_number := v_next_version;

    IF auth.uid() IS NOT NULL THEN
      NEW.generated_by := auth.uid();
    END IF;

    IF NEW.status = 'finalized' THEN
      NEW.finalized_by := COALESCE(auth.uid(), NEW.generated_by);
      NEW.finalized_at := COALESCE(NEW.finalized_at, now());
    END IF;

    RETURN NEW;
  END IF;

  IF TG_OP = 'UPDATE' THEN
    IF OLD.status = 'finalized' THEN
      RAISE EXCEPTION 'Finalized reports are immutable and cannot be modified or overwritten. Generate a new report version instead.';
    END IF;

    IF NEW.institution_id IS DISTINCT FROM OLD.institution_id
       OR NEW.reporting_period_id IS DISTINCT FROM OLD.reporting_period_id
       OR NEW.version_number IS DISTINCT FROM OLD.version_number
       OR NEW.storage_path IS DISTINCT FROM OLD.storage_path
       OR NEW.generated_by IS DISTINCT FROM OLD.generated_by
       OR NEW.calculation_snapshot_id IS DISTINCT FROM OLD.calculation_snapshot_id THEN
      RAISE EXCEPTION 'Core report identity fields cannot be modified';
    END IF;

    IF NEW.status = 'finalized' AND OLD.status = 'draft' THEN
      NEW.finalized_by := auth.uid();
      NEW.finalized_at := now();
    END IF;

    RETURN NEW;
  END IF;

  IF TG_OP = 'DELETE' THEN
    IF OLD.status = 'finalized' THEN
      RAISE EXCEPTION 'Finalized reports are immutable and cannot be deleted';
    END IF;
    RETURN OLD;
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_institution_reports_updated_at
  BEFORE UPDATE ON public.institution_reports
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE TRIGGER trg_institution_reports_rules
  BEFORE INSERT OR UPDATE OR DELETE ON public.institution_reports
  FOR EACH ROW
  EXECUTE FUNCTION public.validate_institution_report_rules();

GRANT SELECT, INSERT, UPDATE, DELETE ON public.institution_reports TO authenticated;

ALTER TABLE public.institution_reports ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authorized members can view institution reports"
  ON public.institution_reports
  FOR SELECT
  TO authenticated
  USING (public.can_access_module(institution_id, 'reports', 'view'));

CREATE POLICY "Authorized members can create institution reports"
  ON public.institution_reports
  FOR INSERT
  TO authenticated
  WITH CHECK (
    generated_by = auth.uid()
    AND public.can_access_module(institution_id, 'reports', 'create')
    AND storage_path LIKE (institution_id::text || '/%')
  );

CREATE POLICY "Authorized members can update draft reports"
  ON public.institution_reports
  FOR UPDATE
  TO authenticated
  USING (
    status = 'draft'
    AND public.can_access_module(institution_id, 'reports', 'update')
  )
  WITH CHECK (public.can_access_module(institution_id, 'reports', 'update'));

CREATE POLICY "Authorized members can delete draft reports"
  ON public.institution_reports
  FOR DELETE
  TO authenticated
  USING (
    status = 'draft'
    AND public.can_access_module(institution_id, 'reports', 'delete')
  );

NOTIFY pgrst, 'reload schema';

