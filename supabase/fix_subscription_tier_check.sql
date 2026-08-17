-- =====================================================================
-- FIX: SIGNUP 500 "violates check constraint companies_subscription_tier_check"
-- Symptom: registering as Agency Admin with "Free Agency Starter" or
--   "Starter Agency Plan" fails (HTTP 500), user is never created, and
--   logging in with the same credentials later fails.
-- Cause: live CHECK only allowed ('basic','growth','enterprise') but the
--   app sends 'free' / 'starter'.
-- Run this in the Supabase SQL Editor, then re-test signup.
-- =====================================================================

-- 1) Relax the constraint to accept every tier the app offers.
ALTER TABLE public.companies DROP CONSTRAINT IF EXISTS companies_subscription_tier_check;
ALTER TABLE public.companies ADD CONSTRAINT companies_subscription_tier_check
  CHECK (subscription_tier IN ('free', 'basic', 'starter', 'growth', 'enterprise'));

-- 2) Optional self-check:
-- SELECT conname, pg_get_constraintdef(oid) FROM pg_constraint
--   WHERE conrelid = 'public.companies'::regclass AND conname = 'companies_subscription_tier_check';
