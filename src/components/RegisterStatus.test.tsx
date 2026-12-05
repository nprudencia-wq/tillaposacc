import { fireEvent, render, screen, waitFor, cleanup } from "@testing-library/react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { RegisterGate } from "./RegisterStatus";
import { readRegister, saveRegister } from "@/lib/register";

const { rpc, online } = vi.hoisted(() => ({ rpc: vi.fn(), online: { value: true } }));
vi.mock("@/hooks/use-staff", () => ({ useStaff: () => ({ data: { id: "cashier-1", storeId: "shop-1" } }) }));
vi.mock("@/integrations/supabase/client", () => ({ supabase: { rpc } }));
vi.mock("@/lib/connectivity", () => ({ internetAvailable: () => online.value }));

describe("open-shift register gate", () => {
  const shift = { cashier_id: "cashier-1", store_id: "shop-1", status: "open", device_name: "REG-03" };
  beforeEach(() => {
    localStorage.clear();
    localStorage.setItem("tilla-register-device", "device-1");
    online.value = true;
    rpc.mockReset();
    rpc.mockResolvedValue({ data: [], error: null });
  });
  afterEach(cleanup);

  it("lets the cashier use the till even while register recovery never responds", () => {
    rpc.mockImplementation(() => new Promise(() => {}));
    const sell = vi.fn();
    render(<RegisterGate activeShift={shift}><button onClick={sell}>Sell</button></RegisterGate>);
    fireEvent.click(screen.getByRole("button", { name: "Sell" }));
    expect(sell).toHaveBeenCalledOnce();
    expect(screen.queryByRole("radiogroup")).not.toBeInTheDocument();
  });

  it("restores the assigned register without asking the cashier to pick it", async () => {
    rpc.mockResolvedValue({ data: [{ register_id: "REG-03", assigned_here: true, in_use: true, last_seen: null }], error: null });
    render(<RegisterGate activeShift={shift}><button>Sell</button></RegisterGate>);
    await waitFor(() => expect(readRegister("shop-1")).toEqual({ registerId: "REG-03", deviceId: "device-1" }));
    expect(rpc).toHaveBeenCalledWith("register_availability", { p_device_id: "device-1" });
    expect(rpc).not.toHaveBeenCalledWith("assign_register", expect.anything());
  });

  it("does not claim an open register belonging to another device", async () => {
    rpc.mockResolvedValue({ data: [{ register_id: "REG-03", assigned_here: false, in_use: true, last_seen: null }], error: null });
    saveRegister("shop-1", { registerId: "REG-01", deviceId: "device-1" });
    render(<RegisterGate activeShift={shift}><button>Sell</button></RegisterGate>);
    await waitFor(() => expect(rpc).toHaveBeenCalledOnce());
    expect(readRegister("shop-1")).toBeNull();
    expect(screen.getByRole("button", { name: "Sell" })).toBeEnabled();
  });

  it("keeps a saved offline register and bypasses without a network request", () => {
    online.value = false;
    saveRegister("shop-1", { registerId: "REG-03", deviceId: "device-1" });
    render(<RegisterGate activeShift={shift}><button>Sell</button></RegisterGate>);
    expect(screen.getByRole("button", { name: "Sell" })).toBeEnabled();
    expect(readRegister("shop-1")?.registerId).toBe("REG-03");
    expect(rpc).not.toHaveBeenCalled();
  });

  it("returns to selection after the open shift is removed", async () => {
    const view = render(<RegisterGate activeShift={shift}><button>Sell</button></RegisterGate>);
    view.rerender(<RegisterGate allowSwitch><button>Open shift</button></RegisterGate>);
    await waitFor(() => expect(screen.getByRole("radiogroup", { name: "Register" })).toBeInTheDocument());
  });
});