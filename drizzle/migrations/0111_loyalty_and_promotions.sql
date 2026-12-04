CREATE TABLE public.promotions (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 store_id uuid NOT NULL DEFAULT public.current_store_id() REFERENCES public.stores(id),
 name text NOT NULL CHECK (length(trim(name)) BETWEEN 1 AND 80),
 kind text NOT NULL CHECK (kind IN ('item_percent','item_fixed','bogo','spend_percent','spend_fixed')),
 product_id uuid REFERENCES public.products(id) ON DELETE CASCADE,
 category_id uuid REFERENCES public.categories(id) ON DELETE CASCADE,
 value numeric NOT NULL DEFAULT 0 CHECK (value >= 0),
 min_spend numeric NOT NULL DEFAULT 0 CHECK (min_spend >= 0),
 buy_qty integer NOT NULL DEFAULT 1 CHECK (buy_qty >= 1),
 get_qty integer NOT NULL DEFAULT 1 CHECK (get_qty >= 1),
 starts_on date, ends_on date,
 days integer[] NOT NULL DEFAULT '{}',
 active boolean NOT NULL DEFAULT true,
 created_at timestamptz NOT NULL DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.promotions TO authenticated;
GRANT ALL ON public.promotions TO service_role;
ALTER TABLE public.promotions ENABLE ROW LEVEL SECURITY;
CREATE POLICY "staff read promotions" ON public.promotions FOR SELECT TO authenticated USING (store_id = public.current_store_id() AND public.is_staff(auth.uid()));
CREATE POLICY "managers add promotions" ON public.promotions FOR INSERT TO authenticated WITH CHECK (store_id = public.current_store_id() AND public.can_manage_payment_types(auth.uid()));
CREATE POLICY "managers edit promotions" ON public.promotions FOR UPDATE TO authenticated USING (store_id = public.current_store_id() AND public.can_manage_payment_types(auth.uid())) WITH CHECK (store_id = public.current_store_id() AND public.can_manage_payment_types(auth.uid()));
CREATE POLICY "managers delete promotions" ON public.promotions FOR DELETE TO authenticated USING (store_id = public.current_store_id() AND public.can_manage_payment_types(auth.uid()));
CREATE INDEX promotions_store_idx ON public.promotions(store_id);

CREATE FUNCTION public.guard_promotion_refs() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$ BEGIN
 IF NEW.product_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.products WHERE id=NEW.product_id AND store_id=NEW.store_id) THEN RAISE EXCEPTION 'Product belongs to another shop'; END IF;
 IF NEW.category_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.categories WHERE id=NEW.category_id AND store_id=NEW.store_id) THEN RAISE EXCEPTION 'Category belongs to another shop'; END IF;
 IF TG_OP='UPDATE' AND NEW.store_id <> OLD.store_id THEN RAISE EXCEPTION 'Shop cannot change'; END IF;
 IF NEW.kind IN ('item_percent','spend_percent') AND NEW.value > 100 THEN RAISE EXCEPTION 'Percentage cannot exceed 100'; END IF;
 IF NEW.starts_on IS NOT NULL AND NEW.ends_on IS NOT NULL AND NEW.ends_on < NEW.starts_on THEN RAISE EXCEPTION 'End date is before start date'; END IF;
 RETURN NEW; END $$;
REVOKE ALL ON FUNCTION public.guard_promotion_refs() FROM PUBLIC, anon, authenticated;
CREATE TRIGGER guard_promotion_refs BEFORE INSERT OR UPDATE ON public.promotions FOR EACH ROW EXECUTE FUNCTION public.guard_promotion_refs();

ALTER TABLE public.settings ADD COLUMN loyalty_enabled boolean NOT NULL DEFAULT false,
 ADD COLUMN loyalty_spend_per_point numeric NOT NULL DEFAULT 1 CHECK (loyalty_spend_per_point > 0),
 ADD COLUMN loyalty_point_value numeric NOT NULL DEFAULT 0.01 CHECK (loyalty_point_value > 0),
 ADD COLUMN loyalty_min_redeem integer NOT NULL DEFAULT 50 CHECK (loyalty_min_redeem >= 1);
ALTER TABLE public.sales ADD COLUMN promo_discount numeric NOT NULL DEFAULT 0, ADD COLUMN loyalty_discount numeric NOT NULL DEFAULT 0;

CREATE TABLE public.loyalty_ledger (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 store_id uuid NOT NULL REFERENCES public.stores(id),
 customer_id uuid NOT NULL REFERENCES public.customers(id),
 sale_id uuid REFERENCES public.sales(id),
 kind text NOT NULL CHECK (kind IN ('earn','redeem','adjust')),
 points integer NOT NULL,
 note text NOT NULL DEFAULT '',
 created_by uuid NOT NULL,
 created_at timestamptz NOT NULL DEFAULT now()
);
GRANT SELECT ON public.loyalty_ledger TO authenticated;
GRANT ALL ON public.loyalty_ledger TO service_role;
ALTER TABLE public.loyalty_ledger ENABLE ROW LEVEL SECURITY;
CREATE POLICY "staff read loyalty" ON public.loyalty_ledger FOR SELECT TO authenticated USING (store_id = public.current_store_id() AND public.is_staff(auth.uid()));
CREATE INDEX loyalty_ledger_customer_idx ON public.loyalty_ledger(customer_id);

CREATE FUNCTION public.loyalty_balance(p_customer uuid) RETURNS integer LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public AS $$
 SELECT coalesce(sum(points),0)::integer FROM public.loyalty_ledger WHERE customer_id=p_customer AND store_id=public.current_store_id() AND public.is_staff(auth.uid()) $$;
REVOKE ALL ON FUNCTION public.loyalty_balance(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.loyalty_balance(uuid) TO authenticated;

CREATE FUNCTION public.adjust_loyalty_points(p_customer uuid, p_points integer, p_note text) RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$ BEGIN
 IF NOT public.can_manage_payment_types(auth.uid()) THEN RAISE EXCEPTION 'Not authorised'; END IF;
 IF NOT EXISTS (SELECT 1 FROM public.customers WHERE id=p_customer AND store_id=public.current_store_id()) THEN RAISE EXCEPTION 'Customer not found'; END IF;
 IF p_points = 0 OR coalesce(trim(p_note),'')='' THEN RAISE EXCEPTION 'Enter points and a reason'; END IF;
 IF public.loyalty_balance(p_customer) + p_points < 0 THEN RAISE EXCEPTION 'Points balance cannot go below zero'; END IF;
 INSERT INTO public.loyalty_ledger(store_id,customer_id,kind,points,note,created_by) VALUES (public.current_store_id(),p_customer,'adjust',p_points,trim(p_note),auth.uid());
 RETURN public.loyalty_balance(p_customer); END $$;
REVOKE ALL ON FUNCTION public.adjust_loyalty_points(uuid,integer,text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.adjust_loyalty_points(uuid,integer,text) TO authenticated;

-- Mirror of src/lib/promotions.ts: best line promo per list-priced line, then best spend promo on the rest.
CREATE FUNCTION public.promo_discount(p_items jsonb) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=public AS $$
DECLARE sid uuid := public.current_store_id(); v_day date := (now() AT TIME ZONE 'Africa/Harare')::date; v_dow int := extract(isodow from (now() AT TIME ZONE 'Africa/Harare'))::int;
 it jsonb; p record; pr record; v_qty numeric; v_price numeric; v_best numeric; v_best_name text; v_d numeric; v_sub numeric := 0; v_line numeric := 0; v_order numeric := 0; v_order_name text; v_names text[] := '{}'; v_base numeric;
BEGIN
 FOR it IN SELECT * FROM jsonb_array_elements(p_items) LOOP
  SELECT * INTO p FROM public.products WHERE id=(it->>'product_id')::uuid AND store_id=sid;
  IF NOT FOUND THEN CONTINUE; END IF;
  v_qty := (it->>'quantity')::numeric; v_price := coalesce((it->>'price')::numeric, p.selling_price);
  v_sub := v_sub + round(v_price*v_qty,2);
  IF v_price <> p.selling_price THEN CONTINUE; END IF;
  v_best := 0; v_best_name := NULL;
  FOR pr IN SELECT * FROM public.promotions WHERE store_id=sid AND active AND kind IN ('item_percent','item_fixed','bogo')
    AND (starts_on IS NULL OR starts_on<=v_day) AND (ends_on IS NULL OR ends_on>=v_day) AND (cardinality(days)=0 OR v_dow=ANY(days))
    AND (product_id IS NULL OR product_id=p.id) AND (category_id IS NULL OR category_id=p.category_id) LOOP
   v_d := CASE pr.kind WHEN 'item_percent' THEN round(v_price*v_qty*pr.value/100,2)
     WHEN 'item_fixed' THEN round(least(pr.value,v_price)*v_qty,2)
     ELSE round(floor(v_qty/(pr.buy_qty+pr.get_qty))*pr.get_qty*v_price,2) END;
   IF v_d > v_best THEN v_best := v_d; v_best_name := pr.name; END IF;
  END LOOP;
  v_line := v_line + v_best;
  IF v_best_name IS NOT NULL AND NOT v_best_name = ANY(v_names) THEN v_names := array_append(v_names, v_best_name); END IF;
 END LOOP;
 v_base := v_sub - v_line;
 FOR pr IN SELECT * FROM public.promotions WHERE store_id=sid AND active AND kind IN ('spend_percent','spend_fixed')
   AND (starts_on IS NULL OR starts_on<=v_day) AND (ends_on IS NULL OR ends_on>=v_day) AND (cardinality(days)=0 OR v_dow=ANY(days)) AND v_base >= min_spend LOOP
  v_d := CASE pr.kind WHEN 'spend_percent' THEN round(v_base*pr.value/100,2) ELSE round(least(pr.value,v_base),2) END;
  IF v_d > v_order THEN v_order := v_d; v_order_name := pr.name; END IF;
 END LOOP;
 IF v_order_name IS NOT NULL THEN v_names := array_append(v_names, v_order_name); END IF;
 RETURN jsonb_build_object('subtotal', v_sub, 'discount', least(v_sub, v_line + v_order), 'names', to_jsonb(v_names));
END $$;
REVOKE ALL ON FUNCTION public.promo_discount(jsonb) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.promo_discount(jsonb) TO authenticated;

CREATE FUNCTION public.auto_discount_allowance() RETURNS numeric LANGUAGE sql STABLE SET search_path=public AS $$
 SELECT coalesce(nullif(current_setting('tilla.auto_discount', true),'')::numeric, 0) $$;

CREATE OR REPLACE FUNCTION public.enforce_discount_permission() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
begin
  if new.discount > public.auto_discount_allowance() + 0.005 and not public.has_permission(new.cashier_id, 'give_discount') then
    raise exception 'You are not allowed to give discounts'; end if;
  return new;
end $$;

DO $$ DECLARE def text; nd text; BEGIN
 SELECT pg_get_functiondef('public.complete_sale(jsonb,jsonb,numeric,text,uuid)'::regprocedure) INTO def;
 nd := replace(def, 'IF p_discount > 0 AND NOT public.has_permission(v_uid, ''give_discount'')', 'IF p_discount > public.auto_discount_allowance() + 0.005 AND NOT public.has_permission(v_uid, ''give_discount'')');
 IF nd = def THEN RAISE EXCEPTION 'complete_sale discount check not found'; END IF;
 EXECUTE nd;
END $$;

CREATE FUNCTION public.complete_sale_promo(p_client_ref text, p_items jsonb, p_payments jsonb, p_manual_discount numeric, p_currency text, p_customer uuid DEFAULT NULL, p_redeem_points integer DEFAULT 0) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE sid uuid := public.current_store_id(); st record; promo jsonb; v_promo numeric; v_redeem numeric := 0; v_bal integer := 0; result jsonb; v_sale uuid; v_total numeric; v_earn integer := 0; v_names text;
BEGIN
 IF NOT public.is_staff(auth.uid()) THEN RAISE EXCEPTION 'Not authorised'; END IF;
 IF p_manual_discount IS NULL OR p_manual_discount < 0 OR p_redeem_points IS NULL OR p_redeem_points < 0 THEN RAISE EXCEPTION 'Invalid discount'; END IF;
 IF EXISTS (SELECT 1 FROM public.sales WHERE store_id=sid AND cashier_id=auth.uid() AND client_ref=p_client_ref) THEN
  RETURN public.complete_sale_once(p_client_ref,p_items,p_payments,0,p_currency,p_customer);
 END IF;
 SELECT * INTO st FROM public.settings WHERE store_id=sid;
 promo := public.promo_discount(p_items); v_promo := (promo->>'discount')::numeric;
 IF p_redeem_points > 0 THEN
  IF NOT st.loyalty_enabled THEN RAISE EXCEPTION 'Loyalty points are switched off'; END IF;
  IF p_customer IS NULL THEN RAISE EXCEPTION 'Choose the customer to redeem points'; END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended('loyalty:' || p_customer::text, 0));
  v_bal := public.loyalty_balance(p_customer);
  IF p_redeem_points < st.loyalty_min_redeem THEN RAISE EXCEPTION 'Redeem at least % points', st.loyalty_min_redeem; END IF;
  IF p_redeem_points > v_bal THEN RAISE EXCEPTION 'Customer only has % points', v_bal; END IF;
  v_redeem := round(p_redeem_points * st.loyalty_point_value, 2);
 END IF;
 IF v_promo + v_redeem + p_manual_discount > (promo->>'subtotal')::numeric + 0.005 THEN RAISE EXCEPTION 'Discounts are more than the sale'; END IF;
 PERFORM set_config('tilla.auto_discount', (v_promo + v_redeem)::text, true);
 result := public.complete_sale_once(p_client_ref, p_items, p_payments, round(v_promo + v_redeem + p_manual_discount, 2), p_currency, p_customer);
 PERFORM set_config('tilla.auto_discount', '0', true);
 v_sale := (result->>'id')::uuid; v_total := (result->>'total')::numeric;
 UPDATE public.sales SET promo_discount=v_promo, loyalty_discount=v_redeem WHERE id=v_sale;
 IF p_customer IS NOT NULL AND st.loyalty_enabled THEN
  IF p_redeem_points > 0 THEN
   INSERT INTO public.loyalty_ledger(store_id,customer_id,sale_id,kind,points,note,created_by) VALUES (sid,p_customer,v_sale,'redeem',-p_redeem_points,result->>'sale_number',auth.uid());
  END IF;
  v_earn := floor(v_total / st.loyalty_spend_per_point)::integer;
  IF v_earn > 0 THEN
   INSERT INTO public.loyalty_ledger(store_id,customer_id,sale_id,kind,points,note,created_by) VALUES (sid,p_customer,v_sale,'earn',v_earn,result->>'sale_number',auth.uid());
  END IF;
 END IF;
 SELECT string_agg(x, ', ') INTO v_names FROM jsonb_array_elements_text(promo->'names') x;
 RETURN result || jsonb_build_object('promo_discount', v_promo, 'loyalty_discount', v_redeem, 'promo_names', coalesce(v_names,''),
  'points_earned', v_earn, 'points_redeemed', p_redeem_points, 'points_balance', CASE WHEN p_customer IS NULL THEN NULL ELSE public.loyalty_balance(p_customer) END);
END $$;
REVOKE ALL ON FUNCTION public.complete_sale_promo(text,jsonb,jsonb,numeric,text,uuid,integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.complete_sale_promo(text,jsonb,jsonb,numeric,text,uuid,integer) TO authenticated;