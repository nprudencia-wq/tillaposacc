import { describe, expect, it } from "vitest";
import { binCard, binLocation, harareDay, type BinMovement } from "./bin-card";

const movement = (id: string, date: string, quantity: number, balance: number, branch: string | null = null): BinMovement => ({ id, created_at: date, quantity, balance_after: balance, branch_id: branch, type: quantity > 0 ? "purchase" : "sale", reference: null, note: null, user_id: null });

describe("Stores bin cards", () => {
  it("shows receipts, issues and the recorded running balances", () => {
    const card = binCard([movement("a", "2026-12-01T08:00:00Z", 10, 15), movement("b", "2026-12-02T08:00:00Z", -3, 12)], 12, null);
    expect(card.opening).toBe(5); expect(card.received).toBe(10); expect(card.issued).toBe(3); expect(card.closing).toBe(12);
    expect(card.rows.map((r) => r.balance_after)).toEqual([15, 12]);
  });
  it("does not mix a secondary branch balance into the main store card", () => {
    const card = binCard([movement("a", "2026-12-01T08:00:00Z", -2, 8, "main"), movement("b", "2026-12-01T08:00:01Z", 2, 2, "branch")], 8, "main");
    expect(card.rows.map((r) => r.id)).toEqual(["a"]); expect(card.closing).toBe(8);
  });
  it("uses Harare dates at midnight", () => {
    expect(harareDay("2026-12-02T22:00:00Z")).toBe("2026-12-03");
    expect(binCard([movement("a", "2026-12-02T22:00:00Z", -1, 4)], 4, null, "2026-12-03", "2026-12-03").issued).toBe(1);
  });
  it("retains opening and closing balances for a period with no movement", () => {
    const card = binCard([movement("a", "2026-12-01T08:00:00Z", 5, 10), movement("b", "2026-12-04T08:00:00Z", -2, 8)], 8, null, "2026-12-02", "2026-12-03");
    expect(card.opening).toBe(10); expect(card.closing).toBe(10); expect(card.rows).toHaveLength(0);
  });
  it("does not turn later movements into the opening balance of an earlier empty period", () => {
    expect(binCard([movement("a", "2026-12-04T08:00:00Z", 5, 10)], 10, null, "2026-12-01", "2026-12-02").opening).toBe(5);
    expect(binCard([movement("a", "2026-12-04T08:00:00Z", 5, 10)], 10, null, "", "2026-12-02").opening).toBe(5);
  });
  it("rejects reversed dates", () => { expect(() => binCard([], 0, null, "2026-12-03", "2026-12-01")).toThrow(); });
  it("flags inconsistent recorded balances without inventing a stock movement", () => {
    const card = binCard([movement("a", "2026-12-01T08:00:00Z", 10, 10), movement("b", "2026-12-02T08:00:00Z", 10, 10)], 10, null);
    expect(card.gaps.get("b")).toBe(-10); expect(card.variance).toBe(-10); expect(card.closing).toBe(10); expect(card.rows).toHaveLength(2);
  });
  it("limits bin locations to 80 characters", () => { expect(() => binLocation("a".repeat(81))).toThrow(); expect(binLocation(" Rack A / Bin 3 ")).toBe("Rack A / Bin 3"); });
});