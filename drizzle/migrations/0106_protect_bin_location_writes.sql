REVOKE ALL ON public.product_bin_locations FROM anon, authenticated;
GRANT SELECT ON public.product_bin_locations TO authenticated;
CREATE FUNCTION public.log_bin_location_change() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
 INSERT INTO public.activity_log(user_id,action,details,store_id) VALUES(auth.uid(),'bin_location_change',left((SELECT name FROM public.products WHERE id=NEW.product_id AND store_id=NEW.store_id) || ': ' || CASE WHEN TG_OP='UPDATE' THEN coalesce(nullif(OLD.location,''),'Unassigned') ELSE 'Unassigned' END || ' → ' || coalesce(nullif(NEW.location,''),'Unassigned'),200),NEW.store_id);
 RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION public.log_bin_location_change() FROM PUBLIC,anon,authenticated;
DROP TRIGGER product_bin_location_activity ON public.product_bin_locations;
CREATE TRIGGER product_bin_location_activity AFTER INSERT OR UPDATE ON public.product_bin_locations FOR EACH ROW EXECUTE FUNCTION public.log_bin_location_change();