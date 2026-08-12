-- ==============================================================================
-- ScaleWealth Estate COMPLETE ERROR-FREE SUPABASE SQL MIGRATION
-- Run this script in your Supabase SQL Editor.
-- ==============================================================================

-- 1. Create Tables first (if they do not exist)
CREATE TABLE IF NOT EXISTS public.transactions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL,
    lead_id UUID,
    property_id UUID,
    buyer_id UUID,
    partner_id UUID,
    assigned_agent_id UUID,
    status TEXT NOT NULL DEFAULT 'offer_made',
    agreed_price NUMERIC(15, 2) NOT NULL DEFAULT 0.00,
    deposit_amount NUMERIC(15, 2) NOT NULL DEFAULT 0.00,
    total_paid NUMERIC(15, 2) NOT NULL DEFAULT 0.00,
    balance_due NUMERIC(15, 2) NOT NULL DEFAULT 0.00,
    payment_records JSONB NOT NULL DEFAULT '[]'::jsonb,
    offer_date TIMESTAMPTZ,
    acceptance_date TIMESTAMPTZ,
    completion_date TIMESTAMPTZ,
    notes TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.message_templates (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL,
    name TEXT NOT NULL,
    channel TEXT NOT NULL DEFAULT 'whatsapp',
    body TEXT NOT NULL,
    variables JSONB NOT NULL DEFAULT '[]'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.tasks (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL,
    assigned_to UUID NOT NULL,
    assigned_by UUID,
    lead_id UUID,
    property_id UUID,
    title TEXT NOT NULL,
    description TEXT,
    priority TEXT NOT NULL DEFAULT 'medium',
    status TEXT NOT NULL DEFAULT 'pending',
    due_date TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.lead_activities (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL,
    lead_id UUID NOT NULL,
    activity_type TEXT NOT NULL,
    description TEXT NOT NULL,
    performed_by TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. Force add missing columns to ALL existing tables (resolves missing column errors)
ALTER TABLE IF EXISTS public.transactions ADD COLUMN IF NOT EXISTS lead_id UUID;
ALTER TABLE IF EXISTS public.transactions ADD COLUMN IF NOT EXISTS company_id UUID;
ALTER TABLE IF EXISTS public.transactions ADD COLUMN IF NOT EXISTS property_id UUID;

ALTER TABLE IF EXISTS public.tasks ADD COLUMN IF NOT EXISTS lead_id UUID;
ALTER TABLE IF EXISTS public.tasks ADD COLUMN IF NOT EXISTS company_id UUID;

ALTER TABLE IF EXISTS public.lead_activities ADD COLUMN IF NOT EXISTS lead_id UUID;
ALTER TABLE IF EXISTS public.lead_activities ADD COLUMN IF NOT EXISTS company_id UUID;

ALTER TABLE IF EXISTS public.commissions ADD COLUMN IF NOT EXISTS lead_id UUID;
ALTER TABLE IF EXISTS public.commissions ADD COLUMN IF NOT EXISTS company_id UUID;
ALTER TABLE IF EXISTS public.commissions ADD COLUMN IF NOT EXISTS sale_price NUMERIC(15, 2) DEFAULT 0.00;
ALTER TABLE IF EXISTS public.commissions ADD COLUMN IF NOT EXISTS commission_amount NUMERIC(15, 2) DEFAULT 0.00;
ALTER TABLE IF EXISTS public.commissions ADD COLUMN IF NOT EXISTS approved_at TIMESTAMPTZ;

ALTER TABLE IF EXISTS public.inspections ADD COLUMN IF NOT EXISTS lead_id UUID;
ALTER TABLE IF EXISTS public.inspections ADD COLUMN IF NOT EXISTS company_id UUID;

ALTER TABLE IF EXISTS public.leads ADD COLUMN IF NOT EXISTS company_id UUID;
ALTER TABLE IF EXISTS public.leads ADD COLUMN IF NOT EXISTS assigned_agent_id UUID;

-- 3. Create Performance Indexes safely
CREATE INDEX IF NOT EXISTS idx_transactions_company ON public.transactions(company_id);
CREATE INDEX IF NOT EXISTS idx_transactions_lead ON public.transactions(lead_id);
CREATE INDEX IF NOT EXISTS idx_tasks_company_assigned ON public.tasks(company_id, assigned_to);
CREATE INDEX IF NOT EXISTS idx_message_templates_company ON public.message_templates(company_id);
CREATE INDEX IF NOT EXISTS idx_lead_activities_lead ON public.lead_activities(lead_id);

-- 4. Auto-create Profile Trigger on auth.users Sign Up
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  INSERT INTO public.profiles (id, email, full_name, phone, role, company_id, status, created_at)
  VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'full_name', split_part(NEW.email, '@', 1)),
    NEW.raw_user_meta_data->>'phone',
    COALESCE(NEW.raw_user_meta_data->>'role', 'admin'),
    (NEW.raw_user_meta_data->>'company_id')::uuid,
    'approved',
    NOW()
  )
  ON CONFLICT (id) DO UPDATE
  SET email = EXCLUDED.email,
      full_name = COALESCE(EXCLUDED.full_name, public.profiles.full_name),
      phone = COALESCE(EXCLUDED.phone, public.profiles.phone),
      company_id = COALESCE(EXCLUDED.company_id, public.profiles.company_id);
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- 5. Function: get_dashboard_stats(p_company_id UUID)
CREATE OR REPLACE FUNCTION public.get_dashboard_stats(p_company_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_total_properties INT;
    v_active_partners INT;
    v_total_leads INT;
    v_closed_leads INT;
    v_conversion_rate NUMERIC;
    v_total_sales_value NUMERIC;
    v_commission_liabilities NUMERIC;
    v_result JSONB;
BEGIN
    SELECT COUNT(*) INTO v_total_properties
    FROM public.properties
    WHERE company_id = p_company_id;

    SELECT COUNT(*) INTO v_active_partners
    FROM public.profiles
    WHERE company_id = p_company_id AND role = 'partner' AND status = 'approved';

    SELECT COUNT(*) INTO v_total_leads
    FROM public.leads
    WHERE company_id = p_company_id;

    SELECT COUNT(*) INTO v_closed_leads
    FROM public.leads
    WHERE company_id = p_company_id AND stage = 'closed';

    IF v_total_leads > 0 THEN
        v_conversion_rate := ROUND((v_closed_leads::NUMERIC / v_total_leads::NUMERIC) * 100, 2);
    ELSE
        v_conversion_rate := 0.0;
    END IF;

    SELECT COALESCE(SUM(sale_price), 0.0) INTO v_total_sales_value
    FROM public.commissions
    WHERE company_id = p_company_id AND status = 'approved';

    SELECT COALESCE(SUM(commission_amount), 0.0) INTO v_commission_liabilities
    FROM public.commissions
    WHERE company_id = p_company_id AND status IN ('pending', 'approved');

    v_result := jsonb_build_object(
        'total_properties', v_total_properties,
        'active_partners', v_active_partners,
        'total_leads', v_total_leads,
        'closed_leads', v_closed_leads,
        'conversion_rate', v_conversion_rate,
        'total_sales_value', v_total_sales_value,
        'commission_liabilities', v_commission_liabilities
    );

    RETURN v_result;
END;
$$;

-- 6. Function: get_analytics_stats(p_company_id UUID, p_period TEXT)
CREATE OR REPLACE FUNCTION public.get_analytics_stats(p_company_id UUID, p_period TEXT DEFAULT 'thisMonth')
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_start_date TIMESTAMPTZ;
    v_end_date TIMESTAMPTZ;
    v_prev_start_date TIMESTAMPTZ;
    v_prev_end_date TIMESTAMPTZ;
    v_total_leads_curr INT;
    v_total_leads_prev INT;
    v_closed_curr INT;
    v_closed_prev INT;
    v_conv_curr NUMERIC;
    v_conv_prev NUMERIC;
    v_rev_curr NUMERIC;
    v_rev_prev NUMERIC;
    v_active_campaigns INT;
    v_result JSONB;
BEGIN
    v_end_date := NOW();
    
    IF p_period = 'today' THEN
        v_start_date := date_trunc('day', NOW());
    ELSIF p_period = 'thisWeek' THEN
        v_start_date := date_trunc('week', NOW());
    ELSIF p_period = 'thisQuarter' THEN
        v_start_date := date_trunc('quarter', NOW());
    ELSE
        v_start_date := date_trunc('month', NOW());
    END IF;

    v_prev_start_date := v_start_date - (v_end_date - v_start_date);
    v_prev_end_date := v_start_date - INTERVAL '1 second';

    SELECT COUNT(*) INTO v_total_leads_curr
    FROM public.leads
    WHERE company_id = p_company_id AND created_at BETWEEN v_start_date AND v_end_date;

    SELECT COUNT(*) INTO v_total_leads_prev
    FROM public.leads
    WHERE company_id = p_company_id AND created_at BETWEEN v_prev_start_date AND v_prev_end_date;

    SELECT COALESCE(SUM(sale_price), 0.0), COUNT(*) INTO v_rev_curr, v_closed_curr
    FROM public.commissions
    WHERE company_id = p_company_id AND status = 'approved' AND approved_at BETWEEN v_start_date AND v_end_date;

    SELECT COALESCE(SUM(sale_price), 0.0), COUNT(*) INTO v_rev_prev, v_closed_prev
    FROM public.commissions
    WHERE company_id = p_company_id AND status = 'approved' AND approved_at BETWEEN v_prev_start_date AND v_prev_end_date;

    IF v_total_leads_curr > 0 THEN
        v_conv_curr := ROUND((v_closed_curr::NUMERIC / v_total_leads_curr::NUMERIC) * 100, 2);
    ELSE
        v_conv_curr := 0.0;
    END IF;

    IF v_total_leads_prev > 0 THEN
        v_conv_prev := ROUND((v_closed_prev::NUMERIC / v_total_leads_prev::NUMERIC) * 100, 2);
    ELSE
        v_conv_prev := 0.0;
    END IF;

    SELECT COUNT(*) INTO v_active_campaigns
    FROM public.campaigns
    WHERE company_id = p_company_id;

    v_result := jsonb_build_object(
        'total_leads_current', v_total_leads_curr,
        'total_leads_previous', v_total_leads_prev,
        'conversion_rate_current', v_conv_curr,
        'conversion_rate_previous', v_conv_prev,
        'revenue_current', v_rev_curr,
        'revenue_previous', v_rev_prev,
        'active_campaigns_count', v_active_campaigns
    );

    RETURN v_result;
END;
$$;
