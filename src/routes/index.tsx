import { createFileRoute, Link } from "@tanstack/react-router";
import { Button } from "@/components/ui/button";
import { ArrowRight, ScanBarcode, LayoutDashboard, WifiOff, Package, Users, Check, BookOpen, Play } from "lucide-react";
import retailCounter from "@/assets/tilla-retail-counter.webp";
import { HomeLayout, homePages } from "@/components/home/HomeLayout";

const description = "Tilla POS connects your retail till and Back Office with offline checkout, stock control, financial accounting and debtor interest. Start a 14-day trial at US$20 per till per month.";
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

const benefits = [
  { icon: WifiOff, title: "Trade without interruption", text: "Offline checkout. Automatic sync." },
  { icon: Package, title: "Stock that stays connected", text: "Receipts, issues and bin cards." },
  { icon: Users, title: "Every till. One overview.", text: "Cashier shifts and register reports." },
  { icon: BookOpen, title: "Your books, in step", text: "Accounting linked to shop activity." },
];

function Index() {
  return <HomeLayout>
      <section className="home-hero relative isolate overflow-hidden bg-sidebar text-sidebar-foreground">
        <img src={retailCounter} alt="A retail cashier with a touchscreen till, barcode scanner and receipt printer" fetchPriority="high" className="absolute inset-0 -z-20 h-full w-full object-cover object-center" />
        <div className="home-hero-shade absolute inset-0 -z-10" />
        <div className="home-container py-9 lg:py-12">
          <div className="home-hero-copy max-w-xl">
            <p className="mb-6 flex items-center gap-3 text-xs font-semibold uppercase tracking-[0.14em] text-sidebar-primary"><span className="h-px w-8 bg-sidebar-primary" /> Built for Zimbabwean retail</p>
            <h1 className="font-display text-6xl font-bold sm:text-7xl">Tilla<span className="text-sidebar-primary"> POS</span></h1>
            <p className="mt-5 max-w-md text-2xl font-medium leading-snug sm:text-3xl">A sharper till.<br />A clearer view of your business.</p>
            <p className="mt-5 max-w-md text-sm leading-7 text-sidebar-foreground/80 sm:text-base">Open your Tilla till register or sign in to Back Office for shop management. Sales, stock, accounting and customer credit — connected.</p>
            <div className="mt-8 grid gap-4 sm:grid-cols-2">
              <Button asChild variant="gold" className="home-launch h-auto min-h-28 justify-start whitespace-normal rounded-lg p-5"><Link to="/till"><span className="flex w-full flex-col items-start gap-4"><ScanBarcode className="h-9 w-9" /><span className="flex w-full items-center justify-between gap-3 text-2xl font-bold">Till / POS<ArrowRight className="h-5 w-5 shrink-0" /></span></span></Link></Button>
              <Button asChild variant="secondary" className="home-launch h-auto min-h-28 justify-start whitespace-normal rounded-lg p-6"><Link to="/auth"><span className="flex w-full flex-col items-start gap-4"><LayoutDashboard className="h-9 w-9" /><span className="flex w-full items-center justify-between gap-3 text-2xl font-bold">Back Office<ArrowRight className="h-5 w-5 shrink-0" /></span></span></Link></Button>
              <Button asChild variant="secondary" className="home-launch col-span-2 h-auto min-h-14 justify-start whitespace-normal rounded-lg px-5 py-4"><Link to="/demo"><span className="flex w-full items-center justify-between gap-3"><span className="flex items-center gap-3 text-base font-bold"><Play className="size-6" />Try the live demo — no login</span><ArrowRight className="h-5 w-5 shrink-0" /></span></Link></Button>
            </div>
            <p className="mt-6 flex flex-wrap items-center gap-x-5 gap-y-2 text-xs text-sidebar-foreground/80"><span className="flex items-center gap-2"><Check className="size-4 text-sidebar-primary" />14-day free trial</span><span className="flex items-center gap-2"><Check className="size-4 text-sidebar-primary" />USD · ZiG · Rand</span></p>
          </div>
        </div>
      </section>
      <section className="border-b border-border bg-card"><div className="home-container grid gap-7 py-9 sm:grid-cols-2 xl:grid-cols-4">{benefits.map(({ icon: Icon, title, text }) => <div key={title} className="flex gap-4"><Icon className="mt-1 size-6 shrink-0 text-primary" /><div><h2 className="text-sm font-semibold">{title}</h2><p className="mt-1 text-xs leading-6 text-muted-foreground">{text}</p></div></div>)}</div></section>
      <section className="home-container py-10 lg:py-12">
        <h2 className="font-display text-2xl font-semibold">Explore Tilla POS</h2>
        <div className="mt-6 grid gap-x-8 sm:grid-cols-2 lg:grid-cols-3">
          {homePages.map(({ to, label, summary }) => <Link key={to} to={to} className="group flex items-start justify-between gap-4 border-t border-border py-5 transition-colors hover:text-primary">
            <div><h3 className="text-base font-semibold">{label}</h3><p className="mt-2 text-sm leading-6 text-muted-foreground">{summary}</p></div><ArrowRight className="mt-1 size-5 shrink-0 transition-transform group-hover:translate-x-1" />
          </Link>)}
        </div>
      </section>
  </HomeLayout>;
}
