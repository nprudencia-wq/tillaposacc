import { createFileRoute } from "@tanstack/react-router";
import { useMemo, useRef, useState, useEffect } from "react";
import { useQuery, useQueryClient } from "@tanstack/react-query";
import { toast } from "sonner";
import { Minus, Plus, Trash2, Search, PauseCircle, PlayCircle, X, List, LayoutGrid, ReceiptText, Printer, Archive, Settings2, HandCoins, Menu } from "lucide-react";
import { openDrawer, markScannerInput } from "@/lib/hardware";
import { RegisterGate } from "@/components/RegisterStatus";
import { queueAudit, logSystemError } from "@/lib/register-events";
import { readRegister } from "@/lib/register";
import { syncQueue } from "@/lib/offline";
import { RecentReceipts } from "@/components/RecentReceipts";
import { offlineRef, receiptNumber, takeReservedNumber, topUpReservedNumbers } from "@/lib/receipt-numbers";
import { ProductImage } from "@/components/ProductImage";
import { HardwareSettings } from "@/components/HardwareSettings";
import { CashierDashboard } from "@/components/CashierDashboard";
import { TillSyncButton } from "@/components/TillSyncButton";
import { supabase } from "@/integrations/supabase/client";
import { useSettings, useStaff } from "@/hooks/use-staff";
import { Button } from "@/components/ui/button";
import { Sheet, SheetContent, SheetHeader, SheetTitle } from "@/components/ui/sheet";
import { Input } from "@/components/ui/input";
import { Dialog, DialogContent, DialogHeader, DialogTitle } from "@/components/ui/dialog";
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from "@/components/ui/select";
import { type ReceiptData } from "@/components/Receipt";
import { SaleComplete, printReceipt } from "@/components/SaleComplete";
import { cached, deviceStorageKey, enqueueSale, isNetworkError, stockAfterQueue, localReceipts, readLocalShift, saveConfirmedSale } from "@/lib/offline";
import { priceOverrideError, submitCheckout } from "@/lib/checkout";
import { internetAvailable, networkRead, setInternetAvailable } from "@/lib/connectivity";
import { useSubscription } from "@/components/SubscriptionBanner";
import { OpenShiftGate, ShiftBar, useOpenShift } from "@/components/Shift";
import {
  cartSubtotal, changeDueUSD, fromUSD, money, paidUSD, resolveDiscount, saleStockError, currencyRate,
  type CartLine, type Currency, type Payment, type PayMethod,
} from "@/lib/pos";
import { acceptsPaymentReference, activeTypes, isAccountMethod, isCashMethod, methodLabel, usePaymentTypes } from "@/lib/payment-types";
import { CustomerDialog, useCustomers } from "@/components/Customers";
import { creditLimitError, creditSnapshot, customerOwed } from "@/lib/offline-credit";
import { AccountPaymentDialog } from "@/components/AccountPayment";
import { randCheckoutEnabled } from "@/lib/currency-settings";
import { applyPromotions, maxRedeemable, pointsEarned, redeemError, type LoyaltyRules } from "@/lib/promotions";
import { useLoyaltyBalances, usePromotions } from "@/lib/use-promotions";

export const Route = createFileRoute("/_authenticated/pos")({
  head: () => ({ meta: [{ title: "Till — Tilla POS" }, { name: "description", content: "Tilla POS checkout, product list and receipt printing." }, { property: "og:title", content: "Till — Tilla POS" }, { property: "og:description", content: "Checkout, product list and receipt printing." }, { property: "og:type", content: "website" }, { name: "twitter:card", content: "summary" }] }),
  component: PosPage,
});

type Held = { id: string; at: string; lines: CartLine[] };
const HELD_KEY = "tilla-held-sales";

function PosPage() {
  const { data: me } = useStaff();
  const { data: shift, isPending: isLoading } = useOpenShift();
  const sub = useSubscription();
  if (sub?.state === "locked") return (
    <div className="mx-auto max-w-md p-8 text-center">
      <h1 className="font-display text-2xl font-bold">Till locked</h1>
      <p className="mt-2 text-muted-foreground">The subscription has expired. The owner or a manager can renew it on the Billing page.</p>
    </div>
  );
  if (isLoading) return <p className="p-8 text-muted-foreground">Loading till…</p>;
  if (!shift) return <RegisterGate allowSwitch><OpenShiftGate /></RegisterGate>;
  return (
    <RegisterGate activeShift={shift}><div className="flex h-full flex-col">
      <ShiftBar shift={shift} canReadX={!!me?.canRefund} />
      <div className="min-h-0 flex-1"><Till shiftId={shift.id} /></div>
    </div></RegisterGate>
  );
}

function Till({ shiftId }: { shiftId: string }) {
  const qc = useQueryClient();
  const { data: me } = useStaff();
  const { data: settings } = useSettings();
  usePaymentTypes(); // Download shop tenders before a connection drops, not on first payment.
  const rate = settings?.zig_rate ?? 1;
  const randEnabled = randCheckoutEnabled(settings?.rand_rate ?? 0, settings?.rand_confirmed_rate);
  const randRate = randEnabled ? settings?.rand_rate ?? 0 : 0;

  const { data: catalog = [] } = useQuery({
    queryKey: ["products", "active"],
    queryFn: () => cached("products-active", async () => {
      const first = await supabase.from("products").select("*, categories(name)").eq("active", true).order("id").range(0, 499);
      if (first.error) throw first.error;
      const rows = first.data ?? [];
      for (let offset = 500; rows.length === offset; offset += 500) {
        const next = await supabase.from("products").select("*, categories(name)").eq("active", true).order("id").range(offset, offset + 499);
        if (next.error) throw next.error;
        rows.push(...(next.data ?? []));
      }
      return rows.sort((a, b) => a.name.localeCompare(b.name));
    }),
  });
  const [queueVersion, setQueueVersion] = useState(0);
  useEffect(() => {
    const refresh = () => setQueueVersion((v) => v + 1);
    window.addEventListener("tilla-queue", refresh);
    return () => window.removeEventListener("tilla-queue", refresh);
  }, []);
  const products = useMemo(() => stockAfterQueue(catalog), [catalog, queueVersion]);
  const { data: categories = [] } = useQuery({
    queryKey: ["categories"],
    queryFn: () => cached("categories", async () => {
      const { data, error } = await supabase.from("categories").select("*").order("name");
      if (error) throw error;
      return data ?? [];
    }),
  });

  const [q, setQ] = useState("");
  const [view, setView] = useState<"list" | "tile">("list");
  const [cat, setCat] = useState<string | null>(null);
  const [lines, setLines] = useState<CartLine[]>([]);
  const [discKind, setDiscKind] = useState<"percent" | "fixed">("percent");
  const [discVal, setDiscVal] = useState(0);
  const [redeemPts, setRedeemPts] = useState(0);
  const { data: promotions = [] } = usePromotions();
  const { data: pointBalances = {} } = useLoyaltyBalances();
  const [currency, setCurrency] = useState<Currency>("USD");
  useEffect(() => {
    if (!randEnabled && currency === "ZAR") { setCurrency("USD"); setPayOpen(false); }
  }, [randEnabled, currency]);
  useEffect(() => {
    if (!me?.id) return;
    const top = () => void topUpReservedNumbers();
    top();
    window.addEventListener("online", top); window.addEventListener("tilla-sync", top);
    return () => { window.removeEventListener("online", top); window.removeEventListener("tilla-sync", top); };
  }, [me?.id]);
  const [payOpen, setPayOpen] = useState(false);
  const [held, setHeld] = useState<Held[]>([]);
  const [heldOpen, setHeldOpen] = useState(false);
  const [reprintOpen, setReprintOpen] = useState(false);
  const [menuOpen, setMenuOpen] = useState(false);
  const [hwOpen, setHwOpen] = useState(false);
  const [dashboardOpen, setDashboardOpen] = useState(false);
  const [lastReceipt, setLastReceipt] = useState<ReceiptData | null>(null);
  const saleRef = useRef<string | null>(null);
  const [receipt, setReceipt] = useState<ReceiptData | null>(null);
  const searchRef = useRef<HTMLInputElement>(null);
  const { data: customers = [] } = useCustomers();
  const [customerId, setCustomerId] = useState<string>("none");
  const [addCust, setAddCust] = useState(false);
  const [payCust, setPayCust] = useState(false);
  // Keep customer balances on the device so credit limits are checked offline too.
  // Refresh on reconnect and every 2 minutes while online, so other tills' credit sales are known before the next outage.
  useEffect(() => {
    const refresh = () => { if (navigator.onLine) void creditSnapshot().catch(() => {}); };
    refresh();
    const t = window.setInterval(refresh, 120_000);
    window.addEventListener("online", refresh);
    return () => { window.clearInterval(t); window.removeEventListener("online", refresh); };
  }, []);
  const customer = customers.find((c) => c.id === customerId);

  useEffect(() => {
    void localReceipts().then((rs) => setLastReceipt(rs[0] ?? null));
    try { setHeld(JSON.parse(localStorage.getItem(deviceStorageKey(HELD_KEY)) || "[]")); } catch { /* identity not ready */ }
    try { setView(localStorage.getItem(deviceStorageKey("tilla-product-view")) === "tile" ? "tile" : "list"); } catch { /* list default */ }
    searchRef.current?.focus();
  }, [me?.id, me?.storeId]);
  const saveHeld = (h: Held[]) => { setHeld(h); localStorage.setItem(deviceStorageKey(HELD_KEY), JSON.stringify(h)); };

  const filtered = useMemo(() => {
    const s = q.trim().toLowerCase();
    return products.filter((p) =>
      (!cat || p.category_id === cat) &&
      (!s || p.name.toLowerCase().includes(s) || p.sku?.toLowerCase().includes(s) || p.barcode?.includes(s)));
  }, [products, q, cat]);

  const listPrice = (id: string) => Number(products.find((p) => p.id === id)?.selling_price ?? 0);
  async function changePrice(id: string, name: string, current: number) {
    const v = window.prompt(`New price for ${name} in USD (list price ${money(listPrice(id))})`, String(current));
    if (v === null) return;
    const n = Math.round(Number(v) * 100) / 100;
    if (!Number.isFinite(n) || n < 0) { toast.error("Enter a valid price"); return; }
    const error = priceOverrideError(n, listPrice(id), Number(products.find((p) => p.id === id)?.cost_price), !!me?.canOverridePrice, internetAvailable());
    if (error) { toast.error(error); return; }
    try { await queueAudit("PRICE_OVERRIDE", { shift_id: shiftId, product_id: id, old_price: current, new_price: n }); }
    catch { toast.error("Could not save the price-change record"); return; }
    setLines((ls) => ls.map((l) => (l.product_id === id ? { ...l, unit_price: n } : l)));
  }
  function add(p: (typeof products)[number]) {
    const requested = (lines.find((l) => l.product_id === p.id)?.quantity ?? 0) + 1;
    const error = saleStockError(p.name, requested, Number(p.stock));
    if (error) { toast.error(error); return; }
    setLines((ls) => {
      const ex = ls.find((l) => l.product_id === p.id);
      if (ex) return ls.map((l) => (l.product_id === p.id ? { ...l, quantity: l.quantity + 1 } : l));
      return [...ls, { product_id: p.id, name: p.name, unit_price: Number(p.selling_price), quantity: 1, stock: Number(p.stock) }];
    });
  }
  async function setQty(id: string, qty: number) {
    const item = products.find((p) => p.id === id);
    if (qty > 0 && item) {
      const error = saleStockError(item.name, qty, Number(item.stock));
      if (error) { toast.error(error); return; }
    }
    const previous = lines.find((line) => line.product_id === id);
    if (previous && qty < previous.quantity) {
      try { await queueAudit("VOID_ITEM", { shift_id: shiftId, product_id: id, quantity: previous.quantity - Math.max(qty, 0) }); }
      catch { toast.error("Could not save the item removal record"); return; }
    }
    setLines((ls) => (qty <= 0 ? ls.filter((l) => l.product_id !== id) : ls.map((l) => (l.product_id === id ? { ...l, quantity: qty } : l))));
  }

  // Barcode scanners type the code then press Enter.
  function onSearchEnter() {
    markScannerInput();
    const s = q.trim();
    if (!s) return;
    const hit = products.find((p) => p.barcode === s || p.sku?.toLowerCase() === s.toLowerCase());
    const target = hit ?? (filtered.length === 1 ? filtered[0] : null);
    if (target) { add(target); setQ(""); } else toast.error("No product matches that code");
  }

  const subtotal = cartSubtotal(lines);
  // Promotions and points are worked out again by the server; they need a connection.
  const online = internetAvailable();
  const promo = online ? applyPromotions(lines.map((l) => {
    const p = products.find((x) => x.id === l.product_id);
    return { product_id: l.product_id, category_id: p?.category_id ?? null, quantity: l.quantity, unit_price: l.unit_price, list_price: listPrice(l.product_id) };
  }), promotions) : null;
  const promoDiscount = promo?.discount ?? 0;
  const loyalty: LoyaltyRules = { enabled: !!settings?.loyalty_enabled, spendPerPoint: Number(settings?.loyalty_spend_per_point ?? 1), pointValue: Number(settings?.loyalty_point_value ?? 0.01), minRedeem: Number(settings?.loyalty_min_redeem ?? 50) };
  const pointBalance = customerId !== "none" ? pointBalances[customerId] ?? 0 : 0;
  const redeemValue = online && redeemPts > 0 ? Math.round(redeemPts * loyalty.pointValue * 100) / 100 : 0;
  const autoDiscount = Math.min(subtotal, Math.round((promoDiscount + redeemValue) * 100) / 100);
  const manualDiscount = me?.canDiscount ? Math.min(resolveDiscount(subtotal - autoDiscount, discKind, discVal), subtotal - autoDiscount) : 0;
  const discount = Math.round((autoDiscount + manualDiscount) * 100) / 100;
  const total = Math.round((subtotal - discount) * 100) / 100;
  const show = (usd: number) => money(fromUSD(usd, currency, rate, randRate), currency);

  function hold() {
    if (!lines.length) return;
    saveHeld([...held, { id: crypto.randomUUID(), at: new Date().toISOString(), lines }]);
    setLines([]); setDiscVal(0); setRedeemPts(0);
    toast.success("Sale held");
  }

  function finish(r: Omit<ReceiptData, "business" | "cashier" | "currency" | "items" | "subtotal" | "discount" | "payments">, paid: Payment[]) {
    const full: ReceiptData = {
      ...r, business: settings?.business_name ?? "", cashier: me?.name ?? "", currency,
      items: lines.map((l) => ({ name: l.name, quantity: l.quantity, unit_price: l.unit_price, line_total: l.unit_price * l.quantity })),
      subtotal, discount, payments: paid,
    };
    setLastReceipt(full);
    saleRef.current = null;
    setPayOpen(false); setLines([]); setDiscVal(0); setRedeemPts(0); setCustomerId("none");
    // Account/credit sales: no change to hand over, so go straight to the next sale.
    if (paid.some((p) => isAccountMethod(p.method))) {
      toast.success(`${r.sale_number} charged to account`, { action: { label: "Print", onClick: () => void printReceipt(full, settings) } });
      setTimeout(() => searchRef.current?.focus(), 0);
    } else setReceipt(full);
  }

  async function saveOffline(paid: Payment[], reference?: string) {
    const at = new Date().toISOString();
    if (Math.round(paidUSD(paid, rate, randRate) * 100) < Math.round(total * 100)) { toast.error("Take full payment before finishing an offline sale"); return; }
    // A reference from a failed online attempt must stay (that attempt may have landed); otherwise use a reserved TXN number.
    const reserved = reference ? null : await takeReservedNumber();
    const ref = reference ?? (reserved ? offlineRef(reserved) : `OFF-${crypto.randomUUID()}`);
    const number = reserved ? receiptNumber(reserved) : ref;
    const change = Math.max(0, Math.round((paidUSD(paid, rate, randRate) - total) * 100) / 100);
    const snapshot: ReceiptData = {
      sale_number: number, created_at: at, business: settings?.business_name ?? "", cashier: me?.name ?? "", customer: customer?.name ?? null,
      currency, rate: currency === "ZAR" ? randRate : rate, total, change, subtotal, discount, payments: paid,
      items: lines.map((l) => ({ name: l.name, quantity: l.quantity, unit_price: l.unit_price, line_total: l.unit_price * l.quantity })),
    };
    await enqueueSale({
      id: crypto.randomUUID(),
      ...(() => { const r = me ? readRegister(me.storeId) : null; return r ? { register_id: r.registerId, device_id: r.deviceId } : {}; })(),
      client_ref: ref, sold_at: new Date().toISOString(), shift_id: shiftId, currency, discount,
      items: lines.map((l) => ({ id: crypto.randomUUID(), product_id: l.product_id, quantity: l.quantity, unit_price: l.unit_price, override: l.unit_price !== listPrice(l.product_id) })), payments: paid, total, rate, rand_rate: randRate, receipt: snapshot,
      ...(customer ? { customer_id: customer.id } : {}),
    });
    window.__lovableEvents?.track?.("project.till_sale_completed", { mode: "offline", currency });
    finish({ sale_number: number, created_at: at, rate: currency === "ZAR" ? randRate : rate, total, change }, paid);
    const nonCash = paid.some((p) => !isCashMethod(p.method));
    toast.success(`${number} saved on this register.${!internetAvailable() ? " Uploads when online." : ""}${nonCash ? " Non-cash payments will need checking." : ""}`);
    window.dispatchEvent(new Event("tilla-sale"));
    if (navigator.onLine) void syncQueue().catch((error) => logSystemError("sync", error));
  }

  async function complete(payments: Payment[]) {
    if (!randEnabled && (currency === "ZAR" || payments.some((p) => p.currency === "ZAR"))) {
      toast.error("Confirm the Rand conversion in Currency settings first"); return;
    }
    for (const line of lines) {
      const product = products.find((p) => p.id === line.product_id);
      const priceError = priceOverrideError(line.unit_price, listPrice(line.product_id), Number(product?.cost_price), !!me?.canOverridePrice, internetAvailable());
      if (priceError) { toast.error(priceError); return; }
      const stock = Number(product?.stock ?? 0);
      const error = saleStockError(line.name, line.quantity, stock);
      if (error) { toast.error(error); return; }
    }
    const paid = payments.filter((p) => p.amount > 0).map((p) => ({ ...p, exchange_rate: currencyRate(p.currency, rate, randRate) }));
    const onAccount = paid.some((p) => isAccountMethod(p.method));
    if (onAccount && !customer) { toast.error("Choose the customer first to put this sale on account"); return; }
    if (onAccount && customer) {
      // Checked on the till too, so the limit still holds with no internet.
      const charge = paid.filter((p) => isAccountMethod(p.method)).reduce((n, p) => n + p.amount / (p.exchange_rate || 1), 0);
      const limitError = creditLimitError(customer.name, Number(customer.credit_limit), await customerOwed(customer.id), charge);
      if (limitError) { toast.error(limitError); return; }
      if (paidUSD(paid, rate, randRate) - total > 0.005) { toast.error("An on-account sale cannot give change"); return; }
    }
    const changedPrices = lines.some((l) => l.unit_price !== listPrice(l.product_id)) || autoDiscount > 0;
    const pointsError = redeemError(redeemPts, pointBalance, subtotal - promoDiscount, loyalty);
    if (pointsError) { toast.error(pointsError); return; }
    const wasOnline = internetAvailable();
    if (!saleRef.current) saleRef.current = `SALE-${crypto.randomUUID()}`;
    const ref = saleRef.current;
    try {
      const result = await submitCheckout({
        online: wasOnline, changedPrices, networkError: isNetworkError,
        saveOffline: async () => { setInternetAvailable(false); await saveOffline(paid, wasOnline ? ref : undefined); },
        submit: async () => {
          await syncQueue();
          if (await readLocalShift()) throw new Error("Upload this shift before selling online");
          const { data, error } = await networkRead(() => supabase.rpc("complete_sale_promo", {
            p_client_ref: ref, p_items: lines.map((l) => ({ product_id: l.product_id, quantity: l.quantity, price: l.unit_price })),
            p_payments: JSON.parse(JSON.stringify(paid)), p_manual_discount: manualDiscount, p_currency: currency,
            p_redeem_points: redeemPts,
            ...(customer ? { p_customer: customer.id } : {}),
          }));
          if (error) throw error;
          return data as { sale_number: string; total: number; change: number; rate: number; promo_names?: string; points_earned?: number; points_redeemed?: number; points_balance?: number | null };
        },
      });
      if (!result) return;
      const at = new Date().toISOString();
      const snapshot: ReceiptData = {
        sale_number: result.sale_number, created_at: at, total: Number(result.total), change: Number(result.change), rate: Number(result.rate),
        business: settings?.business_name ?? "", cashier: me?.name ?? "", customer: customer?.name ?? null, currency, subtotal, discount, payments: paid,
        items: lines.map((l) => ({ name: l.name, quantity: l.quantity, unit_price: l.unit_price, line_total: l.quantity * l.unit_price })),
        ...(result.promo_names ? { promo_names: result.promo_names } : {}),
        loyalty: customer && loyalty.enabled && result.points_balance != null ? { earned: Number(result.points_earned ?? 0), redeemed: Number(result.points_redeemed ?? 0), balance: Number(result.points_balance) } : null,
      };
      try {
        await saveConfirmedSale({ client_ref: ref, sold_at: at, shift_id: shiftId, currency, discount, total: snapshot.total, rate, rand_rate: randRate, payments: paid,
          items: lines.map((l) => ({ product_id: l.product_id, quantity: l.quantity, unit_price: l.unit_price })), receipt: snapshot });
      } catch { toast.warning("Sale accepted; this device could not save a reprint. Use Receipts when online."); }
      const refs = paid.filter((p) => p.reference && !isCashMethod(p.method) && !isAccountMethod(p.method)).map((p) => ({ method: p.method, currency: p.currency, reference: p.reference }));
      if (refs.length) {
        try {
          const { error } = await networkRead(() => supabase.rpc("set_sale_payment_references", { p_sale_number: result.sale_number, p_refs: JSON.parse(JSON.stringify(refs)) }));
          if (error) throw error;
        } catch { toast.warning("Sale accepted; payment references need checking in Receipts."); }
      }
      finish({ sale_number: result.sale_number, created_at: at, total: snapshot.total, change: snapshot.change, rate: snapshot.rate, ...(snapshot.promo_names ? { promo_names: snapshot.promo_names } : {}), loyalty: snapshot.loyalty ?? null }, paid);
      if (snapshot.loyalty) void qc.invalidateQueries({ queryKey: ["loyalty-ledger"] });
      window.__lovableEvents?.track?.("project.till_sale_completed", { mode: "online", currency });
      window.dispatchEvent(new Event("tilla-sale"));
      void qc.invalidateQueries({ queryKey: ["products"] });
    } catch (error) {
      if (!isNetworkError(error)) saleRef.current = null;
      toast.error((error as { message?: string }).message ?? "Sale was not accepted");
    }
  }

  return (
    <div className="flex h-full min-w-0 flex-col overflow-hidden md:flex-row">
      {/* Cart */}
      <aside className="flex max-h-[50vh] w-full shrink-0 flex-col border-t bg-card md:max-h-none order-last md:order-2 md:w-[360px] md:border-l md:border-t-0 lg:w-[400px] xl:w-[440px]">
        <div className="grid grid-cols-[auto_minmax(0,1fr)] items-center gap-2 border-b px-3 py-2">
          <h2 className="text-base font-bold">Sale</h2>
          <div className="flex min-w-0 justify-end gap-1 overflow-x-auto">
            <Button size="sm" variant="ghost" className="shrink-0 text-destructive" disabled={!lines.length && customerId === "none"} onClick={async () => { try { if (lines.length) await queueAudit("VOID_ITEM", { shift_id: shiftId, items: lines, all: true }); setLines([]); setDiscVal(0); setRedeemPts(0); setCustomerId("none"); saleRef.current = null; searchRef.current?.focus(); } catch { toast.error("Could not save the item removal record"); } }}><Trash2 className="h-4 w-4" />Clear</Button>
            <Button size="sm" variant="ghost" className="shrink-0" onClick={hold} disabled={!lines.length}><PauseCircle className="h-4 w-4" />Hold</Button>
            <Button size="sm" variant="ghost" className="shrink-0" onClick={() => setHeldOpen(true)}><PlayCircle className="h-4 w-4" />Held ({held.length})</Button>
          </div>
        </div>
        <div className="min-h-0 flex-1 overflow-y-auto">
          {!lines.length && <p className="p-8 text-center text-sm text-muted-foreground">Tap a product or scan a barcode.</p>}
          {lines.map((l) => (
            <div key={l.product_id} className="border-b px-3 py-2">
              <div className="flex items-start justify-between gap-3">
                <div className="min-w-0 text-sm font-semibold leading-snug">{l.name}{promo?.perLine[l.product_id] && <span className="ml-1.5 rounded bg-gold px-1.5 py-0.5 text-[10px] font-bold text-gold-foreground">{promo.perLine[l.product_id]?.name} −{show(promo.perLine[l.product_id]?.amount ?? 0)}</span>}</div>
                <span className="tabular shrink-0 text-base font-bold">{show(l.unit_price * l.quantity)}</span>
              </div>
              <div className="mt-1.5 flex items-center gap-2">
                <div className="flex shrink-0 items-center rounded-lg border">
                  <Button size="icon" variant="ghost" className="h-7 w-7 rounded-r-none" aria-label={`Reduce quantity of ${l.name}`} onClick={() => setQty(l.product_id, l.quantity - 1)}><Minus className="h-4 w-4" /></Button>
                  <span className="tabular w-8 text-center text-sm font-semibold">{l.quantity}</span>
                  <Button size="icon" variant="ghost" className="h-7 w-7 rounded-l-none border-l" aria-label={`Add one more ${l.name}`} onClick={() => setQty(l.product_id, l.quantity + 1)}><Plus className="h-4 w-4" /></Button>
                </div>
                <div className="flex min-w-0 flex-1 items-center justify-between gap-2">
                  <span className="tabular min-w-0 truncate text-xs text-muted-foreground">{show(l.unit_price)} each</span>
                  {me?.canOverridePrice && <button type="button" className="shrink-0 text-xs underline" aria-label={`Change price of ${l.name}`} onClick={() => changePrice(l.product_id, l.name, l.unit_price)}>Change price</button>}
                </div>
                <Button size="icon" variant="ghost" className="h-7 w-7 shrink-0 text-destructive" aria-label={`Remove ${l.name} from this sale`} onClick={() => setQty(l.product_id, 0)}><Trash2 className="h-4 w-4" /></Button>
              </div>
              {(listPrice(l.product_id) !== l.unit_price || l.quantity > l.stock) && (
                <div className="mt-1.5 flex flex-wrap items-center gap-x-2 text-xs">
                  {listPrice(l.product_id) !== l.unit_price && <span className="text-warning">price changed from {show(listPrice(l.product_id))}</span>}
                  {l.quantity > l.stock && <span className="text-destructive">Only {l.stock} in stock</span>}
                </div>
              )}
            </div>
          ))}
        </div>
        <div className="space-y-3 border-t px-3 pb-3 pt-3">
          <div className="flex items-center gap-2">
            <span className="w-[4.5rem] shrink-0 text-sm text-muted-foreground">Customer</span>
            <Select value={customerId} onValueChange={(v) => { setCustomerId(v); setRedeemPts(0); }}>
              <SelectTrigger className="h-8 flex-1" aria-label="Customer for this sale"><SelectValue /></SelectTrigger>
              <SelectContent>
                <SelectItem value="none">Walk-in customer</SelectItem>
                {customers.filter((c) => c.active).map((c) => <SelectItem key={c.id} value={c.id}>{c.name}{c.phone ? ` · ${c.phone}` : ""}</SelectItem>)}
              </SelectContent>
            </Select>
            <Button size="icon" variant="outline" className="h-8 w-8" aria-label="Add a new customer" onClick={() => setAddCust(true)}><Plus className="h-4 w-4" /></Button>
            <Button size="sm" variant="secondary" className="h-8 shrink-0 gap-1" title="Receive payment on account" aria-label={customer ? `Receive payment from ${customer.name}` : "Receive payment from a customer"} onClick={() => setPayCust(true)}><HandCoins className="h-4 w-4" />Receive payment</Button>
          </div>
          {loyalty.enabled && customer && (
            <div className="flex items-center gap-2 text-sm">
              <span className="w-[4.5rem] shrink-0 text-muted-foreground">Points</span>
              <span className="tabular flex-1">{pointBalance} pts · worth {show(pointBalance * loyalty.pointValue)}</span>
              {redeemPts > 0
                ? <Button size="sm" variant="ghost" className="h-8" onClick={() => setRedeemPts(0)}>Undo {redeemPts} pts</Button>
                : <Button size="sm" variant="outline" className="h-8" disabled={!online || !lines.length || maxRedeemable(pointBalance, subtotal - promoDiscount, loyalty) < loyalty.minRedeem} title={!online ? "Points need the internet" : pointBalance < loyalty.minRedeem ? `Needs ${loyalty.minRedeem} points` : undefined}
                    onClick={() => setRedeemPts(maxRedeemable(pointBalance, subtotal - promoDiscount, loyalty))}>Redeem</Button>}
            </div>
          )}
          {me?.canDiscount !== false && <div className="flex items-center gap-2">
            <span className="w-[4.5rem] shrink-0 text-sm text-muted-foreground">Discount</span>
            <Select value={discKind} onValueChange={(v) => setDiscKind(v as "percent" | "fixed")}>
              <SelectTrigger className="h-8 w-14"><SelectValue /></SelectTrigger>
              <SelectContent><SelectItem value="percent">%</SelectItem><SelectItem value="fixed">$</SelectItem></SelectContent>
            </Select>
            <Input type="number" min={0} value={discVal || ""} onChange={(e) => setDiscVal(Number(e.target.value))} className="h-8 w-20" placeholder="0" />
          </div>}
          <div className="flex items-center gap-2">
            <span className="w-[4.5rem] shrink-0 text-sm text-muted-foreground">Currency</span>
            <div className="flex flex-1 rounded-lg bg-muted p-0.5">
              {(["USD", "ZiG", "ZAR"] as Currency[]).map((c) => (
                <Button key={c} size="sm" variant={currency === c ? "default" : "ghost"} className="h-7 flex-1 px-2 text-xs" disabled={c === "ZAR" && randRate <= 0} onClick={() => setCurrency(c)}>{c === "ZAR" ? "Rand" : c}</Button>
              ))}
            </div>
          </div>
          <div className="tabular space-y-1 border-t pt-2.5 text-sm">
            {discount > 0 && <div className="flex justify-between"><span>Subtotal</span><span>{show(subtotal)}</span></div>}
            {promoDiscount > 0 && <div className="flex justify-between text-destructive"><span className="min-w-0 truncate">Promo: {promo?.names.join(", ")}</span><span>-{show(promoDiscount)}</span></div>}
            {redeemValue > 0 && <div className="flex justify-between text-destructive"><span>Points ({redeemPts})</span><span>-{show(redeemValue)}</span></div>}
            {manualDiscount > 0 && <div className="flex justify-between text-destructive"><span>Discount</span><span>-{show(manualDiscount)}</span></div>}
            {loyalty.enabled && customer && <div className="flex justify-between text-xs text-muted-foreground"><span>Points to earn</span><span>+{online ? pointsEarned(total, loyalty) : 0}</span></div>}
            <div className="flex justify-between pt-1 font-display text-xl font-bold"><span>Total</span><span>{show(total)}</span></div>
            {currency === "ZiG" && <div className="text-right text-xs text-muted-foreground">{money(total)} at ZiG {rate}/USD</div>}
          </div>
          <Button size="lg" className="h-11 w-full text-base" disabled={!lines.length} onClick={() => setPayOpen(true)}>Charge {show(total)}</Button>
        </div>
      </aside>
      {/* Products */}
      <section className="flex min-h-0 min-w-0 flex-1 flex-col p-2 md:order-1 md:p-3">
        <div className="flex flex-wrap items-center gap-2">
          <Button size="icon" variant="outline" className="h-11 w-11 shrink-0" aria-label="Open till menu" onClick={() => setMenuOpen(true)}><Menu className="h-5 w-5" /></Button>
          <div className="relative min-w-[10rem] flex-1">
          <Search className="absolute left-3 top-1/2 h-5 w-5 -translate-y-1/2 text-muted-foreground" />
          <Input
            ref={searchRef} value={q} onChange={(e) => setQ(e.target.value)}
            aria-label="Search products by name, SKU or barcode"
            onKeyDown={(e) => e.key === "Enter" && onSearchEnter()}
            placeholder="Search name, SKU or scan barcode…" className="h-11 bg-card pl-10 text-base"
          />
          </div>
          {/* Category dropdown: jump straight to any category, however many there are */}
          <Select value={cat ?? "all"} onValueChange={(v) => setCat(v === "all" ? null : v)}>
            <SelectTrigger className="h-11 w-32 shrink-0 bg-card md:w-44" aria-label="Filter products by category"><SelectValue /></SelectTrigger>
            <SelectContent>
              <SelectItem value="all">All products</SelectItem>
              {categories.map((c) => <SelectItem key={c.id} value={c.id}>{c.name}</SelectItem>)}
            </SelectContent>
          </Select>
        </div>
        <div className={view === "tile" ? "mt-2 grid min-h-0 flex-1 auto-rows-min grid-cols-[repeat(auto-fill,minmax(150px,1fr))] gap-2 overflow-y-auto" : "mt-2 min-h-0 flex-1 overflow-y-auto divide-y border-y"}>
          {filtered.map((p) => {
            const low = Number(p.stock) <= Number(p.min_stock);
            const out = Number(p.stock) <= 0;
            if (view === "list") return <Button key={p.id} variant="ghost" disabled={out} onClick={() => add(p)} aria-label={`Add ${p.name}`} className="h-20 w-full justify-start gap-3 rounded-none px-2 text-left">
              <div className="grid h-12 w-12 shrink-0 place-items-center overflow-hidden rounded-md bg-secondary text-primary">{p.image_url ? <ProductImage src={p.image_url} className="h-full w-full object-cover" /> : p.name.slice(0, 2).toUpperCase()}</div>
              <div className="min-w-0 flex-1"><div className="truncate text-base font-bold">{p.name}</div><div className="truncate text-xs font-normal text-muted-foreground">{p.sku} {p.categories?.name ? `· ${p.categories.name}` : ""}</div><div className={out || low ? "text-xs text-destructive" : "text-xs text-muted-foreground"}>{out ? "Out of stock" : `${Number(p.stock)} in stock`}</div></div>
              <span className="shrink-0 font-mono text-lg font-bold text-primary">{show(Number(p.selling_price))}</span><Plus className="h-4 w-4 shrink-0" />
            </Button>;
            return (
              <Button key={p.id} variant="outline" disabled={out} onClick={() => add(p)} aria-label={`Add ${p.name}`}
                className="group flex h-auto min-h-[150px] flex-col items-stretch whitespace-normal rounded-lg border-2 bg-card p-2.5 text-left shadow-soft transition active:scale-[0.98] hover:border-primary">
                <div className="mb-2 grid h-20 place-items-center rounded-lg bg-secondary font-display text-2xl font-bold text-primary">
                  {p.image_url ? <ProductImage src={p.image_url} className="h-full w-full rounded-lg object-cover" /> : p.name.slice(0, 2).toUpperCase()}
                </div>
                <div className="line-clamp-2 text-base font-bold leading-tight">{p.name}</div>
                <div className="mt-auto flex items-end justify-between pt-2">
                  <span className="tabular text-lg font-bold text-primary">{show(Number(p.selling_price))}</span>
                  <span className={`text-xs ${low ? "font-semibold text-destructive" : "text-muted-foreground"}`}>{out ? "Out of stock" : `${Number(p.stock)} left`}</span>
                </div>
              </Button>
            );
          })}
          {!filtered.length && <p className="col-span-full py-12 text-center text-muted-foreground">No products found.</p>}
        </div>
      </section>

      <Sheet open={menuOpen} onOpenChange={setMenuOpen}>
        <SheetContent side="left" className="w-72 overflow-y-auto">
          <SheetHeader><SheetTitle>Till menu</SheetTitle></SheetHeader>
          <div className="mt-4 grid gap-2" onClick={(e) => { if ((e.target as HTMLElement).closest("[data-close]")) setMenuOpen(false); }}>
            <Button data-close variant="outline" className="h-12 justify-start" onClick={() => setDashboardOpen(true)}><ReceiptText className="h-5 w-5" />My day — today's report</Button>
            <TillSyncButton />
            <Button data-close variant="outline" className="h-12 justify-start" onClick={() => setReprintOpen(true)}><ReceiptText className="h-5 w-5" />Receipts</Button>
            <Button data-close variant="outline" className="h-12 justify-start" onClick={() => setHeldOpen(true)}><PlayCircle className="h-5 w-5" />Held sales ({held.length})</Button>
            <Button data-close variant="outline" className="h-12 justify-start" onClick={async () => { try { await queueAudit("NO_SALE_DRAWER_OPEN", { shift_id: shiftId }); await openDrawer(); toast.success("Drawer opened"); } catch (error) { toast.error(error instanceof Error ? error.message : "Drawer failed"); } }}><Archive className="h-5 w-5" />Open drawer</Button>
            <Button data-close variant="outline" className="h-12 justify-start" disabled={!lastReceipt} onClick={() => lastReceipt && void printReceipt(lastReceipt, settings)}><Printer className="h-5 w-5" />Reprint last receipt</Button>
            <Button data-close variant="outline" className="h-12 justify-start" onClick={() => setHwOpen(true)}><Settings2 className="h-5 w-5" />Printer & drawer setup</Button>
            <div className="mt-2 text-xs font-semibold uppercase text-muted-foreground">Product view</div>
            <div className="grid grid-cols-2 gap-2">
              <Button variant={view === "tile" ? "default" : "outline"} aria-pressed={view === "tile"} onClick={() => { setView("tile"); localStorage.setItem(deviceStorageKey("tilla-product-view"), "tile"); }}><LayoutGrid className="h-4 w-4" />Tiles</Button>
              <Button variant={view === "list" ? "default" : "outline"} aria-pressed={view === "list"} onClick={() => { setView("list"); localStorage.setItem(deviceStorageKey("tilla-product-view"), "list"); }}><List className="h-4 w-4" />List</Button>
            </div>
          </div>
        </SheetContent>
      </Sheet>

      {payCust && <AccountPaymentDialog customer={customer ?? null} customers={customers} shiftId={shiftId} zigRate={rate} randRate={randRate} randEnabled={randEnabled} onClose={() => setPayCust(false)} />}
      {addCust && <CustomerDialog customer={null} onClose={() => setAddCust(false)} onSaved={(c) => { qc.invalidateQueries({ queryKey: ["customers"] }); setCustomerId(c.id); }} />}
      {payOpen && <PayDialog total={total} currency={currency} rate={rate} randRate={randRate} customer={customer ?? null} onClose={() => setPayOpen(false)} onPay={complete} />}

      <RecentReceipts open={reprintOpen} onOpenChange={setReprintOpen} />
      <HardwareSettings open={hwOpen} onOpenChange={setHwOpen} />
      {me && dashboardOpen && <CashierDashboard open={dashboardOpen} onOpenChange={setDashboardOpen} cashier={me} products={products} />}
      <Dialog open={heldOpen} onOpenChange={setHeldOpen}>
        <DialogContent>
          <DialogHeader><DialogTitle>Held sales</DialogTitle></DialogHeader>
          {!held.length && <p className="text-sm text-muted-foreground">No held sales.</p>}
          {held.map((h) => (
            <div key={h.id} className="flex items-center justify-between rounded-lg border p-3">
              <div>
                <div className="text-sm font-semibold">{h.lines.length} items · {money(cartSubtotal(h.lines))}</div>
                <div className="text-xs text-muted-foreground">{new Date(h.at).toLocaleTimeString()}</div>
              </div>
              <div className="flex gap-1">
                <Button size="sm" onClick={() => { setLines(h.lines); saveHeld(held.filter((x) => x.id !== h.id)); setHeldOpen(false); }}>Resume</Button>
                <Button size="icon" variant="ghost" aria-label={`Discard held sale of ${h.lines.length} items`} onClick={() => saveHeld(held.filter((x) => x.id !== h.id))}><X className="h-4 w-4" /></Button>
              </div>
            </div>
          ))}
        </DialogContent>
      </Dialog>

      <Dialog open={!!receipt} onOpenChange={(o) => !o && setReceipt(null)}>
        <DialogContent className="max-w-sm">
          <DialogHeader><DialogTitle>Sale complete</DialogTitle></DialogHeader>
          {receipt && <SaleComplete receipt={receipt} onNext={() => { setReceipt(null); searchRef.current?.focus(); }} />}
        </DialogContent>
      </Dialog>
    </div>
  );
}

function PayDialog({ total, currency, rate, randRate, customer, onClose, onPay }: {
  total: number; currency: Currency; rate: number; randRate: number;
  customer: { id: string; name: string; credit_limit: number } | null;
  onClose: () => void; onPay: (p: Payment[]) => Promise<void>;
}) {
  const { data: types } = usePaymentTypes();
  const methods = activeTypes(types);
  const first = methods[0]?.code ?? "cash";
  const second = methods.find((t) => !t.is_cash && t.code !== first)?.code ?? first;
  const [payments, setPayments] = useState<Payment[]>([{ method: first, currency, amount: fromUSD(total, currency, rate, randRate) }]);
  const [busy, setBusy] = useState(false);
  const change = changeDueUSD(total, payments, rate, randRate);
  const isAccountType = (code: string) => !!(types?.find((t) => t.code === code) as { is_account?: boolean } | undefined)?.is_account;
  const upd = (i: number, p: Partial<Payment>) => setPayments((ps) => ps.map((x, k) => (k === i ? { ...x, ...p } : x)));

  return (
    <Dialog open onOpenChange={(o) => !o && onClose()}>
      <DialogContent className="max-w-lg">
        <DialogHeader><DialogTitle>Take payment · {money(fromUSD(total, currency, rate, randRate), currency)}</DialogTitle></DialogHeader>
        <div className="space-y-3">
          {payments.map((p, i) => (
            <div key={i} className="space-y-2">
              <div className="flex gap-2">
                <Select value={p.method} onValueChange={(v) => upd(i, { method: v as PayMethod })}>
                  <SelectTrigger className="w-40"><SelectValue /></SelectTrigger>
                  <SelectContent>{methods.map((t) => <SelectItem key={t.code} value={t.code}>{t.name}</SelectItem>)}</SelectContent>
                </Select>
                <Select value={p.currency} onValueChange={(v) => upd(i, { currency: v as Currency })}>
                  <SelectTrigger className="w-24"><SelectValue /></SelectTrigger>
                  <SelectContent><SelectItem value="USD">USD</SelectItem><SelectItem value="ZiG">ZiG</SelectItem><SelectItem value="ZAR" disabled={randRate <= 0}>Rand</SelectItem></SelectContent>
                </Select>
                <Input type="number" min={0} step="0.01" value={p.amount || ""} onChange={(e) => upd(i, { amount: Number(e.target.value) })} className="tabular flex-1" />
                {payments.length > 1 && <Button size="icon" variant="ghost" aria-label={`Remove this ${methodLabel(p.method)} payment`} onClick={() => setPayments(payments.filter((_, k) => k !== i))}><X className="h-4 w-4" /></Button>}
              </div>
              {acceptsPaymentReference(types?.find((t) => t.code === p.method)) && (
                <Input
                  aria-label={`${methodLabel(p.method)} reference or approval code`}
                  value={p.reference ?? ""}
                  onChange={(e) => upd(i, { reference: e.target.value })}
                  placeholder="Ref / approval code (optional)"
                  maxLength={80}
                />
              )}
            </div>
          ))}
          <Button variant="outline" size="sm" onClick={() => setPayments([...payments, { method: second, currency, amount: Math.max(0, fromUSD(-change, currency, rate, randRate)) }])}>
            <Plus className="h-4 w-4" />Split payment
          </Button>
          {payments.some((p) => isAccountType(p.method)) && !customer && (
            <p className="rounded-lg border border-destructive/40 bg-destructive/10 px-3 py-2 text-sm text-destructive">
              Choose the customer first — a payment on account needs a credit customer name.
            </p>
          )}
          <div className="space-y-1 rounded-xl border p-3">
            <div className="text-xs font-semibold uppercase tracking-wide text-muted-foreground">Payment allocation</div>
            {payments.filter((p) => p.amount > 0).map((p, i) => (
              <div key={i} className="flex items-baseline justify-between gap-2 text-sm">
                <span>
                  {methodLabel(p.method)}
                  {isAccountType(p.method) && (
                    <span className="ml-1 font-medium text-primary">
                      · on account{customer ? ` — ${customer.name}` : ""}
                    </span>
                  )}
                </span>
                <span className="tabular font-medium">
                  {money(p.amount, p.currency)}
                  {p.currency !== "USD" && <span className="ml-1 text-xs text-muted-foreground">({money(paidUSD([p], rate, randRate), "USD")})</span>}
                </span>
              </div>
            ))}
            <div className="flex justify-between border-t pt-1 text-sm font-semibold"><span>Sale total</span><span className="tabular">{money(total, "USD")}</span></div>
          </div>
          <div className="tabular rounded-xl bg-muted p-4">
            <div className="flex justify-between text-sm"><span>Paid</span><span>{money(fromUSD(paidUSD(payments, rate, randRate), currency, rate, randRate), currency)}</span></div>
            <div className={`flex justify-between font-display text-xl font-bold ${change < 0 ? "text-destructive" : "text-success"}`}>
              <span>{change < 0 ? "Still owed" : "Change"}</span>
              <span>{money(fromUSD(Math.abs(change), currency, rate, randRate), currency)}</span>
            </div>
            {change > 0 && currency === "USD" && <div className="text-right text-xs text-muted-foreground">or {money(fromUSD(change, "ZiG", rate), "ZiG")}</div>}
          </div>
          <Button size="lg" className="h-14 w-full text-lg" disabled={change < 0 || busy || !methods.length || (payments.some((p) => p.amount > 0 && isAccountType(p.method)) && !customer)}
            onClick={async () => { setBusy(true); try { await onPay(payments); } catch (e) { toast.error(e instanceof Error ? e.message : "Sale not saved. Keep this sale open and try again."); } finally { setBusy(false); } }}>
            Complete sale
          </Button>
        </div>
      </DialogContent>
    </Dialog>
  );
}
