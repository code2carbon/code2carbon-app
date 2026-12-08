-- ============================================================================
-- Phase 9: Private Supabase Storage Buckets, Policies & Attachments Table (#17)
-- Independent CarbonTrack mobile_app schema
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. Create Private Storage Buckets (10 MB limit, PDF/Image MIME restrictions)
-- ----------------------------------------------------------------------------
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES
  (
    'institution-assets',
    'institution-assets',
    false,
    10485760,
    ARRAY['application/pdf', 'image/png', 'image/jpeg', 'image/webp']
  ),
  (
    'activity-evidence',
    'activity-evidence',
    false,
    10485760,
    ARRAY['application/pdf', 'image/png', 'image/jpeg', 'image/webp']
  ),
  (
    'reports',
    'reports',
    false,
    20971520,
    ARRAY['application/pdf']
  )
ON CONFLICT (id) DO UPDATE SET
  public = EXCLUDED.public,
  file_size_limit = EXCLUDED.file_size_limit,
  allowed_mime_types = EXCLUDED.allowed_mime_types;

-- Helper: Safely extract UUID from the first path folder `{institution_id}/...`
CREATE OR REPLACE FUNCTION public.try_storage_institution_id(object_name text)
RETURNS uuid
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
  v_first text;
BEGIN
  v_first := (storage.foldername(object_name))[1];
  IF v_first IS NULL
     OR v_first !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' THEN
    RETURN NULL;
  END IF;
  RETURN v_first::uuid;
END;
$$;

-- ----------------------------------------------------------------------------
-- 2. Storage Object RLS Policies (Private Cross-Institution Isolation)
-- ----------------------------------------------------------------------------
DROP POLICY IF EXISTS "Authorized members view institution storage objects" ON storage.objects;
CREATE POLICY "Authorized members view institution storage objects"
  ON storage.objects
  FOR SELECT
  TO authenticated
  USING (
    bucket_id IN ('institution-assets', 'activity-evidence', 'reports')
    AND public.try_storage_institution_id(name) IS NOT NULL
    AND (
      public.can_access_module(public.try_storage_institution_id(name), 'attachments', 'view')
      OR (
        bucket_id = 'reports'
        AND public.can_access_module(public.try_storage_institution_id(name), 'reports', 'view')
      )
    )
  );

DROP POLICY IF EXISTS "Authorized members upload institution storage objects" ON storage.objects;
CREATE POLICY "Authorized members upload institution storage objects"
  ON storage.objects
  FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id IN ('institution-assets', 'activity-evidence', 'reports')
    AND public.try_storage_institution_id(name) IS NOT NULL
    AND (
      public.can_access_module(public.try_storage_institution_id(name), 'attachments', 'create')
      OR (
        bucket_id = 'reports'
        AND public.can_access_module(public.try_storage_institution_id(name), 'reports', 'create')
      )
    )
  );

DROP POLICY IF EXISTS "Authorized members update institution storage objects" ON storage.objects;
CREATE POLICY "Authorized members update institution storage objects"
  ON storage.objects
  FOR UPDATE
  TO authenticated
  USING (
    bucket_id IN ('institution-assets', 'activity-evidence', 'reports')
    AND public.try_storage_institution_id(name) IS NOT NULL
    AND public.can_access_module(public.try_storage_institution_id(name), 'attachments', 'update')
  )
  WITH CHECK (
    bucket_id IN ('institution-assets', 'activity-evidence', 'reports')
    AND public.try_storage_institution_id(name) IS NOT NULL
    AND public.can_access_module(public.try_storage_institution_id(name), 'attachments', 'update')
  );

DROP POLICY IF EXISTS "Authorized members delete institution storage objects" ON storage.objects;
CREATE POLICY "Authorized members delete institution storage objects"
  ON storage.objects
  FOR DELETE
  TO authenticated
  USING (
    bucket_id IN ('institution-assets', 'activity-evidence', 'reports')
    AND public.try_storage_institution_id(name) IS NOT NULL
    AND (
      public.can_access_module(public.try_storage_institution_id(name), 'attachments', 'delete')
      OR (
        bucket_id = 'reports'
        AND public.can_access_module(public.try_storage_institution_id(name), 'reports', 'delete')
      )
    )
  );

-- ----------------------------------------------------------------------------
-- 3. Table #17: public.institution_attachments
-- Tracks metadata for uploaded institution assets & activity evidence bills
-- ----------------------------------------------------------------------------
CREATE TABLE public.institution_attachments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  institution_id uuid NOT NULL REFERENCES public.institutions(id) ON DELETE RESTRICT,
  reporting_period_id uuid NULL REFERENCES public.reporting_periods(id) ON DELETE RESTRICT,
  bucket_id text NOT NULL CHECK (
    bucket_id IN ('institution-assets', 'activity-evidence', 'reports')
  ),
  storage_path text NOT NULL UNIQUE CHECK (char_length(trim(storage_path)) > 0),
  attachment_kind text NOT NULL CHECK (
    attachment_kind IN (
      'logo',
      'campus-photo',
      'layout-plan',
      'energy-bill',
      'generator-bill',
      'vehicle-receipt',
      'lpg-receipt',
      'paper-receipt',
      'solar-proof',
      'tree-proof',
      'waste-receipt',
      'report-pdf',
      'other'
    )
  ),
  module text NOT NULL DEFAULT 'attachments' CHECK (
    module IN (
      'vehicles',
      'energy',
      'generators',
      'lpg',
      'paper',
      'solar',
      'trees',
      'waste',
      'reports',
      'attachments'
    )
  ),
  related_table text NULL,
  related_record_id uuid NULL,
  file_name text NOT NULL CHECK (char_length(trim(file_name)) > 0),
  mime_type text NOT NULL DEFAULT 'application/octet-stream',
  file_size_bytes bigint NOT NULL CHECK (
    file_size_bytes > 0 AND file_size_bytes <= 20971520
  ),
  uploaded_by uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT chk_attachment_path_prefix CHECK (
    storage_path LIKE (institution_id::text || '/%')
  )
);

CREATE INDEX idx_institution_attachments_inst
  ON public.institution_attachments(institution_id, created_at DESC);
CREATE INDEX idx_institution_attachments_related
  ON public.institution_attachments(institution_id, related_table, related_record_id);

CREATE OR REPLACE FUNCTION public.validate_attachment_period_and_audit()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_period public.reporting_periods;
BEGIN
  IF NEW.reporting_period_id IS NOT NULL THEN
    SELECT * INTO v_period FROM public.reporting_periods WHERE id = NEW.reporting_period_id;
    IF NOT FOUND OR v_period.institution_id <> NEW.institution_id THEN
      RAISE EXCEPTION 'Reporting period does not belong to the specified institution';
    END IF;
    IF v_period.status = 'closed' THEN
      RAISE EXCEPTION 'Cannot attach or modify files in a closed reporting period';
    END IF;
  END IF;

  IF TG_OP = 'INSERT' AND auth.uid() IS NOT NULL THEN
    NEW.uploaded_by := auth.uid();
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_institution_attachments_updated_at
  BEFORE UPDATE ON public.institution_attachments
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE TRIGGER trg_institution_attachments_integrity
  BEFORE INSERT OR UPDATE ON public.institution_attachments
  FOR EACH ROW
  EXECUTE FUNCTION public.validate_attachment_period_and_audit();

GRANT SELECT, INSERT, UPDATE, DELETE ON public.institution_attachments TO authenticated;

ALTER TABLE public.institution_attachments ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authorized members can view institution attachments"
  ON public.institution_attachments
  FOR SELECT
  TO authenticated
  USING (public.can_access_module(institution_id, 'attachments', 'view'));

CREATE POLICY "Authorized members can create institution attachments"
  ON public.institution_attachments
  FOR INSERT
  TO authenticated
  WITH CHECK (
    uploaded_by = auth.uid()
    AND public.can_access_module(institution_id, 'attachments', 'create')
    AND storage_path LIKE (institution_id::text || '/%')
  );

CREATE POLICY "Authorized members can update institution attachments"
  ON public.institution_attachments
  FOR UPDATE
  TO authenticated
  USING (public.can_access_module(institution_id, 'attachments', 'update'))
  WITH CHECK (public.can_access_module(institution_id, 'attachments', 'update'));

CREATE POLICY "Authorized members can delete institution attachments"
  ON public.institution_attachments
  FOR DELETE
  TO authenticated
  USING (public.can_access_module(institution_id, 'attachments', 'delete'));

NOTIFY pgrst, 'reload schema';

