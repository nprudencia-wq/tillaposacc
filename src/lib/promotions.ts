/** Mirror of the database promo_discount(): the server recalculates and is authoritative. */
export type PromoKind = "item_percent" | "item_fixed" | "bogo" | "spend_percent" | "spend_fixed";
export type Promotion = {
  id: string; name: string; kind: PromoKind; product_id: string | null; category_id: string | null;
  value: number; min_spend: number; buy_qty: number; get_qty: number;
  starts_on: string | null; ends_on: string | null; days: number[]; active: boolean;
};
export type PromoLine = { product_id: string; category_id: string | null; quantity: number; unit_price: number; list_price: number };

const r2 = (n: number) => Math.round(n * 100) / 100;

/** Harare date (YYYY-MM-DD) and ISO weekday (1 = Monday). */
export function harareDay(now = new Date()) {
  const h = new Date(now.getTime() + 2 * 3600_000);
  const date = h.toISOString().slice(0, 10);
  const dow = h.getUTCDay() === 0 ? 7 : h.getUTCDay();
  return { date, dow };
}

export function promoRunning(p: Promotion, now = new Date()) {
  const { date, dow } = harareDay(now);
  return p.active && (!p.starts_on || p.starts_on <= date) && (!p.ends_on || p.ends_on >= date) && (!p.days?.length || p.days.includes(dow));
}

export function lineDiscount(p: Promotion, l: PromoLine) {
  const v = Number(p.value);
  if (p.kind === "item_percent") return r2(l.unit_price * l.quantity * v / 100);
  if (p.kind === "item_fixed") return r2(Math.min(v, l.unit_price) * l.quantity);
  if (p.kind === "bogo") return r2(Math.floor(l.quantity / (p.buy_qty + p.get_qty)) * p.get_qty * l.unit_price);
  return 0;
}

export function applyPromotions(lines: PromoLine[], promos: Promotion[], now = new Date()) {
  const live = promos.filter((p) => promoRunning(p, now));
  let subtotal = 0, lineTotal = 0;
  const names: string[] = [];
  const perLine: Record<string, { amount: number; name: string }> = {};
  for (const l of lines) {
    subtotal += r2(l.unit_price * l.quantity);
    if (l.unit_price !== l.list_price) continue;
    let best = 0, bestName = "";
    for (const p of live) {
      if (!["item_percent", "item_fixed", "bogo"].includes(p.kind)) continue;
      if (p.product_id && p.product_id !== l.product_id) continue;
      if (p.category_id && p.category_id !== l.category_id) continue;
      const d = lineDiscount(p, l);
      if (d > best) { best = d; bestName = p.name; }
    }
    if (best > 0) { lineTotal += best; perLine[l.product_id] = { amount: best, name: bestName }; if (!names.includes(bestName)) names.push(bestName); }
  }
  subtotal = r2(subtotal);
  const base = r2(subtotal - lineTotal);
  let order = 0, orderName = "";
  for (const p of live) {
    if (p.kind !== "spend_percent" && p.kind !== "spend_fixed") continue;
    if (base < Number(p.min_spend)) continue;
    const d = p.kind === "spend_percent" ? r2(base * Number(p.value) / 100) : r2(Math.min(Number(p.value), base));
    if (d > order) { order = d; orderName = p.name; }
  }
  if (orderName) names.push(orderName);
  return { subtotal, discount: r2(Math.min(subtotal, lineTotal + order)), orderDiscount: order, orderName, perLine, names };
}

export type LoyaltyRules = { enabled: boolean; spendPerPoint: number; pointValue: number; minRedeem: number };

export function pointsEarned(totalUsd: number, rules: LoyaltyRules) {
  return rules.enabled && rules.spendPerPoint > 0 ? Math.floor(totalUsd / rules.spendPerPoint + 1e-9) : 0;
}

/** Most points usable on a sale: within balance and never more than the amount left to pay. */
export function maxRedeemable(balance: number, payableUsd: number, rules: LoyaltyRules) {
  if (!rules.enabled || balance < rules.minRedeem) return 0;
  return Math.max(0, Math.min(balance, Math.floor(payableUsd / rules.pointValue + 1e-9)));
}

export function redeemError(points: number, balance: number, payableUsd: number, rules: LoyaltyRules) {
  if (!points) return null;
  if (!rules.enabled) return "Loyalty points are switched off";
  if (points < rules.minRedeem) return `Redeem at least ${rules.minRedeem} points`;
  if (points > balance) return `Customer only has ${balance} points`;
  if (r2(points * rules.pointValue) > payableUsd + 0.005) return "Points are worth more than the sale";
  return null;
}

export const PROMO_KIND_LABEL: Record<PromoKind, string> = {
  item_percent: "% off items", item_fixed: "$ off each item", bogo: "Buy X get Y free", spend_percent: "Spend & get % off", spend_fixed: "Spend & get $ off",
};
