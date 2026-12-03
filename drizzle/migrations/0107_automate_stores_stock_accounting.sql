ALTER TABLE public.stock_movements ADD COLUMN unit_cost_usd numeric;
COMMENT ON COLUMN public.stock_movements.unit_cost_usd IS 'Immutable cost at recording. Legacy rows frozen at the valuation used at migration time; not a reconstructed historical cost.';
UPDATE public.stock_movements sm SET unit_cost_usd = p.cost_price FROM public.products p WHERE p.id=sm.product_id AND p.store_id=sm.store_id AND sm.unit_cost_usd IS NULL;
CREATE OR REPLACE FUNCTION public.snapshot_stock_movement_cost() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE v_cost numeric;
BEGIN
 IF TG_OP='UPDATE' THEN
   IF NEW.unit_cost_usd IS DISTINCT FROM OLD.unit_cost_usd THEN RAISE EXCEPTION 'Recorded stock cost cannot be changed'; END IF;
   RETURN NEW;
 END IF;
 SELECT p.cost_price INTO v_cost FROM public.products p WHERE p.id=NEW.product_id AND p.store_id=NEW.store_id;
 IF NOT FOUND THEN RAISE EXCEPTION 'Product does not belong to this shop'; END IF;
 -- Derive cost inside the protected stock transaction, never from client input.
 NEW.unit_cost_usd := v_cost;
 RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION public.snapshot_stock_movement_cost() FROM PUBLIC, anon, authenticated;
CREATE TRIGGER t_stock_cost_snapshot BEFORE INSERT OR UPDATE ON public.stock_movements FOR EACH ROW EXECUTE FUNCTION public.snapshot_stock_movement_cost();
DO $$ DECLARE v_def text; v_new text; BEGIN
 SELECT pg_get_functiondef('public.gl_lines_base(date)'::regprocedure) INTO v_def;
 IF position('round(-sm.quantity*p.cost_price,2)' in v_def)=0 OR position('round(sm.quantity*p.cost_price,2)' in v_def)=0 OR position('round(abs(sm.quantity)*p.cost_price,2)' in v_def)=0 THEN RAISE EXCEPTION 'Stock accounting definition differs; migration stopped safely'; END IF;
 v_new := replace(replace(replace(v_def,'round(-sm.quantity*p.cost_price,2)','round(-sm.quantity*sm.unit_cost_usd,2)'), 'round(sm.quantity*p.cost_price,2)','round(sm.quantity*sm.unit_cost_usd,2)'), 'round(abs(sm.quantity)*p.cost_price,2)','round(abs(sm.quantity)*sm.unit_cost_usd,2)');
 EXECUTE v_new;
END $$;
DO $$ BEGIN
 IF NOT EXISTS(SELECT 1 FROM pg_publication_tables WHERE pubname='supabase_realtime' AND schemaname='public' AND tablename='product_bin_locations') THEN ALTER PUBLICATION supabase_realtime ADD TABLE public.product_bin_locations; END IF;
 IF NOT EXISTS(SELECT 1 FROM pg_publication_tables WHERE pubname='supabase_realtime' AND schemaname='public' AND tablename='owner_drawings') THEN ALTER PUBLICATION supabase_realtime ADD TABLE public.owner_drawings; END IF;
END $$;