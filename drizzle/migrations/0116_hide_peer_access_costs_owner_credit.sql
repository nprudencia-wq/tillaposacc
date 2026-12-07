DROP POLICY IF EXISTS "staff read permissions" ON public.user_permissions;
CREATE POLICY "staff read permissions" ON public.user_permissions FOR SELECT TO authenticated
  USING (user_id = auth.uid() OR public.can_manage_staff(auth.uid()));

REVOKE SELECT ON public.stock_movements FROM authenticated, anon;
GRANT SELECT (id, product_id, type, quantity, balance_after, reference, note, user_id, created_at, branch_id, store_id) ON public.stock_movements TO authenticated;

CREATE OR REPLACE FUNCTION public.stock_movement_costs(p_ids uuid[])
RETURNS TABLE(id uuid, unit_cost_usd numeric)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'public'
AS $$
  SELECT m.id, m.unit_cost_usd FROM public.stock_movements m
  WHERE public.can_view_accounts(auth.uid()) AND m.store_id = public.current_store_id() AND m.id = ANY(p_ids)
$$;
REVOKE EXECUTE ON FUNCTION public.stock_movement_costs(uuid[]) FROM public, anon;
GRANT EXECUTE ON FUNCTION public.stock_movement_costs(uuid[]) TO authenticated;

CREATE OR REPLACE FUNCTION public.guard_customer_credit()
 RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $function$
begin
  if auth.uid() is null then return new; end if;
  if public.is_owner_admin(auth.uid()) then return new; end if;
  if tg_op = 'INSERT' then
    new.credit_limit := 0; new.active := false;
  else
    new.credit_limit := old.credit_limit; new.active := old.active;
  end if;
  return new;
end $function$;