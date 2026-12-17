CREATE OR REPLACE FUNCTION public.guard_float_limit_settings()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public' AS $$
BEGIN
  IF auth.uid() IS NOT NULL AND NOT public.can_manage_staff(auth.uid()) AND (
    NEW.max_opening_float_usd IS DISTINCT FROM OLD.max_opening_float_usd OR
    NEW.max_opening_float_zig IS DISTINCT FROM OLD.max_opening_float_zig OR
    NEW.max_opening_float_zar IS DISTINCT FROM OLD.max_opening_float_zar) THEN
    RAISE EXCEPTION 'Only an owner, administrator or manager can change opening cash limits';
  END IF;
  RETURN NEW;
END $$;
REVOKE EXECUTE ON FUNCTION public.guard_float_limit_settings() FROM PUBLIC, anon, authenticated;
DROP TRIGGER IF EXISTS guard_float_limit_settings ON public.settings;
CREATE TRIGGER guard_float_limit_settings BEFORE UPDATE ON public.settings
  FOR EACH ROW EXECUTE FUNCTION public.guard_float_limit_settings();

CREATE OR REPLACE FUNCTION public.can_manage_staff(_user_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'public' AS $$
  select public.is_staff(_user_id)
    and exists (select 1 from user_roles where user_id=_user_id and role in ('admin','owner','manager'))
    and (auth.uid() is null or _user_id = auth.uid()
         or exists (select 1 from store_memberships m where m.user_id=_user_id and m.store_id=public.current_store_id()))
$$;
DO $$ BEGIN
  IF EXISTS (select 1 from pg_policies where schemaname='public' and roles && array['public','anon']::name[]
             and concat(qual,' ',with_check) ~ 'can_manage_staff\(') THEN
    RAISE EXCEPTION 'a policy that calls can_manage_staff still applies to anon';
  END IF;
END $$;
REVOKE EXECUTE ON FUNCTION public.can_manage_staff(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.can_manage_staff(uuid) TO authenticated, service_role, tilla_store_operations;