CREATE OR REPLACE FUNCTION public.zimra_close_fiscal_day()
 RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $function$
DECLARE sid uuid := public.current_store_id();
BEGIN
 IF sid IS NULL OR NOT public.is_owner_admin(auth.uid()) THEN RAISE EXCEPTION 'Only an owner or administrator can close the fiscal day'; END IF;
 UPDATE zimra_fiscal_days SET status='closed', closed_at=now(), closed_by=auth.uid() WHERE store_id=sid AND status='open';
END $function$;

CREATE OR REPLACE FUNCTION public.cancel_sales_document(p_document uuid)
 RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $function$ BEGIN
 IF NOT public.is_staff(auth.uid()) THEN RAISE EXCEPTION 'Not authorised'; END IF;
 UPDATE public.sales_documents SET status='cancelled',updated_at=now()
  WHERE id=p_document AND store_id=public.current_store_id() AND status='draft' AND sale_id IS NULL
    AND (created_by = auth.uid() OR public.can_manage_staff(auth.uid()));
 IF NOT FOUND THEN RAISE EXCEPTION 'Only your own draft documents can be cancelled'; END IF;
END $function$;

CREATE OR REPLACE FUNCTION public.guard_loyalty_settings()
 RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $function$ BEGIN
 IF auth.uid() IS NOT NULL AND NOT public.can_manage_staff(auth.uid()) AND (
   NEW.loyalty_enabled IS DISTINCT FROM OLD.loyalty_enabled OR
   NEW.loyalty_spend_per_point IS DISTINCT FROM OLD.loyalty_spend_per_point OR
   NEW.loyalty_point_value IS DISTINCT FROM OLD.loyalty_point_value OR
   NEW.loyalty_min_redeem IS DISTINCT FROM OLD.loyalty_min_redeem) THEN
   RAISE EXCEPTION 'Only an owner, administrator or manager can change loyalty rules';
 END IF;
 RETURN NEW;
END $function$;
DROP TRIGGER IF EXISTS guard_loyalty_settings ON public.settings;
CREATE TRIGGER guard_loyalty_settings BEFORE UPDATE ON public.settings FOR EACH ROW EXECUTE FUNCTION public.guard_loyalty_settings();

DROP POLICY IF EXISTS zimra_config_read ON public.zimra_config;
CREATE POLICY zimra_config_read ON public.zimra_config FOR SELECT TO authenticated
 USING (store_id = public.current_store_id() AND (public.can_manage_staff(auth.uid()) OR public.has_permission(auth.uid(), 'module_settings')));