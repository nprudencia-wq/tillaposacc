import { useMemo, useState } from "react";
import { ArrowRight, BookOpen, CreditCard, Package, ReceiptText, Search, Wallet } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { customerInterest, demoMethods, demoNative, demoUsd, demoMetrics, productBinCard, type DemoState } from "@/lib/demo";

export function DemoHeading({ eyebrow, title, text }: { eyebrow: string; title: string; text: string }) {
  return <div className="mb-6"><p className="text-xs font-bold uppercase tracking-widest text-muted-foreground">{eyebrow}</p><h1 className="mt-2 text-2xl font-bold sm:text-3xl">{title}</h1><p className="mt-2 max-w-2xl text-sm leading-6 text-muted-foreground">{text}</p></div>;
}

function Metric({ label, value, note }: { label: string; value: string; note: string }) {
  return <div className="rounded-lg border bg-card p-4 shadow-soft"><p className="text-xs font-medium text-muted-foreground">{label}</p><p className="mt-2 font-display text-2xl font-bold tabular">{value}</p><p className="mt-1 text-xs text-muted-foreground">{note}</p></div>;
}

export function DemoBackOffice({ state, openStores }: { state: DemoState; openStores: () => void }) {
  const metrics = demoMetrics(state);
  const recent = [...state.sales].reverse();
  return <section>
    <DemoHeading eyebrow="Back Office" title="Today at a glance" text="Every demo sale updates these figures immediately. This overview uses only the sample data saved on this device." />
    <div className="grid grid-cols-2 gap-3 lg:grid-cols-4">
      <Metric label="Demo sales" value={demoUsd(metrics.sales)} note={`${state.sales.length} ${state.sales.length === 1 ? "receipt" : "receipts"}`} />
      <Metric label="Gross profit" value={demoUsd(metrics.grossProfit)} note={`${demoUsd(metrics.cost)} cost of sales`} />
      <Metric label="Items sold" value={String(metrics.itemsSold)} note="Across the demo till" />
      <Metric label="Customer balances" value={demoUsd(metrics.customerBalances)} note="Including account sales" />
    </div>
    <div className="mt-5 grid gap-5 lg:grid-cols-[1.25fr_1fr]">
      <div className="rounded-lg border bg-card p-5 shadow-soft">
        <div className="flex items-center justify-between gap-3"><h2 className="flex items-center gap-2 text-lg font-semibold"><ReceiptText className="size-5" />Recent demo sales</h2><span className="text-xs text-muted-foreground">Live</span></div>
        {recent.length === 0 ? <div className="py-10 text-center"><p className="font-medium">No demo sales yet</p><p className="mt-2 text-sm text-muted-foreground">Ring up bread and milk on the till, then return here.</p></div> : <div className="mt-4 divide-y">{recent.map((sale) => <div key={sale.id} className="flex items-start justify-between gap-4 py-4"><div><p className="text-sm font-semibold">{sale.receipt}</p><p className="mt-1 text-xs text-muted-foreground">{sale.items.map((item) => `${item.name} × ${item.quantity}`).join(", ")}</p><p className="mt-1 text-xs text-muted-foreground">{new Date(sale.createdAt).toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" })}</p></div><p className="shrink-0 font-mono text-sm font-bold">{demoUsd(sale.total)}</p></div>)}</div>}
      </div>
      <div className="space-y-5">
        <div className="rounded-lg border bg-card p-5 shadow-soft"><h2 className="flex items-center gap-2 text-lg font-semibold"><Wallet className="size-5" />Drawer & tenders</h2><dl className="mt-4 space-y-3 text-sm"><div className="flex justify-between gap-3 border-b pb-3"><dt>Expected USD drawer cash</dt><dd className="font-mono font-bold">{demoUsd(metrics.drawerUsd)}</dd></div>{demoMethods.filter((method) => metrics.tenders[method.code] > 0).map((method) => <div className="flex justify-between gap-3" key={method.code}><dt className="text-muted-foreground">{method.label}</dt><dd className="font-mono font-medium">{demoNative(metrics.tenders[method.code], method.currency)}</dd></div>)}{state.sales.length === 0 && <p className="text-xs text-muted-foreground">Opening demo float: {demoUsd(20)}</p>}</dl></div>
        <div className="rounded-lg bg-sidebar p-5 text-sidebar-foreground shadow-soft"><h2 className="flex items-center gap-2 text-lg font-semibold"><BookOpen className="size-5 text-sidebar-primary" />Connected accounting</h2><dl className="mt-4 space-y-3 text-sm"><div className="flex justify-between gap-3"><dt className="text-sidebar-foreground/75">Sales revenue</dt><dd className="font-mono">{demoUsd(metrics.sales)}</dd></div><div className="flex justify-between gap-3"><dt className="text-sidebar-foreground/75">Cost of sales</dt><dd className="font-mono">{demoUsd(metrics.cost)}</dd></div><div className="flex justify-between gap-3 border-t border-sidebar-border pt-3 font-semibold"><dt>Gross profit</dt><dd className="font-mono text-sidebar-primary">{demoUsd(metrics.grossProfit)}</dd></div></dl><p className="mt-4 text-xs leading-5 text-sidebar-foreground/65">Illustrative summary. The real app derives its accounting ledger from protected shop transactions.</p></div>
      </div>
    </div>
    <Button variant="outline" className="mt-5" onClick={openStores}><Package />See the stock bin cards<ArrowRight /></Button>
  </section>;
}

export function DemoCredit({ state, startSale }: { state: DemoState; startSale: (customerId: string) => void }) {
  return <section>
    <DemoHeading eyebrow="Customer accounts" title="Credit with clear boundaries" text="Show how Tilla checks limits at the till and highlights simple monthly interest on overdue balances." />
    <div className="grid gap-4 lg:grid-cols-2">{state.customers.map((customer) => {
      const interest = customerInterest(customer.balance, customer.daysOverdue);
      const available = Math.max(0, customer.creditLimit - customer.balance);
      return <article className="rounded-lg border bg-card p-5 shadow-soft" key={customer.id}><div className="flex items-start justify-between gap-4"><div><h2 className="text-xl font-semibold">{customer.name}</h2><p className="mt-1 text-sm text-muted-foreground">{customer.phone}</p></div><CreditCard className="size-6 text-primary" /></div><dl className="mt-5 grid grid-cols-2 gap-4 border-y py-4 text-sm"><div><dt className="text-xs text-muted-foreground">Balance</dt><dd className="mt-1 font-mono text-xl font-bold">{demoUsd(customer.balance)}</dd></div><div><dt className="text-xs text-muted-foreground">Credit available</dt><dd className="mt-1 font-mono text-xl font-bold">{demoUsd(available)}</dd></div><div><dt className="text-xs text-muted-foreground">Credit limit</dt><dd className="mt-1 font-mono">{demoUsd(customer.creditLimit)}</dd></div><div><dt className="text-xs text-muted-foreground">Days overdue</dt><dd className="mt-1 font-mono">{customer.daysOverdue}</dd></div></dl>{interest > 0 ? <div className="mt-4 rounded-md border-l-4 border-accent bg-muted p-4"><p className="text-sm font-semibold">Overdue interest example: {demoUsd(interest)}</p><p className="mt-1 text-xs leading-5 text-muted-foreground">5% simple monthly interest on {demoUsd(customer.balance)}, overdue for {customer.daysOverdue} days. The full app raises it at most once per customer per month.</p></div> : <p className="mt-4 text-sm text-muted-foreground">No overdue interest in this example.</p>}<Button className="mt-5 w-full" onClick={() => startSale(customer.id)}>Start a sale for {customer.name.split(" ")[0]}<ArrowRight /></Button>{customer.id === "tinashe" && <p className="mt-2 text-center text-xs text-muted-foreground">Choose Customer account at checkout to demonstrate the limit block.</p>}</article>;
    })}</div>
  </section>;
}

export function DemoStores({ state }: { state: DemoState }) {
  const [selectedId, setSelectedId] = useState("bread");
  const [query, setQuery] = useState("");
  const products = state.products.filter((product) => product.name.toLowerCase().includes(query.toLowerCase()));
  const selected = state.products.find((product) => product.id === selectedId) ?? state.products[0];
  const rows = useMemo(() => selected ? productBinCard(state, selected.id).reverse() : [], [state, selected]);
  if (!selected) return null;
  return <section>
    <DemoHeading eyebrow="Stores & bin cards" title="Every sale leaves a stock trail" text="Select a product to see its opening quantity and till issues. A completed demo sale appears here immediately." />
    <div className="grid min-w-0 gap-5 lg:grid-cols-[0.8fr_1.2fr]">
      <div className="min-w-0 rounded-lg border bg-card p-4 shadow-soft"><label className="relative block"><span className="sr-only">Search demo products</span><Search className="absolute left-3 top-3 size-4 text-muted-foreground" /><Input className="pl-9" value={query} onChange={(event) => setQuery(event.target.value)} placeholder="Search products" /></label><div className="mt-3 divide-y">{products.map((product) => <button type="button" key={product.id} onClick={() => setSelectedId(product.id)} className={`flex w-full items-center justify-between gap-3 px-2 py-3 text-left text-sm ${selected.id === product.id ? "bg-muted font-semibold" : ""}`}><span>{product.name}<span className="mt-1 block text-xs font-normal text-muted-foreground">Bin {product.location}</span></span><span className="shrink-0 font-mono">{product.stock} left</span></button>)}</div></div>
      <div className="min-w-0 rounded-lg border bg-card p-5 shadow-soft"><div className="flex flex-wrap items-start justify-between gap-3"><div><h2 className="text-lg font-semibold">{selected.name}</h2><p className="mt-1 text-sm text-muted-foreground">Main store · Bin {selected.location} · {selected.barcode}</p></div><div className="text-right"><p className="text-xs text-muted-foreground">Available</p><p className="font-mono text-2xl font-bold">{selected.stock}</p></div></div><div className="mt-5 max-w-full overflow-x-auto"><table className="w-full min-w-[480px] text-sm"><caption className="text-left text-xs text-muted-foreground">Product bin card · receipts, issues and running balance</caption><thead><tr className="border-b text-left text-xs text-muted-foreground"><th className="py-3 pr-3 font-medium">Reference</th><th className="py-3 pr-3 font-medium">Movement</th><th className="py-3 pr-3 text-right font-medium">In</th><th className="py-3 pr-3 text-right font-medium">Out</th><th className="py-3 text-right font-medium">Balance</th></tr></thead><tbody>{rows.map((row) => <tr className="border-b last:border-0" key={row.id}><td className="py-3 pr-3 font-mono text-xs">{row.reference}</td><td className="py-3 pr-3">{row.label}</td><td className="py-3 pr-3 text-right font-mono">{row.received || "—"}</td><td className="py-3 pr-3 text-right font-mono">{row.issued || "—"}</td><td className="py-3 text-right font-mono font-semibold">{row.balance}</td></tr>)}</tbody></table></div></div>
    </div>
  </section>;
}
