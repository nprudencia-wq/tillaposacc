CREATE TABLE public.payroll_allowance_types (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), store_id uuid NOT NULL DEFAULT public.current_store_id() REFERENCES public.stores(id),
 name text NOT NULL CHECK(length(trim(name)) BETWEEN 1 AND 80), default_amount numeric NOT NULL DEFAULT 0 CHECK(default_amount >= 0), active boolean NOT NULL DEFAULT true,
 UNIQUE(store_id,name)
);
GRANT SELECT, INSERT, UPDATE ON public.payroll_allowance_types TO authenticated;
GRANT ALL ON public.payroll_allowance_types TO service_role;
ALTER TABLE public.payroll_allowance_types ENABLE ROW LEVEL SECURITY;
CREATE POLICY "payroll allowance list by shop" ON public.payroll_allowance_types FOR ALL TO authenticated USING(store_id=public.current_store_id() AND public.can_manage_staff(auth.uid())) WITH CHECK(store_id=public.current_store_id() AND public.can_manage_staff(auth.uid()));
INSERT INTO public.payroll_allowance_types(store_id,name) SELECT s.id,n FROM public.stores s CROSS JOIN (VALUES ('Transport'),('Housing'),('Food / Lunch'),('Airtime / Mobile'),('Responsibility'),('Night shift')) v(n);
CREATE FUNCTION public.seed_payroll_allowance_types() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$ BEGIN
 INSERT INTO public.payroll_allowance_types(store_id,name) SELECT NEW.id,n FROM (VALUES ('Transport'),('Housing'),('Food / Lunch'),('Airtime / Mobile'),('Responsibility'),('Night shift')) v(n); RETURN NEW; END $$;
REVOKE ALL ON FUNCTION public.seed_payroll_allowance_types() FROM PUBLIC,anon,authenticated;
CREATE TRIGGER seed_payroll_allowance_types AFTER INSERT ON public.stores FOR EACH ROW EXECUTE FUNCTION public.seed_payroll_allowance_types();
ALTER TABLE public.staff_pay_profiles ADD COLUMN allowance_items jsonb NOT NULL DEFAULT '[]'::jsonb;
ALTER TABLE public.payroll_lines ADD COLUMN allowance_items jsonb NOT NULL DEFAULT '[]'::jsonb;
UPDATE public.staff_pay_profiles SET allowance_items=jsonb_build_array(jsonb_build_object('id','legacy','name','General allowance','amount',allowances)) WHERE allowances>0;
UPDATE public.payroll_lines SET allowance_items=jsonb_build_array(jsonb_build_object('id','legacy','name','General allowance','amount',allowances)) WHERE allowances>0;
CREATE FUNCTION public.sync_staff_allowance_items() RETURNS trigger LANGUAGE plpgsql SET search_path=public AS $$
DECLARE item jsonb; total numeric:=0; ids text[]:='{}'; v_name text; cleaned jsonb:='[]';
BEGIN
 IF jsonb_typeof(NEW.allowance_items)<>'array' THEN RAISE EXCEPTION 'Allowances must be a list'; END IF;
 FOR item IN SELECT value FROM jsonb_array_elements(NEW.allowance_items) LOOP
  IF item->>'id' IS NULL OR item->>'id'=ANY(ids) OR jsonb_typeof(item->'amount')<>'number' OR (item->>'amount')::numeric<0 THEN RAISE EXCEPTION 'Invalid or duplicate allowance'; END IF;
  ids:=array_append(ids,item->>'id');
  IF item->>'id'='legacy' THEN v_name:='General allowance';
  ELSE SELECT name INTO v_name FROM public.payroll_allowance_types WHERE id=(item->>'id')::uuid AND store_id=NEW.store_id;
   IF NOT FOUND THEN RAISE EXCEPTION 'Allowance does not belong to this shop'; END IF;
  END IF;
  total:=total+round((item->>'amount')::numeric,2);
  cleaned:=cleaned||jsonb_build_array(jsonb_build_object('id',item->>'id','name',v_name,'amount',round((item->>'amount')::numeric,2)));
 END LOOP;
 NEW.allowance_items:=cleaned; NEW.allowances:=total; RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION public.sync_staff_allowance_items() FROM PUBLIC,anon,authenticated;
CREATE TRIGGER sync_staff_allowance_items BEFORE INSERT OR UPDATE OF allowance_items ON public.staff_pay_profiles FOR EACH ROW EXECUTE FUNCTION public.sync_staff_allowance_items();
CREATE FUNCTION public.snapshot_payroll_allowance_items() RETURNS trigger LANGUAGE plpgsql SET search_path=public AS $$ BEGIN
 SELECT allowance_items INTO NEW.allowance_items FROM public.staff_pay_profiles WHERE store_id=NEW.store_id AND user_id=NEW.user_id;
 NEW.allowance_items:=coalesce(NEW.allowance_items,'[]'::jsonb); RETURN NEW; END $$;
REVOKE ALL ON FUNCTION public.snapshot_payroll_allowance_items() FROM PUBLIC,anon,authenticated;
CREATE TRIGGER snapshot_payroll_allowance_items BEFORE INSERT OR UPDATE OF allowance_items ON public.payroll_lines FOR EACH ROW EXECUTE FUNCTION public.snapshot_payroll_allowance_items();