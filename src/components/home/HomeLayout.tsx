import { useState, type ReactNode } from "react";
import { Link } from "@tanstack/react-router";
import { ArrowRight, ArrowUpRight, Download, Menu, X, RefreshCw, Play } from "lucide-react";
import { Button } from "@/components/ui/button";
import { BackBar } from "@/components/BackBar";
import { FacebookIcon, WhatsAppIcon } from "@/components/home/BrandIcons";
import { WhatsAppFloat } from "@/components/home/WhatsAppFloat";
import { ChatWidget } from "@/components/chat/ChatWidget";
import { FACEBOOK_URL, whatsappLink } from "@/lib/home-contact";

export const homePages = [
  { label: "Features", to: "/features", summary: "Till checkout, stock, staff and connected Back Office." },
  { label: "Accounting & credit", to: "/accounting-credit", summary: "Financial statements, customer accounts and debtor interest." },
  { label: "How it works", to: "/how-it-works", summary: "From creating your shop to opening your first shift." },
  { label: "Pricing", to: "/pricing", summary: "US$20 per till per month, with a 14-day free trial." },
  { label: "Multi-device", to: "/multi-device", summary: "Your shop on computers, tablets and phones." },
  { label: "User manual", to: "/manual", summary: "The complete Tilla POS user and operations guide." },
] as const;

export function HomeLayout({ children, detail = false }: { children: ReactNode; detail?: boolean }) {
  const [menuOpen, setMenuOpen] = useState(false);
  return <div className="home-page flex min-h-screen flex-col bg-background text-foreground">
    <header className="home-nav sticky top-0 z-40 border-b border-sidebar-border bg-sidebar/95 text-sidebar-foreground backdrop-blur-xl">
      <div className="home-container flex min-h-20 items-center justify-between gap-3">
        <Link to="/" aria-label="Tilla POS home" className="shrink-0 font-display text-2xl font-bold">Tilla<span className="text-sidebar-primary"> POS.</span></Link>
        <nav aria-label="Homepage navigation" className="hidden items-center gap-5 xl:flex">{homePages.map(({ to, label }) => <Link to={to} key={to} activeProps={{ className: "text-sidebar-primary", "aria-current": "page" }} className="text-sm text-sidebar-foreground/80 transition-colors hover:text-sidebar-primary">{label}</Link>)}</nav>
        <div className="flex items-center gap-2 sm:gap-3">
          <Button asChild variant="ghost" className="hidden hover:bg-sidebar-accent hover:text-sidebar-foreground sm:inline-flex"><Link to="/portal">Owner portal<ArrowUpRight /></Link></Button>
          <Button asChild variant="ghost" className="hidden hover:bg-sidebar-accent hover:text-sidebar-foreground 2xl:inline-flex"><Link to="/demo"><Play />Try live demo</Link></Button>
          <Button asChild variant="gold"><Link to="/signup">Start free trial<ArrowRight /></Link></Button>
          <Button variant="ghost" size="icon" aria-label={menuOpen ? "Close navigation" : "Open navigation"} aria-expanded={menuOpen} className="shrink-0 hover:bg-sidebar-accent hover:text-sidebar-foreground xl:hidden" onClick={() => setMenuOpen(!menuOpen)}>{menuOpen ? <X /> : <Menu />}</Button>
        </div>
      </div>
      {menuOpen && <nav aria-label="Mobile navigation" className="home-container flex flex-wrap gap-x-6 gap-y-4 border-t border-sidebar-border py-5">{homePages.map(({ to, label }) => <Link to={to} key={to} activeProps={{ className: "text-sidebar-primary", "aria-current": "page" }} className="text-sm hover:text-sidebar-primary" onClick={() => setMenuOpen(false)}>{label}</Link>)}<Link to="/demo" className="flex items-center gap-2 text-sm font-semibold text-sidebar-primary" onClick={() => setMenuOpen(false)}><Play className="size-4" />Try live demo</Link><Link to="/portal" className="text-sm" onClick={() => setMenuOpen(false)}>Owner portal</Link></nav>}
    </header>
    <main className="flex-1">{detail && <div className="home-container pt-5"><BackBar home="/" inline /></div>}{children}</main>
    <footer className="bg-sidebar text-sidebar-foreground"><div className="home-container flex flex-wrap items-center justify-between gap-6 py-9">
      <Link to="/" className="font-display text-2xl font-bold">Tilla<span className="text-sidebar-primary"> POS.</span></Link>
      <nav aria-label="Quick access" className="flex flex-wrap gap-x-6 gap-y-3 text-sm"><Link to="/demo" className="text-sidebar-primary">Live demo</Link><Link to="/till" className="hover:text-sidebar-primary">Till / POS</Link><Link to="/auth" className="hover:text-sidebar-primary">Back Office</Link><Link to="/portal" className="hover:text-sidebar-primary">Owner portal</Link><Link to="/manual" className="hover:text-sidebar-primary">User manual</Link><Link to="/signup" className="hover:text-sidebar-primary">Start free trial</Link></nav>
      <nav aria-label="Social media" className="flex items-center gap-4">
        <a href={whatsappLink()} target="_blank" rel="noopener noreferrer" aria-label="Tilla POS on WhatsApp" className="flex items-center gap-2 text-sm text-sidebar-foreground/80 transition-colors hover:text-sidebar-primary"><WhatsAppIcon className="size-5" />WhatsApp</a>
        <a href={FACEBOOK_URL} target="_blank" rel="noopener noreferrer" aria-label="Tilla POS on Facebook" className="flex items-center gap-2 text-sm text-sidebar-foreground/80 transition-colors hover:text-sidebar-primary"><FacebookIcon className="size-5" />Facebook</a>
      </nav>
    </div><div className="home-container flex flex-wrap items-center gap-x-3 gap-y-2 border-t border-sidebar-border py-5 text-xs">
      <span className="text-sidebar-foreground/60">Tilla POS logo</span>
      <a href="/downloads/tilla-logo-navy.png" download="tilla-logo-navy.png" className="inline-flex items-center gap-1.5 rounded-full border border-sidebar-border px-3 py-1 text-sidebar-foreground/80 transition-colors hover:border-sidebar-primary hover:text-sidebar-primary"><Download className="size-3" />PNG</a>
      <a href="/downloads/tilla-logo-white.png" download="tilla-logo-white.png" className="inline-flex items-center gap-1.5 rounded-full border border-sidebar-border px-3 py-1 text-sidebar-foreground/80 transition-colors hover:border-sidebar-primary hover:text-sidebar-primary"><Download className="size-3" />PNG for dark</a>
      <a href="/downloads/tilla-logo.svg" download="tilla-logo.svg" className="inline-flex items-center gap-1.5 rounded-full border border-sidebar-border px-3 py-1 text-sidebar-foreground/80 transition-colors hover:border-sidebar-primary hover:text-sidebar-primary"><Download className="size-3" />SVG</a>
      <a href="/downloads/tilla-logo-white.svg" download="tilla-logo-white.svg" className="inline-flex items-center gap-1.5 rounded-full border border-sidebar-border px-3 py-1 text-sidebar-foreground/80 transition-colors hover:border-sidebar-primary hover:text-sidebar-primary"><Download className="size-3" />SVG for dark</a>
      <a href="/downloads/tilla-app-icon.png" download="tilla-app-icon.png" className="inline-flex items-center gap-1.5 rounded-full border border-sidebar-border px-3 py-1 text-sidebar-foreground/80 transition-colors hover:border-sidebar-primary hover:text-sidebar-primary"><Download className="size-3" />App icon</a>
    </div><div className="home-container flex flex-wrap justify-between gap-3 border-t border-sidebar-border py-5 pr-20 text-xs text-sidebar-foreground/60 sm:pr-56"><span>© 2026 Tilla POS</span><span className="flex items-center gap-2"><RefreshCw className="size-3" />Your till. Your stock. Your books.</span></div></footer>
    <WhatsAppFloat />
    <ChatWidget mode="sales" className="bottom-20 right-4 sm:bottom-[5.5rem] sm:right-6" />
  </div>;
}
