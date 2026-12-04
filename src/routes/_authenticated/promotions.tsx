import { createFileRoute } from "@tanstack/react-router";
import { useMemo, useState } from "react";
import { useQuery, useQueryClient } from "@tanstack/react-query";
import { toast } from "sonner";
import { Gift, Plus, Tag, Trash2 } from "lucide-react";
import { supabase } from "@/integrations/supabase/client";
import { useSettings, useStaff } from "@/hooks/use-staff";
import { useCustomers } from "@/components/Customers";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Switch } from "@/components/ui/switch";
import { Badge } from "@/components/ui/badge";
import { Tabs, TabsContent, TabsList, TabsTrigger } from "@/components/ui/tabs";
import { Dialog, DialogContent, DialogHeader, DialogTitle } from "@/components/ui/dialog";
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from "@/components/ui/select";
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from "@/components/ui/table";
import { PROMO_KIND_LABEL, promoRunning, type PromoKind, type Promotion } from "@/lib/promotions";
import { useLoyaltyBalances, usePromotions } from "@/lib/use-promotions";
import { money } from "@/lib/pos";

export const Route = createFileRoute("/_authenticated/promotions")({
  head: () => ({ meta: [
    { title: "Promotions & loyalty — Tilla POS" },
    { name: "description", content: "Run till promotions and a customer loyalty points programme." },
    { property: "og:title", content: "Promotions & loyalty — Tilla POS" },
    { property: "og:description", content: "Run till promotions and a customer loyalty points programme." },
    { property: "og:type", content: "website" }, { name: "twitter:card", content: "summary" },
  ] }),
  component: PromotionsPage,
});

const DAYS = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];
type Draft = Omit<Promotion, "id"> & { id?: string };
const empty: Draft = { name: "", kind: "item_percent", product_id: null, category_id: null, value: 10, min_spend: 0, buy_qty: 2, get_qty: 1, starts_on: null, ends_on: null, days: [], active: true };

function PromotionsPage() {
  const { data: me } = useStaff();
  const can = !!me?.canManagePaymentTypes;
  return (
    <div className="mx-auto max-w-6xl space-y-4 p-4 md:p-6">
      <div>
        <h1 className="font-display text-2xl font-bold">Promotions & loyalty</h1>
        <p className="text-sm text-muted-foreground">Promotions apply automatically at the till. Customers earn points on every sale and spend them later.</p>
      </div>
      <Tabs defaultValue="promos">
        <TabsList><TabsTrigger value="promos"><Tag className="mr-1 h-4 w-4" />Promotions</TabsTrigger><TabsTrigger value="loyalty"><Gift className="mr-1 h-4 w-4" />Loyalty points</TabsTrigger></TabsList>
        <TabsContent value="promos"><PromoList can={can} /></TabsContent>
        <TabsContent value="loyalty"><Loyalty can={can} /></TabsContent>
      </Tabs>
    </div>
  );
}

function useCatalog() {
  return useQuery({
    queryKey: ["promo-catalog"],
    queryFn: async () => {
      const [p, c] = await Promise.all([
        supabase.from("products").select("id,name").eq("active", true).order("name").limit(2000),
        supabase.from("categories").select("id,name").order("name"),
      ]);
      if (p.error) throw p.error; if (c.error) throw c.error;
      return { products: p.data ?? [], categories: c.data ?? [] };
    },
  });
}

function describe(p: Promotion | Draft, names: Record<string, string>) {
  const target = p.product_id ? names[p.product_id] : p.category_id ? names[p.category_id] : "all items";
  switch (p.kind) {
    case "item_percent": return `${p.value}% off ${target}`;
    case "item_fixed": return `${money(p.value)} off each ${target}`;
    case "bogo": return `Buy ${p.buy_qty} get ${p.get_qty} free — ${target}`;
    case "spend_percent": return `Spend ${money(p.min_spend)}+, get ${p.value}% off`;
    case "spend_fixed": return `Spend ${money(p.min_spend)}+, get ${money(p.value)} off`;
  }
}

function PromoList({ can }: { can: boolean }) {
  const qc = useQueryClient();
  const { data: promos = [] } = usePromotions();
  const { data: cat } = useCatalog();
  const names = useMemo(() => Object.fromEntries([...(cat?.products ?? []), ...(cat?.categories ?? [])].map((x) => [x.id, x.name])), [cat]);
  const [edit, setEdit] = useState<Draft | null>(null);
  const refresh = () => qc.invalidateQueries({ queryKey: ["promotions"] });

  async function toggle(p: Promotion, active: boolean) {
    const { error } = await supabase.from("promotions").update({ active }).eq("id", p.id);
    if (error) toast.error(error.message); else refresh();
  }
  async function remove(p: Promotion) {
    if (!window.confirm(`Delete "${p.name}"? Past sales keep their discounts.`)) return;
    const { error } = await supabase.from("promotions").delete().eq("id", p.id);
    if (error) toast.error(error.message); else { toast.success("Promotion deleted"); refresh(); }
  }

  return (
    <div className="space-y-3">
      {can && <Button onClick={() => setEdit({ ...empty })}><Plus className="h-4 w-4" />New promotion</Button>}
      <div className="overflow-x-auto rounded-lg border bg-card">
        <Table>
          <TableHeader><TableRow><TableHead>Promotion</TableHead><TableHead>Offer</TableHead><TableHead>When</TableHead><TableHead>Status</TableHead><TableHead className="text-right">On</TableHead>{can && <TableHead />}</TableRow></TableHeader>
          <TableBody>
            {!promos.length && <TableRow><TableCell colSpan={6} className="py-8 text-center text-muted-foreground">No promotions yet. Create one like "Bread Friday: 10% off bakery".</TableCell></TableRow>}
            {promos.map((p) => (
              <TableRow key={p.id}>
                <TableCell className="font-semibold">{can ? <button className="text-left underline-offset-2 hover:underline" onClick={() => setEdit(p)}>{p.name}</button> : p.name}<div className="text-xs font-normal text-muted-foreground">{PROMO_KIND_LABEL[p.kind]}</div></TableCell>
                <TableCell>{describe(p, names)}</TableCell>
                <TableCell className="text-xs">{p.starts_on || p.ends_on ? `${p.starts_on ?? "…"} → ${p.ends_on ?? "…"}` : "Always"}{p.days?.length ? <div>{p.days.map((d) => DAYS[d - 1]).join(", ")}</div> : null}</TableCell>
                <TableCell>{promoRunning(p) ? <Badge>Running now</Badge> : <Badge variant="secondary">Not running</Badge>}</TableCell>
                <TableCell className="text-right"><Switch checked={p.active} disabled={!can} onCheckedChange={(v) => toggle(p, v)} aria-label={`Turn ${p.name} on or off`} /></TableCell>
                {can && <TableCell><Button size="icon" variant="ghost" className="text-destructive" aria-label={`Delete ${p.name}`} onClick={() => remove(p)}><Trash2 className="h-4 w-4" /></Button></TableCell>}
              </TableRow>
            ))}
          </TableBody>
        </Table>
      </div>
      <p className="text-xs text-muted-foreground">Each item gets its single best promotion, then the best spend offer applies to the rest. Items with a changed price get no promotion. Promotions need the internet at the till.</p>
      {edit && <PromoDialog draft={edit} products={cat?.products ?? []} categories={cat?.categories ?? []} onClose={() => setEdit(null)} onSaved={() => { setEdit(null); refresh(); }} />}
    </div>
  );
}

function PromoDialog({ draft, products, categories, onClose, onSaved }: { draft: Draft; products: { id: string; name: string }[]; categories: { id: string; name: string }[]; onClose: () => void; onSaved: () => void }) {
  const [d, setD] = useState<Draft>(draft);
  const [busy, setBusy] = useState(false);
  const set = (patch: Partial<Draft>) => setD((x) => ({ ...x, ...patch }));
  const itemKind = ["item_percent", "item_fixed", "bogo"].includes(d.kind);
  const target = d.product_id ? `p:${d.product_id}` : d.category_id ? `c:${d.category_id}` : "all";

  async function save() {
    if (!d.name.trim()) { toast.error("Give the promotion a name"); return; }
    setBusy(true);
    const row = { name: d.name.trim(), kind: d.kind, product_id: itemKind ? d.product_id : null, category_id: itemKind ? d.category_id : null, value: Number(d.value) || 0, min_spend: Number(d.min_spend) || 0, buy_qty: Math.max(1, Math.floor(d.buy_qty)), get_qty: Math.max(1, Math.floor(d.get_qty)), starts_on: d.starts_on || null, ends_on: d.ends_on || null, days: d.days, active: d.active };
    const { error } = d.id ? await supabase.from("promotions").update(row).eq("id", d.id) : await supabase.from("promotions").insert(row);
    setBusy(false);
    if (error) toast.error(error.message); else { toast.success("Promotion saved"); onSaved(); }
  }

  return (
    <Dialog open onOpenChange={(o) => !o && onClose()}>
      <DialogContent className="max-h-[90vh] overflow-y-auto">
        <DialogHeader><DialogTitle>{d.id ? "Edit promotion" : "New promotion"}</DialogTitle></DialogHeader>
        <div className="space-y-3">
          <div><Label htmlFor="pn">Name</Label><Input id="pn" value={d.name} onChange={(e) => set({ name: e.target.value })} placeholder="Weekend drinks special" /></div>
          <div><Label>Type</Label>
            <Select value={d.kind} onValueChange={(v) => set({ kind: v as PromoKind })}>
              <SelectTrigger><SelectValue /></SelectTrigger>
              <SelectContent>{(Object.keys(PROMO_KIND_LABEL) as PromoKind[]).map((k) => <SelectItem key={k} value={k}>{PROMO_KIND_LABEL[k]}</SelectItem>)}</SelectContent>
            </Select>
          </div>
          {itemKind && <div><Label>Applies to</Label>
            <Select value={target} onValueChange={(v) => set(v === "all" ? { product_id: null, category_id: null } : v.startsWith("p:") ? { product_id: v.slice(2), category_id: null } : { category_id: v.slice(2), product_id: null })}>
              <SelectTrigger><SelectValue /></SelectTrigger>
              <SelectContent>
                <SelectItem value="all">All items</SelectItem>
                {categories.map((c) => <SelectItem key={c.id} value={`c:${c.id}`}>Category: {c.name}</SelectItem>)}
                {products.map((p) => <SelectItem key={p.id} value={`p:${p.id}`}>{p.name}</SelectItem>)}
              </SelectContent>
            </Select>
          </div>}
          {d.kind === "bogo" ? (
            <div className="grid grid-cols-2 gap-2">
              <div><Label htmlFor="bq">Buy</Label><Input id="bq" type="number" min={1} value={d.buy_qty} onChange={(e) => set({ buy_qty: Number(e.target.value) })} /></div>
              <div><Label htmlFor="gq">Get free</Label><Input id="gq" type="number" min={1} value={d.get_qty} onChange={(e) => set({ get_qty: Number(e.target.value) })} /></div>
            </div>
          ) : (
            <div className="grid grid-cols-2 gap-2">
              <div><Label htmlFor="pv">{d.kind.endsWith("percent") ? "Percent off" : "US$ off"}</Label><Input id="pv" type="number" min={0} step="0.01" value={d.value} onChange={(e) => set({ value: Number(e.target.value) })} /></div>
              {!itemKind && <div><Label htmlFor="ms">Minimum spend (US$)</Label><Input id="ms" type="number" min={0} step="0.01" value={d.min_spend} onChange={(e) => set({ min_spend: Number(e.target.value) })} /></div>}
            </div>
          )}
          <div className="grid grid-cols-2 gap-2">
            <div><Label htmlFor="sd">Starts</Label><Input id="sd" type="date" value={d.starts_on ?? ""} onChange={(e) => set({ starts_on: e.target.value || null })} /></div>
            <div><Label htmlFor="ed">Ends</Label><Input id="ed" type="date" value={d.ends_on ?? ""} onChange={(e) => set({ ends_on: e.target.value || null })} /></div>
          </div>
          <div><Label>Days (none = every day)</Label>
            <div className="mt-1 flex flex-wrap gap-1">{DAYS.map((n, i) => { const on = d.days.includes(i + 1); return <Button key={n} type="button" size="sm" variant={on ? "default" : "outline"} aria-pressed={on} onClick={() => set({ days: on ? d.days.filter((x) => x !== i + 1) : [...d.days, i + 1].sort() })}>{n}</Button>; })}</div>
          </div>
          <div className="flex items-center gap-2"><Switch id="pa" checked={d.active} onCheckedChange={(v) => set({ active: v })} /><Label htmlFor="pa">Active</Label></div>
          <Button className="w-full" disabled={busy} onClick={save}>{busy ? "Saving…" : "Save promotion"}</Button>
        </div>
      </DialogContent>
    </Dialog>
  );
}

function Loyalty({ can }: { can: boolean }) {
  const qc = useQueryClient();
  const { data: settings } = useSettings();
  const { data: customers = [] } = useCustomers();
  const { data: balances = {} } = useLoyaltyBalances();
  const [form, setForm] = useState<{ enabled: boolean; spend: number; value: number; min: number } | null>(null);
  const f = form ?? { enabled: !!settings?.loyalty_enabled, spend: Number(settings?.loyalty_spend_per_point ?? 1), value: Number(settings?.loyalty_point_value ?? 0.01), min: Number(settings?.loyalty_min_redeem ?? 50) };
  const [search, setSearch] = useState("");

  async function save() {
    if (!(f.spend > 0) || !(f.value > 0) || !(f.min >= 1)) { toast.error("Enter amounts above zero"); return; }
    const { error } = await supabase.from("settings").update({ loyalty_enabled: f.enabled, loyalty_spend_per_point: f.spend, loyalty_point_value: f.value, loyalty_min_redeem: Math.floor(f.min) }).eq("store_id", settings?.store_id ?? "");
    if (error) toast.error(error.message); else { toast.success("Loyalty settings saved"); setForm(null); void qc.invalidateQueries({ queryKey: ["settings"] }); }
  }
  async function adjust(id: string, name: string) {
    const pts = window.prompt(`Points to add for ${name} (use a minus sign to remove)`);
    if (!pts) return;
    const n = Math.trunc(Number(pts));
    if (!n) { toast.error("Enter whole points"); return; }
    const note = window.prompt("Reason for the change");
    if (!note?.trim()) return;
    const { error } = await supabase.rpc("adjust_loyalty_points", { p_customer: id, p_points: n, p_note: note });
    if (error) toast.error(error.message); else { toast.success("Points updated"); void qc.invalidateQueries({ queryKey: ["loyalty-ledger"] }); }
  }
  const list = customers.filter((c) => c.active && (!search || c.name.toLowerCase().includes(search.toLowerCase()) || c.phone?.includes(search)));

  return (
    <div className="grid gap-4 lg:grid-cols-[360px_1fr]">
      <div className="space-y-3 rounded-lg border bg-card p-4">
        <h2 className="font-semibold">Programme rules</h2>
        <div className="flex items-center gap-2"><Switch id="le" checked={f.enabled} disabled={!can} onCheckedChange={(v) => setForm({ ...f, enabled: v })} /><Label htmlFor="le">Loyalty points on</Label></div>
        <div><Label htmlFor="ls">Spend for 1 point (US$)</Label><Input id="ls" type="number" min={0.01} step="0.01" disabled={!can} value={f.spend} onChange={(e) => setForm({ ...f, spend: Number(e.target.value) })} /></div>
        <div><Label htmlFor="lv">Value of 1 point (US$)</Label><Input id="lv" type="number" min={0.001} step="0.001" disabled={!can} value={f.value} onChange={(e) => setForm({ ...f, value: Number(e.target.value) })} /></div>
        <div><Label htmlFor="lm">Minimum points to redeem</Label><Input id="lm" type="number" min={1} disabled={!can} value={f.min} onChange={(e) => setForm({ ...f, min: Number(e.target.value) })} /></div>
        <p className="text-xs text-muted-foreground">Example: spend {money(f.spend * 100)} → 100 points, worth {money(100 * f.value)} off a later sale. Points are earned on what the customer pays after discounts, online sales only.</p>
        {can && <Button className="w-full" onClick={save} disabled={!form}>Save rules</Button>}
      </div>
      <div className="space-y-2">
        <Input placeholder="Search customers" value={search} onChange={(e) => setSearch(e.target.value)} className="max-w-xs" />
        <div className="overflow-x-auto rounded-lg border bg-card">
          <Table>
            <TableHeader><TableRow><TableHead>Customer</TableHead><TableHead className="text-right">Points</TableHead><TableHead className="text-right">Worth</TableHead>{can && <TableHead />}</TableRow></TableHeader>
            <TableBody>
              {list.map((c) => { const b = balances[c.id] ?? 0; return (
                <TableRow key={c.id}>
                  <TableCell>{c.name}<div className="text-xs text-muted-foreground">{c.phone}</div></TableCell>
                  <TableCell className="tabular text-right font-semibold">{b}</TableCell>
                  <TableCell className="tabular text-right">{money(b * f.value)}</TableCell>
                  {can && <TableCell className="text-right"><Button size="sm" variant="outline" onClick={() => adjust(c.id, c.name)}>Adjust</Button></TableCell>}
                </TableRow>); })}
              {!list.length && <TableRow><TableCell colSpan={4} className="py-6 text-center text-muted-foreground">No customers found.</TableCell></TableRow>}
            </TableBody>
          </Table>
        </div>
      </div>
    </div>
  );
}
