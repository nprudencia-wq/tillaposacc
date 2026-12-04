CREATE OR REPLACE FUNCTION public.can_read_sale(_cashier uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public AS $$
 SELECT public.is_staff(auth.uid()) AND (_cashier = auth.uid() OR public.has_permission(auth.uid(),'view_reports') OR public.has_permission(auth.uid(),'module_sales')) $$;
REVOKE ALL ON FUNCTION public.can_read_sale(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.can_read_sale(uuid) TO authenticated;
DROP POLICY "staff read sales" ON public.sales;
CREATE POLICY "staff read sales" ON public.sales FOR SELECT TO authenticated USING (public.can_read_sale(cashier_id));
DROP POLICY "staff read sale items" ON public.sale_items;
CREATE POLICY "staff read sale items" ON public.sale_items FOR SELECT TO authenticated USING (EXISTS (SELECT 1 FROM public.sales s WHERE s.id = sale_id AND public.can_read_sale(s.cashier_id)));
DROP POLICY "staff read payments" ON public.sale_payments;
CREATE POLICY "staff read payments" ON public.sale_payments FOR SELECT TO authenticated USING (EXISTS (SELECT 1 FROM public.sales s WHERE s.id = sale_id AND public.can_read_sale(s.cashier_id)));