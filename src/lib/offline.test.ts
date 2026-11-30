import { beforeEach, describe, expect, it, vi } from "vitest";
const mocks = vi.hoisted(() => ({ storage: new Map<string, unknown>(), fail: false, rpc: vi.fn() }));
vi.mock("@/lib/local-db", () => ({
  idbGet: async (k: string) => mocks.storage.get(k),
  idbSet: async (k: string, v: unknown) => { if (mocks.fail) throw new Error("Storage full"); mocks.storage.set(k, structuredClone(v)); },
  idbSetMany: async (entries: [string, unknown][]) => { if (mocks.fail) throw new Error("Storage full"); entries.forEach(([k, v]) => mocks.storage.set(k, structuredClone(v))); },
}));
vi.mock("@/integrations/supabase/client", () => ({ supabase: { rpc: mocks.rpc, from: () => ({ select: () => ({ eq: () => ({ single: async () => ({ data: {}, error: null }) }) }) }) } }));
vi.mock("@/lib/offline-credit", () => ({ creditSnapshot: async () => undefined, pendingRepayments: async () => [], syncRepayments: async () => true }));
vi.mock("@/lib/settlement-queue", () => ({ readPendingSettlements: async () => [], syncSettlements: async () => true }));
import { cached, deviceSales, enqueueSale, readQueue, setOfflineScope, stockAfterQueue, syncQueue, openLocalShift, closeShiftOffline, readPendingClose, saveConfirmedSale, type QueuedSale } from "./offline";
import { setInternetAvailable } from "./connectivity";
const scope = { storeId: "shop", userId: "cashier" };
const sale: QueuedSale = { client_ref: "sale-1", sold_at: "2026-11-07T13:00:00Z", shift_id: "shift", currency: "USD", discount: 0, items: [{ product_id: "bread", quantity: 2 }], payments: [{ method: "cash", currency: "USD", amount: 2 }], total: 2 };
beforeEach(() => { mocks.storage.clear(); mocks.fail = false; mocks.rpc.mockReset(); localStorage.clear(); setOfflineScope(null); });
describe("Durable disconnected sales", () => {
  it("keeps confirmed online sales in device history without uploading them again", async () => {
    setOfflineScope(scope);
    await saveConfirmedSale(sale);
    expect(readQueue()).toEqual([]);
    expect((await deviceSales()).map((s) => s.client_ref)).toEqual(["sale-1"]);
    mocks.rpc.mockResolvedValue({ error: null });
    await syncQueue();
    expect(mocks.rpc).not.toHaveBeenCalled();
  });
  it("does not mark a shift locally closed when a sale is already rejected", async () => {
    setOfflineScope(scope); await enqueueSale(sale);
    mocks.rpc.mockResolvedValue({ error: { message: "A changed price cannot be below the cost price" } });
    await syncQueue();
    await expect(closeShiftOffline("shift", { usd: 2, zig: 0, zar: 0, notes: "" })).rejects.toThrow("Resolve rejected sale sale-1");
    expect(await readPendingClose()).toBeNull();
    expect(readQueue()[0]?.error).toBe("A changed price cannot be below the cost price");
  });
  it("uploads another shift's sale even when an older closing shift has a rejected sale", async () => {
    setOfflineScope(scope); await enqueueSale(sale);
    await closeShiftOffline("shift", { usd: 2, zig: 0, zar: 0, notes: "" });
    await enqueueSale({ ...sale, client_ref: "sale-2", shift_id: "later-shift" });
    mocks.rpc.mockResolvedValueOnce({ error: { message: "Rejected" } }).mockResolvedValueOnce({ error: null });
    expect(await syncQueue()).toEqual({ synced: 1, failed: 1 });
    expect(mocks.rpc.mock.calls.map((c) => c[1].p_client_ref)).toEqual(["sale-1", "sale-2"]);
    expect(readQueue().map((s) => s.client_ref)).toEqual(["sale-1"]);
    expect((await readPendingClose())?.shift_id).toBe("shift");
  });
  it("retains uploaded device sales across reload for offline reports without crossing cashiers", async () => {
    setOfflineScope(scope); await enqueueSale(sale);
    mocks.rpc.mockResolvedValue({ error: null }); await syncQueue();
    expect(readQueue()).toHaveLength(0);
    setOfflineScope(null); setOfflineScope(scope);
    expect((await deviceSales()).map((s) => s.client_ref)).toEqual(["sale-1"]);
    setOfflineScope({ ...scope, userId: "someone-else" });
    expect(await deviceSales()).toEqual([]);
  });
  it("allows a manual sync to finish a slow upload without losing the sale", async () => {
    setOfflineScope(scope); await enqueueSale(sale);
    vi.useFakeTimers();
    try {
      mocks.rpc.mockImplementation(() => new Promise((resolve) => setTimeout(() => resolve({ error: null }), 8000)));
      const result = syncQueue(20000);
      await vi.advanceTimersByTimeAsync(8000);
      expect(await result).toEqual({ synced: 1, failed: 0 });
      expect(readQueue()).toHaveLength(0);
      expect(mocks.rpc).toHaveBeenCalledTimes(1);
    } finally { vi.useRealTimers(); }
  });
  it("rejects short-paid sales before storing a queue or receipt", async () => {
    setOfflineScope(scope);
    await expect(enqueueSale({ ...sale, payments: [{ method: "cash", currency: "USD", amount: 1.99 }] })).rejects.toThrow("Take full payment");
    expect(readQueue()).toHaveLength(0);
    expect(mocks.storage.has("tilla-offline-queue:shop:cashier")).toBe(false);
    expect(mocks.storage.has("tilla-local-receipts:shop:cashier")).toBe(false);
  });
  it("rejects negative and non-finite tender amounts", async () => {
    setOfflineScope(scope);
    for (const amount of [-1, NaN, Infinity]) {
      await expect(enqueueSale({ ...sale, payments: [{ method: "cash", currency: "USD", amount }] })).rejects.toThrow("Invalid payment");
    }
    expect(readQueue()).toHaveLength(0);
  });
  it("does not cache a late response after switching cashier", async () => {
    setInternetAvailable(true);
    setOfflineScope(scope);
    await expect(cached("settings", async () => {
      setOfflineScope({ storeId: "other-shop", userId: "other-cashier" });
      return { store_id: "shop" };
    })).rejects.toThrow("Cashier changed");
    expect(mocks.storage.has("tilla-cache:settings:shop:cashier")).toBe(false);
  });
  it("restores queued sales and deducted quantities after reload", async () => {
    setOfflineScope(scope); await enqueueSale(sale);
    setOfflineScope(null); setOfflineScope(scope);
    await enqueueSale({ ...sale, client_ref: "sale-2", items: [{ product_id: "bread", quantity: 1 }] });
    expect(readQueue()).toHaveLength(2);
    expect(stockAfterQueue([{ id: "bread", stock: 5 }])[0]?.stock).toBe(2);
  });
  it("does not accept a sale when durable storage fails", async () => {
    setOfflineScope(scope); await enqueueSale(sale); mocks.fail = true;
    await expect(enqueueSale({ ...sale, client_ref: "lost" })).rejects.toThrow("Storage full");
    expect(readQueue().map((s) => s.client_ref)).toEqual(["sale-1"]);
  });
  it("retries the same reference and never removes a rejected upload", async () => {
    setOfflineScope(scope); await enqueueSale(sale);
    mocks.rpc.mockResolvedValueOnce({ error: { message: "Rejected" } });
    await syncQueue(); expect(readQueue()[0]?.error).toBe("Rejected");
    mocks.rpc.mockResolvedValueOnce({ error: null });
    await syncQueue(); expect(readQueue()).toHaveLength(0);
    expect(mocks.rpc.mock.calls.map((c) => c[1].p_client_ref)).toEqual(["sale-1", "sale-1"]);
  });
  it("uploads later sales despite a rejected sale and retains the rejection across reload", async () => {
    setOfflineScope(scope);
    await enqueueSale(sale);
    await enqueueSale({ ...sale, client_ref: "sale-2" });
    mocks.rpc.mockResolvedValueOnce({ error: { message: "Product not found" } }).mockResolvedValueOnce({ error: null });
    expect(await syncQueue()).toEqual({ synced: 1, failed: 1 });
    expect(mocks.rpc.mock.calls.map((c) => c[1].p_client_ref)).toEqual(["sale-1", "sale-2"]);
    setOfflineScope(null); setOfflineScope(scope);
    await enqueueSale({ ...sale, client_ref: "sale-3" });
    expect(readQueue().map((s) => [s.client_ref, s.error])).toEqual([["sale-1", "Product not found"], ["sale-3", undefined]]);
    mocks.rpc.mockResolvedValueOnce({ error: { message: "Product not found" } }).mockResolvedValueOnce({ error: null });
    expect(await syncQueue()).toEqual({ synced: 1, failed: 1 });
    expect(readQueue().map((s) => s.client_ref)).toEqual(["sale-1"]);
  });
  it("stops on network failure without removing or attempting later sales", async () => {
    setOfflineScope(scope);
    await enqueueSale(sale);
    await enqueueSale({ ...sale, client_ref: "sale-2" });
    mocks.rpc.mockResolvedValueOnce({ error: { message: "Failed to fetch" } });
    expect(await syncQueue()).toEqual({ synced: 0, failed: 0 });
    expect(mocks.rpc).toHaveBeenCalledTimes(1);
    expect(readQueue().map((s) => s.client_ref)).toEqual(["sale-1", "sale-2"]);
  });
  it("uploads later closed-shift sales but holds the closing count until the rejected sale succeeds", async () => {
    setOfflineScope(scope);
    await enqueueSale(sale);
    await enqueueSale({ ...sale, client_ref: "sale-2" });
    await closeShiftOffline(sale.shift_id, { usd: 4, zig: 0, zar: 0, notes: "" });
    mocks.rpc.mockResolvedValueOnce({ error: { message: "Product not found" } }).mockResolvedValueOnce({ error: null });
    await syncQueue();
    expect(mocks.rpc.mock.calls.map((c) => c[1].p_client_ref)).toEqual(["sale-1", "sale-2"]);
    expect(readQueue().map((s) => s.client_ref)).toEqual(["sale-1"]);
    expect(await readPendingClose()).not.toBeNull();
    mocks.rpc.mockReset(); mocks.rpc.mockResolvedValue({ error: null });
    await syncQueue();
    expect(mocks.rpc.mock.calls.map((c) => c[0])).toEqual(["complete_offline_sale_v2", "close_offline_shift"]);
    expect(readQueue()).toHaveLength(0);
    expect(await readPendingClose()).toBeNull();
  });
  it("uploads an offline shift opening, sales and closing count in that order", async () => {
    setOfflineScope(scope);
    const shift = await openLocalShift({ usd: 10, zig: 0, zar: 20 });
    await enqueueSale({ ...sale, shift_id: shift.id });
    await closeShiftOffline(shift.id, { usd: 12, zig: 0, zar: 20, notes: "Closed without internet" });
    mocks.rpc.mockResolvedValue({ error: null });
    await syncQueue();
    expect(mocks.rpc.mock.calls.map((c) => c[0])).toEqual(["open_offline_shift", "complete_offline_sale_v2", "close_offline_shift"]);
    expect(mocks.rpc.mock.calls[2]?.[1]).toMatchObject({ p_actual_usd: 12, p_actual_zar: 20 });
    expect(await readPendingClose()).toBeNull();
  });
});