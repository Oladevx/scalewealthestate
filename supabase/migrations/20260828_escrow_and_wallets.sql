-- ==============================================================================
-- 1. ESCROW WALLETS TABLE
-- ==============================================================================
CREATE TABLE IF NOT EXISTS public.escrow_wallets (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
  account_type TEXT NOT NULL CHECK (account_type IN ('developer', 'realtor', 'platform', 'agency')),
  available_balance NUMERIC NOT NULL DEFAULT 0,
  escrow_held_balance NUMERIC NOT NULL DEFAULT 0,
  total_earned NUMERIC NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ==============================================================================
-- 2. ESCROW SPLITS TABLE (85% Developer / 10% Realtor / 5% Platform)
-- ==============================================================================
CREATE TABLE IF NOT EXISTS public.escrow_splits (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  transaction_id UUID REFERENCES public.transactions(id) ON DELETE CASCADE NOT NULL,
  company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
  total_amount NUMERIC NOT NULL,
  developer_amount NUMERIC NOT NULL,
  realtor_amount NUMERIC NOT NULL,
  platform_amount NUMERIC NOT NULL,
  developer_rate NUMERIC NOT NULL DEFAULT 0.85,
  realtor_rate NUMERIC NOT NULL DEFAULT 0.10,
  platform_rate NUMERIC NOT NULL DEFAULT 0.05,
  status TEXT NOT NULL DEFAULT 'held_in_escrow' CHECK (status IN ('held_in_escrow', 'processing', 'settled', 'refunded')),
  settled_at TIMESTAMPTZ,
  notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ==============================================================================
-- 3. WEBHOOK LEADS TABLE (Meta Lead Ads / Zapier / Forms)
-- ==============================================================================
CREATE TABLE IF NOT EXISTS public.webhook_leads (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
  source TEXT NOT NULL DEFAULT 'meta_lead_ads',
  lead_name TEXT NOT NULL,
  email TEXT,
  phone TEXT,
  budget NUMERIC,
  property_preference TEXT,
  raw_payload JSONB,
  status TEXT NOT NULL DEFAULT 'unassigned' CHECK (status IN ('unassigned', 'assigned', 'contacted')),
  assigned_to UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ==============================================================================
-- 4. PERFORMANCE INDEXES
-- ==============================================================================
CREATE INDEX IF NOT EXISTS idx_escrow_splits_trx ON public.escrow_splits(transaction_id);
CREATE INDEX IF NOT EXISTS idx_escrow_splits_company ON public.escrow_splits(company_id, status);
CREATE INDEX IF NOT EXISTS idx_webhook_leads_company ON public.webhook_leads(company_id, status);

-- ==============================================================================
-- 5. RLS POLICIES
-- ==============================================================================
ALTER TABLE public.escrow_wallets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.escrow_splits ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.webhook_leads ENABLE ROW LEVEL SECURITY;

CREATE POLICY "escrow_wallets_select" ON public.escrow_wallets
  FOR SELECT TO authenticated
  USING (
    user_id = auth.uid()
    OR company_id = public.get_my_company()
  );

CREATE POLICY "escrow_splits_select" ON public.escrow_splits
  FOR SELECT TO authenticated
  USING (
    company_id = public.get_my_company()
  );

CREATE POLICY "webhook_leads_select" ON public.webhook_leads
  FOR SELECT TO authenticated
  USING (
    company_id = public.get_my_company()
  );
