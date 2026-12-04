CREATE OR REPLACE FUNCTION public.subscription_locked_since()
RETURNS timestamptz LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'public' AS $$
  SELECT CASE WHEN public.subscription_state() <> 'locked' THEN NULL
    ELSE greatest(coalesce(s.trial_ends_at, '-infinity'::timestamptz),
                  coalesce((st.paid_until + coalesce(st.grace_days,0) + 1)::timestamptz, '-infinity'::timestamptz)) END
  FROM public.stores s JOIN public.settings st ON st.store_id=s.id WHERE s.id=public.current_store_id()
$$;
REVOKE EXECUTE ON FUNCTION public.subscription_locked_since() FROM public, anon;

CREATE OR REPLACE FUNCTION public.enforce_subscription()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public' AS $$
declare v_since timestamptz;
begin
  if public.subscription_state() = 'locked' then
    if not new.offline then
      raise exception 'Subscription expired. Ask the owner to renew on the Billing page.';
    end if;
    v_since := public.subscription_locked_since();
    if new.created_at is null or new.created_at > now() or new.created_at >= v_since then
      raise exception 'Subscription expired. Offline sales made after the lock cannot be uploaded; ask the owner to renew.';
    end if;
  end if;
  return new;
end $$;