-- ==============================================================================
-- SECURITY HARDENING: SEPARATE COMPANY SECRETS & RESTRICT PUBLIC DATA LEAKAGE
-- ==============================================================================

-- 1. Create the dedicated `company_secrets` table with strict access control
CREATE TABLE IF NOT EXISTS public.company_secrets (
  company_id UUID PRIMARY KEY REFERENCES public.companies(id) ON DELETE CASCADE,
  smart_sms_api_key TEXT,
  smart_sms_sender_id TEXT DEFAULT 'ScaleWealth',
  termii_api_key TEXT,
  termii_sender_id TEXT,
  email_provider TEXT DEFAULT 'simulation',
  brevo_api_key TEXT,
  brevo_sender_name TEXT,
  brevo_sender_email TEXT,
  smtp_host TEXT,
  smtp_port INTEGER DEFAULT 587,
  smtp_username TEXT,
  smtp_password TEXT,
  smtp_sender_name TEXT,
  smtp_sender_email TEXT,
  whatsapp_phone_number_id TEXT,
  whatsapp_waba_id TEXT,
  whatsapp_access_token TEXT,
  meta_page_id TEXT,
  meta_app_secret TEXT,
  meta_page_access_token TEXT,
  meta_webhook_verify_token TEXT,
  fb_capi_token TEXT,
  gemini_api_key TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. Migrate existing secrets from companies if any exist
INSERT INTO public.company_secrets (
  company_id,
  smart_sms_api_key,
  smart_sms_sender_id,
  termii_api_key,
  termii_sender_id,
  email_provider,
  brevo_api_key,
  brevo_sender_name,
  brevo_sender_email,
  smtp_host,
  smtp_port,
  smtp_username,
  smtp_password,
  smtp_sender_name,
  smtp_sender_email,
  whatsapp_phone_number_id,
  whatsapp_waba_id,
  whatsapp_access_token,
  meta_page_id,
  meta_app_secret,
  meta_page_access_token,
  meta_webhook_verify_token,
  fb_capi_token,
  gemini_api_key
)
SELECT
  id,
  smart_sms_api_key,
  smart_sms_sender_id,
  termii_api_key,
  termii_sender_id,
  email_provider,
  brevo_api_key,
  brevo_sender_name,
  brevo_sender_email,
  smtp_host,
  smtp_port,
  smtp_username,
  smtp_password,
  smtp_sender_name,
  smtp_sender_email,
  whatsapp_phone_number_id,
  whatsapp_waba_id,
  whatsapp_access_token,
  meta_page_id,
  meta_app_secret,
  meta_page_access_token,
  meta_webhook_verify_token,
  fb_capi_token,
  gemini_api_key
FROM public.companies
ON CONFLICT (company_id) DO UPDATE SET
  smart_sms_api_key = EXCLUDED.smart_sms_api_key,
  smart_sms_sender_id = EXCLUDED.smart_sms_sender_id,
  termii_api_key = EXCLUDED.termii_api_key,
  termii_sender_id = EXCLUDED.termii_sender_id,
  email_provider = EXCLUDED.email_provider,
  brevo_api_key = EXCLUDED.brevo_api_key,
  brevo_sender_name = EXCLUDED.brevo_sender_name,
  brevo_sender_email = EXCLUDED.brevo_sender_email,
  smtp_host = EXCLUDED.smtp_host,
  smtp_port = EXCLUDED.smtp_port,
  smtp_username = EXCLUDED.smtp_username,
  smtp_password = EXCLUDED.smtp_password,
  smtp_sender_name = EXCLUDED.smtp_sender_name,
  smtp_sender_email = EXCLUDED.smtp_sender_email,
  whatsapp_phone_number_id = EXCLUDED.whatsapp_phone_number_id,
  whatsapp_waba_id = EXCLUDED.whatsapp_waba_id,
  whatsapp_access_token = EXCLUDED.whatsapp_access_token,
  meta_page_id = EXCLUDED.meta_page_id,
  meta_app_secret = EXCLUDED.meta_app_secret,
  meta_page_access_token = EXCLUDED.meta_page_access_token,
  meta_webhook_verify_token = EXCLUDED.meta_webhook_verify_token,
  fb_capi_token = EXCLUDED.fb_capi_token,
  gemini_api_key = EXCLUDED.gemini_api_key,
  updated_at = NOW();

-- 3. Configure Row-Level Security for `company_secrets`
ALTER TABLE public.company_secrets ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON public.company_secrets FROM anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.company_secrets TO authenticated;

DROP POLICY IF EXISTS "company_secrets_admin_select" ON public.company_secrets;
CREATE POLICY "company_secrets_admin_select" ON public.company_secrets
  FOR SELECT TO authenticated
  USING (
    (company_id = get_my_company() AND get_my_role() = 'admin')
    OR (get_my_role() = 'platform_admin')
  );

DROP POLICY IF EXISTS "company_secrets_admin_insert" ON public.company_secrets;
CREATE POLICY "company_secrets_admin_insert" ON public.company_secrets
  FOR INSERT TO authenticated
  WITH CHECK (
    (company_id = get_my_company() AND get_my_role() = 'admin')
    OR (get_my_role() = 'platform_admin')
  );

DROP POLICY IF EXISTS "company_secrets_admin_update" ON public.company_secrets;
CREATE POLICY "company_secrets_admin_update" ON public.company_secrets
  FOR UPDATE TO authenticated
  USING (
    (company_id = get_my_company() AND get_my_role() = 'admin')
    OR (get_my_role() = 'platform_admin')
  )
  WITH CHECK (
    (company_id = get_my_company() AND get_my_role() = 'admin')
    OR (get_my_role() = 'platform_admin')
  );

DROP POLICY IF EXISTS "company_secrets_admin_delete" ON public.company_secrets;
CREATE POLICY "company_secrets_admin_delete" ON public.company_secrets
  FOR DELETE TO authenticated
  USING (
    (company_id = get_my_company() AND get_my_role() = 'admin')
    OR (get_my_role() = 'platform_admin')
  );

-- 4. Drop the overly permissive public select policy on companies
DROP POLICY IF EXISTS "public_companies_select" ON public.companies;
DROP POLICY IF EXISTS companies_public_select ON public.companies;

-- Ensure companies_select policy is intact (only company members or platform admins can select)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE policyname = 'companies_select' AND tablename = 'companies'
  ) THEN
    CREATE POLICY companies_select ON public.companies
      FOR SELECT TO authenticated
      USING ((id = get_my_company()) OR (get_my_role() = 'platform_admin'));
  END IF;
END $$;

-- 5. Drop sensitive columns from companies table so they cannot be exposed
ALTER TABLE public.companies
  DROP COLUMN IF EXISTS smart_sms_api_key,
  DROP COLUMN IF EXISTS smart_sms_sender_id,
  DROP COLUMN IF EXISTS termii_api_key,
  DROP COLUMN IF EXISTS termii_sender_id,
  DROP COLUMN IF EXISTS email_provider,
  DROP COLUMN IF EXISTS brevo_api_key,
  DROP COLUMN IF EXISTS brevo_sender_name,
  DROP COLUMN IF EXISTS brevo_sender_email,
  DROP COLUMN IF EXISTS smtp_host,
  DROP COLUMN IF EXISTS smtp_port,
  DROP COLUMN IF EXISTS smtp_username,
  DROP COLUMN IF EXISTS smtp_password,
  DROP COLUMN IF EXISTS smtp_sender_name,
  DROP COLUMN IF EXISTS smtp_sender_email,
  DROP COLUMN IF EXISTS whatsapp_phone_number_id,
  DROP COLUMN IF EXISTS whatsapp_waba_id,
  DROP COLUMN IF EXISTS whatsapp_access_token,
  DROP COLUMN IF EXISTS meta_page_id,
  DROP COLUMN IF EXISTS meta_app_secret,
  DROP COLUMN IF EXISTS meta_page_access_token,
  DROP COLUMN IF EXISTS meta_webhook_verify_token,
  DROP COLUMN IF EXISTS fb_capi_token,
  DROP COLUMN IF EXISTS gemini_api_key;

-- 6. Refresh public view for unauthenticated visitors with showroom metadata
DROP VIEW IF EXISTS public.companies_public_view;
CREATE OR REPLACE VIEW public.companies_public_view AS
SELECT
  id,
  name,
  logo_url,
  email,
  phone,
  address,
  custom_domain,
  slug,
  bio,
  banner_url,
  is_hidden,
  lp_module_enabled,
  whatsapp_enabled,
  whatsapp_template_name,
  fb_pixel_id,
  subscription_tier,
  office_lat,
  office_lng,
  office_radius_meters,
  created_at
FROM public.companies;

ALTER VIEW public.companies_public_view OWNER TO postgres;
GRANT SELECT ON public.companies_public_view TO anon, authenticated;
