-- =============================================================================
-- SCALEWEALTH ESTATE - ENTERPRISE FEATURES DATABASE MIGRATION
-- Run this script in your Supabase SQL Editor:
-- https://supabase.com/dashboard/project/wzotqxrmewmgqetpahrm/sql
-- =============================================================================

-- ── 1. Company Geofencing, Email Provider & Gemini AI Columns ──
ALTER TABLE public.companies
  ADD COLUMN IF NOT EXISTS office_lat NUMERIC,
  ADD COLUMN IF NOT EXISTS office_lng NUMERIC,
  ADD COLUMN IF NOT EXISTS office_radius_meters NUMERIC DEFAULT 300.0,
  ADD COLUMN IF NOT EXISTS gemini_api_key TEXT,
  ADD COLUMN IF NOT EXISTS email_provider TEXT DEFAULT 'simulation',
  ADD COLUMN IF NOT EXISTS smtp_host TEXT,
  ADD COLUMN IF NOT EXISTS smtp_port INTEGER DEFAULT 587,
  ADD COLUMN IF NOT EXISTS smtp_username TEXT,
  ADD COLUMN IF NOT EXISTS smtp_password TEXT,
  ADD COLUMN IF NOT EXISTS smtp_sender_name TEXT,
  ADD COLUMN IF NOT EXISTS smtp_sender_email TEXT,
  ADD COLUMN IF NOT EXISTS brevo_api_key TEXT,
  ADD COLUMN IF NOT EXISTS brevo_sender_name TEXT,
  ADD COLUMN IF NOT EXISTS brevo_sender_email TEXT;

-- ── 2. Geotagged Inspections Columns ──
ALTER TABLE public.inspections
  ADD COLUMN IF NOT EXISTS photo_url TEXT,
  ADD COLUMN IF NOT EXISTS inspection_lat NUMERIC,
  ADD COLUMN IF NOT EXISTS inspection_lng NUMERIC,
  ADD COLUMN IF NOT EXISTS completed_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS client_feedback TEXT,
  ADD COLUMN IF NOT EXISTS is_verified BOOLEAN DEFAULT false;

-- ── 3. Staff Attendance & GPS Geofence Anti-Cheat Ledger ──
CREATE TABLE IF NOT EXISTS public.staff_attendance (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  work_date DATE NOT NULL DEFAULT CURRENT_DATE,
  clock_in_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  clock_out_at TIMESTAMPTZ,
  work_mode TEXT NOT NULL DEFAULT 'office' CHECK (work_mode IN ('office', 'field', 'remote')),
  status TEXT NOT NULL DEFAULT 'clocked_in' CHECK (status IN ('clocked_in', 'clocked_out', 'on_break')),
  is_late BOOLEAN NOT NULL DEFAULT false,
  location_lat NUMERIC,
  location_lng NUMERIC,
  location_name TEXT,
  clock_out_lat NUMERIC,
  clock_out_lng NUMERIC,
  clock_out_location_name TEXT,
  property_id UUID REFERENCES public.properties(id) ON DELETE SET NULL,
  property_name TEXT,
  notes TEXT,
  total_minutes INT DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT unique_staff_work_session UNIQUE (user_id, work_date, clock_in_at)
);

CREATE INDEX IF NOT EXISTS idx_staff_attendance_company_date ON public.staff_attendance(company_id, work_date);
CREATE INDEX IF NOT EXISTS idx_staff_attendance_user_date ON public.staff_attendance(user_id, work_date);
CREATE INDEX IF NOT EXISTS idx_staff_attendance_status ON public.staff_attendance(company_id, status);

CREATE OR REPLACE FUNCTION public.handle_staff_attendance_calc()
RETURNS TRIGGER AS $$
DECLARE
  clock_in_time_only TIME;
  v_office_lat NUMERIC;
  v_office_lng NUMERIC;
  v_radius NUMERIC;
  v_distance_meters NUMERIC;
BEGIN
  -- Anti-Cheat Geofence Server Validation
  IF NEW.work_mode = 'office' THEN
    SELECT office_lat, office_lng, COALESCE(office_radius_meters, 300.0)
    INTO v_office_lat, v_office_lng, v_radius
    FROM public.companies
    WHERE id = NEW.company_id;

    IF v_office_lat IS NOT NULL AND v_office_lng IS NOT NULL AND NEW.location_lat IS NOT NULL AND NEW.location_lng IS NOT NULL THEN
      -- Haversine formula calculation in SQL (meters)
      v_distance_meters := 6371000 * 2 * ASIN(SQRT(
        POWER(SIN(RADIANS(NEW.location_lat - v_office_lat) / 2), 2) +
        COS(RADIANS(v_office_lat)) * COS(RADIANS(NEW.location_lat)) *
        POWER(SIN(RADIANS(NEW.location_lng - v_office_lng) / 2), 2)
      ));

      IF v_distance_meters > (v_radius + 50) THEN -- 50m tolerance for GPS drift
        RAISE EXCEPTION 'Geofence violation: Device is % meters away from ScaleWealth premises (Max allowed: %m)', 
          ROUND(v_distance_meters), ROUND(v_radius);
      END IF;
    END IF;
  END IF;

  -- Late Arrival Detection (After 9:00 AM)
  IF TG_OP = 'INSERT' THEN
    clock_in_time_only := (NEW.clock_in_at AT TIME ZONE 'Africa/Lagos')::TIME;
    IF clock_in_time_only > '09:00:00'::TIME THEN
      NEW.is_late := true;
    ELSE
      NEW.is_late := false;
    END IF;
  END IF;

  -- Total Duration Calculation on Clock-out
  IF NEW.clock_out_at IS NOT NULL THEN
    NEW.total_minutes := ROUND(EXTRACT(EPOCH FROM (NEW.clock_out_at - NEW.clock_in_at)) / 60);
    NEW.status := 'clocked_out';
  END IF;

  NEW.updated_at := now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS trg_staff_attendance_calc ON public.staff_attendance;
CREATE TRIGGER trg_staff_attendance_calc
BEFORE INSERT OR UPDATE ON public.staff_attendance
FOR EACH ROW EXECUTE FUNCTION public.handle_staff_attendance_calc();

ALTER TABLE public.staff_attendance ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS staff_attendance_company_isolation ON public.staff_attendance;
CREATE POLICY staff_attendance_company_isolation ON public.staff_attendance
  FOR ALL USING (company_id = (SELECT company_id FROM public.profiles WHERE id = auth.uid()));

-- ── 4. ScaleWealth Academy (Training Materials, Simulators, Exams, Badges) ──
CREATE TABLE IF NOT EXISTS public.training_materials (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
  title TEXT NOT NULL,
  description TEXT,
  content_text TEXT,
  media_url TEXT,
  media_name TEXT,
  points INTEGER NOT NULL DEFAULT 50 CHECK (points >= 0),
  created_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.training_simulators (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
  title TEXT NOT NULL,
  description TEXT,
  objection_type TEXT NOT NULL CHECK (objection_type IN ('price', 'location', 'legal', 'trust', 'custom')),
  client_persona TEXT NOT NULL,
  initial_message TEXT NOT NULL,
  scenarios JSONB NOT NULL DEFAULT '[]'::jsonb,
  points INTEGER NOT NULL DEFAULT 100 CHECK (points >= 0),
  created_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.training_exams (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
  title TEXT NOT NULL,
  description TEXT,
  passing_score INTEGER NOT NULL DEFAULT 80 CHECK (passing_score BETWEEN 0 AND 100),
  time_limit_mins INTEGER NOT NULL DEFAULT 60 CHECK (time_limit_mins > 0),
  questions JSONB NOT NULL DEFAULT '[]'::jsonb,
  points INTEGER NOT NULL DEFAULT 200 CHECK (points >= 0),
  created_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.training_progress (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  profile_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
  item_type TEXT NOT NULL CHECK (item_type IN ('material', 'simulator', 'exam')),
  item_id UUID NOT NULL,
  score INTEGER CHECK (score BETWEEN 0 AND 100),
  completed_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.training_badges (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  profile_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
  badge_name TEXT NOT NULL,
  awarded_at TIMESTAMPTZ DEFAULT now(),
  CONSTRAINT unique_staff_badge UNIQUE (profile_id, badge_name)
);

-- Academy RLS
ALTER TABLE public.training_materials ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.training_simulators ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.training_exams ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.training_progress ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.training_badges ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS training_materials_isolation ON public.training_materials;
CREATE POLICY training_materials_isolation ON public.training_materials
  FOR ALL USING (company_id = (SELECT company_id FROM public.profiles WHERE id = auth.uid()));

DROP POLICY IF EXISTS training_simulators_isolation ON public.training_simulators;
CREATE POLICY training_simulators_isolation ON public.training_simulators
  FOR ALL USING (company_id = (SELECT company_id FROM public.profiles WHERE id = auth.uid()));

DROP POLICY IF EXISTS training_exams_isolation ON public.training_exams;
CREATE POLICY training_exams_isolation ON public.training_exams
  FOR ALL USING (company_id = (SELECT company_id FROM public.profiles WHERE id = auth.uid()));

DROP POLICY IF EXISTS training_progress_isolation ON public.training_progress;
CREATE POLICY training_progress_isolation ON public.training_progress
  FOR ALL USING (company_id = (SELECT company_id FROM public.profiles WHERE id = auth.uid()));

DROP POLICY IF EXISTS training_badges_isolation ON public.training_badges;
CREATE POLICY training_badges_isolation ON public.training_badges
  FOR ALL USING (company_id = (SELECT company_id FROM public.profiles WHERE id = auth.uid()));

-- ── 5. Payment Plans & Milestone Recovery Engine ──
CREATE TABLE IF NOT EXISTS public.payment_plans (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
  lead_id UUID REFERENCES public.leads(id) ON DELETE SET NULL,
  buyer_name TEXT NOT NULL,
  buyer_phone TEXT NOT NULL,
  buyer_email TEXT,
  property_id UUID REFERENCES public.properties(id) ON DELETE SET NULL,
  property_name TEXT NOT NULL,
  plot_number TEXT,
  total_amount NUMERIC NOT NULL,
  initial_deposit NUMERIC NOT NULL DEFAULT 0,
  balance_amount NUMERIC NOT NULL DEFAULT 0,
  duration_months INT NOT NULL DEFAULT 1,
  start_date DATE NOT NULL DEFAULT CURRENT_DATE,
  status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'completed', 'defaulted', 'cancelled')),
  notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.payment_milestones (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  payment_plan_id UUID REFERENCES public.payment_plans(id) ON DELETE CASCADE NOT NULL,
  company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
  milestone_number INT NOT NULL,
  due_date DATE NOT NULL,
  expected_amount NUMERIC NOT NULL,
  paid_amount NUMERIC NOT NULL DEFAULT 0,
  paid_at TIMESTAMPTZ,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'paid', 'overdue', 'partial')),
  receipt_number TEXT,
  payment_method TEXT,
  notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_payment_plans_company ON public.payment_plans(company_id, status);
CREATE INDEX IF NOT EXISTS idx_payment_plans_lead ON public.payment_plans(lead_id);
CREATE INDEX IF NOT EXISTS idx_payment_milestones_plan ON public.payment_milestones(payment_plan_id, due_date);
CREATE INDEX IF NOT EXISTS idx_payment_milestones_status ON public.payment_milestones(company_id, status, due_date);

CREATE OR REPLACE FUNCTION public.handle_payment_milestone_update()
RETURNS TRIGGER AS $$
DECLARE
  v_total_paid NUMERIC;
  v_plan_total NUMERIC;
  v_deposit NUMERIC;
BEGIN
  IF NEW.paid_amount >= NEW.expected_amount THEN
    NEW.status := 'paid';
    IF NEW.paid_at IS NULL THEN
      NEW.paid_at := now();
    END IF;
  ELSIF NEW.paid_amount > 0 AND NEW.paid_amount < NEW.expected_amount THEN
    NEW.status := 'partial';
  ELSIF NEW.due_date < CURRENT_DATE AND (NEW.paid_amount IS NULL OR NEW.paid_amount = 0) THEN
    NEW.status := 'overdue';
  END IF;

  NEW.updated_at := now();

  SELECT COALESCE(SUM(paid_amount), 0) INTO v_total_paid
  FROM public.payment_milestones
  WHERE payment_plan_id = NEW.payment_plan_id;

  SELECT total_amount, initial_deposit INTO v_plan_total, v_deposit
  FROM public.payment_plans
  WHERE id = NEW.payment_plan_id;

  UPDATE public.payment_plans
  SET 
    balance_amount = GREATEST(0, v_plan_total - (v_deposit + v_total_paid)),
    status = CASE 
      WHEN (v_deposit + v_total_paid) >= v_plan_total THEN 'completed'
      ELSE 'active'
    END,
    updated_at = now()
  WHERE id = NEW.payment_plan_id;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS trg_payment_milestone_update ON public.payment_milestones;
CREATE TRIGGER trg_payment_milestone_update
BEFORE INSERT OR UPDATE ON public.payment_milestones
FOR EACH ROW EXECUTE FUNCTION public.handle_payment_milestone_update();

ALTER TABLE public.payment_plans ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_milestones ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS payment_plans_isolation ON public.payment_plans;
CREATE POLICY payment_plans_isolation ON public.payment_plans
  FOR ALL USING (company_id = (SELECT company_id FROM public.profiles WHERE id = auth.uid()));

DROP POLICY IF EXISTS payment_milestones_isolation ON public.payment_milestones;
CREATE POLICY payment_milestones_isolation ON public.payment_milestones
  FOR ALL USING (company_id = (SELECT company_id FROM public.profiles WHERE id = auth.uid()));

-- ── 6. SMS Campaigns & Delivery Ledger (SmartSMS Solutions Gateway) ──
CREATE TABLE IF NOT EXISTS public.sms_campaigns (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
  title TEXT NOT NULL,
  message TEXT NOT NULL,
  channel TEXT DEFAULT 'generic' NOT NULL,
  sender_id TEXT DEFAULT 'ScaleWealth' NOT NULL,
  recipient_filter JSONB,
  total_recipients INTEGER DEFAULT 0 NOT NULL,
  delivered_count INTEGER DEFAULT 0 NOT NULL,
  failed_count INTEGER DEFAULT 0 NOT NULL,
  status TEXT DEFAULT 'sent' NOT NULL,
  sent_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  sent_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.sms_messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  campaign_id UUID REFERENCES public.sms_campaigns(id) ON DELETE CASCADE NOT NULL,
  recipient_name TEXT,
  recipient_phone TEXT NOT NULL,
  recipient_type TEXT,
  message_body TEXT NOT NULL,
  status TEXT DEFAULT 'pending' NOT NULL,
  gateway_reference TEXT,
  error_message TEXT,
  sent_at TIMESTAMPTZ DEFAULT now() NOT NULL
);

ALTER TABLE public.sms_campaigns ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sms_messages ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS sms_campaigns_company_isolation ON public.sms_campaigns;
CREATE POLICY sms_campaigns_company_isolation ON public.sms_campaigns
  FOR ALL USING (company_id = (SELECT company_id FROM public.profiles WHERE id = auth.uid()));

DROP POLICY IF EXISTS sms_messages_company_isolation ON public.sms_messages;
CREATE POLICY sms_messages_company_isolation ON public.sms_messages
  FOR ALL USING (campaign_id IN (SELECT id FROM public.sms_campaigns));

-- ── 7. Email Campaigns & Delivery Ledger (Brevo & Custom SMTP) ──
CREATE TABLE IF NOT EXISTS public.email_campaigns (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
  subject TEXT NOT NULL,
  body TEXT NOT NULL,
  recipient_filter JSONB,
  total_recipients INTEGER DEFAULT 0 NOT NULL,
  delivered_count INTEGER DEFAULT 0 NOT NULL,
  failed_count INTEGER DEFAULT 0 NOT NULL,
  status TEXT DEFAULT 'sent' NOT NULL,
  sent_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  sent_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.email_messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  campaign_id UUID REFERENCES public.email_campaigns(id) ON DELETE CASCADE NOT NULL,
  recipient_name TEXT,
  recipient_email TEXT NOT NULL,
  recipient_type TEXT,
  status TEXT DEFAULT 'pending' NOT NULL,
  error_message TEXT,
  sent_at TIMESTAMPTZ DEFAULT now() NOT NULL
);

ALTER TABLE public.email_campaigns ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.email_messages ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS email_campaigns_company_isolation ON public.email_campaigns;
CREATE POLICY email_campaigns_company_isolation ON public.email_campaigns
  FOR ALL USING (company_id = (SELECT company_id FROM public.profiles WHERE id = auth.uid()));

DROP POLICY IF EXISTS email_messages_company_isolation ON public.email_messages;
CREATE POLICY email_messages_company_isolation ON public.email_messages
  FOR ALL USING (campaign_id IN (SELECT id FROM public.email_campaigns));
