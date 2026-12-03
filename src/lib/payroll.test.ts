import { describe, expect, it } from "vitest";
import { allocatedAllowances, allowanceItems, allowanceTotal, calcPay, paye, selectedAllowance } from "./payroll";

describe("Zimbabwe payroll", () => {
  it("allocates only the allowances selected for that worker", () => {
    const items = allocatedAllowances([
      { id: "transport", name: "Transport", applicable: true, amount: "40" },
      { id: "housing", name: "Housing", applicable: true, amount: "60" },
      { id: "food", name: "Food", applicable: false, amount: "25" },
    ]);
    expect(items.map((item) => item.id)).toEqual(["transport", "housing"]);
    expect(allowanceTotal(items)).toBe(100);
    expect(calcPay({ basic: 500, allowances: allowanceTotal(items) }).gross).toBe(600);
  });
  it("keeps allocations independent between workers", () => {
    const first = allocatedAllowances([{ id: "transport", name: "Transport", applicable: true, amount: "40" }]);
    const second = allocatedAllowances([{ id: "transport", name: "Transport", applicable: false, amount: "40" }]);
    expect(allowanceTotal(first)).toBe(40);
    expect(allowanceTotal(second)).toBe(0);
  });
  it("preserves an existing lump sum until allocated individually", () => {
    expect(allowanceItems([], 75)).toEqual([{ id: "legacy", name: "General allowance", amount: 75 }]);
  });
  it("rejects duplicate and negative allocations", () => {
    const item = { id: "transport", name: "Transport", applicable: true, amount: "40" };
    expect(() => allocatedAllowances([item, item])).toThrow("only be allocated once");
    expect(() => allocatedAllowances([{ ...item, amount: "-1" }])).toThrow("valid allowance amount");
  });
  it("charges no PAYE on the first $100", () => { expect(paye(100)).toBe(0); });
  it("uses the 20% band up to $300", () => { expect(paye(300)).toBe(40); });
  it("uses the 40% band above $3,000", () => { expect(paye(4000)).toBe(1265); });
  it("deducts 4.5% NSSA before PAYE and adds 3% AIDS levy", () => {
    const p = calcPay({ basic: 500, allowances: 0 });
    expect(p.nssa_employee).toBe(22.5);
    expect(p.paye).toBe(84.38);
    expect(p.aids_levy).toBe(2.53);
    expect(p.net).toBe(390.59);
  });
  it("caps NSSA at the insurable ceiling", () => { expect(calcPay({ basic: 2000, allowances: 0 }).nssa_employee).toBe(31.5); });
  it("takes advances off net pay", () => { expect(calcPay({ basic: 100, allowances: 0, advances: 20, nssaExempt: true }).net).toBe(80); });
  it("excludes an allowance when it does not apply to the worker", () => {
    const allowances = selectedAllowance(false, "50");
    expect(allowances).toBe(0);
    expect(calcPay({ basic: 500, allowances }).gross).toBe(500);
  });
  it("includes the picked allowance in the worker's pay", () => {
    const allowances = selectedAllowance(true, "50");
    expect(allowances).toBe(50);
    expect(calcPay({ basic: 500, allowances }).gross).toBe(550);
  });
  it("rejects invalid selected allowance amounts before saving", () => {
    for (const amount of ["-1", "invalid", "Infinity"]) {
      expect(() => selectedAllowance(true, amount)).toThrow("Enter a valid allowance amount");
    }
  });
});
