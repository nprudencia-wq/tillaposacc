import { useState } from "react";
import { createFileRoute } from "@tanstack/react-router";
import { BookOpen, Download, Printer, Search, X, ChevronsDownUp, ChevronsUpDown } from "lucide-react";
import { HomeLayout } from "@/components/home/HomeLayout";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Accordion, AccordionContent, AccordionItem, AccordionTrigger } from "@/components/ui/accordion";
import { manualChapters, manualEdition, type ManualTopic } from "@/lib/manual-content";

const title = "User Manual — Tilla POS";
const description = "The complete Tilla POS user and operations guide: Till checkout, stock, bin cards, receiving, customer credit, accounting, payroll and offline working. Read, print or download the PDF.";
export const Route = createFileRoute("/manual")({
  head: () => ({ meta: [
    { title }, { name: "description", content: description },
    { property: "og:title", content: title }, { property: "og:description", content: description },
    { property: "og:type", content: "website" }, { name: "twitter:card", content: "summary_large_image" },
  ] }),
  component: ManualPage,
});

function TopicBody({ topic }: { topic: ManualTopic }) {
  return <div className="space-y-4 text-sm leading-7">
    {topic.paragraphs?.map((text) => <p key={text}>{text}</p>)}
    {topic.steps && <ol className="list-decimal space-y-3 pl-5 marker:font-semibold marker:text-primary">{topic.steps.map((step) => <li key={step} className="pl-1">{step}</li>)}</ol>}
    {topic.notes?.map((note) => <p key={note} className="border-l-2 border-accent bg-muted px-4 py-3"><strong>Important: </strong>{note}</p>)}
  </div>;
}

function ManualPage() {
  const [search, setSearch] = useState("");
  const [open, setOpen] = useState<string[]>([]);
  const [downloading, setDownloading] = useState(false);
  const [error, setError] = useState("");
  const query = search.trim().toLowerCase();
  const chapters = manualChapters.map((chapter, index) => ({
    ...chapter, number: index + 1,
    topics: chapter.topics.map((topic, topicIndex) => ({ ...topic, key: `${chapter.id}-${topicIndex}`, number: topicIndex + 1 })).filter((topic) => !query || `${chapter.title} ${chapter.audience} ${topic.title} ${topic.paragraphs?.join(" ") ?? ""} ${topic.steps?.join(" ") ?? ""} ${topic.notes?.join(" ") ?? ""}`.toLowerCase().includes(query)),
  })).filter((chapter) => chapter.topics.length > 0);
  const visibleKeys = chapters.flatMap((chapter) => chapter.topics.map((topic) => topic.key));
  const expanded = visibleKeys.length > 0 && visibleKeys.every((key) => open.includes(key));
  async function download() {
    setDownloading(true); setError("");
    try { const { downloadManualPDF } = await import("@/lib/manual-pdf"); await downloadManualPDF(); }
    catch { setError("The PDF could not be downloaded. Please try again, or use Print / Download PDF."); }
    finally { setDownloading(false); }
  }
  return <div className="manual-page"><HomeLayout detail>
    <header className="home-container pb-8 pt-7">
      <div className="mb-4 flex items-center gap-2 text-sm font-medium text-primary"><BookOpen className="size-5" />Tilla POS · {manualEdition}</div>
      <div className="flex flex-wrap items-end justify-between gap-6">
        <div><h1 className="font-display text-3xl font-semibold sm:text-4xl">User & Operations Manual</h1><p className="mt-3 max-w-2xl text-muted-foreground">Till, Back Office and the daily running of your shop.</p></div>
        <div className="flex flex-wrap gap-2">
          <Button onClick={() => window.print()}><Printer />Print / Download PDF</Button>
          <Button variant="outline" disabled={downloading} onClick={download}><Download />{downloading ? "Preparing PDF…" : "Download PDF"}</Button>
        </div>
      </div>
      {error && <p role="alert" className="mt-4 text-sm text-destructive">{error}</p>}
    </header>
    <div className="border-y border-border bg-card">
      <div className="home-container flex flex-wrap items-center gap-3 py-4">
        <div className="relative min-w-0 flex-1 basis-64">
          <Search className="pointer-events-none absolute left-3 top-3 size-4 text-muted-foreground" />
          <Input aria-label="Search user manual" placeholder="Search the manual…" value={search} className="h-10 pl-10 pr-10" onChange={(event) => { setSearch(event.target.value); setOpen(event.target.value.trim() ? manualChapters.flatMap((chapter) => chapter.topics.map((_, index) => `${chapter.id}-${index}`)) : []); }} />
          {search && <Button variant="ghost" size="icon" aria-label="Clear manual search" className="absolute right-0 top-0 h-10" onClick={() => setSearch("")}><X /></Button>}
        </div>
        <Button variant="ghost" onClick={() => setOpen(expanded ? [] : visibleKeys)}>{expanded ? <ChevronsDownUp /> : <ChevronsUpDown />}{expanded ? "Collapse all" : "Expand all"}</Button>
        <span role="status" className="text-xs text-muted-foreground">{query ? `${visibleKeys.length} matching sections` : `${manualChapters.length} chapters`}</span>
      </div>
    </div>
    <div className="home-container grid items-start gap-8 py-8 lg:grid-cols-[240px_minmax(0,1fr)] lg:gap-12">
      <aside className="lg:sticky lg:top-28">
        <h2 className="mb-4 text-xs font-semibold uppercase text-muted-foreground">Contents</h2>
        <nav aria-label="Manual chapters" className="grid gap-1 sm:grid-cols-2 lg:grid-cols-1">{chapters.map((chapter) => <a key={chapter.id} href={`#${chapter.id}`} className="flex gap-3 rounded-md px-3 py-3 text-sm transition-colors hover:bg-secondary hover:text-primary"><span className="font-mono text-xs text-muted-foreground">{String(chapter.number).padStart(2, "0")}</span><span>{chapter.title}</span></a>)}</nav>
      </aside>
      <div className="min-w-0">
        {chapters.length === 0 && <div className="py-12"><h2 className="text-xl font-semibold">No matching sections</h2><p className="mt-2 text-muted-foreground">Try a product, payment or module name.</p><Button variant="link" className="mt-4 px-0" onClick={() => setSearch("")}>Clear search</Button></div>}
        <Accordion type="multiple" value={open} onValueChange={setOpen}>
          {chapters.map((chapter) => <section id={chapter.id} key={chapter.id} className="mb-12 scroll-mt-28">
            <div className="mb-4 border-b border-border pb-5"><p className="mb-2 text-xs font-semibold text-primary">CHAPTER {String(chapter.number).padStart(2, "0")} · {chapter.audience}</p><h2 className="font-display text-2xl font-semibold">{chapter.title}</h2><p className="mt-2 text-sm text-muted-foreground">{chapter.summary}</p></div>
            {chapter.topics.map((topic) => <AccordionItem key={topic.key} value={topic.key}><AccordionTrigger className="gap-4 text-base font-semibold"><span className="flex gap-3"><span className="shrink-0 text-sm text-muted-foreground">{chapter.number}.{topic.number}</span>{topic.title}</span></AccordionTrigger><AccordionContent className="pb-6"><TopicBody topic={topic} /></AccordionContent></AccordionItem>)}
          </section>)}
        </Accordion>
      </div>
    </div>
  </HomeLayout>
  <article id="manual-print" className="hidden">
    <header><p>Tilla POS · {manualEdition}</p><h1>User & Operations Manual</h1><p>Till, Back Office and the daily running of your shop.</p></header>
    <section className="manual-print-contents"><h2>Contents</h2><ol>{manualChapters.map((chapter) => <li key={chapter.id}>{chapter.title}</li>)}</ol></section>
    {manualChapters.map((chapter, index) => <section key={chapter.id} className="manual-print-chapter"><h2>{index + 1}. {chapter.title}</h2><p>{chapter.audience} · {chapter.summary}</p>{chapter.topics.map((topic, topicIndex) => <section key={topic.title}><h3>{index + 1}.{topicIndex + 1} {topic.title}</h3><TopicBody topic={topic} /></section>)}</section>)}
  </article>
  </div>;
}