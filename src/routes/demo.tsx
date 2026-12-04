import { useEffect, useState } from "react";
import { createFileRoute, Link } from "@tanstack/react-router";
import { ArrowLeft, ArrowRight, BookOpen, CreditCard, LayoutDashboard, Package, Play, RefreshCw, ScanBarcode, Smartphone, Wifi, WifiOff, X } from "lucide-react";
import { toast } from "sonner";
import { Button } from "@/components/ui/button";
import { DemoTill } from "@/components/demo/DemoTill";
import { DemoBackOffice, DemoCredit, DemoStores } from "@/components/demo/DemoViews";
import { createInitialDemoState, DEMO_STORAGE_KEY, parseDemoState, type DemoCartLine, type DemoSale, type DemoState } from "@/lib/demo";

const description = "Walk through a private Tilla POS sample shop on your phone: multi-currency checkout, receipts, stock bin cards, customer credit, debtor interest and Back Office reports. No login required.";

export const Route = createFileRoute("/demo")({
  head: () => ({ meta: [
    { title: "Try the Live Demo — Tilla POS" },
    { name: "description", content: description },
    { property: "og:title", content: "Try the Live Demo — Tilla POS" },
    { property: "og:description", content: description },
    { property: "og:type", content: "website" },
    { name: "twitter:card", content: "summary_large_image" },
  ] }),
  component: DemoPage,
});

type DemoView = "till" | "office" | "credit" | "stores";

const pitch = [
  { minute: "Minute 1", title: "Fast, flexible checkout", text: "Add bread and milk. Charge US$1.85, then try USD 1.00 plus ZiG 22.51. Complete the sale and show the digital receipt.", view: "till" as DemoView, action: "Open the till" },
  { minute: "Minute 2", title: "Customer credit under control", text: "Tinashe Moyo owes US$45.00 and is 38 days overdue. Show the US$2.25 interest example, then start a sale and choose Customer account to demonstrate the limit block.", view: "credit" as DemoView, action: "Show customer credit" },
  { minute: "Minute 3", title: "Stock and reports stay connected", text: "Open Back Office for sales, gross profit and tenders. Then open Stores and select a sold product to show its updated bin card.", view: "office" as DemoView, action: "Open Back Office" },
];

function DemoPage() {
  const [state, setState] = useState<DemoState>(createInitialDemoState);
  const [hydrated, setHydrated] = useState(false);
  const [view, setView] = useState<DemoView>("till");
  const [cart, setCart] = useState<DemoCartLine[]>([]);
  const [customerId, setCustomerId] = useState("");
  const [guide, setGuide] = useState(false);
  const [online, setOnline] = useState(true);
  const [resetCount, setResetCount] = useState(0);

  useEffect(() => {
    setState(parseDemoState(localStorage.getItem(DEMO_STORAGE_KEY)));
    setHydrated(true);
    const updateOnline = () => setOnline(navigator.onLine);
    updateOnline();
    window.addEventListener("online", updateOnline);
    window.addEventListener("offline", updateOnline);
    const syncTabs = (event: StorageEvent) => {
      if (event.key === DEMO_STORAGE_KEY) setState(parseDemoState(event.newValue));
    };
    window.addEventListener("storage", syncTabs);
    return () => {
      window.removeEventListener("online", updateOnline);
      window.removeEventListener("offline", updateOnline);
      window.removeEventListener("storage", syncTabs);
    };
  }, []);

  useEffect(() => {
    if (hydrated) localStorage.setItem(DEMO_STORAGE_KEY, JSON.stringify(state));
  }, [hydrated, state]);

  function changeView(next: DemoView) {
    setView(next);
    setGuide(false);
    window.scrollTo({ top: 0, behavior: "smooth" });
  }

  function complete(sale: DemoSale, next: DemoState) {
    void sale;
    setState(next);
  }

  function startCreditSale(id: string) {
    setCustomerId(id);
    changeView("till");
  }

  function resetDemo() {
    setState(createInitialDemoState());
    setCart([]);
    setCustomerId("");
    setView("till");
    setGuide(false);
    setResetCount((count) => count + 1);
    toast.success("Demo reset. You are ready for the next shop owner.");
    window.scrollTo({ top: 0, behavior: "smooth" });
  }

  const nav = [
    { id: "till" as const, label: "Till", icon: ScanBarcode },
    { id: "office" as const, label: "Back Office", icon: LayoutDashboard },
    { id: "credit" as const, label: "Credit", icon: CreditCard },
    { id: "stores" as const, label: "Stores", icon: Package },
  ];

  return <div className="min-h-screen bg-background text-foreground">
    <header className="sticky top-0 z-40 border-b border-sidebar-border bg-sidebar text-sidebar-foreground">
      <div className="mx-auto flex min-h-16 max-w-7xl items-center justify-between gap-2 px-4 sm:px-6">
        <div className="flex min-w-0 items-center gap-2"><Button asChild variant="ghost" size="icon" aria-label="Exit demo" className="shrink-0 hover:bg-sidebar-accent hover:text-sidebar-foreground"><Link to="/"><ArrowLeft /></Link></Button><Link to="/demo" className="truncate font-display text-lg font-bold">Tilla<span className="text-sidebar-primary"> POS</span><span className="ml-2 hidden text-xs font-normal text-sidebar-foreground/70 sm:inline">Live demo</span></Link></div>
        <div className="flex shrink-0 items-center gap-1 sm:gap-2"><span className="hidden items-center gap-2 text-xs text-sidebar-foreground/75 sm:flex">{online ? <Wifi className="size-4 text-success" /> : <WifiOff className="size-4 text-destructive" />}{online ? "Online" : "Offline · demo still works"}</span><Button variant="ghost" size="sm" className="hover:bg-sidebar-accent hover:text-sidebar-foreground" onClick={resetDemo}><RefreshCw />Reset<span className="hidden sm:inline"> demo</span></Button></div>
      </div>
    </header>
    <div className="border-b bg-secondary"><div className="mx-auto flex max-w-7xl flex-wrap items-center justify-between gap-2 px-4 py-2 text-xs sm:px-6"><p className="flex items-center gap-2"><Smartphone className="size-4 shrink-0" /><span><strong>Private sample shop.</strong> Saved only on this device; no real shop records or cloud account.</span></p><Button variant="link" size="sm" className="h-auto px-0 text-xs" onClick={() => setGuide(!guide)}><Play />3-minute pitch</Button></div></div>
    <main className="mx-auto max-w-7xl px-4 pb-40 pt-6 sm:px-6 sm:pt-8">
      {view === "till" && <DemoTill key={resetCount} state={state} cart={cart} setCart={setCart} customerId={customerId} setCustomerId={setCustomerId} onComplete={complete} showCredit={() => changeView("credit")} />}
      {view === "office" && <DemoBackOffice state={state} openStores={() => changeView("stores")} />}
      {view === "credit" && <DemoCredit state={state} startSale={startCreditSale} />}
      {view === "stores" && <DemoStores state={state} />}
    </main>
    {guide && <aside aria-label="Presenter guide" className="fixed inset-x-3 bottom-24 z-30 mx-auto max-h-[68vh] max-w-2xl overflow-y-auto rounded-lg border bg-card p-4 shadow-2xl sm:right-6 sm:left-auto sm:w-[560px] sm:p-5">
      <div className="flex items-start justify-between gap-4"><div><p className="text-xs font-bold uppercase tracking-widest text-muted-foreground">Presenter mode</p><h2 className="mt-1 text-xl font-bold">Your three-minute Tilla pitch</h2></div><Button variant="ghost" size="icon" aria-label="Close presenter guide" onClick={() => setGuide(false)}><X /></Button></div>
      <ol className="mt-4 space-y-4">{pitch.map((step, index) => <li className="border-t pt-4" key={step.minute}><div className="flex gap-3"><span className="grid size-7 shrink-0 place-items-center rounded-full bg-primary font-mono text-xs font-bold text-primary-foreground">{index + 1}</span><div><p className="text-xs font-semibold text-muted-foreground">{step.minute}</p><h3 className="mt-1 text-sm font-bold">{step.title}</h3><p className="mt-2 text-xs leading-5 text-muted-foreground">{step.text}</p><Button variant="link" size="sm" className="mt-2 h-auto px-0" onClick={() => changeView(step.view)}>{step.action}<ArrowRight /></Button></div></div></li>)}</ol>
      <Button variant="outline" className="mt-4 w-full" onClick={resetDemo}><RefreshCw />Reset for the next shop owner</Button>
    </aside>}
    <nav aria-label="Demo walkthrough" className="fixed inset-x-0 bottom-0 z-40 border-t bg-card pb-[env(safe-area-inset-bottom)] shadow-lg"><div className="mx-auto grid max-w-xl grid-cols-5">{nav.map(({ id, label, icon: Icon }) => <button type="button" key={id} onClick={() => changeView(id)} aria-current={view === id ? "page" : undefined} className={`flex min-h-18 flex-col items-center justify-center gap-1 px-1 text-[11px] font-medium ${view === id ? "bg-muted text-primary" : "text-muted-foreground"}`}><Icon className="size-5" /><span>{label}</span></button>)}<button type="button" aria-expanded={guide} onClick={() => setGuide(!guide)} className={`flex min-h-18 flex-col items-center justify-center gap-1 px-1 text-[11px] font-medium ${guide ? "bg-muted text-primary" : "text-muted-foreground"}`}><BookOpen className="size-5" /><span>Guide</span></button></div></nav>
  </div>;
}
