-- =====================================================================
-- LEAD SOURCING (WEB SCRAPING / GOOGLE PLACES PROSPECTS)
-- Run this in the Supabase SQL Editor (project wzotqxrmewmgqetpahrm)
--
-- Design: scraped/bulk-found contacts land in `prospects` (a review
-- queue) — an admin approves them into the main `leads` pipeline.
-- =====================================================================

-- 1) PROSPECTS staging table (review queue)
CREATE TABLE IF NOT EXISTS public.prospects (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
  name TEXT NOT NULL,
  phone TEXT,
  email TEXT,
  website TEXT,
  address TEXT,
  source TEXT NOT NULL DEFAULT 'web',      -- 'google_places' | 'web_scrape' | 'url'
  source_url TEXT,
  raw_json JSONB,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','approved','rejected')),
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_prospects_company ON public.prospects(company_id);
CREATE INDEX IF NOT EXISTS idx_prospects_status ON public.prospects(status);

ALTER TABLE public.prospects ENABLE ROW LEVEL SECURITY;

-- Company members can view their queue
DROP POLICY IF EXISTS prospects_select ON public.prospects;
CREATE POLICY prospects_select ON public.prospects
  FOR SELECT TO authenticated
  USING (
    public.get_my_role() IN ('admin','platform_admin','manager','marketer')
    AND company_id = public.get_my_company()
  );

-- Admins can delete (reject = delete) or approve via function
DROP POLICY IF EXISTS prospects_delete ON public.prospects;
CREATE POLICY prospects_delete ON public.prospects
  FOR DELETE TO authenticated
  USING (
    (public.get_my_role() = 'admin' AND company_id = public.get_my_company())
    OR public.get_my_role() = 'platform_admin'
  );

-- 2) SECURITY DEFINER: insert/update prospect with dedup by phone + company
CREATE OR REPLACE FUNCTION public.create_prospect(
  p_company_id UUID,
  p_name TEXT,
  p_phone TEXT DEFAULT NULL,
  p_email TEXT DEFAULT NULL,
  p_website TEXT DEFAULT NULL,
  p_address TEXT DEFAULT NULL,
  p_source TEXT DEFAULT 'web',
  p_source_url TEXT DEFAULT NULL,
  p_raw JSONB DEFAULT NULL
)
RETURNS UUID
LANGUAGE plpgsql SECURITY DEFINER
AS $$
DECLARE
  v_prospect_id UUID;
BEGIN
  IF p_company_id IS NULL
     OR (auth.uid() IS NOT NULL
         AND p_company_id <> public.get_my_company()
         AND public.get_my_role() <> 'platform_admin') THEN
    RAISE EXCEPTION 'Not authorized for this company';
  END IF;

  IF p_name IS NULL OR trim(p_name) = '' THEN
    RAISE EXCEPTION 'Prospect name is required';
  END IF;

  -- Dedup by phone (or email) within the company; refresh if re-found
  SELECT id INTO v_prospect_id
  FROM public.prospects
  WHERE company_id = p_company_id
    AND (
      (p_phone IS NOT NULL AND p_phone <> '' AND phone = p_phone)
      OR (p_email IS NOT NULL AND p_email <> '' AND email = p_email)
    )
    AND status = 'pending'
  LIMIT 1;

  IF v_prospect_id IS NOT NULL THEN
    UPDATE public.prospects
    SET
      name = COALESCE(NULLIF(p_name,''), name),
      phone = COALESCE(p_phone, phone),
      email = COALESCE(p_email, email),
      website = COALESCE(p_website, website),
      address = COALESCE(p_address, address),
      source = COALESCE(p_source, source),
      source_url = COALESCE(p_source_url, source_url),
      raw_json = COALESCE(p_raw, raw_json),
      updated_at = now()
    WHERE id = v_prospect_id;
    RETURN v_prospect_id;
  END IF;

  INSERT INTO public.prospects (
    company_id, name, phone, email, website, address,
    source, source_url, raw_json, status
  ) VALUES (
    p_company_id, p_name, p_phone, p_email, p_website, p_address,
    p_source, p_source_url, p_raw, 'pending'
  ) RETURNING id INTO v_prospect_id;

  RETURN v_prospect_id;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.create_prospect FROM anon;
GRANT EXECUTE ON FUNCTION public.create_prospect TO authenticated;

-- 3) SECURITY DEFINER: approve a prospect -> becomes a lead in the pipeline
CREATE OR REPLACE FUNCTION public.approve_prospect(p_prospect_id UUID)
RETURNS UUID
LANGUAGE plpgsql SECURITY DEFINER
AS $$
DECLARE
  v_prospect RECORD;
  v_lead_id UUID;
  v_existing_lead_id UUID;
  v_phone TEXT;
BEGIN
  SELECT * INTO v_prospect FROM public.prospects WHERE id = p_prospect_id;
  IF v_prospect.id IS NULL THEN
    RAISE EXCEPTION 'Prospect not found';
  END IF;

  IF auth.uid() IS NOT NULL
     AND v_prospect.company_id <> public.get_my_company()
     AND public.get_my_role() <> 'platform_admin' THEN
    RAISE EXCEPTION 'Not authorized for this company';
  END IF;

  IF v_prospect.status = 'approved' THEN
    RAISE EXCEPTION 'Prospect already approved';
  END IF;

  v_phone := NULLIF(trim(COALESCE(v_prospect.phone,'')), '');
  IF v_phone IS NULL THEN
    v_phone := 'no-phone-' || left(v_prospect.id::text, 8);
  END IF;

  -- Dedup against existing leads by phone
  SELECT id INTO v_existing_lead_id
  FROM public.leads
  WHERE company_id = v_prospect.company_id AND buyer_phone = v_phone
  LIMIT 1;

  IF v_existing_lead_id IS NOT NULL THEN
    UPDATE public.leads SET
      buyer_name = COALESCE(NULLIF(v_prospect.name,''), buyer_name),
      buyer_email = COALESCE(v_prospect.email, buyer_email),
      notes = COALESCE(notes,'') || E'\n[Prospect ' || v_prospect.source || '] ' || COALESCE(v_prospect.website, v_prospect.address, ''),
      updated_at = now()
    WHERE id = v_existing_lead_id;
    v_lead_id := v_existing_lead_id;
  ELSE
    INSERT INTO public.leads (
      company_id, buyer_name, buyer_phone, buyer_email,
      source_channel, stage, notes
    ) VALUES (
      v_prospect.company_id,
      v_prospect.name,
      v_phone,
      v_prospect.email,
      'web_scrape',
      'new',
      COALESCE('[Sourced via ' || v_prospect.source || '] ', '')
        || COALESCE(v_prospect.website, '') || ' ' || COALESCE(v_prospect.address, '')
    ) RETURNING id INTO v_lead_id;
  END IF;

  UPDATE public.prospects SET status = 'approved', updated_at = now()
  WHERE id = p_prospect_id;

  RETURN v_lead_id;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.approve_prospect FROM anon;
GRANT EXECUTE ON FUNCTION public.approve_prospect TO authenticated;

-- 4) Self-check:
-- SELECT * FROM pg_policies WHERE tablename = 'prospects';
-- SELECT count(*) FROM public.prospects;