import { useEffect, useState, type ReactNode } from "react";
import { toast } from "sonner";
import { Monitor, RefreshCw } from "lucide-react";
import { useStaff } from "@/hooks/use-staff";
import { supabase } from "@/integrations/supabase/client";
import { Button } from "@/components/ui/button";
import { currentScope, isSyncing, readQueue, readLocalShift, readPendingClose } from "@/lib/offline";
import { pendingCashMovements } from "@/lib/offline-cash";
import { pendingRepayments } from "@/lib/offline-credit";
import { readPendingSettlements } from "@/lib/settlement-queue";
import { internetAvailable } from "@/lib/connectivity";
import { HEARTBEAT_INTERVAL_MS, APP_VERSION, readRegister, saveRegister, clearRegister, deviceId, pickDefaultRegister, slotFree, canResumeTill, isRegisterId, type ShiftRegisterBinding, type RegisterId, type RegisterIdentity, type RegisterSlot } from "@/lib/register";
import { logSystemError, registerEventCount } from "@/lib/register-events";
import { hardwareStatus } from "@/lib/hardware";

function useIdentity() {
  const { data: me } = useStaff();
  const [identity, setIdentity] = useState<RegisterIdentity | null>(null);
  useEffect(() => {
    const refresh = () => setIdentity(me?.storeId ? readRegister(me.storeId) : null);
    refresh(); window.addEventListener("tilla-register", refresh);
    return () => window.removeEventListener("tilla-register", refresh);
  }, [me?.storeId]);
  return { me, identity };
}
export function RegisterGate({ children, allowSwitch = false, activeShift }: { children: ReactNode; allowSwitch?: boolean; activeShift?: ShiftRegisterBinding }) {
  const { me, identity } = useIdentity();
  const resuming = !!me && canResumeTill(activeShift, me.id, me.storeId);
  const shiftRegister = resuming && isRegisterId(activeShift?.device_name) ? activeShift.device_name : null;
  const [slots, setSlots] = useState<RegisterSlot[] | null>(null);
  const [selected, setSelected] = useState<RegisterId | null>(null);
  const [busy, setBusy] = useState(false);
  const [picking, setPicking] = useState(false);
  const load = async () => {
    if (!internetAvailable()) return;
    const { data, error } = await supabase.rpc("register_availability", { p_device_id: deviceId() });
    if (error || !data) return;
    const rows = data as RegisterSlot[];
    setSlots(rows);
    setSelected((prev) => prev ?? pickDefaultRegister(rows, identity?.registerId));
    // Another device took over this register after our shift closed: forget it here.
    if (me?.storeId && identity && !rows.find((r) => r.register_id === identity.registerId)?.assigned_here) clearRegister(me.storeId);
  };
  useEffect(() => { if (!resuming && me?.storeId && (allowSwitch || !identity)) void load(); }, [me?.storeId, identity?.registerId, allowSwitch, resuming]);
  useEffect(() => {
    if (!resuming || !me) return;
    const id = deviceId();
    const saved = readRegister(me.storeId);
    if (saved?.registerId === shiftRegister && saved.deviceId === id) return;
    // Never tag this shift's sales with a different saved register.
    if (saved) clearRegister(me.storeId);
    if (!shiftRegister || !internetAvailable()) return;
    let cancelled = false;
    // Recover a missing local selection only for a register already assigned
    // to this physical device. Never take over another device's open drawer.
    void (async () => {
      const { data, error } = await supabase.rpc("register_availability", { p_device_id: id });
      if (cancelled || error || !data) return;
      const rows = data as RegisterSlot[];
      if (rows.some((slot) => slot.register_id === shiftRegister && slot.assigned_here)) {
        saveRegister(me.storeId, { registerId: shiftRegister, deviceId: id });
      }
    })().catch((error) => { if (!cancelled) logSystemError("sync", error); });
    return () => { cancelled = true; };
  }, [resuming, activeShift?.cashier_id, shiftRegister, me?.id, me?.storeId]);
  if (!me) return <p className="p-6 text-muted-foreground">Loading register…</p>;
  // The authenticated shift, not a device-local picker choice, controls access.
  if (resuming) return <>{children}</>;
  if (identity && !picking) return <>
    {allowSwitch && <div className="flex items-center justify-center gap-2 pt-4 text-sm text-muted-foreground">
      <Monitor className="h-4 w-4" />This till is <b className="text-foreground">{identity.registerId}</b>
      <Button size="sm" variant="outline" onClick={() => { setPicking(true); void load(); }}>Change register</Button>
    </div>}
    {children}
  </>;
  async function assign() {
    if (!me || !selected) return;
    if (!internetAvailable()) { toast.error("Connect to the internet to pick a register"); return; }
    setBusy(true);
    try {
      const id = deviceId();
      const { error } = await supabase.rpc("assign_register", { p_register_id: selected, p_device_id: id });
      if (error) throw error;
      saveRegister(me.storeId, { registerId: selected, deviceId: id });
      setPicking(false);
      toast.success(`This till is now ${selected}`);
    } catch (error) { toast.error((error as Error).message); void load(); }
    finally { setBusy(false); }
  }
  return <section className="mx-auto flex w-full max-w-md flex-col gap-5 p-6 pt-16">
    <Monitor className="h-10 w-10 text-primary" />
    <h1 className="font-display text-2xl font-bold">Pick a register</h1>
    <p className="text-sm text-muted-foreground">Any free register can be used on this device. A register is busy only while a shift is open on it.</p>
    {!slots ? <p className="text-muted-foreground">{internetAvailable() ? "Checking registers…" : "Connect to the internet to pick a register."}</p> : <>
      <div className="grid gap-2" role="radiogroup" aria-label="Register">
        {slots.map((s) => {
          const free = slotFree(s);
          return <button key={s.register_id} type="button" role="radio" aria-checked={selected === s.register_id} disabled={!free}
            onClick={() => setSelected(s.register_id as RegisterId)}
            className={`flex items-center justify-between rounded-md border px-4 py-3 text-left text-sm font-semibold transition-colors disabled:opacity-50 ${selected === s.register_id ? "border-primary bg-primary/10" : "border-border"}`}>
            <span>{s.register_id}</span>
            <span className={`text-xs ${free ? "text-success" : "text-destructive"}`}>{s.assigned_here ? "This device" : s.in_use ? "In use – shift open" : "Available"}</span>
          </button>;
        })}
      </div>
      <Button disabled={busy || !selected} onClick={() => void assign()}>{busy ? "Saving…" : `Use ${selected ?? "register"}`}</Button>
      {identity && <Button variant="ghost" onClick={() => setPicking(false)}>Cancel</Button>}
    </>}
  </section>;
}
export function RegisterStatus() {
  const { me, identity } = useIdentity();
  const [online, setOnline] = useState(true);
  const [syncing, setSyncing] = useState(false);
  const [count, setCount] = useState(0);
  useEffect(() => {
    let disposed = false;
    const refresh = async () => {
      setOnline(internetAvailable()); setSyncing(isSyncing());
      const scope = currentScope();
      if (!scope) return;
      const values = await Promise.all([registerEventCount(scope), pendingRepayments(), pendingCashMovements(), readPendingSettlements(), readLocalShift(), readPendingClose()]).catch(() => null);
      if (values && !disposed) setCount(readQueue().length + values[0] + values[1].length + values[2].length + values[3].length + Number(!!values[4]) + Number(!!values[5]));
    };
    void refresh();
    const events = ["online", "offline", "tilla-connectivity", "tilla-queue", "tilla-sync", "tilla-register"];
    events.forEach((event) => window.addEventListener(event, refresh));
    return () => { disposed = true; events.forEach((event) => window.removeEventListener(event, refresh)); };
  }, [me?.id, me?.storeId]);
  useEffect(() => {
    if (!identity || !me) return;
    let active = true, sending = false, last = 0;
    const heartbeat = async () => {
      if (!active || sending || !internetAvailable() || Date.now() - last < HEARTBEAT_INTERVAL_MS) return;
      sending = true; last = Date.now();
      try {
        const scope = currentScope();
        if (!scope) return;
        const queued = readQueue().length + await registerEventCount(scope) + (await pendingRepayments()).length + (await pendingCashMovements()).length + (await readPendingSettlements()).length + Number(!!await readLocalShift()) + Number(!!await readPendingClose());
        const status = hardwareStatus();
        if (!active) return;
        const { error } = await supabase.rpc("upsert_register_heartbeat", { p_register_id: identity.registerId, p_device_id: identity.deviceId, p_printer_status: status.printer, p_scanner_status: status.scanner, p_offline_queue_count: queued, p_app_version: APP_VERSION });
        if (error) logSystemError("sync", error);
      } catch (error) { logSystemError("sync", error); }
      finally { sending = false; }
    };
    const onError = (event: ErrorEvent) => logSystemError("runtime", event.error ?? event.message);
    const onRejected = (event: PromiseRejectionEvent) => logSystemError("runtime", event.reason);
    void heartbeat();
    const timer = setInterval(() => void heartbeat(), HEARTBEAT_INTERVAL_MS);
    window.addEventListener("online", heartbeat); window.addEventListener("error", onError); window.addEventListener("unhandledrejection", onRejected);
    return () => { active = false; clearInterval(timer); window.removeEventListener("online", heartbeat); window.removeEventListener("error", onError); window.removeEventListener("unhandledrejection", onRejected); };
  }, [identity, me?.id, me?.storeId]);
  return <div role="status" aria-label="Register sync status" className="flex flex-wrap items-center gap-2 text-xs font-semibold">
    <span>{identity?.registerId ?? "Unassigned"}</span>
    <span className="flex items-center gap-1 rounded bg-sidebar-accent px-2 py-1"><span className={`h-2 w-2 rounded-full ${!online ? "bg-destructive" : syncing ? "bg-warning" : "bg-success"}`} />{!online ? "Offline" : syncing ? "Syncing" : "Online"}{syncing && <RefreshCw className="h-3 w-3 animate-spin" />}{count > 0 && ` · ${count} pending`}</span>
  </div>;
}