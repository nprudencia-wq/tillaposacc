ALTER TABLE public.settings
  ADD COLUMN IF NOT EXISTS max_opening_float_usd numeric NOT NULL DEFAULT 100,
  ADD COLUMN IF NOT EXISTS max_opening_float_zig numeric NOT NULL DEFAULT 3000,
  ADD COLUMN IF NOT EXISTS max_opening_float_zar numeric NOT NULL DEFAULT 2000;

CREATE OR REPLACE FUNCTION public.check_opening_float(p_usd numeric, p_zig numeric, p_zar numeric)
RETURNS void LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO 'public' AS $$
DECLARE s record;
BEGIN
  IF least(coalesce(p_usd,0), coalesce(p_zig,0), coalesce(p_zar,0)) < 0 THEN RAISE EXCEPTION 'Float cannot be negative'; END IF;
  IF public.can_manage_staff(auth.uid()) THEN RETURN; END IF;
  SELECT max_opening_float_usd u, max_opening_float_zig z, max_opening_float_zar r INTO s
    FROM settings WHERE store_id = public.current_store_id() LIMIT 1;
  IF coalesce(p_usd,0) > coalesce(s.u,100) OR coalesce(p_zig,0) > coalesce(s.z,3000) OR coalesce(p_zar,0) > coalesce(s.r,2000) THEN
    RAISE EXCEPTION 'Opening float is above the shop limit. Ask a manager to open this shift.';
  END IF;
END $$;
REVOKE EXECUTE ON FUNCTION public.check_opening_float(numeric,numeric,numeric) FROM public, anon;
GRANT EXECUTE ON FUNCTION public.check_opening_float(numeric,numeric,numeric) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.open_shift(p_float_usd numeric, p_float_zig numeric)
 RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $function$
declare v record;
begin
  if not public.is_staff(auth.uid()) then raise exception 'Not authorised'; end if;
  perform public.check_opening_float(p_float_usd, p_float_zig, 0);
  if exists (select 1 from cashier_shifts where cashier_id = auth.uid() and status = 'open') then raise exception 'You already have an open shift'; end if;
  insert into cashier_shifts (cashier_id, opening_float_usd, opening_float_zig)
  values (auth.uid(), coalesce(p_float_usd,0), coalesce(p_float_zig,0)) returning * into v;
  return to_jsonb(v);
end $function$;

CREATE OR REPLACE FUNCTION public.open_shift_three(p_float_usd numeric, p_float_zig numeric, p_float_zar numeric)
 RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $function$ DECLARE r jsonb; BEGIN IF p_float_zar IS NULL OR p_float_zar<0 THEN RAISE EXCEPTION 'Invalid Rand float'; END IF; PERFORM public.check_opening_float(p_float_usd,p_float_zig,p_float_zar); r:=public.open_shift(p_float_usd,p_float_zig); UPDATE public.cashier_shifts SET opening_float_zar=p_float_zar WHERE id=(r->>'id')::uuid AND store_id=public.current_store_id(); RETURN r||jsonb_build_object('opening_float_zar',p_float_zar); END $function$;

CREATE OR REPLACE FUNCTION public.open_offline_shift(p_id uuid, p_opened_at timestamp with time zone, p_float_usd numeric, p_float_zig numeric, p_float_zar numeric)
 RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $function$
DECLARE v record;
BEGIN
  IF NOT public.is_staff(auth.uid()) OR public.current_store_id() IS NULL THEN RAISE EXCEPTION 'Not authorised'; END IF;
  IF p_id IS NULL THEN RAISE EXCEPTION 'Missing shift reference'; END IF;
  SELECT * INTO v FROM cashier_shifts WHERE id = p_id;
  IF found THEN
    IF v.cashier_id <> auth.uid() OR v.store_id IS DISTINCT FROM public.current_store_id() THEN RAISE EXCEPTION 'Shift belongs to someone else'; END IF;
    RETURN to_jsonb(v) || jsonb_build_object('duplicate', true);
  END IF;
  PERFORM public.check_opening_float(p_float_usd, p_float_zig, p_float_zar);
  SELECT * INTO v FROM cashier_shifts WHERE cashier_id = auth.uid() AND status = 'open' AND store_id = public.current_store_id();
  IF found THEN RETURN to_jsonb(v) || jsonb_build_object('merged', true); END IF;
  INSERT INTO cashier_shifts (id, cashier_id, store_id, opened_at, opening_float_usd, opening_float_zig, opening_float_zar)
  VALUES (p_id, auth.uid(), public.current_store_id(),
          least(greatest(coalesce(p_opened_at, now()), now() - interval '7 days'), now()),
          coalesce(p_float_usd,0), coalesce(p_float_zig,0), coalesce(p_float_zar,0))
  RETURNING * INTO v;
  RETURN to_jsonb(v);
END $function$;