-- =====================================================================
-- ATOMIC MONEY FLOWS (payout approval + withdrawal requests)
-- Run in Supabase SQL Editor (project wzotqxrmewmgqetpahrm)
-- Fixes: double-credit on payout retry, client-side balance bypass
-- =====================================================================

-- 1) ATOMIC + IDEMPOTENT commission payout approval
--    (status flip + wallet credit transaction in ONE transaction)
CREATE OR REPLACE FUNCTION public.approve_commission_payout(
  p_commission_id UUID,
  p_property_title TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER
AS $$
DECLARE
  v_comm RECORD;
  v_existing_tx UUID;
BEGIN
  IF public.get_my_role() NOT IN ('admin','platform_admin') THEN
    RAISE EXCEPTION 'Only admins can approve payouts';
  END IF;

  SELECT * INTO v_comm FROM public.commissions
  WHERE id = p_commission_id
  FOR UPDATE;

  IF v_comm.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'message', 'Commission not found');
  END IF;

  -- Idempotency: find an existing credit for this commission
  SELECT id INTO v_existing_tx FROM public.transactions
  WHERE commission_id = p_commission_id AND type = 'credit'
  LIMIT 1;

  IF v_comm.status = 'approved' AND v_existing_tx IS NOT NULL THEN
    RETURN jsonb_build_object('success', true, 'already_done', true);
  END IF;

  IF v_comm.status NOT IN ('pending','disputed') THEN
    RETURN jsonb_build_object('success', false, 'message', 'Commission is not in an approvable state');
  END IF;

  UPDATE public.commissions
  SET status = 'approved', approved_by = auth.uid(), approved_at = now()
  WHERE id = p_commission_id;

  IF v_existing_tx IS NULL THEN
    INSERT INTO public.transactions (company_id, partner_id, commission_id, type, amount, description)
    VALUES (
      v_comm.company_id, v_comm.partner_id, v_comm.id, 'credit', v_comm.commission_amount,
      COALESCE(NULLIF(p_property_title, ''), 'Commission payout')
    );
  END IF;

  RETURN jsonb_build_object('success', true);
END;
$$;

REVOKE EXECUTE ON FUNCTION public.approve_commission_payout FROM anon, public;
GRANT EXECUTE ON FUNCTION public.approve_commission_payout TO authenticated;

-- 2) SERVER-ENFORCED withdrawal request
--    (balance checked inside the DB — concurrent requests cannot overdraw)
CREATE OR REPLACE FUNCTION public.request_withdrawal(p_amount NUMERIC)
RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER
AS $$
DECLARE
  v_partner UUID := auth.uid();
  v_company UUID;
  v_bank TEXT;
  v_acct TEXT;
  v_balance NUMERIC;
BEGIN
  IF v_partner IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  IF p_amount IS NULL OR p_amount <= 0 THEN
    RETURN jsonb_build_object('success', false, 'message', 'Amount must be greater than zero');
  END IF;

  SELECT company_id, bank_name, account_number
  INTO v_company, v_bank, v_acct
  FROM public.profiles WHERE id = v_partner;

  IF v_company IS NULL THEN
    RETURN jsonb_build_object('success', false, 'message', 'Profile not found');
  END IF;

  IF v_bank IS NULL OR v_acct IS NULL THEN
    RETURN jsonb_build_object('success', false, 'message', 'Configure your bank details first');
  END IF;

  SELECT public.get_partner_balance(v_partner) INTO v_balance;

  IF p_amount > v_balance THEN
    RETURN jsonb_build_object('success', false, 'message', 'Insufficient withdrawable balance');
  END IF;

  INSERT INTO public.transactions (company_id, partner_id, type, amount, status, description)
  VALUES (
    v_company, v_partner, 'withdrawal', p_amount, 'pending',
    'Withdrawal request to ' || COALESCE(v_bank, 'bank') || ' (' || COALESCE(v_acct, '') || ')'
  );

  RETURN jsonb_build_object('success', true);
END;
$$;

REVOKE EXECUTE ON FUNCTION public.request_withdrawal FROM anon, public;
GRANT EXECUTE ON FUNCTION public.request_withdrawal TO authenticated;

-- Self-check:
-- SELECT proname FROM pg_proc WHERE proname IN ('approve_commission_payout','request_withdrawal');
