import { describe, expect, it } from "vitest";
import { HEARTBEAT_INTERVAL_MS, REGISTER_IDS, SYNC_INTERVAL_MS, isRegisterId, canResumeTill } from "./register";
import { redactError } from "./register-events";
describe("five-register setup", () => {
  it("allows only REG-01 to REG-05", () => { expect(REGISTER_IDS).toEqual(["REG-01", "REG-02", "REG-03", "REG-04", "REG-05"]); expect(isRegisterId("REG-06")).toBe(false); });
  it("syncs every 5 seconds and sends heartbeat every 5 minutes", () => { expect(SYNC_INTERVAL_MS).toBe(5000); expect(HEARTBEAT_INTERVAL_MS).toBe(300000); });
  it("removes credentials from error reports", () => { expect(redactError("Bearer abc.def https://x.test/a")).toBe("Bearer [redacted] [address]"); });
});

describe("cashier returns to an open till", () => {
  const shift = { cashier_id: "cashier-1", store_id: "shop-1", status: "open", device_name: "REG-03" };
  it("bypasses selection for the cashier's open shift", () => {
    expect(canResumeTill(shift, "cashier-1", "shop-1")).toBe(true);
  });
  it("stops bypassing when that shift ends", () => {
    expect(canResumeTill({ ...shift, status: "closed" }, "cashier-1", "shop-1")).toBe(false);
    expect(canResumeTill(null, "cashier-1", "shop-1")).toBe(false);
  });
  it("cannot resume another cashier or store's shift", () => {
    expect(canResumeTill(shift, "cashier-2", "shop-1")).toBe(false);
    expect(canResumeTill(shift, "cashier-1", "shop-2")).toBe(false);
  });
  it("also resumes a scoped offline shift without a server store column", () => {
    expect(canResumeTill({ cashier_id: "cashier-1", status: "open", device_name: "REG-03" }, "cashier-1", "shop-1")).toBe(true);
  });
});

import { pickDefaultRegister as pick, slotFree as free } from "./register";
describe("register release after shift", () => {
  const slot = (id: string, assigned_here: boolean, in_use: boolean) => ({ register_id: id, assigned_here, in_use, last_seen: null });
  it("a register whose shift has closed can be picked by another device", () => {
    expect(free(slot("REG-01", false, false))).toBe(true);
  });
  it("a register with an open shift on another device cannot be picked", () => {
    expect(free(slot("REG-01", false, true))).toBe(false);
    expect(pick([slot("REG-01", false, true), slot("REG-02", false, false)])).toBe("REG-02");
  });
  it("keeps this device's own register first", () => {
    expect(pick([slot("REG-01", false, false), slot("REG-03", true, true)], "REG-03")).toBe("REG-03");
  });
});
