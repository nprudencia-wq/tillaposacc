CREATE OR REPLACE FUNCTION public.guard_payment_type_classes() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
BEGIN
  IF auth.uid() IS NULL OR public.is_owner_admin(auth.uid()) THEN RETURN COALESCE(NEW, OLD); END IF;
  IF TG_OP = 'DELETE' THEN
    IF OLD.is_account OR OLD.is_cash THEN RAISE EXCEPTION 'Only the owner can remove cash or customer account payment types'; END IF;
    RETURN OLD;
  END IF;
  IF TG_OP = 'INSERT' AND (NEW.is_account OR NEW.is_cash) THEN RAISE EXCEPTION 'Only the owner can add cash or customer account payment types'; END IF;
  IF TG_OP = 'UPDATE' AND (NEW.is_account IS DISTINCT FROM OLD.is_account OR NEW.is_cash IS DISTINCT FROM OLD.is_cash OR NEW.code IS DISTINCT FROM OLD.code) THEN
    RAISE EXCEPTION 'Only the owner can change whether a payment type is cash or a customer account';
  END IF;
  RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION public.guard_payment_type_classes() FROM PUBLIC, anon, authenticated;
DROP TRIGGER IF EXISTS guard_payment_type_classes ON public.payment_types;
CREATE TRIGGER guard_payment_type_classes BEFORE INSERT OR UPDATE OR DELETE ON public.payment_types FOR EACH ROW EXECUTE FUNCTION public.guard_payment_type_classes();

CREATE OR REPLACE FUNCTION public.guard_promotion_owner() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
BEGIN
  IF auth.uid() IS NULL OR public.is_owner_admin(auth.uid()) THEN RETURN COALESCE(NEW, OLD); END IF;
  RAISE EXCEPTION 'Only the owner can create, change or remove promotions';
END $$;
REVOKE ALL ON FUNCTION public.guard_promotion_owner() FROM PUBLIC, anon, authenticated;
DROP TRIGGER IF EXISTS guard_promotion_owner ON public.promotions;
CREATE TRIGGER guard_promotion_owner BEFORE INSERT OR UPDATE OR DELETE ON public.promotions FOR EACH ROW EXECUTE FUNCTION public.guard_promotion_owner();