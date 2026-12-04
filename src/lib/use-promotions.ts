import { useQuery } from "@tanstack/react-query";
import { supabase } from "@/integrations/supabase/client";
import { cached } from "@/lib/offline";
import type { Promotion } from "@/lib/promotions";

export function usePromotions() {
  return useQuery({
    queryKey: ["promotions"],
    queryFn: () => cached("promotions", async () => {
      const { data, error } = await supabase.from("promotions").select("*").order("created_at", { ascending: false });
      if (error) throw error;
      return (data ?? []).map((p) => ({ ...p, value: Number(p.value), min_spend: Number(p.min_spend) })) as Promotion[];
    }),
  });
}

/** Points per customer, from the shop's points history. */
export function useLoyaltyBalances() {
  return useQuery({
    queryKey: ["loyalty-ledger"],
    queryFn: () => cached("loyalty-balances", async () => {
      const out: Record<string, number> = {};
      for (let from = 0; ; from += 1000) {
        const { data, error } = await supabase.from("loyalty_ledger").select("customer_id, points").range(from, from + 999);
        if (error) throw error;
        for (const r of data ?? []) out[r.customer_id] = (out[r.customer_id] ?? 0) + r.points;
        if ((data ?? []).length < 1000) break;
      }
      return out;
    }),
  });
}
