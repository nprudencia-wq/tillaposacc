import { describe, expect, it } from "vitest";
import {
  completeDemoSale,
  createInitialDemoState,
  customerInterest,
  demoMetrics,
  parseDemoState,
  paymentQuote,
  productBinCard,
} from "./demo";

describe("Tilla live demo", () => {
  it("starts with seven sample grocery products and no sales", () => {
    const state = createInitialDemoState();
    expect(state.products).toHaveLength(7);
    expect(state.sales).toEqual([]);
  });

  it("requires full payment before completing a sale", () => {
    const state = createInitialDemoState();
    expect(() => completeDemoSale(state, [{ productId: "bread", quantity: 1 }], { USD: 0.5 })).toThrow("Full payment is required");
    expect(state.products.find((product) => product.id === "bread")?.stock).toBe(24);
  });

  it("accepts an exact USD and ZiG split payment and updates stock and profit", () => {
    const state = createInitialDemoState();
    const { sale, state: next } = completeDemoSale(state, [
      { productId: "bread", quantity: 1 },
      { productId: "milk", quantity: 1 },
    ], { USD: 1, ZIG: 22.51 });
    expect(sale.total).toBe(1.85);
    expect(next.products.find((product) => product.id === "bread")?.stock).toBe(23);
    expect(next.products.find((product) => product.id === "milk")?.stock).toBe(35);
    expect(demoMetrics(next).grossProfit).toBe(0.53);
    expect(productBinCard(next, "bread").at(-1)).toMatchObject({ issued: 1, balance: 23 });
  });

  it("uses the sample US$1 to R20 rate at transaction time", () => {
    const { sale } = completeDemoSale(createInitialDemoState(), [{ productId: "bread", quantity: 1 }], { ZAR: 20 });
    expect(sale.payments[0]).toMatchObject({ method: "ZAR", amount: 20, usd: 1 });
  });

  it("rejects a sale that exceeds demo stock", () => {
    expect(() => completeDemoSale(createInitialDemoState(), [{ productId: "bread", quantity: 25 }], { USD: 25 })).toThrow("only 24 left");
  });

  it("blocks a customer who is already at the credit limit", () => {
    expect(() => completeDemoSale(createInitialDemoState(), [{ productId: "bread", quantity: 1 }], { ACCOUNT: 1 }, "tinashe")).toThrow("US$0.00 credit available");
  });

  it("adds an approved account sale to the customer's balance", () => {
    const { state } = completeDemoSale(createInitialDemoState(), [{ productId: "bread", quantity: 1 }], { ACCOUNT: 1 }, "rudo");
    expect(state.customers.find((customer) => customer.id === "rudo")?.balance).toBe(13);
    expect(demoMetrics(state).drawerUsd).toBe(20);
  });

  it("shows 5% simple interest only after 30 days overdue", () => {
    expect(customerInterest(45, 38)).toBe(2.25);
    expect(customerInterest(45, 30)).toBe(0);
  });

  it("calculates the remaining split-tender amount", () => {
    expect(paymentQuote(1.85, { USD: 1, ZIG: 22.51 }).remaining).toBe(0);
  });

  it("falls back safely when saved demo data is corrupt", () => {
    expect(parseDemoState("not-json").products).toHaveLength(7);
  });
});
