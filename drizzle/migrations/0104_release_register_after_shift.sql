CREATE TABLE public.register_device_claims (
 store_id uuid NOT NULL REFERENCES public.stores(id), register_id text NOT NULL, device_id uuid NOT NULL, claimed_by uuid NOT NULL, claimed_at timestamptz NOT NULL DEFAULT now(),
 PRIMARY KEY(store_id, register_id, device_id)
);
GRANT ALL ON public.register_device_claims TO service_role;
ALTER TABLE public.register_device_claims ENABLE ROW LEVEL SECURITY;
INSERT INTO public.register_device_claims(store_id,register_id,device_id,claimed_by,claimed_at)
 SELECT store_id,register_id,device_id,assigned_by,last_seen FROM public.register_heartbeats ON CONFLICT DO NOTHING;

CREATE OR REPLACE FUNCTION public.register_in_use(p_store uuid, p_register_id text) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public AS $$
 SELECT EXISTS(SELECT 1 FROM public.cashier_shifts WHERE store_id=p_store AND status='open' AND device_name=p_register_id)
$$;
REVOKE ALL ON FUNCTION public.register_in_use(uuid,text) FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.assign_register(p_register_id text,p_device_id uuid) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE s uuid := public.current_store_id(); cur record; mine record; BEGIN
 IF s IS NULL OR NOT public.is_staff(auth.uid()) THEN RAISE EXCEPTION 'Staff permission required'; END IF;
 IF p_register_id NOT IN ('REG-01','REG-02','REG-03','REG-04','REG-05') THEN RAISE EXCEPTION 'Invalid register'; END IF;
 SELECT * INTO cur FROM public.register_heartbeats WHERE store_id=s AND register_id=p_register_id FOR UPDATE;
 IF FOUND AND cur.device_id<>p_device_id AND public.register_in_use(s,p_register_id) THEN
  RAISE EXCEPTION '% has an open shift on another device. Close that shift first.', p_register_id;
 END IF;
 SELECT * INTO mine FROM public.register_heartbeats WHERE store_id=s AND device_id=p_device_id AND register_id<>p_register_id FOR UPDATE;
 IF FOUND THEN
  IF public.register_in_use(s,mine.register_id) THEN RAISE EXCEPTION 'Close the open shift on % before switching register', mine.register_id; END IF;
  DELETE FROM public.register_heartbeats WHERE store_id=s AND register_id=mine.register_id;
 END IF;
 INSERT INTO public.register_heartbeats(store_id,register_id,device_id,assigned_by) VALUES(s,p_register_id,p_device_id,auth.uid())
  ON CONFLICT(store_id,register_id) DO UPDATE SET device_id=EXCLUDED.device_id, assigned_by=EXCLUDED.assigned_by, last_seen=now(), offline_queue_count=0;
 INSERT INTO public.register_device_claims(store_id,register_id,device_id,claimed_by) VALUES(s,p_register_id,p_device_id,auth.uid()) ON CONFLICT DO NOTHING;
END $$;

CREATE OR REPLACE FUNCTION public.register_availability(p_device_id uuid) RETURNS TABLE(register_id text, assigned_here boolean, in_use boolean, last_seen timestamptz) LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public AS $$
 SELECT r.id, coalesce(h.device_id=p_device_id,false), public.register_in_use(public.current_store_id(), r.id), h.last_seen
 FROM unnest(ARRAY['REG-01','REG-02','REG-03','REG-04','REG-05']) AS r(id)
 LEFT JOIN public.register_heartbeats h ON h.store_id=public.current_store_id() AND h.register_id=r.id
 WHERE public.is_staff(auth.uid()) AND public.current_store_id() IS NOT NULL
 ORDER BY r.id
$$;
REVOKE ALL ON FUNCTION public.register_availability(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.register_availability(uuid) TO authenticated;

CREATE OR REPLACE FUNCTION public.complete_register_sale(p_register_id text, p_device_id uuid, p_client_ref text, p_items jsonb, p_payments jsonb, p_discount numeric, p_currency text, p_sold_at timestamptz, p_shift uuid, p_customer uuid DEFAULT NULL) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE s uuid:=public.current_store_id(); result jsonb; BEGIN
 IF NOT public.is_staff(auth.uid()) OR NOT EXISTS(SELECT 1 FROM public.register_device_claims WHERE store_id=s AND register_id=p_register_id AND device_id=p_device_id) THEN RAISE EXCEPTION 'Assigned register required'; END IF;
 result:=public.complete_offline_sale_v2(p_client_ref,p_items,p_payments,p_discount,p_currency,p_sold_at,p_shift,p_customer);
 UPDATE public.sales SET register_id=p_register_id WHERE id=(result->>'id')::uuid AND store_id=s AND cashier_id=auth.uid() AND register_id IS NULL;
 RETURN result;
END $$;

CREATE OR REPLACE FUNCTION public.record_register_event(p_id uuid,p_register_id text,p_device_id uuid,p_action text,p_details jsonb,p_occurred_at timestamptz) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE s uuid:=public.current_store_id(); BEGIN
 IF NOT public.is_staff(auth.uid()) OR NOT EXISTS(SELECT 1 FROM public.register_device_claims WHERE store_id=s AND register_id=p_register_id AND device_id=p_device_id) THEN RAISE EXCEPTION 'Assigned register required'; END IF;
 IF pg_column_size(p_details)>16384 THEN RAISE EXCEPTION 'Event too large'; END IF;
 INSERT INTO public.cashier_audit_trails(id,store_id,cashier_id,register_id,action,details,occurred_at) VALUES(p_id,s,auth.uid(),p_register_id,p_action,p_details,p_occurred_at) ON CONFLICT(id) DO NOTHING;
END $$;

CREATE OR REPLACE FUNCTION public.record_system_error(p_id uuid,p_register_id text,p_device_id uuid,p_category text,p_message text,p_occurred_at timestamptz) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE s uuid:=public.current_store_id(); BEGIN
 IF NOT public.is_staff(auth.uid()) OR NOT EXISTS(SELECT 1 FROM public.register_device_claims WHERE store_id=s AND register_id=p_register_id AND device_id=p_device_id) THEN RAISE EXCEPTION 'Assigned register required'; END IF;
 INSERT INTO public.system_errors(id,store_id,cashier_id,register_id,category,message,occurred_at) VALUES(p_id,s,auth.uid(),p_register_id,p_category,left(p_message,1000),p_occurred_at) ON CONFLICT(id) DO NOTHING;
END $$;