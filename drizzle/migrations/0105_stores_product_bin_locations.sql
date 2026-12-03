CREATE TABLE public.product_bin_locations (
 product_id uuid PRIMARY KEY REFERENCES public.products(id),
 store_id uuid NOT NULL REFERENCES public.stores(id),
 location text NOT NULL DEFAULT '',
 updated_by uuid NOT NULL,
 updated_at timestamptz NOT NULL DEFAULT now()
);
GRANT SELECT ON public.product_bin_locations TO authenticated;
GRANT ALL ON public.product_bin_locations TO service_role;
ALTER TABLE public.product_bin_locations ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Own shop stock locations" ON public.product_bin_locations FOR SELECT TO authenticated USING (store_id = public.current_store_id() AND public.has_permission(auth.uid(), 'module_stock'));
CREATE FUNCTION public.save_product_bin_location(p_product uuid, p_location text) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE sid uuid := public.current_store_id(); loc text := btrim(coalesce(p_location,''));
BEGIN
 IF sid IS NULL OR NOT public.has_permission(auth.uid(), 'module_stock') OR NOT public.can_manage_stock(auth.uid()) THEN RAISE EXCEPTION 'Not authorised to change bin locations'; END IF;
 IF length(loc) > 80 THEN RAISE EXCEPTION 'Bin location must be 80 characters or fewer'; END IF;
 PERFORM 1 FROM public.products WHERE id=p_product AND store_id=sid FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Product not found in your shop'; END IF;
 INSERT INTO public.product_bin_locations(product_id,store_id,location,updated_by) VALUES(p_product,sid,loc,auth.uid()) ON CONFLICT(product_id) DO UPDATE SET location=excluded.location, updated_by=excluded.updated_by, updated_at=now() WHERE product_bin_locations.store_id=sid;
 RETURN loc;
END $$;
REVOKE ALL ON FUNCTION public.save_product_bin_location(uuid,text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.save_product_bin_location(uuid,text) TO authenticated, service_role;
CREATE TRIGGER product_bin_location_activity AFTER INSERT OR UPDATE ON public.product_bin_locations FOR EACH ROW EXECUTE FUNCTION public.log_activity();