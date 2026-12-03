import { useState } from "react";
import { createFileRoute, Link } from "@tanstack/react-router";
import { Button } from "@/components/ui/button";
import { Tabs, TabsContent, TabsList, TabsTrigger } from "@/components/ui/tabs";
import { ArrowRight, ArrowUpRight, ScanBarcode, LayoutDashboard, WifiOff, RefreshCw, Package, Users, Check, Monitor, Tablet, Smartphone, BookOpen, ReceiptText, Wallet, ShieldCheck, Menu, X, Minus, Plus, ChevronRight, Printer, ChartNoAxesCombined } from "lucide-react";
import retailCounter from "@/assets/tilla-retail-counter.webp";
import { subscriptionEstimate } from "@/lib/homepage-pricing";

const description = "Tilla POS connects your retail till and Back Office with offline checkout, stock control, financial accounting and debtor interest. Start a 14-day trial at US$10 per till per month.";
export const Route = createFileRoute("/")({
  head: () => ({ meta: [
    { title: "Tilla POS — Retail, Accounting & Debtor Control" },
    { name: "description", content: description },
    { property: "og:title", content: "Tilla POS — Retail, Accounting & Debtor Control" },
    { property: "og:description", content: description },
    { property: "og:type", content: "website" },
    { name: "twitter:card", content: "summary_large_image" },
  ] }),
  component: Index,
});

const anchors = [{ label: "Features", id: "features" }, { label: "How it works", id: "how-it-works" }, { label: "Pricing", id: "pricing" }, { label: "Multi-device", id: "multi-device" }];
const benefits = [
  { icon: WifiOff, title: "Trade without interruption", text: "Offline checkout. Automatic sync." },
  { icon: Package, title: "Stock that stays connected", text: "Receipts, issues and bin cards." },
  { icon: Users, title: "Every till. One overview.", text: "Cashier shifts and register reports." },
  { icon: BookOpen, title: "Your books, in step", text: "Accounting linked to shop activity." },
];

function ProductPreview({ office = false }: { office?: boolean }) {
  return <div className="home-preview" aria-label={office ? "Illustrative Back Office preview" : "Illustrative till preview"}>
    <div className="flex items-center justify-between gap-3 border-b border-border bg-secondary px-5 py-4"><span className="font-display font-bold">Tilla<span className="text-primary"> POS</span></span><span className="text-xs text-muted-foreground">{office ? "Back Office" : "Till / POS"} · Illustrative preview</span></div>
    <div className="p-5 sm:p-7">
      <div className="mb-5 flex items-center justify-between"><h3 className="text-lg font-semibold">{office ? "Shop overview" : "New sale"}</h3><span className="text-xs text-muted-foreground">USD · ZiG · Rand</span></div>
      {office ? <>
        <div className="grid grid-cols-3 gap-3 border-y border-border py-5">{["Sales", "Stock value", "Customer credit"].map((label) => <div key={label}><p className="text-xs text-muted-foreground">{label}</p><p className="mt-2 font-mono text-lg font-semibold">US$ —</p></div>)}</div>
        <div className="mt-6 flex items-center justify-between"><span className="text-sm font-medium">Sales & shift reports</span><ChartNoAxesCombined className="size-4 text-muted-foreground" /></div>
        <div className="home-chart" aria-hidden="true">{["home-bar-1", "home-bar-2", "home-bar-3", "home-bar-4", "home-bar-5", "home-bar-6", "home-bar-7"].map((bar) => <span className={bar} key={bar} />)}</div>
        <div className="flex justify-between text-xs text-muted-foreground"><span>Mon</span><span>Tue</span><span>Wed</span><span>Thu</span><span>Fri</span><span>Sat</span><span>Sun</span></div>
        <div className="mt-6 flex gap-2 border-t border-border pt-4 text-xs text-muted-foreground"><ShieldCheck className="size-4" /> Role-based access · Connected shop records</div>
      </> : <div className="grid grid-cols-[1.2fr_1fr] gap-4">
        <div><div className="mb-3 border-b border-border pb-3 text-xs text-muted-foreground">All products <ChevronRight className="ml-2 inline size-3" /></div><div className="grid grid-cols-2 gap-2">{[{ name: "Bread", icon: Package }, { name: "Milk", icon: ReceiptText }, { name: "Cooking oil", icon: Package }, { name: "Groceries", icon: ScanBarcode }].map(({ name, icon: Icon }) => <div className="flex aspect-square flex-col items-center justify-center gap-3 rounded-md border border-border bg-secondary/40" key={name}><Icon className="size-7 text-primary" /><span className="text-xs font-medium">{name}</span></div>)}</div></div>
        <div className="flex flex-col border-l border-border pl-4"><p className="text-sm font-semibold">Current sale</p><div className="mt-4 space-y-4 text-xs">{["Bread", "Milk"].map((name) => <div className="flex justify-between gap-2" key={name}><span>{name} × 1</span><span>—</span></div>)}</div><div className="mt-auto border-t border-border pt-4"><div className="flex justify-between text-sm font-semibold"><span>Total</span><span>US$ —</span></div><div className="mt-4 rounded-md bg-primary px-2 py-3 text-center text-xs font-semibold text-primary-foreground">Payment</div><p className="mt-3 flex items-center justify-center gap-1 text-[10px] text-muted-foreground"><Printer className="size-3" /> Receipt ready</p></div></div>
      </div>}
    </div>
  </div>;
}

function Index() {
  const [menuOpen, setMenuOpen] = useState(false);
  const [tills, setTills] = useState(1);
  const [period, setPeriod] = useState("monthly");
  const months = period === "annual" ? 12 : 1;
  return <div className="home-page bg-background text-foreground">
    <header className="home-nav sticky top-0 z-40 border-b border-sidebar-border bg-sidebar/95 text-sidebar-foreground backdrop-blur-xl">
      <div className="home-container flex min-h-20 items-center justify-between gap-4">
        <Link to="/" aria-label="Tilla POS home" className="shrink-0 font-display text-2xl font-bold">Tilla<span className="text-sidebar-primary"> POS</span><span className="ml-1 text-sidebar-primary">.</span></Link>
        <nav aria-label="Homepage navigation" className="hidden gap-6 xl:flex">{anchors.map(({ id, label }) => <a className="text-sm text-sidebar-foreground/80 transition-colors hover:text-sidebar-primary" href={`#${id}`} key={id}>{label}</a>)}</nav>
        <div className="flex items-center gap-2 sm:gap-4"><Button asChild variant="ghost" className="hidden hover:bg-sidebar-accent hover:text-sidebar-foreground sm:inline-flex"><Link to="/portal">Owner portal <ArrowUpRight /></Link></Button><Button asChild className="bg-sidebar-primary text-sidebar-primary-foreground hover:bg-sidebar-primary/90"><Link to="/signup">Start free trial <ArrowRight /></Link></Button><Button variant="ghost" size="icon" aria-label={menuOpen ? "Close navigation" : "Open navigation"} aria-expanded={menuOpen} className="hover:bg-sidebar-accent hover:text-sidebar-foreground xl:hidden" onClick={() => setMenuOpen(!menuOpen)}>{menuOpen ? <X /> : <Menu />}</Button></div>
      </div>
      {menuOpen && <nav aria-label="Mobile navigation" className="home-container flex flex-wrap gap-x-6 gap-y-4 border-t border-sidebar-border py-5">{anchors.map(({ id, label }) => <a href={`#${id}`} key={id} className="text-sm hover:text-sidebar-primary" onClick={() => setMenuOpen(false)}>{label}</a>)}<Link to="/portal" className="text-sm" onClick={() => setMenuOpen(false)}>Owner portal</Link></nav>}
    </header>
    <main>
      <section className="home-hero relative isolate overflow-hidden bg-sidebar text-sidebar-foreground">
        <img src={retailCounter} alt="A retail cashier with a touchscreen till, barcode scanner and receipt printer" fetchPriority="high" className="absolute inset-0 -z-20 h-full w-full object-cover object-center" />
        <div className="home-hero-shade absolute inset-0 -z-10" />
        <div className="home-container py-14 lg:py-20">
          <div className="home-hero-copy max-w-xl">
            <p className="mb-6 flex items-center gap-3 text-xs font-semibold uppercase tracking-[0.14em] text-sidebar-primary"><span className="h-px w-8 bg-sidebar-primary" /> Built for Zimbabwean retail</p>
            <h1 className="font-display text-6xl font-bold sm:text-7xl">Tilla<span className="text-sidebar-primary"> POS</span></h1>
            <p className="mt-5 max-w-md text-2xl font-medium leading-snug sm:text-3xl">A sharper till.<br />A clearer view of your business.</p>
            <p className="mt-5 max-w-md text-sm leading-7 text-sidebar-foreground/80 sm:text-base">Open your Tilla till register or sign in to Back Office for shop management. Sales, stock, accounting and customer credit — connected.</p>
            <div className="mt-8 grid gap-4 sm:grid-cols-2">
              <Button asChild className="home-launch h-auto min-h-44 justify-start whitespace-normal rounded-lg bg-sidebar-primary p-6 text-sidebar-primary-foreground hover:bg-sidebar-primary/90"><Link to="/till"><span className="flex w-full flex-col items-start gap-6"><ScanBarcode className="h-9 w-9" /><span className="flex w-full items-center justify-between gap-3 text-2xl font-bold">Till / POS<ArrowRight className="h-5 w-5 shrink-0" /></span></span></Link></Button>
              <Button asChild variant="secondary" className="home-launch h-auto min-h-44 justify-start whitespace-normal rounded-lg p-6"><Link to="/auth"><span className="flex w-full flex-col items-start gap-6"><LayoutDashboard className="h-9 w-9" /><span className="flex w-full items-center justify-between gap-3 text-2xl font-bold">Back Office<ArrowRight className="h-5 w-5 shrink-0" /></span></span></Link></Button>
            </div>
            <p className="mt-6 flex flex-wrap items-center gap-x-5 gap-y-2 text-xs text-sidebar-foreground/80"><span className="flex items-center gap-2"><Check className="size-4 text-sidebar-primary" />14-day free trial</span><span className="flex items-center gap-2"><Check className="size-4 text-sidebar-primary" />USD · ZiG · Rand</span></p>
          </div>
        </div>
      </section>
      <section className="border-b border-border bg-card"><div className="home-container grid gap-7 py-9 sm:grid-cols-2 xl:grid-cols-4">{benefits.map(({ icon: Icon, title, text }) => <div key={title} className="flex gap-4"><Icon className="mt-1 size-6 shrink-0 text-primary" /><div><h2 className="text-sm font-semibold">{title}</h2><p className="mt-1 text-xs leading-6 text-muted-foreground">{text}</p></div></div>)}</div></section>
      <section id="features" className="home-container py-20 lg:py-24">
        <div className="mb-9 flex flex-wrap items-end justify-between gap-6"><div><p className="home-eyebrow">Two workspaces. One business.</p><h2 className="home-heading mt-3">Fast at the counter.<br />In control behind the scenes.</h2></div><p className="max-w-sm text-sm leading-7 text-muted-foreground">A focused till for your cashiers. A connected Back Office for the people running the shop.</p></div>
        <Tabs defaultValue="till"><TabsList className="mb-8 h-12 rounded-md"><TabsTrigger value="till" className="gap-2 px-5 py-2"><ScanBarcode className="size-4" />Till / POS</TabsTrigger><TabsTrigger value="office" className="gap-2 px-5 py-2"><LayoutDashboard className="size-4" />Back Office</TabsTrigger></TabsList>
          {[
            { value: "till", title: "Keep the queue moving.", text: "Give every cashier their own PIN and shift, with a till that stays focused on the sale.", points: ["Barcode scanning and product list or tiles", "Split payments in USD, ZiG and Rand", "Saved offline sales that sync on reconnect", "Receipt printing and cash-up reports"], to: "/till" as const, cta: "Open Till / POS", office: false },
            { value: "office", title: "See the whole shop clearly.", text: "Bring the day's activity together, from goods received and stock movements to staff, customer accounts and your books.", points: ["Daily sales, settlement and shift audits", "Stock control, suppliers and product bin cards", "Staff access and payroll allowance allocations", "Financial statements and debtor management"], to: "/auth" as const, cta: "Open Back Office", office: true },
          ].map((view) => <TabsContent value={view.value} key={view.value}><div className="grid items-center gap-10 lg:grid-cols-2 lg:gap-20"><ProductPreview office={view.office} /><div><h3 className="text-3xl font-semibold">{view.title}</h3><p className="mt-4 text-sm leading-7 text-muted-foreground">{view.text}</p><ul className="mt-7 space-y-4">{view.points.map((point) => <li key={point} className="flex gap-3 text-sm"><Check className="size-5 shrink-0 text-primary" />{point}</li>)}</ul><Button asChild variant="link" className="mt-7 px-0"><Link to={view.to}>{view.cta}<ArrowRight /></Link></Button></div></div></TabsContent>)}
        </Tabs>
      </section>
      <section className="bg-sidebar text-sidebar-foreground" id="accounting"><div className="home-container py-20 lg:py-24">
        <p className="home-eyebrow text-sidebar-primary">Beyond the till</p><h2 className="home-heading mt-3 max-w-3xl">Serious accounting.<br /><span className="text-sidebar-primary">Smarter customer credit.</span></h2><p className="mt-5 max-w-2xl text-sm leading-7 text-sidebar-foreground/75">Know what you earned, what you own and what customers owe. Tilla connects your shop's activity to the books, without a second stock or sales ledger.</p>
        <div className="mt-12 grid gap-12 lg:grid-cols-2 lg:gap-20">
          <div className="border-t border-sidebar-border pt-7"><BookOpen className="size-8 text-sidebar-primary" /><h3 className="mt-5 text-2xl font-semibold">Your transactions become your accounts.</h3><ul className="mt-6 space-y-6">{[
            ["Connected double-entry accounting", "Sales, goods received, expenses and stock write-offs feed the ledger automatically."],
            ["Financial statements when you need them", "Income statement with date ranges, balance sheet and cash flow statement."],
            ["Stock value and owner's drawings", "Recorded stock costs keep valuation consistent. Owner cash or goods drawings stay separate from sales and profit."],
          ].map(([title, text]) => <li key={title}><h4 className="flex items-center gap-2 text-sm font-semibold"><Check className="size-4 text-sidebar-primary" />{title}</h4><p className="ml-6 mt-2 text-sm leading-6 text-sidebar-foreground/70">{text}</p></li>)}</ul></div>
          <div className="border-t border-sidebar-border pt-7"><Wallet className="size-8 text-sidebar-primary" /><h3 className="mt-5 text-2xl font-semibold">Credit with clear boundaries.</h3><div className="my-7 flex items-baseline gap-4"><span className="font-display text-6xl font-semibold text-sidebar-primary">5<span className="text-3xl">%</span></span><div><p className="text-sm font-semibold">Simple interest per month</p><p className="mt-1 text-xs text-sidebar-foreground/70">On debt older than 30 days · Owner-adjustable</p></div></div><p className="text-sm leading-7 text-sidebar-foreground/75">Charge interest on overdue debtor balances, with automatic monthly raising when an owner or manager opens customer accounts. Each customer is charged at most once per month.</p><ul className="mt-6 space-y-4">{["Customer statements with sales, repayments and interest", "Credit limits checked at the till, including offline", "Debt aging and a 1% provision on 120+ day debt", "Cash repayments linked to drawer reconciliation"].map((point) => <li key={point} className="flex gap-3 text-sm"><Check className="size-4 shrink-0 text-sidebar-primary" />{point}</li>)}</ul></div>
        </div>
      </div></section>
      <section id="how-it-works" className="home-container py-20 lg:py-24"><p className="home-eyebrow">From first login to first sale</p><h2 className="home-heading mt-3">A simple start. Room to grow.</h2><div className="mt-12 grid gap-9 md:grid-cols-3">{[
        ["01", "Create your shop", "Start your 14-day trial with your own shop and starter products."],
        ["02", "Make it yours", "Set currencies, load products and give your cashiers their own access."],
        ["03", "Open the till", "Pick a register, open a shift and follow your shop's activity from Back Office."],
      ].map(([number, title, text]) => <div className="border-t border-border pt-6" key={number}><span className="font-mono text-sm text-primary">{number}</span><h3 className="mt-5 text-xl font-semibold">{title}</h3><p className="mt-3 text-sm leading-7 text-muted-foreground">{text}</p></div>)}</div></section>
      <section id="pricing" className="border-y border-border bg-card"><div className="home-container grid gap-12 py-20 lg:grid-cols-[1fr_1.1fr] lg:gap-20 lg:py-24"><div><p className="home-eyebrow">Simple, transparent pricing</p><h2 className="home-heading mt-3">One rate.<br />The complete shop toolkit.</h2><p className="mt-5 max-w-md text-sm leading-7 text-muted-foreground">US$10 per till per month. Start with a free trial, then add tills as your business grows.</p><ul className="mt-8 grid gap-4 text-sm sm:grid-cols-2">{["Till & full Back Office", "Offline mode & auto-sync", "Stock & bin cards", "Accounting & debtor interest", "Cashier permissions", "Sales & shift reports"].map((point) => <li className="flex items-center gap-2" key={point}><Check className="size-4 shrink-0 text-primary" />{point}</li>)}</ul></div>
        <div className="rounded-lg border border-border bg-background p-6 sm:p-9"><div className="flex flex-wrap items-center justify-between gap-3"><h3 className="text-lg font-semibold">Your subscription</h3><Tabs value={period} onValueChange={setPeriod}><TabsList><TabsTrigger value="monthly">Monthly</TabsTrigger><TabsTrigger value="annual">Annual</TabsTrigger></TabsList></Tabs></div><div className="my-8 flex items-center justify-between border-y border-border py-5"><label className="text-sm font-medium" htmlFor="till-count">Number of tills</label><div className="flex items-center gap-3"><Button variant="outline" size="icon" aria-label="Remove one till" disabled={tills <= 1} onClick={() => setTills(tills - 1)}><Minus /></Button><input id="till-count" type="number" min="1" max="999" value={tills} onChange={(event) => { const value = Number(event.target.value); if (Number.isInteger(value) && value >= 1 && value <= 999) setTills(value); }} className="w-14 rounded-md border border-input bg-background py-2 text-center font-mono text-sm" /><Button variant="outline" size="icon" aria-label="Add one till" disabled={tills >= 999} onClick={() => setTills(tills + 1)}><Plus /></Button></div></div><div aria-live="polite"><span className="text-sm text-muted-foreground">US$</span><p className="mt-1 font-display text-5xl font-semibold">{subscriptionEstimate(tills, months).toLocaleString()}<span className="ml-2 font-sans text-sm font-normal text-muted-foreground">/ {months === 12 ? "year" : "month"}</span></p><p className="mt-3 text-xs text-muted-foreground">{tills} {tills === 1 ? "till" : "tills"} × US$10 × {months} {months === 1 ? "month" : "months"}{months === 12 ? " · No annual discount" : ""}</p></div><Button asChild className="mt-8 h-12 w-full"><Link to="/signup">Start free trial<ArrowRight /></Link></Button><p className="mt-4 text-center text-xs leading-6 text-muted-foreground">14 days free · No credit card required<br />Pay using the provider's instructions. Activation follows approval.</p></div>
      </div></section>
      <section id="multi-device" className="home-container py-20 text-center lg:py-24"><p className="home-eyebrow">Your device. Your counter.</p><h2 className="home-heading mt-3">Run Tilla POS on any device.</h2><p className="mx-auto mt-5 max-w-xl text-sm leading-7 text-muted-foreground">Use your browser or add Tilla to your home screen. Your till and Back Office stay connected, without a Play Store download.</p><div className="mx-auto mt-10 grid max-w-2xl grid-cols-3 gap-4">{[{ icon: Monitor, label: "Windows PCs" }, { icon: Tablet, label: "Android tablets" }, { icon: Smartphone, label: "iPads" }].map(({ icon: Icon, label }) => <div key={label} className="flex flex-col items-center gap-4"><Icon className="size-10 text-primary" strokeWidth={1.4} /><span className="text-xs font-medium sm:text-sm">{label}</span></div>)}</div><Button asChild variant="link" className="mt-10"><Link to="/signup">Your next chapter starts here<ArrowRight /></Link></Button></section>
    </main>
    <footer className="bg-sidebar text-sidebar-foreground"><div className="home-container grid gap-10 py-12 md:grid-cols-[1.5fr_1fr_1fr]"><div><Link to="/" className="font-display text-2xl font-bold">Tilla<span className="text-sidebar-primary"> POS.</span></Link><p className="mt-4 max-w-xs text-sm leading-7 text-sidebar-foreground/65">The till and the bigger picture.<br />Connected retail for Zimbabwe.</p></div><nav aria-label="Quick access" className="flex flex-col items-start gap-4 text-sm"><h2 className="text-xs font-semibold uppercase text-sidebar-primary">Open Tilla</h2><Link to="/till" className="hover:text-sidebar-primary">Till / POS</Link><Link to="/auth" className="hover:text-sidebar-primary">Back Office</Link><Link to="/portal" className="hover:text-sidebar-primary">Owner portal</Link><Link to="/signup" className="hover:text-sidebar-primary">Start free trial</Link></nav><nav aria-label="Explore Tilla" className="flex flex-col items-start gap-4 text-sm"><h2 className="text-xs font-semibold uppercase text-sidebar-primary">Explore</h2><a href="#features" className="hover:text-sidebar-primary">Features</a><a href="#accounting" className="hover:text-sidebar-primary">Accounting & credit</a><a href="#pricing" className="hover:text-sidebar-primary">Pricing</a><a href="#multi-device" className="hover:text-sidebar-primary">Multi-device</a></nav></div><div className="home-container flex flex-wrap justify-between gap-3 border-t border-sidebar-border py-6 text-xs text-sidebar-foreground/60"><span>© 2026 Tilla POS</span><span className="flex items-center gap-2"><RefreshCw className="size-3" />Your till. Your stock. Your books.</span></div></footer>
  </div>;
}
