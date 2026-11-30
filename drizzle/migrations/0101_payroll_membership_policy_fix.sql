ALTER POLICY "payroll managers manage pay profiles" ON public.staff_pay_profiles
WITH CHECK (store_id = public.current_store_id() AND public.can_manage_staff(auth.uid()) AND public.can_manage_store_member(user_id));

ALTER POLICY "payroll managers write draft lines" ON public.payroll_lines
WITH CHECK (store_id = public.current_store_id() AND public.can_manage_staff(auth.uid())
  AND EXISTS (SELECT 1 FROM public.payroll_runs r WHERE r.id = payroll_lines.run_id AND r.status = 'draft' AND r.store_id = payroll_lines.store_id)
  AND public.can_manage_store_member(user_id));