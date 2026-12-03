import { useState } from "react";
import { useQuery, useQueryClient } from "@tanstack/react-query";
import { toast } from "sonner";
import { Trash2 } from "lucide-react";
import { supabase } from "@/integrations/supabase/client";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Dialog, DialogContent, DialogHeader, DialogTitle } from "@/components/ui/dialog";
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from "@/components/ui/select";
import { money } from "@/lib/pos";

type Line = { product_id: string; name: string; cost: number; quantity: string };

/** Owner takes cash or goods out of the business for good; posts to Owner's drawings (3200). */
export function DrawingDialog({ onClose }: { onClose: () => void }) {
  const qc = useQueryClient();
  const [kind, setKind] = useState<"cash" | "goods">("cash");
  const [currency, setCurrency] = useState("USD");
  const [amount, setAmount] = useState("");
  const [note, setNote] = useState("");
  const [search, setSearch] = useState("");
  const [lines, setLines] = useState<Line[]>([]);
  const [busy, setBusy] = useState(false);
  const { data: products } = useQuery({
    queryKey: ["drawing-products"],
    queryFn: async () => {
      const { data, error } = await supabase.from("products").select("id, name, cost_price, stock").eq("active", true).order("name").limit(2000);
      if (error) throw error;
      return data;
    },
  });
  const matches = search.trim() ? (products ?? []).filter((p) => p.name.toLowerCase().includes(search.toLowerCase())).slice(0, 8) : [];
  const goodsValue = lines.reduce((s, l) => s + Number(l.quantity || 0) * l.cost, 0);

  async function save() {
    setBusy(true);
    const { data, error } = await supabase.rpc("record_drawing", {
      p_kind: kind, p_currency: currency, p_amount: kind === "cash" ? Number(amount) : 0,
      p_items: kind === "goods" ? lines.map((l) => ({ product_id: l.product_id, quantity: Number(l.quantity) })) : [],
      p_note: note,
    });
    setBusy(false);
    if (error) { toast.error(error.message); return; }
    toast.success(`Drawing recorded (${data})`);
    for (const k of ["owner-drawings", "products", "reports", "open-shift", "accounting"]) qc.invalidateQueries({ queryKey: [k] });
    onClose();
  }

  return (
    <Dialog open onOpenChange={(o) => !o && onClose()}>
      <DialogContent className="max-w-lg">
        <DialogHeader><DialogTitle>Owner drawing</DialogTitle></DialogHeader>
        <p className="text-sm text-muted-foreground">Cash or goods the owner takes for personal use. It is not a sale or an expense and is never paid back.</p>
        <div className="grid grid-cols-2 gap-2">
          <Button variant={kind === "cash" ? "default" : "outline"} onClick={() => setKind("cash")}>Cash</Button>
          <Button variant={kind === "goods" ? "default" : "outline"} onClick={() => setKind("goods")}>Goods</Button>
        </div>
        {kind === "cash" ? (
          <div className="grid grid-cols-3 gap-2">
            <div className="col-span-2"><Label>Amount</Label><Input type="number" min="0" step="0.01" value={amount} onChange={(e) => setAmount(e.target.value)} /></div>
            <div><Label>Currency</Label>
              <Select value={currency} onValueChange={setCurrency}><SelectTrigger><SelectValue /></SelectTrigger>
                <SelectContent><SelectItem value="USD">USD</SelectItem><SelectItem value="ZiG">ZiG</SelectItem><SelectItem value="ZAR">Rand</SelectItem></SelectContent></Select></div>
            <p className="col-span-3 text-xs text-muted-foreground">If you have a shift open on this till, the cash is taken out of the drawer total.</p>
          </div>
        ) : (
          <div className="space-y-2">
            <Input placeholder="Search product…" value={search} onChange={(e) => setSearch(e.target.value)} />
            {matches.length > 0 && <div className="rounded border">{matches.map((p) => (
              <button key={p.id} type="button" className="flex w-full justify-between px-3 py-1.5 text-left text-sm hover:bg-muted"
                onClick={() => { if (!lines.some((l) => l.product_id === p.id)) setLines([...lines, { product_id: p.id, name: p.name, cost: Number(p.cost_price), quantity: "1" }]); setSearch(""); }}>
                <span>{p.name}</span><span className="text-muted-foreground">cost {money(Number(p.cost_price))} · {Number(p.stock)} in stock</span>
              </button>))}</div>}
            {lines.map((l, i) => (
              <div key={l.product_id} className="flex items-center gap-2 text-sm">
                <span className="flex-1">{l.name}</span>
                <Input className="w-20" type="number" min="0" step="any" value={l.quantity} onChange={(e) => setLines(lines.map((x, j) => j === i ? { ...x, quantity: e.target.value } : x))} />
                <span className="w-20 text-right">{money(Number(l.quantity || 0) * l.cost)}</span>
                <Button size="icon" variant="ghost" onClick={() => setLines(lines.filter((_, j) => j !== i))}><Trash2 className="h-4 w-4" /></Button>
              </div>))}
            <p className="text-right text-sm font-medium">Value at cost: {money(goodsValue)}</p>
          </div>
        )}
        <div><Label>Note (optional)</Label><Input value={note} onChange={(e) => setNote(e.target.value)} placeholder="e.g. Groceries for home" /></div>
        <Button disabled={busy || (kind === "cash" ? !(Number(amount) > 0) : lines.length === 0)} onClick={save}>Record drawing</Button>
      </DialogContent>
    </Dialog>
  );
}
