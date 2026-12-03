export type StockSource = {
  path: "/sales" | "/goods-received" | "/stock" | "/drawings" | "/inventory";
  permission: "module_sales" | "module_suppliers" | "module_stock" | "module_accounting" | "module_inventory";
  label: string;
  debit: string | null;
  credit: string | null;
  posting: "document" | "movement" | "none";
};

// Accounting treatments only: never a second posting engine.
export function stockSource(type: string, quantity: number): StockSource {
  switch (type) {
    case "sale": return { path: "/sales", permission: "module_sales", label: "Sales", debit: "5000 · Cost of sales", credit: "1200 · Stock", posting: "document" };
    case "refund": case "return": return { path: "/sales", permission: "module_sales", label: "Sales & returns", debit: "1200 · Stock", credit: "5000 · Cost of sales", posting: "document" };
    case "purchase": return { path: "/goods-received", permission: "module_suppliers", label: "Goods received", debit: "1200 · Stock", credit: "2000 · Suppliers", posting: "document" };
    case "supplier_return": return { path: "/stock", permission: "module_stock", label: "Supplier returns", debit: "2000 · Suppliers", credit: "1200 · Stock", posting: "document" };
    case "drawing": return { path: "/drawings", permission: "module_accounting", label: "Owner drawings", debit: "3200 · Owner drawings", credit: "1200 · Stock", posting: "document" };
    case "transfer_in": case "transfer_out": return { path: "/stock", permission: "module_stock", label: "Branch transfers", debit: null, credit: null, posting: "none" };
    case "opening": return { path: "/inventory", permission: "module_inventory", label: "Inventory", debit: "1200 · Stock", credit: "3000 · Capital", posting: "movement" };
    case "adjustment": case "damaged": case "expired": case "stocktake": return { path: "/stock", permission: "module_stock", label: "Stock control", debit: quantity < 0 ? "5100 · Stock losses & write-offs" : "1200 · Stock", credit: quantity < 0 ? "1200 · Stock" : "5100 · Stock losses & write-offs", posting: "movement" };
    default: return { path: "/stock", permission: "module_stock", label: "Stock control", debit: null, credit: null, posting: "none" };
  }
}

export function recordedStockValue(quantity: number, unitCost: number | null) {
  return unitCost === null ? null : Math.round((Math.abs(quantity) * unitCost + Number.EPSILON) * 100) / 100;
}