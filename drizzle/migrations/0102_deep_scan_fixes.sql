CREATE OR REPLACE FUNCTION public.can_set_pay_for(p_target uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'public' AS $$
  SELECT public.can_manage_store_member(p_target) AND (p_target <> auth.uid() OR public.has_role(auth.uid(),'owner'::app_role));
$$;
REVOKE ALL ON FUNCTION public.can_set_pay_for(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.can_set_pay_for(uuid) TO authenticated;

DROP POLICY IF EXISTS "payroll managers manage pay profiles" ON public.staff_pay_profiles;
CREATE POLICY "payroll managers manage pay profiles" ON public.staff_pay_profiles FOR ALL TO authenticated
  USING (store_id = public.current_store_id() AND public.can_manage_staff(auth.uid()))
  WITH CHECK (store_id = public.current_store_id() AND public.can_set_pay_for(user_id));

DROP POLICY IF EXISTS "payroll managers write draft lines" ON public.payroll_lines;
CREATE POLICY "payroll managers write draft lines" ON public.payroll_lines FOR ALL TO authenticated
  USING (store_id = public.current_store_id() AND public.can_manage_staff(auth.uid()) AND EXISTS (SELECT 1 FROM public.payroll_runs r WHERE r.id = payroll_lines.run_id AND r.status='draft' AND r.store_id = payroll_lines.store_id))
  WITH CHECK (store_id = public.current_store_id() AND public.can_set_pay_for(user_id) AND EXISTS (SELECT 1 FROM public.payroll_runs r WHERE r.id = payroll_lines.run_id AND r.status='draft' AND r.store_id = payroll_lines.store_id));

CREATE OR REPLACE FUNCTION public.guard_payroll_finalize() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public' AS $$
BEGIN
  IF NEW.status = 'finalized' AND OLD.status = 'draft' THEN
    IF NOT public.has_role(auth.uid(),'owner'::app_role) AND EXISTS (SELECT 1 FROM public.payroll_lines WHERE run_id = NEW.id AND user_id = auth.uid()) THEN
      RAISE EXCEPTION 'Only the owner can finalise a pay run that includes your own pay';
    END IF;
    IF EXISTS (SELECT 1 FROM public.payroll_lines l LEFT JOIN public.staff_pay_profiles s ON s.store_id = l.store_id AND s.user_id = l.user_id
               WHERE l.run_id = NEW.id AND (round(l.basic,2) <> round(coalesce(s.basic_salary,0),2) OR round(l.allowances,2) <> round(coalesce(s.allowances,0),2))) THEN
      RAISE EXCEPTION 'Pay run does not match saved salaries; recalculate it';
    END IF;
  END IF;
  RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS guard_payroll_finalize ON public.payroll_runs;
CREATE TRIGGER guard_payroll_finalize BEFORE UPDATE ON public.payroll_runs FOR EACH ROW EXECUTE FUNCTION public.guard_payroll_finalize();

CREATE OR REPLACE FUNCTION public.guard_sale_customer_store() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public' AS $$
BEGIN
  IF NEW.customer_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.customers c WHERE c.id = NEW.customer_id AND c.store_id = NEW.store_id) THEN
    RAISE EXCEPTION 'Customer not found';
  END IF;
  RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS guard_sale_customer_store ON public.sales;
CREATE TRIGGER guard_sale_customer_store BEFORE INSERT OR UPDATE OF customer_id ON public.sales FOR EACH ROW EXECUTE FUNCTION public.guard_sale_customer_store();

CREATE OR REPLACE FUNCTION public.verify_payment(p_payment uuid) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public' AS $$
begin
  if not public.can_refund(auth.uid()) then raise exception 'Only a supervisor or manager can verify payments'; end if;
  update sale_payments sp set verified = true from sales s
   where sp.id = p_payment and s.id = sp.sale_id and s.store_id = public.current_store_id();
  if not found then raise exception 'Payment not found'; end if;
end $$;

REVOKE EXECUTE ON FUNCTION public.has_role(uuid, app_role) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.has_role(uuid, app_role) TO authenticated, service_role;