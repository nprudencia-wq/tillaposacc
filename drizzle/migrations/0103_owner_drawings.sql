ALTER TABLE public.stock_movements DROP CONSTRAINT stock_movements_type_check;
ALTER TABLE public.stock_movements ADD CONSTRAINT stock_movements_type_check CHECK (type = ANY (ARRAY['opening','sale','purchase','adjustment','damaged','expired','return','refund','transfer_out','transfer_in','supplier_return','stocktake','drawing']));

CREATE TABLE public.owner_drawings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  store_id uuid NOT NULL REFERENCES public.stores(id) DEFAULT public.current_store_id(),
  kind text NOT NULL CHECK (kind IN ('cash','goods')),
  currency text NOT NULL DEFAULT 'USD',
  original_amount numeric NOT NULL DEFAULT 0,
  exchange_rate numeric NOT NULL DEFAULT 1,
  value_usd numeric NOT NULL,
  items jsonb NOT NULL DEFAULT '[]'::jsonb,
  note text NOT NULL DEFAULT '',
  shift_id uuid REFERENCES public.cashier_shifts(id),
  journal_number text,
  taken_by uuid NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);
GRANT SELECT ON public.owner_drawings TO authenticated;
GRANT ALL ON public.owner_drawings TO service_role;
ALTER TABLE public.owner_drawings ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Owners view own shop drawings" ON public.owner_drawings FOR SELECT TO authenticated
  USING (store_id = public.current_store_id() AND public.is_owner_admin(auth.uid()));

CREATE OR REPLACE FUNCTION public.record_drawing(p_kind text, p_currency text, p_amount numeric, p_items jsonb, p_note text)
RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public' AS $$
DECLARE v_store uuid := public.current_store_id(); v_rate numeric := 1; v_usd numeric := 0; v_shift uuid;
  v_items jsonb := '[]'::jsonb; it jsonb; v_p record; v_qty numeric; v_bal numeric; v_jid uuid; v_no text;
BEGIN
  IF NOT public.is_owner_admin(auth.uid()) THEN RAISE EXCEPTION 'Only the owner can record drawings'; END IF;
  IF p_kind = 'cash' THEN
    IF p_currency NOT IN ('USD','ZiG','ZAR') THEN RAISE EXCEPTION 'Bad currency'; END IF;
    IF coalesce(p_amount,0) <= 0 THEN RAISE EXCEPTION 'Amount must be more than zero'; END IF;
    SELECT CASE p_currency WHEN 'ZiG' THEN zig_rate WHEN 'ZAR' THEN rand_rate ELSE 1 END INTO v_rate FROM settings WHERE store_id = v_store LIMIT 1;
    IF coalesce(v_rate,0) <= 0 THEN RAISE EXCEPTION 'Set the % rate first', p_currency; END IF;
    v_usd := round(p_amount / v_rate, 2);
    SELECT id INTO v_shift FROM cashier_shifts WHERE cashier_id = auth.uid() AND status = 'open' AND store_id = v_store LIMIT 1;
    IF v_shift IS NOT NULL THEN
      INSERT INTO shift_cash_movements (shift_id, type, currency, amount, reason, user_id, store_id)
      VALUES (v_shift, 'paid_out', p_currency, round(p_amount,2), 'Owner drawing' || coalesce(': '||nullif(trim(p_note),''),''), auth.uid(), v_store);
    END IF;
  ELSIF p_kind = 'goods' THEN
    IF jsonb_typeof(p_items) <> 'array' OR jsonb_array_length(p_items) = 0 THEN RAISE EXCEPTION 'Add at least one product'; END IF;
    FOR it IN SELECT * FROM jsonb_array_elements(p_items) LOOP
      v_qty := (it->>'quantity')::numeric;
      IF v_qty IS NULL OR v_qty <= 0 THEN RAISE EXCEPTION 'Quantities must be more than zero'; END IF;
      SELECT id, name, cost_price INTO v_p FROM products WHERE id = (it->>'product_id')::uuid AND store_id = v_store FOR UPDATE;
      IF NOT FOUND THEN RAISE EXCEPTION 'Product not found'; END IF;
      UPDATE products SET stock = stock - v_qty WHERE id = v_p.id RETURNING stock INTO v_bal;
      INSERT INTO stock_movements(product_id, type, quantity, balance_after, note, user_id, store_id)
      VALUES (v_p.id, 'drawing', -v_qty, v_bal, 'Owner drawing' || coalesce(': '||nullif(trim(p_note),''),''), auth.uid(), v_store);
      v_usd := v_usd + round(v_qty * v_p.cost_price, 2);
      v_items := v_items || jsonb_build_array(jsonb_build_object('product_id', v_p.id, 'name', v_p.name, 'quantity', v_qty, 'unit_cost', v_p.cost_price));
    END LOOP;
    IF v_usd <= 0 THEN RAISE EXCEPTION 'These products have no cost price'; END IF;
  ELSE RAISE EXCEPTION 'Choose cash or goods'; END IF;

  INSERT INTO journal_entries(entry_date, memo, posted_by, store_id)
  VALUES (current_date, 'Owner drawing (' || p_kind || ')' || coalesce(': '||nullif(trim(p_note),''),''), auth.uid(), v_store)
  RETURNING id, journal_number INTO v_jid, v_no;
  INSERT INTO journal_lines(entry_id, account_code, debit, credit, store_id) VALUES
    (v_jid, '3200', v_usd, 0, v_store),
    (v_jid, CASE WHEN p_kind = 'cash' THEN '1000' ELSE '1200' END, 0, v_usd, v_store);

  INSERT INTO owner_drawings(store_id, kind, currency, original_amount, exchange_rate, value_usd, items, note, shift_id, journal_number, taken_by)
  VALUES (v_store, p_kind, CASE WHEN p_kind='cash' THEN p_currency ELSE 'USD' END, CASE WHEN p_kind='cash' THEN round(p_amount,2) ELSE v_usd END,
    v_rate, v_usd, v_items, coalesce(trim(p_note),''), v_shift, v_no, auth.uid());
  RETURN v_no;
END $$;
REVOKE EXECUTE ON FUNCTION public.record_drawing(text,text,numeric,jsonb,text) FROM public, anon;
GRANT EXECUTE ON FUNCTION public.record_drawing(text,text,numeric,jsonb,text) TO authenticated;