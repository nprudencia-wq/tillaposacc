import { useState } from "react";
import { useQuery, useQueryClient } from "@tanstack/react-query";
import { ListChecks, Plus, Save } from "lucide-react";
import { toast } from "sonner";
import { supabase } from "@/integrations/supabase/client";
import { useStaff } from "@/hooks/use-staff";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Switch } from "@/components/ui/switch";
import { Dialog, DialogContent, DialogHeader, DialogTitle, DialogDescription, DialogFooter } from "@/components/ui/dialog";
import { allocatedAllowances, allowanceTotal, selectedAllowance, type AllowanceItem } from "@/lib/payroll";

function useAllowanceTypes() {
  const { data: me } = useStaff();
  return useQuery({ queryKey: ["payroll-allowance-types", me?.storeId], enabled: !!me?.storeId, queryFn: async () => {
    if (!me?.storeId) return [];
    const { data, error } = await supabase.from("payroll_allowance_types").select("*").eq("store_id", me.storeId).order("name");
    if (error) throw error;
    return data ?? [];
  } });
}

export function AllowanceCatalogue() {
  const { data: me } = useStaff();
  const { data: types = [], isPending, error } = useAllowanceTypes();
  const qc = useQueryClient();
  const [newName, setNewName] = useState("");
  const [newAmount, setNewAmount] = useState("0");
  const [busy, setBusy] = useState(false);
  const [edit, setEdit] = useState<Record<string, { name: string; amount: string; active: boolean }>>({});
  async function save(id?: string) {
    if (!me?.storeId) return;
    const values = id ? edit[id] : { name: newName, amount: newAmount, active: true };
    if (!values) return;
    const name = values.name.trim();
    if (!name || name.length > 80) { toast.error("Enter an allowance name of up to 80 characters"); return; }
    setBusy(true);
    try {
      const payload = { name, default_amount: selectedAllowance(true, values.amount), active: values.active };
      const result = id
        ? await supabase.from("payroll_allowance_types").update(payload).eq("id", id).eq("store_id", me.storeId)
        : await supabase.from("payroll_allowance_types").insert({ ...payload, store_id: me.storeId });
      if (result.error) throw result.error;
      if (id) setEdit(({ [id]: _, ...rest }) => rest); else { setNewName(""); setNewAmount("0"); }
      await qc.invalidateQueries({ queryKey: ["payroll-allowance-types"] });
      toast.success("Allowance saved");
    } catch (e) { toast.error(e instanceof Error ? e.message : "Could not save allowance"); }
    finally { setBusy(false); }
  }
  return <div className="mt-4 space-y-4">
    <div className="flex flex-wrap items-end gap-3">
      <label className="min-w-48 flex-1 text-sm">Allowance name<Input value={newName} maxLength={80} onChange={(e) => setNewName(e.target.value)} aria-label="New allowance name" className="mt-1" /></label>
      <label className="text-sm">Suggested monthly US$<Input type="number" min="0" step="0.01" value={newAmount} onChange={(e) => setNewAmount(e.target.value)} aria-label="New allowance amount" className="mt-1 w-40" /></label>
      <Button disabled={busy || !newName.trim()} onClick={() => save()}><Plus className="mr-2 size-4" />Add allowance</Button>
    </div>
    {isPending && <p className="text-muted-foreground">Loading allowances…</p>}
    {error && <p className="text-destructive">Could not load allowances: {error.message}</p>}
    <div className="divide-y border-y">
      {types.map((type) => {
        const e = edit[type.id] ?? { name: type.name, amount: String(type.default_amount), active: type.active };
        const set = (patch: Partial<typeof e>) => setEdit((prev) => ({ ...prev, [type.id]: { ...e, ...patch } }));
        return <div key={type.id} className="flex flex-wrap items-center gap-3 py-3">
          <Input className="min-w-40 flex-1" aria-label={`Allowance name ${type.name}`} maxLength={80} value={e.name} onChange={(x) => set({ name: x.target.value })} />
          <Input className="w-28" aria-label={`Suggested amount for ${type.name}`} type="number" min="0" step="0.01" value={e.amount} onChange={(x) => set({ amount: x.target.value })} />
          <div className="flex w-28 items-center gap-2"><Switch aria-label={`Active allowance ${type.name}`} checked={e.active} onCheckedChange={(active) => set({ active })} /><span className="text-sm">{e.active ? "Active" : "Inactive"}</span></div>
          <Button variant="outline" size="icon" title={`Save ${type.name}`} aria-label={`Save ${type.name}`} disabled={busy || !edit[type.id]} onClick={() => save(type.id)}><Save className="size-4" /></Button>
        </div>;
      })}
    </div>
  </div>;
}

export function WorkerAllowancePicker({ name, items, onChange }: { name: string; items: AllowanceItem[]; onChange: (items: AllowanceItem[]) => void }) {
  const { data: types = [], isPending, error } = useAllowanceTypes();
  const [open, setOpen] = useState(false);
  const [draft, setDraft] = useState<Record<string, { applicable: boolean; amount: string }>>({});
  const options = [
    ...types.filter((type) => type.active || items.some((item) => item.id === type.id)).map((type) => ({ id: type.id, name: type.name, amount: Number(type.default_amount), active: type.active })),
    ...items.filter((item) => !types.some((type) => type.id === item.id)).map((item) => ({ ...item, active: false })),
  ];
  const rows = options.map((option) => ({ ...option, ...(draft[option.id] ?? { applicable: items.some((item) => item.id === option.id), amount: String(items.find((item) => item.id === option.id)?.amount ?? option.amount) }) }));
  let total: number | null = null;
  try { total = allowanceTotal(allocatedAllowances(rows)); } catch { /* validation shown on apply */ }
  function apply() {
    try { onChange(allocatedAllowances(rows)); setOpen(false); } catch (e) { toast.error(e instanceof Error ? e.message : "Invalid allowance amount"); }
  }
  return <>
    <Button variant="outline" className="min-w-40 justify-between gap-2" aria-label={`Allocate allowances for ${name}`} onClick={() => { setDraft({}); setOpen(true); }}><ListChecks className="size-4" />US${allowanceTotal(items).toFixed(2)}<span className="text-muted-foreground">({items.length})</span></Button>
    <Dialog open={open} onOpenChange={setOpen}><DialogContent className="max-h-[90dvh] w-[calc(100%-2rem)] overflow-y-auto">
      <DialogHeader><DialogTitle>Allowances — {name}</DialogTitle><DialogDescription>Monthly allocation · US$</DialogDescription></DialogHeader>
      {isPending && <p>Loading allowances…</p>}
      {error && <p className="text-destructive">Could not load allowances</p>}
      <div className="divide-y">{rows.map((row) => <div key={row.id} className="flex items-center gap-3 py-3">
        <Switch aria-label={`${row.name} applies to ${name}`} checked={row.applicable} onCheckedChange={(applicable) => setDraft((prev) => ({ ...prev, [row.id]: { applicable, amount: row.amount } }))} />
        <span className="min-w-0 flex-1 text-sm">{row.name}{!row.active && <span className="block text-xs text-muted-foreground">Existing allocation</span>}</span>
        <Input className="w-28" aria-label={`${row.name} amount for ${name}`} type="number" min="0" step="0.01" disabled={!row.applicable} value={row.amount} onChange={(e) => setDraft((prev) => ({ ...prev, [row.id]: { applicable: row.applicable, amount: e.target.value } }))} />
      </div>)}</div>
      <div className="flex justify-between border-t pt-3 font-semibold"><span>Monthly allowances</span><span>{total === null ? "Invalid amount" : `US$${total.toFixed(2)}`}</span></div>
      <DialogFooter><Button variant="outline" onClick={() => setOpen(false)}>Cancel</Button><Button disabled={isPending || !!error || total === null} onClick={apply}>Apply allocation</Button></DialogFooter>
    </DialogContent></Dialog>
  </>;
}