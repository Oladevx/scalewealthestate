-- ==============================================================================
-- SCALEMATCH: VERIFIED HOUSE FINDING & REVERSE RENTAL MATCHMAKER ENGINE
-- ==============================================================================

-- 1. HOUSE REQUESTS TABLE (Tenant Demand Profiles)
CREATE TABLE IF NOT EXISTS public.house_requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
  seeker_name TEXT NOT NULL,
  seeker_phone TEXT NOT NULL,
  seeker_email TEXT,
  purpose TEXT NOT NULL DEFAULT 'rent' CHECK (purpose IN ('rent', 'buy', 'shortlet')),
  property_type TEXT NOT NULL DEFAULT 'flat_2bed' CHECK (property_type IN (
    'self_contain', 'mini_flat_1bed', 'flat_2bed', 'flat_3bed', 'duplex_4bed', 'commercial', 'land'
  )),
  target_locations TEXT[] NOT NULL DEFAULT '{}',
  budget_min NUMERIC NOT NULL DEFAULT 0,
  budget_max NUMERIC NOT NULL,
  must_have_amenities TEXT[] NOT NULL DEFAULT '{}',
  move_in_timeline TEXT NOT NULL DEFAULT 'within_30_days' CHECK (move_in_timeline IN (
    'immediate', 'within_14_days', 'within_30_days', 'within_60_days', 'exploring'
  )),
  additional_notes TEXT,
  status TEXT NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'matched', 'viewing_scheduled', 'closed', 'expired')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 2. HOUSE MATCHES TABLE (Agent Property Proposals)
CREATE TABLE IF NOT EXISTS public.house_matches (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  request_id UUID REFERENCES public.house_requests(id) ON DELETE CASCADE NOT NULL,
  company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
  agent_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  property_id UUID REFERENCES public.properties(id) ON DELETE SET NULL,
  property_title TEXT NOT NULL,
  property_location TEXT NOT NULL,
  annual_rent NUMERIC NOT NULL,
  legal_fee NUMERIC NOT NULL DEFAULT 0,
  agency_fee NUMERIC NOT NULL DEFAULT 0,
  caution_deposit NUMERIC NOT NULL DEFAULT 0,
  service_charge NUMERIC NOT NULL DEFAULT 0,
  total_package NUMERIC NOT NULL,
  mandate_type TEXT NOT NULL DEFAULT 'direct_landlord' CHECK (mandate_type IN ('direct_landlord', 'caretaker_mandate', 'co_broker')),
  video_tour_url TEXT,
  photos TEXT[] DEFAULT '{}',
  amenities_present TEXT[] DEFAULT '{}',
  agent_pitch TEXT,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'shortlisted', 'viewing_booked', 'rejected', 'accepted')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 3. ESCROW VIEWINGS TABLE (Anti-Scam Viewing Guarantee)
CREATE TABLE IF NOT EXISTS public.escrow_viewings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  request_id UUID REFERENCES public.house_requests(id) ON DELETE CASCADE NOT NULL,
  match_id UUID REFERENCES public.house_matches(id) ON DELETE CASCADE NOT NULL,
  company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
  tenant_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
  agent_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  viewing_date DATE NOT NULL,
  viewing_time TEXT NOT NULL,
  meeting_point TEXT NOT NULL,
  escrow_fee NUMERIC NOT NULL DEFAULT 2500,
  escrow_status TEXT NOT NULL DEFAULT 'held_in_escrow' CHECK (escrow_status IN (
    'held_in_escrow', 'released_to_agent', 'refunded_to_tenant', 'credited_to_rent'
  )),
  tenant_feedback TEXT,
  dispute_reason TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 4. PERFORMANCE INDEXES
CREATE INDEX IF NOT EXISTS idx_house_requests_company ON public.house_requests(company_id, status);
CREATE INDEX IF NOT EXISTS idx_house_matches_request ON public.house_matches(request_id);
CREATE INDEX IF NOT EXISTS idx_house_matches_agent ON public.house_matches(agent_id);
CREATE INDEX IF NOT EXISTS idx_escrow_viewings_req ON public.escrow_viewings(request_id);
CREATE INDEX IF NOT EXISTS idx_escrow_viewings_match ON public.escrow_viewings(match_id);

-- 5. ROW LEVEL SECURITY
ALTER TABLE public.house_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.house_matches ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.escrow_viewings ENABLE ROW LEVEL SECURITY;

CREATE POLICY "house_requests_select" ON public.house_requests
  FOR SELECT TO authenticated
  USING (
    company_id = public.get_my_company()
    OR user_id = auth.uid()
  );

CREATE POLICY "house_requests_insert" ON public.house_requests
  FOR INSERT TO authenticated
  WITH CHECK (
    company_id = public.get_my_company()
    OR user_id = auth.uid()
  );

CREATE POLICY "house_matches_select" ON public.house_matches
  FOR SELECT TO authenticated
  USING (
    company_id = public.get_my_company()
  );

CREATE POLICY "house_matches_insert" ON public.house_matches
  FOR INSERT TO authenticated
  WITH CHECK (
    company_id = public.get_my_company()
  );

CREATE POLICY "escrow_viewings_select" ON public.escrow_viewings
  FOR SELECT TO authenticated
  USING (
    company_id = public.get_my_company()
    OR tenant_id = auth.uid()
    OR agent_id = auth.uid()
  );

CREATE POLICY "escrow_viewings_insert" ON public.escrow_viewings
  FOR INSERT TO authenticated
  WITH CHECK (
    company_id = public.get_my_company()
  );
