-- =====================================================================
-- FIX: LOGIN RELOADS AFTER SIGNUP (profile never created / insert blocked)
-- Run this in the Supabase SQL Editor (same project as fix_companies_rls.sql)
-- =====================================================================

-- 0) DIAGNOSTIC (before/after): expect rows for all three below after fix
-- SELECT tgname FROM pg_trigger WHERE tgname = 'on_auth_user_created';
-- SELECT proname FROM pg_proc WHERE proname = 'handle_new_user';
-- SELECT policyname FROM pg_policies WHERE tablename = 'profiles';

-- 1) Ensure the multi-tenant signup trigger function exists (SECURITY DEFINER
--    so it can create the profile row, bypassing RLS)
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
DECLARE
  v_company_id UUID;
  v_company_name TEXT;
BEGIN
  -- Check if they want to create a new company
  v_company_name := new.raw_user_meta_data->>'create_company_name';

  IF v_company_name IS NOT NULL AND v_company_name <> '' THEN
    -- Create the new company and get its ID
    INSERT INTO public.companies (name)
    VALUES (v_company_name)
    RETURNING id INTO v_company_id;
  ELSIF (new.raw_user_meta_data->>'company_id') IS NOT NULL AND (new.raw_user_meta_data->>'company_id') <> '' THEN
    -- Use the provided company ID
    v_company_id := (new.raw_user_meta_data->>'company_id')::UUID;
  ELSE
    -- Fallback to the first company (default)
    SELECT id INTO v_company_id FROM public.companies ORDER BY created_at ASC LIMIT 1;
  END IF;

  -- Insert profile
  INSERT INTO public.profiles (id, company_id, full_name, email, phone, role, status)
  VALUES (
    new.id,
    v_company_id,
    COALESCE(new.raw_user_meta_data->>'full_name', ''),
    new.email,
    new.phone,
    COALESCE(new.raw_user_meta_data->>'role', 'buyer'),
    CASE
      WHEN COALESCE(new.raw_user_meta_data->>'role', 'buyer') = 'admin' THEN 'approved'
      WHEN COALESCE(new.raw_user_meta_data->>'role', 'buyer') = 'partner' THEN 'pending'
      WHEN COALESCE(new.raw_user_meta_data->>'role', 'buyer') = 'platform_admin' THEN 'approved'
      ELSE 'approved'
    END
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 2) Recreate the trigger on auth.users
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- 3) Allow a user to insert their OWN profile row (id = auth.uid()).
--    This is the missing piece: the app falls back to a client-side insert
--    when the trigger hasn't created the profile yet, and RLS was blocking it.
CREATE POLICY profiles_insert ON public.profiles
  FOR INSERT TO authenticated
  WITH CHECK (id = auth.uid());
