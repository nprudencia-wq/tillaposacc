import { describe, expect, it, vi } from "vitest";
import { priceOverrideError, submitCheckout } from "./checkout";

describe("Checkout confirmation", () => {
  it("does not accept or queue a server-rejected sale", async () => {
    const saveOffline = vi.fn();
    await expect(submitCheckout({ online: true, changedPrices: true, submit: async () => { throw new Error("Price override permission required"); }, saveOffline, networkError: () => false })).rejects.toThrow("Price override permission required");
    expect(saveOffline).not.toHaveBeenCalled();
  });
  it("waits for server acceptance before returning a completed online sale", async () => {
    let confirm: ((value: string) => void) | undefined;
    const submit = () => new Promise<string>((resolve) => { confirm = resolve; });
    const finish = vi.fn();
    const result = submitCheckout({ online: true, changedPrices: false, submit, saveOffline: vi.fn(), networkError: () => false }).then(finish);
    await Promise.resolve();
    expect(finish).not.toHaveBeenCalled();
    if (!confirm) throw new Error("Missing confirmation callback");
    confirm("TXN-123"); await result;
    expect(finish).toHaveBeenCalledWith("TXN-123");
  });
  it("allows normal fully paid sales to fall back on a lost connection", async () => {
    const saveOffline = vi.fn().mockResolvedValue(undefined);
    expect(await submitCheckout({ online: true, changedPrices: false, submit: async () => { throw new Error("Failed to fetch"); }, saveOffline, networkError: () => true })).toBeNull();
    expect(saveOffline).toHaveBeenCalledOnce();
  });
  it("does not queue changed prices if online validation times out", async () => {
    const saveOffline = vi.fn();
    await expect(submitCheckout({ online: true, changedPrices: true, submit: async () => { throw new Error("Network request timed out"); }, saveOffline, networkError: () => true })).rejects.toThrow("timed out");
    expect(saveOffline).not.toHaveBeenCalled();
  });
  it("blocks a changed $1.00 price below $1.50 cost", () => expect(priceOverrideError(1, 2, 1.5, true, true)).toBe("A changed price cannot be below the cost price"));
  it("blocks changed prices while offline", () => expect(priceOverrideError(1.5, 2, 1, true, false)).toBe("Changed prices need the internet"));
  it("blocks price changes without permission", () => expect(priceOverrideError(1.5, 2, 1, false, true)).toBe("Price override permission required"));
  it("does not prohibit normal catalog prices below cost", () => expect(priceOverrideError(1, 1, 1.5, false, false)).toBeNull());
});