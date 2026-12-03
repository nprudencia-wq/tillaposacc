import { describe, expect, it } from "vitest";
import { recordedStockValue, stockSource } from "./stock-integration";

describe("Stores stock and accounting integration", () => {
  it("leaves goods received accounting with its document", () => {
    expect(stockSource("purchase", 5)).toMatchObject({ path: "/goods-received", debit: "1200 · Stock", credit: "2000 · Suppliers", posting: "document" });
  });
  it("leaves sale cost accounting with the sale", () => {
    expect(stockSource("sale", -2)).toMatchObject({ path: "/sales", debit: "5000 · Cost of sales", credit: "1200 · Stock", posting: "document" });
  });
  it("reverses cost of sales for customer returns", () => {
    expect(stockSource("refund", 2)).toMatchObject({ debit: "1200 · Stock", credit: "5000 · Cost of sales", posting: "document" });
  });
  it("reduces supplier liability and stock for supplier returns", () => {
    expect(stockSource("supplier_return", -2)).toMatchObject({ debit: "2000 · Suppliers", credit: "1200 · Stock", posting: "document" });
  });
  it("recognises opening stock against capital", () => {
    expect(stockSource("opening", 10)).toMatchObject({ debit: "1200 · Stock", credit: "3000 · Capital", posting: "movement" });
  });
  it("posts damage and expiry as stock losses", () => {
    for (const type of ["damaged", "expired"]) expect(stockSource(type, -2)).toMatchObject({ debit: "5100 · Stock losses & write-offs", credit: "1200 · Stock", posting: "movement" });
  });
  it("treats goods drawings as equity, never a sale or expense", () => {
    expect(stockSource("drawing", -1)).toMatchObject({ path: "/drawings", debit: "3200 · Owner drawings", credit: "1200 · Stock", posting: "document" });
  });
  it("does not post branch transfers as income or expenses", () => {
    for (const type of ["transfer_in", "transfer_out"]) expect(stockSource(type, 4)).toMatchObject({ debit: null, credit: null, posting: "none" });
  });
  it("recognises shortages as stock loss and surpluses as the reverse", () => {
    expect(stockSource("stocktake", -3)).toMatchObject({ debit: "5100 · Stock losses & write-offs", credit: "1200 · Stock", posting: "movement" });
    expect(stockSource("adjustment", 3)).toMatchObject({ debit: "1200 · Stock", credit: "5100 · Stock losses & write-offs", posting: "movement" });
  });
  it("uses recorded cost without using a later catalog price", () => {
    expect(recordedStockValue(-3, 1.25)).toBe(3.75);
    expect(recordedStockValue(2, null)).toBeNull();
    expect(recordedStockValue(3, 0)).toBe(0);
  });
});