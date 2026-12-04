CREATE OR REPLACE FUNCTION public.guard_customer_credit()
 RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $function$
begin
  if auth.uid() is null then return new; end if;
  if public.can_manage_payment_types(auth.uid()) then
    if not public.is_owner_admin(auth.uid()) and coalesce(new.active,false) and coalesce(new.credit_limit,0) <= 0
       and (tg_op = 'INSERT' or new.active is distinct from old.active or new.credit_limit is distinct from old.credit_limit) then
      raise exception 'Only the owner can give a customer unlimited credit. Set a credit limit above zero.';
    end if;
    return new;
  end if;
  if tg_op = 'INSERT' then
    new.credit_limit := 0; new.active := false;
  else
    new.credit_limit := old.credit_limit; new.active := old.active;
  end if;
  return new;
end $function$;

CREATE OR REPLACE FUNCTION public.guard_currency_fields()
 RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $function$
begin
  if auth.uid() is not null
     and (new.zig_rate is distinct from old.zig_rate or new.rand_rate is distinct from old.rand_rate)
     and not public.can_manage_payment_types(auth.uid()) then
    raise exception 'Only owners and managers can change exchange rates';
  end if;
  return new;
end $function$;
DROP TRIGGER IF EXISTS guard_currency_fields ON public.settings;
CREATE TRIGGER guard_currency_fields BEFORE UPDATE ON public.settings FOR EACH ROW EXECUTE FUNCTION public.guard_currency_fields();

CREATE OR REPLACE FUNCTION public.guard_settlement_approval()
 RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $function$
begin
  if auth.uid() is null then return new; end if;
  if new.approved_by is distinct from (case when tg_op='UPDATE' then old.approved_by end) then
    if new.approved_by is not null and (new.approved_by <> auth.uid() or not public.is_owner_admin(auth.uid())) then
      new.approved_by := case when tg_op='UPDATE' then old.approved_by end;
      new.approved_at := case when tg_op='UPDATE' then old.approved_at end;
    end if;
  end if;
  return new;
end $function$;
DROP TRIGGER IF EXISTS guard_settlement_approval ON public.daily_settlements;
CREATE TRIGGER guard_settlement_approval BEFORE INSERT OR UPDATE ON public.daily_settlements FOR EACH ROW EXECUTE FUNCTION public.guard_settlement_approval();