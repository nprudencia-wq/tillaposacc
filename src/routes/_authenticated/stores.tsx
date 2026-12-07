import { createFileRoute, Link } from "@tanstack/react-router";
import { useMemo, useState } from "react";
import { useQuery, useQueryClient } from "@tanstack/react-query";
import { ArrowDownToLine, ArrowUpFromLine, ClipboardList, Download, MapPin, Pencil, Printer, RefreshCw, ExternalLink, BookOpen } from "lucide-react";
import { toast } from "sonner";
import { supabase } from "@/integrations/supabase/client";
import { useStaff } from "@/hooks/use-staff";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Badge } from "@/components/ui/badge";
import { Dialog, DialogContent, DialogHeader, DialogTitle } from "@/components/ui/dialog";
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from "@/components/ui/table";
import { binCard, binLocation, movementName, type BinMovement } from "@/lib/bin-card";
import { recordedStockValue, stockSource } from "@/lib/stock-integration";
import { exportExcel } from "@/lib/export";

export const Route = createFileRoute("/_authenticated/stores")({
  head: () => ({ meta: [
    { title: "Stores & bin cards — Tilla POS" },
    { name: "description", content: "Shop stock locations and product bin cards with receipts, issues and audited running balances." },
    { property: "og:title", content: "Stores & bin cards — Tilla POS" },
    { property: "og:description", content: "View product stock locations, receipts, issues and balances in Tilla Back Office." },
    { property: "og:type", content: "website" }, { name: "twitter:card", content: "summary" },
  ] }),
  component: StoresPage,
});

async function allRows<T>(load: (start: number, end: number) => PromiseLike<{ data: T[] | null; error: { message: string } | null }>) {
  const result: T[] = [];
  for (let start = 0; ; start += 1000) {
    const { data, error } = await load(start, start + 999);
    if (error) throw new Error(error.message);
    const rows = data ?? [];
    result.push(...rows);
    if (rows.length < 1000) return result;
  }
}
const dateTime = (value: string) => new Intl.DateTimeFormat("en-GB", { timeZone: "Africa/Harare", dateStyle: "short", timeStyle: "short" }).format(new Date(value));
const quantity = (value: number) => new Intl.NumberFormat("en-GB", { maximumFractionDigits: 3 }).format(value);

function StoresPage() {
  const { data: me } = useStaff();
  const storeId = me?.storeId;
  const qc = useQueryClient();
  const [search, setSearch] = useState("");
  const [selectedId, setSelectedId] = useState<string | null>(null);
  const [from, setFrom] = useState("");
  const [to, setTo] = useState("");
  const [editLocation, setEditLocation] = useState(false);
  const [location, setLocation] = useState("");
  const [saving, setSaving] = useState(false);
  const [exporting, setExporting] = useState(false);
  const [detail, setDetail] = useState<(BinMovement & { unit_cost_usd: number | null }) | null>(null);
  const canViewAccounts = me?.roles.some((role) => ["admin", "owner", "manager", "accountant"].includes(role)) && me?.perms.module_accounting !== false;
  const source = detail ? stockSource(detail.type, Number(detail.quantity)) : null;
  const catalog = useQuery({
    queryKey: ["stores-catalog", storeId], enabled: !!storeId,
    queryFn: async () => {
      if (!storeId) throw new Error("Your shop is not loaded");
      const [products, locations, branches, profiles] = await Promise.all([
        allRows((start, end) => supabase.from("products").select("id,name,sku,barcode,stock,min_stock,active").eq("store_id", storeId).order("name").order("id").range(start, end)),
        allRows((start, end) => supabase.from("product_bin_locations").select("product_id,location").eq("store_id", storeId).order("product_id").range(start, end)),
        allRows((start, end) => supabase.from("branches").select("id,name,is_main").eq("store_id", storeId).order("id").range(start, end)),
        allRows((start, end) => supabase.from("profiles").select("id,full_name").eq("store_id", storeId).order("id").range(start, end)),
      ]);
      return { products, locations, mainBranch: branches.find((b) => b.is_main), profiles };
    },
  });
  const products = catalog.data?.products ?? [];
  const locations = new Map(catalog.data?.locations.map((l) => [l.product_id, l.location]));
  const filtered = products.filter((p) => [p.name, p.sku, p.barcode, locations.get(p.id)].some((v) => v?.toLowerCase().includes(search.toLowerCase())));
  const product = filtered.find((p) => p.id === selectedId) ?? filtered[0];
  const movements = useQuery({
    queryKey: ["stores-bin-card", storeId, product?.id, !!canViewAccounts], enabled: !!storeId && !!product,
    queryFn: async () => {
      if (!storeId || !product) throw new Error("Choose a product");
      const rows = await allRows((start, end) => supabase.from("stock_movements").select("id,created_at,type,quantity,balance_after,reference,note,user_id,branch_id")
        .eq("store_id", storeId).eq("product_id", product.id).order("created_at").order("id").range(start, end));
      // Recorded costs are only released to accounting roles by the database.
      const costs = new Map<string, number | null>();
      if (canViewAccounts && rows.length) {
        const { data } = await supabase.rpc("stock_movement_costs", { p_ids: rows.map((r) => r.id) });
        (data ?? []).forEach((c) => costs.set(c.id, c.unit_cost_usd === null ? null : Number(c.unit_cost_usd)));
      }
      return rows.map((r) => ({ ...r, unit_cost_usd: costs.get(r.id) ?? null }));
    },
  });
  const invalidDates = !!from && !!to && from > to;
  const card = useMemo(() => binCard(movements.data ?? [], Number(product?.stock ?? 0), catalog.data?.mainBranch?.id ?? null, invalidDates ? "" : from, invalidDates ? "" : to), [movements.data, product?.stock, catalog.data?.mainBranch?.id, from, to, invalidDates]);
  const staff = new Map(catalog.data?.profiles.map((p) => [p.id, p.full_name]));

  async function saveLocation() {
    if (!product || saving) return;
    setSaving(true);
    try {
      const { error } = await supabase.rpc("save_product_bin_location", { p_product: product.id, p_location: binLocation(location) });
      if (error) throw new Error(error.message);
      await qc.invalidateQueries({ queryKey: ["stores-catalog", storeId] });
      setEditLocation(false); toast.success("Bin location saved");
    } catch (error) { toast.error(error instanceof Error ? error.message : "Could not save location"); }
    finally { setSaving(false); }
  }
  async function download() {
    if (!product) return;
    setExporting(true);
    try {
      const cols = [{ key: "date", label: "Date (Harare)" }, { key: "type", label: "Movement" }, { key: "reference", label: "Reference" }, { key: "received", label: "Received" }, { key: "issued", label: "Issued" }, { key: "balance", label: "Balance" }, { key: "gap", label: "Unreconciled difference" }, { key: "staff", label: "Staff" }, { key: "note", label: "Note" }];
      const opening = { date: from || "", type: "Opening balance", reference: "", received: 0, issued: 0, balance: card.opening, staff: "", note: `${product.name} · ${locations.get(product.id) || "Unassigned bin"}` };
      await exportExcel(`bin-card-${product.sku || product.id}`, "Bin card", cols, [opening, ...card.rows.map((m) => ({ date: dateTime(m.created_at), type: movementName(m.type), reference: m.reference ?? "", received: Math.max(0, Number(m.quantity)), issued: Math.max(0, -Number(m.quantity)), balance: Number(m.balance_after), gap: card.gaps.get(m.id) ?? 0, staff: m.user_id ? staff.get(m.user_id) ?? "Staff" : "System", note: m.note ?? "" }))]);
    } catch { toast.error("Could not export bin card"); } finally { setExporting(false); }
  }

  return <div className="mx-auto max-w-7xl p-4 lg:p-8">
    <header className="flex flex-wrap items-start justify-between gap-4">
      <div><h1 className="text-3xl font-bold">Stores</h1><p className="mt-1 text-muted-foreground">{catalog.data?.mainBranch?.name ?? "Main store"} · {products.length} stock items</p></div>
      <div className="flex flex-wrap gap-2 print:hidden">
        <Button asChild variant="outline"><Link to="/goods-received"><ArrowDownToLine className="h-4 w-4" />Goods received</Link></Button>
        <Button asChild variant="outline"><Link to="/stock"><ArrowUpFromLine className="h-4 w-4" />Stock issues & transfers</Link></Button>
        {canViewAccounts && <Button asChild variant="outline"><Link to="/accounting"><BookOpen className="h-4 w-4" />Accounting</Link></Button>}
        <Button variant="ghost" size="icon" aria-label="Refresh stores" disabled={catalog.isFetching || movements.isFetching} onClick={() => { void catalog.refetch(); void movements.refetch(); }}><RefreshCw className="h-4 w-4" /></Button>
      </div>
    </header>
    {catalog.isPending && <p className="py-8 text-muted-foreground" role="status">Loading stores…</p>}
    {catalog.isError && <p className="py-8 text-destructive" role="alert">{catalog.error.message}</p>}
    {catalog.data && <div className="mt-6 grid gap-8 xl:grid-cols-[320px_minmax(0,1fr)]">
      <section className="min-w-0 print:hidden">
        <Label htmlFor="stores-search">Stock items</Label>
        <Input id="stores-search" className="mt-2" placeholder="Product, SKU or bin…" value={search} onChange={(e) => setSearch(e.target.value)} />
        <div className="mt-3 max-h-[240px] overflow-y-auto border-y border-border xl:max-h-[600px]">
          {filtered.map((p) => <Button key={p.id} variant="ghost" onClick={() => setSelectedId(p.id)} className={`h-auto w-full justify-between gap-3 rounded-none border-b border-border px-3 py-3 text-left ${product?.id === p.id ? "bg-accent text-accent-foreground" : ""}`}>
            <span className="min-w-0 whitespace-normal"><span className="block font-semibold">{p.name}</span><span className="mt-1 block text-xs font-normal text-muted-foreground">{p.sku || "No SKU"} · {locations.get(p.id) || "Unassigned bin"}{!p.active && " · Inactive"}</span></span>
            <span className={`shrink-0 tabular-nums ${Number(p.stock) <= Number(p.min_stock) ? "text-destructive" : ""}`}>{quantity(Number(p.stock))}</span>
          </Button>)}
          {!filtered.length && <p className="py-8 text-sm text-muted-foreground">No matching stock items.</p>}
        </div>
      </section>
      <section id="bin-card-print" className="min-w-0">
        {product ? <>
          <div className="flex flex-wrap items-start justify-between gap-3 border-b border-border pb-4">
            <div><div className="flex items-center gap-2 text-sm text-muted-foreground"><ClipboardList className="h-4 w-4" />Bin card</div><h2 className="mt-1 text-2xl font-semibold">{product.name}</h2>
              <div className="mt-2 flex flex-wrap items-center gap-2 text-sm text-muted-foreground"><MapPin className="h-4 w-4" />{locations.get(product.id) || "Unassigned bin"}
                {me?.canManageStock && <Button variant="ghost" size="icon" className="h-7 w-7 print:hidden" aria-label="Edit bin location" onClick={() => { setLocation(locations.get(product.id) ?? ""); setEditLocation(true); }}><Pencil className="h-3.5 w-3.5" /></Button>}
                {product.sku && <Badge variant="outline">{product.sku}</Badge>}
              </div>
            </div>
            <div className="text-right"><div className="text-sm text-muted-foreground">Current stock</div><div className="mt-1 text-2xl font-semibold tabular-nums">{quantity(Number(product.stock))}</div></div>
          </div>
          <div className="mt-4 flex flex-wrap items-end gap-3 print:hidden">
            <div><Label htmlFor="bin-from">From</Label><Input id="bin-from" type="date" value={from} onChange={(e) => setFrom(e.target.value)} /></div>
            <div><Label htmlFor="bin-to">To</Label><Input id="bin-to" type="date" value={to} onChange={(e) => setTo(e.target.value)} /></div>
            <Button variant="ghost" onClick={() => { setFrom(""); setTo(""); }}>All dates</Button>
            <div className="ml-auto flex gap-1"><Button variant="outline" size="icon" aria-label="Export bin card" title="Export bin card" disabled={movements.isPending || movements.isError || invalidDates || exporting} onClick={() => void download()}><Download className="h-4 w-4" /></Button>
              <Button variant="outline" size="icon" aria-label="Print bin card" title="Print bin card" disabled={movements.isPending || movements.isError || invalidDates} onClick={() => window.print()}><Printer className="h-4 w-4" /></Button></div>
          </div>
          <p className="hidden print:block">{catalog.data.mainBranch?.name ?? "Main store"} · {from || "First record"} to {to || "Latest record"}</p>
          {invalidDates ? <p role="alert" className="mt-4 text-destructive">End date must not be before start date.</p> : movements.isPending ? <p role="status" className="py-8 text-muted-foreground">Loading bin card…</p> : movements.isError ? <p role="alert" className="py-8 text-destructive">{movements.error.message}</p> : <>
            <div className="my-5 grid grid-cols-2 gap-4 border-y border-border py-4 sm:grid-cols-4">{([ ["Opening", card.opening], ["Received", card.received], ["Issued", card.issued], ["Closing", card.closing] ] as const).map(([label, value]) => <div key={label}><div className="text-sm text-muted-foreground">{label}</div><div className="mt-1 text-xl font-semibold tabular-nums">{quantity(value)}</div></div>)}</div>
            {card.gaps.size > 0 && <p className="mb-4 text-sm text-destructive">Unreconciled historical balances · {card.gaps.size} {card.gaps.size === 1 ? "entry" : "entries"} · net difference {quantity(card.variance)} units</p>}
            <div className="overflow-x-auto"><Table>
              <TableHeader><TableRow><TableHead>Date · Harare</TableHead><TableHead>Movement / reference</TableHead><TableHead className="text-right">Received</TableHead><TableHead className="text-right">Issued</TableHead><TableHead className="text-right">Balance</TableHead><TableHead>Staff / note</TableHead></TableRow></TableHeader>
              <TableBody><TableRow><TableCell colSpan={4}>Opening balance{from && ` · ${from}`}</TableCell><TableCell className="text-right font-semibold tabular-nums">{quantity(card.opening)}</TableCell><TableCell /></TableRow>
                {card.rows.map((m) => <TableRow key={m.id}><TableCell className="whitespace-nowrap text-xs">{dateTime(m.created_at)}</TableCell><TableCell><div className="flex items-center gap-2"><span className="font-medium">{movementName(m.type)}</span><Button variant="ghost" size="icon" className="h-7 w-7 shrink-0 print:hidden" aria-label={`View ${m.reference || movementName(m.type)} movement`} title="Movement & accounting" onClick={() => { const row = movements.data?.find((item) => item.id === m.id); if (row) setDetail(row); }}><ExternalLink className="h-3.5 w-3.5" /></Button></div><span className="block text-xs text-muted-foreground">{m.reference || "—"}</span></TableCell><TableCell className="text-right tabular-nums">{m.quantity > 0 ? quantity(Number(m.quantity)) : "—"}</TableCell><TableCell className="text-right tabular-nums">{m.quantity < 0 ? quantity(-Number(m.quantity)) : "—"}</TableCell><TableCell className="text-right font-semibold tabular-nums">{quantity(Number(m.balance_after))}{card.gaps.has(m.id) && <span className="block text-xs font-normal text-destructive">Gap {quantity(card.gaps.get(m.id) ?? 0)}</span>}</TableCell><TableCell className="max-w-48 whitespace-normal text-xs"><span>{m.user_id ? staff.get(m.user_id) ?? "Staff" : "System"}</span>{m.note && <span className="mt-1 block text-muted-foreground">{m.note}</span>}</TableCell></TableRow>)}
                {!card.rows.length && <TableRow><TableCell colSpan={6} className="py-8 text-center text-muted-foreground">No stock movements in this period.</TableCell></TableRow>}
                <TableRow><TableCell colSpan={4} className="font-semibold">Closing balance{to && ` · ${to}`}</TableCell><TableCell className="text-right font-semibold tabular-nums">{quantity(card.closing)}</TableCell><TableCell /></TableRow>
              </TableBody>
            </Table></div>
          </>}
        </> : <div className="py-16 text-muted-foreground">No stock item selected.</div>}
      </section>
    </div>}
    <Dialog open={detail !== null} onOpenChange={(open) => { if (!open) setDetail(null); }}><DialogContent><DialogHeader><DialogTitle>Stock movement · {detail ? movementName(detail.type) : ""}</DialogTitle></DialogHeader>
      {detail && source && <div className="space-y-5">
        <dl className="grid grid-cols-2 gap-3 text-sm">
          <div><dt className="text-muted-foreground">Date · Harare</dt><dd>{dateTime(detail.created_at)}</dd></div>
          <div><dt className="text-muted-foreground">Reference</dt><dd>{detail.reference || "—"}</dd></div>
          <div><dt className="text-muted-foreground">Quantity</dt><dd>{quantity(Number(detail.quantity))}</dd></div>
          <div><dt className="text-muted-foreground">Balance after</dt><dd>{quantity(Number(detail.balance_after))}</dd></div>
          <div><dt className="text-muted-foreground">Staff</dt><dd>{detail.user_id ? staff.get(detail.user_id) ?? "Staff" : "System"}</dd></div>
        </dl>
        {detail.note && <p className="text-sm text-muted-foreground">{detail.note}</p>}
        {canViewAccounts && <section className="border-y border-border py-4"><h3 className="font-semibold">Accounting treatment</h3>
          {source.posting === "none" ? <p className="mt-2 text-sm text-muted-foreground">{detail.type.startsWith("transfer_") ? "Internal transfer · no change in total business stock value." : "No automatic stock-ledger posting for this movement type."}</p> : <dl className="mt-3 space-y-2 text-sm"><div><dt className="text-muted-foreground">Debit</dt><dd>{source.debit}</dd></div><div><dt className="text-muted-foreground">Credit</dt><dd>{source.credit}</dd></div><div><dt className="text-muted-foreground">{source.posting === "movement" ? "Stock-ledger value" : "Recorded movement cost"}</dt><dd>{detail.unit_cost_usd === null ? "Unavailable" : `US$${(recordedStockValue(Number(detail.quantity), Number(detail.unit_cost_usd)) ?? 0).toFixed(2)}`}</dd></div><div><dt className="text-muted-foreground">Posting source</dt><dd>{source.posting === "movement" ? "Stock movement" : source.label}</dd></div></dl>}
        </section>}
        <div className="flex flex-wrap justify-end gap-2">
          {me?.perms[source.permission] !== false && (source.path !== "/drawings" || me?.isOwner) && <Button asChild variant="outline"><Link to={source.path}><ExternalLink className="h-4 w-4" />{source.label}</Link></Button>}
          {canViewAccounts && <Button asChild><Link to="/accounting"><BookOpen className="h-4 w-4" />Accounting</Link></Button>}
        </div>
      </div>}
    </DialogContent></Dialog>
    <Dialog open={editLocation} onOpenChange={(open) => { if (!saving) setEditLocation(open); }}><DialogContent><DialogHeader><DialogTitle>Bin location · {product?.name}</DialogTitle></DialogHeader>
      <form onSubmit={(e) => { e.preventDefault(); void saveLocation(); }} className="space-y-4"><div><Label htmlFor="bin-location">Bin / shelf / rack</Label><Input id="bin-location" value={location} maxLength={80} onChange={(e) => setLocation(e.target.value)} placeholder="Rack A / Shelf 2 / Bin 03" /></div><div className="flex justify-end gap-2"><Button type="button" variant="outline" disabled={saving} onClick={() => setEditLocation(false)}>Cancel</Button><Button type="submit" disabled={saving}>{saving ? "Saving…" : "Save location"}</Button></div></form>
    </DialogContent></Dialog>
  </div>;
}