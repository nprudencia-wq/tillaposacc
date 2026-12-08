DROP POLICY IF EXISTS documents_read ON public.sales_documents;
CREATE POLICY documents_read ON public.sales_documents FOR SELECT TO authenticated
  USING (store_id = public.current_store_id() AND public.has_permission(auth.uid(), 'module_documents'));

DROP POLICY IF EXISTS "staff read grns" ON public.grns;
CREATE POLICY "staff read grns" ON public.grns FOR SELECT TO authenticated
  USING (public.has_permission(auth.uid(), 'module_suppliers'));
DROP POLICY IF EXISTS "staff read grn items" ON public.grn_items;
CREATE POLICY "staff read grn items" ON public.grn_items FOR SELECT TO authenticated
  USING (public.has_permission(auth.uid(), 'module_suppliers'));

CREATE OR REPLACE FUNCTION public.adjust_stock(p_product uuid, p_qty numeric, p_type text, p_note text)
 RETURNS numeric LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $function$ DECLARE result numeric; BEGIN IF NOT public.can_manage_stock(auth.uid()) OR NOT (public.has_permission(auth.uid(),'module_inventory') OR public.has_permission(auth.uid(),'module_stock')) THEN RAISE EXCEPTION 'Not authorised'; END IF; IF p_type NOT IN ('opening','purchase','adjustment','damaged','expired','return') OR p_qty IS NULL OR p_qty::text IN ('NaN','Infinity','-Infinity') THEN RAISE EXCEPTION 'Invalid stock adjustment'; END IF; UPDATE public.products SET stock=stock+p_qty WHERE id=p_product AND store_id=public.current_store_id() RETURNING stock INTO result; IF NOT FOUND THEN RAISE EXCEPTION 'Product not found'; END IF; INSERT INTO public.stock_movements(product_id,type,quantity,balance_after,note,user_id) VALUES(p_product,p_type,p_qty,result,p_note,auth.uid()); RETURN result; END $function$;

CREATE OR REPLACE FUNCTION public.can_set_pay_for(p_target uuid)
 RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'public'
AS $function$ SELECT public.can_manage_store_member(p_target) AND p_target <> auth.uid(); $function$;

CREATE OR REPLACE FUNCTION public.guard_payroll_finalize()
 RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $function$
BEGIN
  IF NEW.status = 'finalized' AND OLD.status = 'draft' THEN
    IF EXISTS (SELECT 1 FROM public.payroll_lines WHERE run_id = NEW.id AND user_id = auth.uid()) THEN
      RAISE EXCEPTION 'Someone else must finalise a pay run that includes your own pay';
    END IF;
    IF EXISTS (SELECT 1 FROM public.payroll_lines l LEFT JOIN public.staff_pay_profiles s ON s.store_id = l.store_id AND s.user_id = l.user_id
               WHERE l.run_id = NEW.id AND (round(l.basic,2) <> round(coalesce(s.basic_salary,0),2) OR round(l.allowances,2) <> round(coalesce(s.allowances,0),2))) THEN
      RAISE EXCEPTION 'Pay run does not match saved salaries; recalculate it';
    END IF;
  END IF;
  RETURN NEW;
END $function$;

DO $$
DECLARE d text;
BEGIN
  SELECT pg_get_functiondef('public.save_inventory_product(uuid,jsonb,numeric,numeric,text)'::regprocedure) INTO d;
  d := replace(d, 'IF NOT public.can_manage_stock(auth.uid()) THEN', 'IF NOT public.can_manage_stock(auth.uid()) OR NOT public.has_permission(auth.uid(),''module_inventory'') THEN');
  IF position('module_inventory' in d) = 0 THEN RAISE EXCEPTION 'save_inventory_product guard not patched'; END IF;
  EXECUTE d;
END $$;