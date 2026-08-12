-- =====================================================================
-- SWE: FIX COMPANIES RLS - REMOVE PUBLIC SENSITIVE DATA LEAK
-- The previous `companies_public_select` policy (USING true) exposed
-- whatsapp_access_token, whatsapp_waba_id and fb_capi_token of every
-- agency to anyone (anon + all authenticated users).
--
-- Fix: drop the open policy, keep row-level access limited to the
-- caller's own company / platform admins, and provide a public view
-- with only non-sensitive branding columns for landing pages and
-- onboarding screens.
-- =====================================================================

DROP POLICY IF EXISTS companies_public_select ON public.companies;

-- Defense in depth: anon can never read sensitive columns even if a
-- future policy ever matches again. Note: fb_pixel_id stays readable
-- because Facebook Pixel IDs are public by design (embedded in page HTML).
REVOKE SELECT (whatsapp_access_token, whatsapp_waba_id, whatsapp_phone_number_id, fb_capi_token)
  ON public.companies FROM anon;

-- Public view with only safe, non-sensitive branding columns.
CREATE OR REPLACE VIEW public.companies_public_view AS
SELECT
  id,
  name,
  logo_url,
  email,
  phone,
  address,
  custom_domain,
  is_hidden,
  lp_module_enabled,
  whatsapp_enabled,
  whatsapp_template_name,
  fb_pixel_id,
  subscription_tier,
  created_at
FROM public.companies;

ALTER VIEW public.companies_public_view OWNER TO postgres;
GRANT SELECT ON public.companies_public_view TO anon, authenticated;