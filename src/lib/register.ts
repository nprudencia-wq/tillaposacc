export const REGISTER_IDS = ["REG-01", "REG-02", "REG-03", "REG-04", "REG-05"] as const;
export type RegisterId = typeof REGISTER_IDS[number];
export const SYNC_INTERVAL_MS = 5_000;
export const HEARTBEAT_INTERVAL_MS = 300_000;
export const APP_VERSION = "2026.11.registers.1";
export type RegisterIdentity = { registerId: RegisterId; deviceId: string };
export type ShiftRegisterBinding = {
  cashier_id: string; status: string; device_name?: string | null | undefined; store_id?: string | null;
};
/** Only the signed-in cashier's open shift may bypass register selection. */
export function canResumeTill(shift: ShiftRegisterBinding | null | undefined, cashierId: string, storeId: string) {
  return !!shift && shift.status === "open" && shift.cashier_id === cashierId
    && (!shift.store_id || shift.store_id === storeId);
}
export function isRegisterId(value: unknown): value is RegisterId {
  return REGISTER_IDS.some((id) => id === value);
}
export function readRegister(storeId: string): RegisterIdentity | null {
  try {
    const value = JSON.parse(localStorage.getItem(`tilla-register:${storeId}`) ?? "null");
    return isRegisterId(value?.registerId) && typeof value?.deviceId === "string" ? value : null;
  } catch { return null; }
}
export function deviceId() {
  const saved = localStorage.getItem("tilla-register-device");
  if (saved) return saved;
  const id = crypto.randomUUID();
  localStorage.setItem("tilla-register-device", id);
  return id;
}
export function saveRegister(storeId: string, identity: RegisterIdentity) {
  if (!isRegisterId(identity.registerId)) throw new Error("Choose REG-01 to REG-05");
  localStorage.setItem(`tilla-register:${storeId}`, JSON.stringify(identity));
  window.dispatchEvent(new Event("tilla-register"));
}export type RegisterSlot = { register_id: string; assigned_here: boolean; in_use: boolean; last_seen: string | null };
/** A register is free for this device unless another device has an open shift on it. */
export function slotFree(slot: RegisterSlot) { return slot.assigned_here || !slot.in_use; }
/** Prefer this device's own register, then the first free one. */
export function pickDefaultRegister(slots: RegisterSlot[], current?: string | null): RegisterId | null {
  const mine = slots.find((s) => s.register_id === current && slotFree(s)) ?? slots.find((s) => s.assigned_here);
  const pick = mine ?? slots.find(slotFree);
  return pick && isRegisterId(pick.register_id) ? pick.register_id : null;
}
export function clearRegister(storeId: string) {
  localStorage.removeItem(`tilla-register:${storeId}`);
  window.dispatchEvent(new Event("tilla-register"));
}
