-- ==============================================================================
-- MULTI-TENANT MARKETPLACE (MODEL A) & DEDICATED AGENCY SHOWROOMS (MODEL B)
-- ==============================================================================

-- 1. Add marketplace publication toggle to properties
ALTER TABLE public.properties ADD COLUMN IF NOT EXISTS is_public_marketplace BOOLEAN NOT NULL DEFAULT true;

-- 2. Add showroom fields to companies
ALTER TABLE public.companies ADD COLUMN IF NOT EXISTS slug TEXT;
ALTER TABLE public.companies ADD COLUMN IF NOT EXISTS bio TEXT;
ALTER TABLE public.companies ADD COLUMN IF NOT EXISTS banner_url TEXT;

-- 3. Populate default slugs for companies
UPDATE public.companies
SET slug = LOWER(REGEXP_REPLACE(name, '[^a-zA-Z0-9]+', '-', 'g')) || '-' || SUBSTRING(id::text, 1, 6)
WHERE slug IS NULL OR slug = 'total';

-- 4. Unique index on slug
CREATE UNIQUE INDEX IF NOT EXISTS idx_companies_slug ON public.companies(slug) WHERE slug IS NOT NULL;

-- 5. Open public read policy for marketplace properties
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE policyname = 'public_marketplace_properties_select'
  ) THEN
    CREATE POLICY "public_marketplace_properties_select" ON public.properties
      FOR SELECT TO anon, authenticated
      USING (is_public_marketplace = true AND status != 'archived');
  END IF;
END $$;

-- 6. Open public read policy for companies
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE policyname = 'public_companies_select'
  ) THEN
    CREATE POLICY "public_companies_select" ON public.companies
      FOR SELECT TO anon, authenticated
      USING (true);
  END IF;
END $$;
