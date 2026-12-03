import { createFileRoute, Link } from "@tanstack/react-router";
import { Button } from "@/components/ui/button";
import { ScanBarcode, LayoutDashboard, ArrowRight } from "lucide-react";

export const Route = createFileRoute("/")({
  head: () => ({
    meta: [
      { title: "Tilla POS — Till & Back Office" },
      { name: "description", content: "Open your Tilla till register or sign in to Back Office for shop management." },
      { property: "og:title", content: "Tilla POS — Till & Back Office" },
      { property: "og:description", content: "Cashier till and shop management, connected in Tilla POS." },
      { property: "og:type", content: "website" },
      { name: "twitter:card", content: "summary" },
    ],
  }),
  component: Index,
});

function Index() {
  return (
    <div className="min-h-screen bg-sidebar text-sidebar-foreground">
      <header className="mx-auto flex max-w-6xl flex-wrap items-center justify-between gap-3 px-6 py-6">
        <span className="font-display text-xl font-bold">Tilla<span className="text-sidebar-primary">POS</span></span>
        <div className="flex gap-2">
          <Button asChild variant="ghost"><Link to="/portal">Owner portal</Link></Button>
          <Button asChild variant="secondary"><Link to="/signup">Start free trial</Link></Button>
        </div>
      </header>
      <main className="mx-auto max-w-4xl px-6 pb-12 pt-12 md:pt-20">
        <h1 className="font-display text-5xl font-bold">Tilla<span className="text-sidebar-primary"> POS</span></h1>
        <div className="mt-12 grid gap-4 sm:grid-cols-2">
          <Button asChild className="h-auto min-h-44 justify-start whitespace-normal rounded-lg bg-sidebar-primary p-6 text-sidebar-primary-foreground hover:bg-sidebar-primary/90">
            <Link to="/till"><span className="flex w-full flex-col items-start gap-6"><ScanBarcode className="h-9 w-9" /><span className="flex w-full items-center justify-between gap-3 text-2xl font-bold">Till / POS<ArrowRight className="h-5 w-5 shrink-0" /></span></span></Link>
          </Button>
          <Button asChild variant="secondary" className="h-auto min-h-44 justify-start whitespace-normal rounded-lg p-6">
            <Link to="/auth"><span className="flex w-full flex-col items-start gap-6"><LayoutDashboard className="h-9 w-9" /><span className="flex w-full items-center justify-between gap-3 text-2xl font-bold">Back Office<ArrowRight className="h-5 w-5 shrink-0" /></span></span></Link>
          </Button>
        </div>
      </main>
    </div>
  );
}
