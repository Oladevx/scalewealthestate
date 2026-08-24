-- ==============================================================================
-- 1. Create staff_attendance table
-- ==============================================================================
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

-- ==============================================================================
-- 2. Performance Indexes
-- ==============================================================================
CREATE INDEX IF NOT EXISTS idx_staff_attendance_company_date ON public.staff_attendance(company_id, work_date);
CREATE INDEX IF NOT EXISTS idx_staff_attendance_user_date ON public.staff_attendance(user_id, work_date);
CREATE INDEX IF NOT EXISTS idx_staff_attendance_status ON public.staff_attendance(company_id, status);

-- ==============================================================================
-- 3. Anti-Cheat Trigger: Auto-calculate Late Status (9:00 AM Cutoff) & Duration
-- ==============================================================================
CREATE OR REPLACE FUNCTION public.handle_staff_attendance_calc()
RETURNS TRIGGER AS $$
DECLARE
  clock_in_time_only TIME;
BEGIN
  -- Extract local time of clock_in in Africa/Lagos (9:00 AM Cutoff)
  clock_in_time_only := (NEW.clock_in_at AT TIME ZONE 'Africa/Lagos')::TIME;
  IF clock_in_time_only > '09:00:00'::TIME THEN
    NEW.is_late := true;
  ELSE
    NEW.is_late := false;
  END IF;

  -- If clocking out, compute total duration in minutes
  IF NEW.clock_out_at IS NOT NULL THEN
    NEW.total_minutes := GREATEST(0, ROUND(EXTRACT(EPOCH FROM (NEW.clock_out_at - NEW.clock_in_at)) / 60)::INT);
    NEW.status := 'clocked_out';
  END IF;

  NEW.updated_at := now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trigger_staff_attendance_calc ON public.staff_attendance;
CREATE TRIGGER trigger_staff_attendance_calc
  BEFORE INSERT OR UPDATE ON public.staff_attendance
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_staff_attendance_calc();

-- ==============================================================================
-- 4. Enable Row Level Security (RLS)
-- ==============================================================================
ALTER TABLE public.staff_attendance ENABLE ROW LEVEL SECURITY;

-- ==============================================================================
-- 5. RLS Policies
-- ==============================================================================
DROP POLICY IF EXISTS "staff_attendance_select_policy" ON public.staff_attendance;
CREATE POLICY "staff_attendance_select_policy" ON public.staff_attendance
  FOR SELECT TO authenticated
  USING (
    user_id = auth.uid()
    OR (
      company_id = public.get_my_company()
      AND public.get_my_role() IN ('admin', 'manager', 'platform_admin')
    )
  );

DROP POLICY IF EXISTS "staff_attendance_insert_policy" ON public.staff_attendance;
CREATE POLICY "staff_attendance_insert_policy" ON public.staff_attendance
  FOR INSERT TO authenticated
  WITH CHECK (
    user_id = auth.uid()
    AND company_id = public.get_my_company()
  );

DROP POLICY IF EXISTS "staff_attendance_update_policy" ON public.staff_attendance;
CREATE POLICY "staff_attendance_update_policy" ON public.staff_attendance
  FOR UPDATE TO authenticated
  USING (
    user_id = auth.uid()
    OR (
      company_id = public.get_my_company()
      AND public.get_my_role() IN ('admin', 'manager', 'platform_admin')
    )
  );

DROP POLICY IF EXISTS "staff_attendance_delete_policy" ON public.staff_attendance;
CREATE POLICY "staff_attendance_delete_policy" ON public.staff_attendance
  FOR DELETE TO authenticated
  USING (
    company_id = public.get_my_company()
    AND public.get_my_role() IN ('admin', 'platform_admin')
  );
