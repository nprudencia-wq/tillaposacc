import { createFileRoute } from "@tanstack/react-router";
import { useState } from "react";
import { useQuery } from "@tanstack/react-query";
import { supabase } from "@/integrations/supabase/client";
import { useStaff } from "@/hooks/use-staff";
import { Button } from "@/components/ui/button";
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from "@/components/ui/table";
import { DrawingDialog } from "@/components/DrawingDialog";
import { money } from "@/lib/pos";

const meta = { title: "Owner drawings — Tilla POS", description: "Record cash and goods the owner takes out of the business." };
export const Route = createFileRoute("/_authenticated/drawings")({
  head: () => ({ meta: [{ title: meta.title }, { name: "description", content: meta.description }, { property: "og:title", content: meta.title }, { property: "og:description", content: meta.description }, { property: "og:type", content: "website" }, { name: "twitter:card", content: "summary" }] }),
  component: DrawingsPage,
});

function DrawingsPage() {
  const { data: me } = useStaff();
  const owner = !!me?.roles.some((r) => r === "owner" || r === "admin");
  const [open, setOpen] = useState(false);
  const { data: list } = useQuery({
    queryKey: ["owner-drawings"], enabled: owner,
    queryFn: async () => {
      const { data, error } = await supabase.from("owner_drawings").select("*").order("created_at", { ascending: false }).limit(300);
      if (error) throw error;
      return data;
    },
  });
  if (me && !owner) return <div className="p-8 text-muted-foreground">Only the owner can record or view drawings.</div>;
  const total = (list ?? []).reduce((s, d) => s + Number(d.value_usd), 0);
  return (
    <div className="space-y-4 p-6">
      <div className="flex flex-wrap items-center gap-3">
        <div><h1 className="text-2xl font-bold">Owner drawings</h1>
          <p className="text-sm text-muted-foreground">Cash or goods taken for personal use. Goods are valued at cost and posted to Owner's drawings, not sales.</p></div>
        <Button className="ml-auto" onClick={() => setOpen(true)}>New drawing</Button>
      </div>
      <p className="text-sm">Total shown: <span className="font-semibold">{money(total)}</span></p>
      <Table>
        <TableHeader><TableRow><TableHead>Date</TableHead><TableHead>Type</TableHead><TableHead>Details</TableHead><TableHead>Journal</TableHead><TableHead className="text-right">Value (USD)</TableHead></TableRow></TableHeader>
        <TableBody>
          {(list ?? []).map((d) => {
            const items = (Array.isArray(d.items) ? d.items : []) as { name: string; quantity: number }[];
            return (
              <TableRow key={d.id}>
                <TableCell>{new Date(d.created_at).toLocaleString()}</TableCell>
                <TableCell className="capitalize">{d.kind}</TableCell>
                <TableCell>{d.kind === "cash" ? `${d.currency} ${Number(d.original_amount).toFixed(2)}${d.shift_id ? " · from till drawer" : ""}` : items.map((i) => `${i.quantity} × ${i.name}`).join(", ")}{d.note ? ` — ${d.note}` : ""}</TableCell>
                <TableCell>{d.journal_number}</TableCell>
                <TableCell className="text-right">{money(Number(d.value_usd))}</TableCell>
              </TableRow>);
          })}
          {list?.length === 0 && <TableRow><TableCell colSpan={5} className="text-center text-muted-foreground">No drawings yet.</TableCell></TableRow>}
        </TableBody>
      </Table>
      {open && <DrawingDialog onClose={() => setOpen(false)} />}
    </div>
  );
}
