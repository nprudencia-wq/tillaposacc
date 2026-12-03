export type BinMovement = {
  id: string;
  created_at: string;
  quantity: number;
  balance_after: number;
  branch_id: string | null;
  type: string;
  reference: string | null;
  note: string | null;
  user_id: string | null;
};

export function harareDay(timestamp: string) {
  return new Date(new Date(timestamp).getTime() + 2 * 60 * 60 * 1000).toISOString().slice(0, 10);
}

export function binCard(movements: BinMovement[], currentStock: number, mainBranchId: string | null, from = "", to = "") {
  if (from && to && from > to) throw new Error("End date must not be before start date");
  const ordered = movements.filter((m) => m.branch_id === null || (mainBranchId !== null && m.branch_id === mainBranchId))
    .sort((a, b) => a.created_at.localeCompare(b.created_at) || a.id.localeCompare(b.id));
  const rows = ordered.filter((m) => (!from || harareDay(m.created_at) >= from) && (!to || harareDay(m.created_at) <= to));
  const first = rows[0];
  const last = rows.at(-1);
  const future = ordered.find((m) => !from || harareDay(m.created_at) >= from);
  const preceding = ordered.filter((m) => !from || harareDay(m.created_at) < from).at(-1);
  const opening = first ? Number(first.balance_after) - Number(first.quantity)
    : future ? Number(future.balance_after) - Number(future.quantity)
    : preceding ? Number(preceding.balance_after) : currentStock;
  let expected = opening;
  const gaps = new Map<string, number>();
  for (const row of rows) {
    const difference = Number(row.balance_after) - expected - Number(row.quantity);
    if (Math.abs(difference) > 0.000001) gaps.set(row.id, difference);
    expected = Number(row.balance_after);
  }
  return {
    rows,
    gaps,
    variance: [...gaps.values()].reduce((sum, value) => sum + value, 0),
    opening,
    closing: last ? Number(last.balance_after) : opening,
    received: rows.reduce((sum, m) => sum + Math.max(0, Number(m.quantity)), 0),
    issued: rows.reduce((sum, m) => sum + Math.max(0, -Number(m.quantity)), 0),
  };
}

export function binLocation(value: string) {
  const location = value.trim();
  if (location.length > 80) throw new Error("Bin location must be 80 characters or fewer");
  return location;
}

export function movementName(type: string) {
  const names: Record<string, string> = { sale: "Sale", purchase: "Goods received", opening: "Opening stock", refund: "Customer return", return: "Return", damaged: "Damaged", expired: "Expired", adjustment: "Stock correction", transfer_in: "Transfer in", transfer_out: "Transfer out", drawing: "Owner drawing", supplier_return: "Supplier return" };
  return names[type] ?? type.replaceAll("_", " ");
}