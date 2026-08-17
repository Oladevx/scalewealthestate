-- =====================================================================
-- META (FACEBOOK/INSTAGRAM) LEAD ADS INTEGRATION
-- Run this in the Supabase SQL Editor (project wzotqxrmewmgqetpahrm)
-- =====================================================================

-- 1) Per-company Meta lead ad configuration (admin-managed via the app UI)
ALTER TABLE public.companies
  ADD COLUMN IF NOT EXISTS meta_lead_enabled BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS meta_page_id TEXT,
  ADD COLUMN IF NOT EXISTS meta_app_secret TEXT,
  ADD COLUMN IF NOT EXISTS meta_page_access_token TEXT,
  ADD COLUMN IF NOT EXISTS meta_webhook_verify_token TEXT;

CREATE UNIQUE INDEX IF NOT EXISTS idx_companies_meta_page_id
  ON public.companies(meta_page_id) WHERE meta_page_id IS NOT NULL;

-- Defense in depth: never let anon read these columns even if a future
-- policy matches again (companies_public_view already whitelists columns).
REVOKE SELECT (meta_page_id, meta_app_secret, meta_page_access_token, meta_webhook_verify_token)
  ON public.companies FROM anon;

-- 2) SECURITY DEFINER helper: server-side lead creation with dedup.
--    Same behaviour as create_public_lead (landing pages) but for Meta,
--    and it guards the company id so a user can only insert into their
--    own company (or platform admins into any).
CREATE OR REPLACE FUNCTION public.create_meta_lead(
  p_company_id UUID,
  p_buyer_name TEXT,
  p_buyer_phone TEXT,
  p_buyer_email TEXT DEFAULT NULL,
  p_property_id UUID DEFAULT NULL,
  p_notes TEXT DEFAULT NULL,
  p_meta_leadgen_id TEXT DEFAULT NULL
)
RETURNS UUID
LANGUAGE plpgsql SECURITY DEFINER
AS $$
DECLARE
  v_lead_id UUID;
  v_existing_lead_id UUID;
BEGIN
  -- Guard: allow server (service_role) calls or the caller's own company
  IF p_company_id IS NULL
     OR (auth.uid() IS NOT NULL
         AND p_company_id <> public.get_my_company()
         AND public.get_my_role() <> 'platform_admin') THEN
    RAISE EXCEPTION 'Not authorized to create leads for this company';
  END IF;

  -- Dedup by phone within the company (overwrites the existing lead)
  SELECT id INTO v_existing_lead_id
  FROM public.leads
  WHERE buyer_phone = p_buyer_phone AND company_id = p_company_id
  LIMIT 1;

  IF v_existing_lead_id IS NOT NULL THEN
    UPDATE public.leads
    SET
      buyer_name = COALESCE(NULLIF(p_buyer_name, ''), buyer_name),
      buyer_email = COALESCE(p_buyer_email, buyer_email),
      property_id = COALESCE(p_property_id, property_id),
      notes = COALESCE(notes, '') || E'\n[FB lead ' || COALESCE(p_meta_leadgen_id, '?') || '] ' || COALESCE(p_notes, ''),
      source_channel = CASE WHEN source_channel = 'facebook_ad' THEN source_channel ELSE 'facebook_ad' END,
      updated_at = now()
    WHERE id = v_existing_lead_id;
    v_lead_id := v_existing_lead_id;
  ELSE
    INSERT INTO public.leads (
      company_id, property_id, buyer_name, buyer_phone, buyer_email,
      source_channel, stage, notes
    ) VALUES (
      p_company_id, p_property_id, p_buyer_name, p_buyer_phone, p_buyer_email,
      'facebook_ad', 'new',
      COALESCE('[FB lead ' || COALESCE(p_meta_leadgen_id, '?') || '] ', '') || COALESCE(p_notes, '')
    ) RETURNING id INTO v_lead_id;
  END IF;

  RETURN v_lead_id;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.create_meta_lead FROM anon;
GRANT EXECUTE ON FUNCTION public.create_meta_lead TO authenticated;

-- 3) Self-check:
-- SELECT column_name FROM information_schema.columns
--   WHERE table_name='companies' AND column_name LIKE 'meta_%' ORDER BY 1;