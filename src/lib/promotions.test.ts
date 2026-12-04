import { describe, expect, it } from "vitest";
import { applyPromotions, maxRedeemable, pointsEarned, promoRunning, redeemError, type Promotion } from "./promotions";

const base: Promotion = { id: "p", name: "Promo", kind: "item_percent", product_id: null, category_id: null, value: 10, min_spend: 0, buy_qty: 1, get_qty: 1, starts_on: null, ends_on: null, days: [], active: true };
const line = (q: number, price = 1, id = "bread", cat: string | null = "bakery") => ({ product_id: id, category_id: cat, quantity: q, unit_price: price, list_price: price });
const rules = { enabled: true, spendPerPoint: 1, pointValue: 0.01, minRedeem: 50 };

describe("promotions", () => {
  it("gives 10% off a category", () => {
    expect(applyPromotions([line(2, 5)], [{ ...base, category_id: "bakery" }]).discount).toBe(1);
  });
  it("buy 2 get 1 free gives one free per three", () => {
    expect(applyPromotions([line(7, 1)], [{ ...base, kind: "bogo", buy_qty: 2, get_qty: 1 }]).discount).toBe(2);
  });
  it("spend US$20 get 5% only above the threshold", () => {
    const p = { ...base, kind: "spend_percent" as const, value: 5, min_spend: 20 };
    expect(applyPromotions([line(19, 1)], [p]).discount).toBe(0);
    expect(applyPromotions([line(20, 1)], [p]).discount).toBe(1);
  });
  it("picks the best line promo, not both", () => {
    expect(applyPromotions([line(1, 4)], [base, { ...base, kind: "item_fixed", value: 0.5 }]).discount).toBe(0.5);
  });
  it("skips lines with a changed price", () => {
    expect(applyPromotions([{ ...line(1, 4), unit_price: 3 }], [base]).discount).toBe(0);
  });
  it("respects dates and weekdays in Harare", () => {
    const fri = new Date("2026-12-04T12:00:00Z");
    expect(promoRunning({ ...base, days: [6, 7] }, fri)).toBe(false);
    expect(promoRunning({ ...base, days: [5] }, fri)).toBe(true);
    expect(promoRunning({ ...base, ends_on: "2026-12-03" }, fri)).toBe(false);
  });
});

describe("loyalty", () => {
  it("earns 1 point per US$1 spent", () => { expect(pointsEarned(12.99, rules)).toBe(12); });
  it("100 points are worth US$1 and need 50 minimum", () => {
    expect(redeemError(40, 100, 10, rules)).toBe("Redeem at least 50 points");
    expect(redeemError(100, 100, 10, rules)).toBeNull();
    expect(redeemError(120, 100, 10, rules)).toBe("Customer only has 100 points");
  });
  it("cannot redeem more than the sale", () => { expect(maxRedeemable(500, 2, rules)).toBe(200); });
});
