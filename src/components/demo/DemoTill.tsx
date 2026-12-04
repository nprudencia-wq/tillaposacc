import { useState } from "react";
import { ArrowRight, Check, CreditCard, LayoutGrid, List, Minus, Package, Plus, Printer, ReceiptText, Search, Share2, ShoppingCart, Trash2 } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Dialog, DialogContent, DialogDescription, DialogHeader, DialogTitle } from "@/components/ui/dialog";
import { Input } from "@/components/ui/input";
import { amountForUsd, completeDemoSale, demoMethods, demoNative, demoReceiptText, demoUsd, methodDetails, paymentQuote, type DemoCartLine, type DemoMethod, type DemoSale, type DemoState, type DemoTenders } from "@/lib/demo";
import { DemoHeading } from "./DemoViews";

interface DemoTillProps {
  state: DemoState;
  cart: DemoCartLine[];
  setCart: (cart: DemoCartLine[]) => void;
  customerId: string;
  setCustomerId: (id: string) => void;
  onComplete: (sale: DemoSale, next: DemoState) => void;
  showCredit: () => void;
}

export function DemoTill({ state, cart, setCart, customerId, setCustomerId, onComplete, showCredit }: DemoTillProps) {
  const [query, setQuery] = useState("");
  const [category, setCategory] = useState("All");
  const [productView, setProductView] = useState<"list" | "tiles">("list");
  const [mobileCart, setMobileCart] = useState(false);
  const [checkout, setCheckout] = useState(false);
  const [tenders, setTenders] = useState<DemoTenders>({});
  const [error, setError] = useState("");
  const [receipt, setReceipt] = useState<DemoSale | null>(null);
  const categories = ["All", ...new Set(state.products.map((product) => product.category))];
  const products = state.products.filter((product) => (category === "All" || product.category === category) && `${product.name} ${product.barcode}`.toLowerCase().includes(query.toLowerCase()));
  const detailedCart = cart.flatMap((line) => {
    const product = state.products.find((item) => item.id === line.productId);
    return product ? [{ ...line, product }] : [];
  });
  const total = detailedCart.reduce((sum, line) => sum + line.product.price * line.quantity, 0);
  const itemCount = cart.reduce((sum, line) => sum + line.quantity, 0);

  function add(productId: string) {
    const product = state.products.find((item) => item.id === productId);
    if (!product) return;
    const existing = cart.find((line) => line.productId === productId);
    if ((existing?.quantity ?? 0) >= product.stock) return;
    setCart(existing ? cart.map((line) => line.productId === productId ? { ...line, quantity: line.quantity + 1 } : line) : [...cart, { productId, quantity: 1 }]);
  }

  function changeQuantity(productId: string, difference: number) {
    const product = state.products.find((item) => item.id === productId);
    setCart(cart.flatMap((line) => {
      if (line.productId !== productId) return [line];
      const quantity = Math.min(product?.stock ?? 0, line.quantity + difference);
      return quantity > 0 ? [{ ...line, quantity }] : [];
    }));
  }

  function openCheckout() {
    if (cart.length === 0) return;
    setTenders({ USD: amountForUsd("USD", total) });
    setError("");
    setMobileCart(false);
    setCheckout(true);
  }

  function setMethodAmount(method: DemoMethod, raw: string) {
    const amount = raw === "" ? 0 : Number(raw);
    if (!Number.isFinite(amount) || amount < 0) return;
    setTenders((current) => ({ ...current, [method]: amount }));
    setError("");
  }

  function fillOnly(method: DemoMethod) {
    setTenders({ [method]: amountForUsd(method, total) });
    setError("");
  }

  function fillRemaining(method: DemoMethod) {
    const others = paymentQuote(0, { ...tenders, [method]: 0 }).paid;
    setTenders((current) => ({ ...current, [method]: amountForUsd(method, total - others) }));
    setError("");
  }

  function finishSale() {
    try {
      const result = completeDemoSale(state, cart, tenders, customerId || undefined);
      onComplete(result.sale, result.state);
      setCart([]);
      setCheckout(false);
      setReceipt(result.sale);
      setError("");
    } catch (caught) {
      setError((caught as Error).message);
    }
  }

  async function shareReceipt() {
    if (!receipt) return;
    const text = demoReceiptText(receipt);
    if (navigator.share) {
      try { await navigator.share({ title: receipt.receipt, text }); } catch { /* Sharing can be cancelled. */ }
    } else {
      window.open(`https://wa.me/?text=${encodeURIComponent(text)}`, "_blank", "noopener,noreferrer");
return;
    }
  }

  const cartBody = <div>
    {detailedCart.length === 0 ? <div className="py-8 text-center"><ShoppingCart className="mx-auto size-8 text-muted-foreground" /><p className="mt-3 text-sm font-medium">Your demo sale is empty</p><p className="mt-1 text-xs text-muted-foreground">Tap products to add them.</p></div> : <div className="divide-y">{detailedCart.map((line) => <div key={line.productId} className="py-3"><div className="flex items-start justify-between gap-3"><div><p className="text-sm font-medium">{line.product.name}</p><p className="mt-1 text-xs text-muted-foreground">{demoUsd(line.product.price)} each</p></div><p className="shrink-0 font-mono text-sm font-semibold">{demoUsd(line.product.price * line.quantity)}</p></div><div className="mt-2 flex items-center justify-between"><div className="flex items-center gap-2"><Button type="button" variant="outline" size="icon" aria-label={`Remove one ${line.product.name}`} onClick={() => changeQuantity(line.productId, -1)}><Minus /></Button><span className="w-6 text-center font-mono text-sm">{line.quantity}</span><Button type="button" variant="outline" size="icon" aria-label={`Add one ${line.product.name}`} disabled={line.quantity >= line.product.stock} onClick={() => changeQuantity(line.productId, 1)}><Plus /></Button></div><Button type="button" variant="ghost" size="sm" aria-label={`Remove ${line.product.name} from sale`} onClick={() => setCart(cart.filter((item) => item.productId !== line.productId))}><Trash2 /></Button></div></div>)}</div>}
    <div className="mt-3 border-t pt-4"><div className="flex items-end justify-between gap-3"><span className="text-sm font-medium">Total</span><span className="font-display text-2xl font-bold tabular">{demoUsd(total)}</span></div><Button className="mt-4 h-12 w-full" disabled={cart.length === 0} onClick={openCheckout}>Charge {demoUsd(total)}<ArrowRight /></Button>{cart.length > 0 && <Button variant="ghost" className="mt-1 w-full" onClick={() => setCart([])}>Clear sale</Button>}</div>
  </div>;

  const quote = paymentQuote(total, tenders);
  return <section>
    <DemoHeading eyebrow="Till / POS · Demo till 1" title="New sale" text="Tap products, tender in one or more currencies, then see the receipt and stock update. No PIN or real shop login is needed." />
    <div className="grid items-start gap-5 lg:grid-cols-[1fr_340px]">
      <div>
        <div className="grid gap-3 sm:grid-cols-[1fr_180px]"><label className="relative"><span className="sr-only">Search products or scan a barcode</span><Search className="absolute left-3 top-3 size-4 text-muted-foreground" /><Input className="h-11 pl-9" value={query} onChange={(event) => setQuery(event.target.value)} placeholder="Search or type a barcode" /></label><label><span className="sr-only">Product category</span><select className="h-11 w-full rounded-md border border-input bg-background px-3 text-sm" value={category} onChange={(event) => setCategory(event.target.value)}>{categories.map((item) => <option key={item}>{item}</option>)}</select></label></div>
        <div className="mt-4 flex justify-end"><div role="group" aria-label="Product view" className="flex gap-1 rounded-md border bg-card p-1"><Button type="button" variant={productView === "list" ? "default" : "ghost"} size="sm" aria-pressed={productView === "list"} onClick={() => setProductView("list")}><List />List</Button><Button type="button" variant={productView === "tiles" ? "default" : "ghost"} size="sm" aria-pressed={productView === "tiles"} onClick={() => setProductView("tiles")}><LayoutGrid />Tiles</Button></div></div>
        <div className={productView === "list" ? "mt-3 divide-y rounded-lg border bg-card" : "mt-3 grid grid-cols-2 gap-3 sm:grid-cols-3 xl:grid-cols-4"}>{products.map((product) => {
          const quantity = cart.find((line) => line.productId === product.id)?.quantity ?? 0;
          return productView === "list" ? <Button type="button" variant="ghost" key={product.id} disabled={quantity >= product.stock} onClick={() => add(product.id)} aria-label={`Add ${product.name}`} className="h-auto min-h-18 w-full justify-start gap-3 rounded-none px-3 py-3 text-left whitespace-normal first:rounded-t-lg last:rounded-b-lg"><Package className="size-5 shrink-0 text-primary" strokeWidth={1.5} /><span className="min-w-0 flex-1"><span className="block text-sm font-semibold">{product.name}</span><span className="mt-1 block text-xs font-normal text-muted-foreground">{product.stock} in stock{quantity > 0 ? ` · ${quantity} in sale` : ""}</span></span><span className="shrink-0 font-mono text-sm font-bold">{demoUsd(product.price)}</span><Plus className="size-4 shrink-0" /></Button> : <Button type="button" variant="outline" key={product.id} disabled={quantity >= product.stock} onClick={() => add(product.id)} aria-label={`Add ${product.name}`} className="relative h-auto min-h-40 flex-col items-start justify-start rounded-lg bg-card p-3 text-left whitespace-normal shadow-soft hover:border-primary"><Package className="size-7 text-primary" strokeWidth={1.5} /><span className="mt-3 line-clamp-2 text-sm font-semibold">{product.name}</span><span className="mt-auto pt-3 font-mono text-sm font-bold">{demoUsd(product.price)}</span><span className="mt-1 text-xs text-muted-foreground">{product.stock} in stock</span>{quantity > 0 && <span className="absolute right-2 top-2 grid size-6 place-items-center rounded-full bg-primary font-mono text-xs font-bold text-primary-foreground">{quantity}</span>}</Button>;
        })}</div>
        {products.length === 0 && <p className="rounded-lg border bg-card p-8 text-center text-sm text-muted-foreground">No demo products match this search.</p>}
      </div>
      <aside className="hidden rounded-lg border bg-card p-5 shadow-soft lg:block"><h2 className="flex items-center gap-2 text-lg font-semibold"><ReceiptText className="size-5" />Current sale</h2>{cartBody}</aside>
    </div>
    {cart.length > 0 && <Button className="fixed inset-x-4 bottom-24 z-30 h-13 shadow-lg lg:hidden" onClick={() => setMobileCart(true)}><ShoppingCart />Review sale · {itemCount} {itemCount === 1 ? "item" : "items"} · {demoUsd(total)}</Button>}
    <Dialog open={mobileCart} onOpenChange={setMobileCart}><DialogContent className="max-h-[80vh] overflow-y-auto"><DialogHeader><DialogTitle>Current demo sale</DialogTitle><DialogDescription>Review quantities before payment.</DialogDescription></DialogHeader>{cartBody}</DialogContent></Dialog>
    <Dialog open={checkout} onOpenChange={setCheckout}><DialogContent className="max-h-[92vh] overflow-y-auto sm:max-w-2xl"><DialogHeader><DialogTitle>Take payment · {demoUsd(total)}</DialogTitle><DialogDescription>Use one method or split the sale. All figures are sample-only.</DialogDescription></DialogHeader>
      <div><label className="text-sm font-medium" htmlFor="demo-customer">Customer (required for account sales)</label><select id="demo-customer" className="mt-2 h-11 w-full rounded-md border border-input bg-background px-3 text-sm" value={customerId} onChange={(event) => { setCustomerId(event.target.value); setError(""); }}><option value="">Walk-in customer</option>{state.customers.map((customer) => <option value={customer.id} key={customer.id}>{customer.name} · {demoUsd(customer.balance)} balance · {demoUsd(customer.creditLimit)} limit</option>)}</select><Button type="button" variant="link" className="mt-1 h-auto px-0 text-xs" onClick={showCredit}><CreditCard />Review customer credit</Button></div>
      <div><p className="text-sm font-medium">Quick tender</p><div className="mt-2 flex flex-wrap gap-2">{demoMethods.map((method) => <Button type="button" variant="outline" size="sm" key={method.code} onClick={() => fillOnly(method.code)}>{method.label}</Button>)}</div></div>
      <div className="space-y-3">{demoMethods.map((method) => <div className="grid grid-cols-[1fr_110px] items-end gap-2 rounded-md border p-3 sm:grid-cols-[1fr_140px_auto]" key={method.code}><div><label className="text-sm font-medium" htmlFor={`tender-${method.code}`}>{method.label}</label><p className="mt-1 text-xs text-muted-foreground">{method.currency}{method.rate !== 1 ? ` · ${method.rate} per US$1` : ""}</p></div><Input id={`tender-${method.code}`} type="number" min="0" step="0.01" inputMode="decimal" value={tenders[method.code] ?? ""} onChange={(event) => setMethodAmount(method.code, event.target.value)} placeholder="0.00" /><Button type="button" variant="ghost" size="sm" className="col-span-2 justify-self-end sm:col-span-1" onClick={() => fillRemaining(method.code)}>Remaining</Button></div>)}</div>
      <div className="rounded-md bg-muted p-4"><div className="flex justify-between text-sm"><span>Paid in USD value</span><span className="font-mono font-semibold">{demoUsd(quote.paid)}</span></div><div className="mt-2 flex justify-between text-sm"><span>Remaining</span><span className="font-mono font-semibold">{demoUsd(Math.max(0, quote.remaining))}</span></div></div>
      {error && <p role="alert" className="rounded-md border border-destructive bg-destructive/10 p-3 text-sm text-destructive">{error}</p>}
      <Button className="h-12 w-full" onClick={finishSale}><Check />Complete demo sale</Button>
    </DialogContent></Dialog>
    <Dialog open={!!receipt} onOpenChange={(open) => { if (!open) setReceipt(null); }}><DialogContent className="max-h-[92vh] overflow-y-auto"><DialogHeader><DialogTitle>Demo sale complete</DialogTitle><DialogDescription>Stock, customer balances and Back Office figures are updated on this device.</DialogDescription></DialogHeader>{receipt && <><div id="receipt-print" className="rounded-md border bg-card p-5 font-mono text-xs leading-6"><div className="text-center"><p className="font-display text-lg font-bold">TILLA POS — LIVE DEMO</p><p>Mabvuku Sample Grocers</p><p>{receipt.receipt} · {new Date(receipt.createdAt).toLocaleString()}</p></div><div className="my-4 border-t border-dashed" />{receipt.items.map((item) => <div className="flex justify-between gap-3" key={item.productId}><span>{item.name} × {item.quantity}</span><span>{demoUsd(item.price * item.quantity)}</span></div>)}<div className="my-4 border-t border-dashed" /><div className="flex justify-between text-sm font-bold"><span>TOTAL</span><span>{demoUsd(receipt.total)}</span></div>{receipt.payments.map((payment) => <div className="mt-1 flex justify-between gap-3" key={payment.method}><span>{methodDetails(payment.method).label}</span><span>{demoNative(payment.amount, payment.currency)}</span></div>)}{receipt.customerName && <p className="mt-3">Account: {receipt.customerName}</p>}<p className="mt-5 text-center">Sample sale only.<br />No real shop records changed.</p></div><div className="grid grid-cols-2 gap-2"><Button variant="outline" onClick={() => window.print()}><Printer />Print receipt</Button><Button onClick={shareReceipt}><Share2 />WhatsApp / share</Button></div><Button variant="ghost" onClick={() => setReceipt(null)}>Start the next demo sale<ArrowRight /></Button></>}</DialogContent></Dialog>
  </section>;
}
