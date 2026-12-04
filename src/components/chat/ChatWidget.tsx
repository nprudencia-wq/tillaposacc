import { useEffect, useRef, useState } from "react";
import ReactMarkdown from "react-markdown";
import { MessageCircleQuestion, Send, X, RotateCcw, LifeBuoy } from "lucide-react";
import { Button } from "@/components/ui/button";
import { supabase } from "@/integrations/supabase/client";
import { whatsappLink } from "@/lib/home-contact";
import { WhatsAppIcon } from "@/components/home/BrandIcons";
import type { ChatMode, ChatTurn } from "@/lib/chatbot/prompts";

const COPY: Record<ChatMode, { title: string; hello: string; chips: string[] }> = {
  sales: {
    title: "Tilla Assistant",
    hello: "Hi! I can answer questions about Tilla POS — prices, offline use, ZiG/USD/Rand and more.",
    chips: ["How much does it cost?", "Does it work offline?", "Which currencies?", "Talk to a person"],
  },
  staff: {
    title: "Tilla Helper",
    hello: "Hi! Ask me how to do anything in Tilla — closing a shift, receiving goods, customer credit…",
    chips: ["How do I close a shift?", "How do I receive goods?", "Set a credit limit", "Add EcoCash"],
  },
};

export function ChatWidget({ mode, className = "" }: { mode: ChatMode; className?: string }) {
  const [open, setOpen] = useState(false);
  const [msgs, setMsgs] = useState<ChatTurn[]>([]);
  const [text, setText] = useState("");
  const [busy, setBusy] = useState(false);
  const inputRef = useRef<HTMLTextAreaElement>(null);
  const endRef = useRef<HTMLDivElement>(null);
  const c = COPY[mode];

  useEffect(() => { if (open) inputRef.current?.focus(); }, [open, busy]);
  useEffect(() => { endRef.current?.scrollIntoView({ block: "end" }); }, [msgs]);

  async function send(q: string) {
    const question = q.trim();
    if (!question || busy) return;
    const history: ChatTurn[] = [...msgs, { role: "user", content: question }];
    setMsgs([...history, { role: "assistant", content: "" }]);
    setText(""); setBusy(true);
    try {
      const headers: Record<string, string> = { "Content-Type": "application/json" };
      if (mode === "staff") {
        const { data } = await supabase.auth.getSession();
        if (data.session) headers["Authorization"] = `Bearer ${data.session.access_token}`;
      }
      const res = await fetch("/api/public/chat", { method: "POST", headers, body: JSON.stringify({ mode, messages: history }) });
      if (!res.ok || !res.body) throw new Error(await res.text().catch(() => "") || "failed");
      const reader = res.body.getReader(); const dec = new TextDecoder(); let acc = "";
      for (;;) {
        const { done, value } = await reader.read(); if (done) break;
        acc += dec.decode(value, { stream: true });
        setMsgs([...history, { role: "assistant", content: acc }]);
      }
    } catch (e) {
      const offline = typeof navigator !== "undefined" && !navigator.onLine;
      setMsgs([...history, { role: "assistant", content: offline ? "You're offline — the assistant needs internet. The till keeps working." : (e instanceof Error && e.message.length < 120 && e.message !== "failed" ? e.message : "Sorry, something went wrong. Please try again.") }]);
    } finally { setBusy(false); }
  }

  const transcript = msgs.map((m) => `${m.role === "user" ? "Me" : "Tilla"}: ${m.content}`).join("\n").slice(-1500);

  if (!open) {
    return (
      <button type="button" onClick={() => setOpen(true)} aria-label={`Open ${c.title}`}
        className={"fixed z-50 flex h-12 items-center gap-2 rounded-full bg-sidebar px-4 text-sidebar-foreground shadow-lg ring-1 ring-sidebar-primary/60 transition-transform hover:scale-[1.03] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-sidebar-primary print:hidden " + className}>
        {mode === "sales" ? <MessageCircleQuestion className="size-5 text-sidebar-primary" /> : <LifeBuoy className="size-5 text-sidebar-primary" />}
        <span className="hidden text-sm font-semibold sm:inline">{mode === "sales" ? "Ask Tilla" : "Help"}</span>
      </button>
    );
  }

  return (
    <div role="dialog" aria-label={c.title}
      className={"fixed z-50 flex h-[min(560px,80vh)] w-[min(380px,calc(100vw-2rem))] flex-col overflow-hidden rounded-2xl border bg-background shadow-2xl print:hidden " + className}>
      <div className="flex items-center justify-between bg-sidebar px-4 py-3 text-sidebar-foreground">
        <div className="font-display font-bold">{c.title}</div>
        <div className="flex gap-1">
          {msgs.length > 0 && <button type="button" aria-label="New conversation" onClick={() => setMsgs([])} className="rounded p-1 hover:bg-sidebar-accent"><RotateCcw className="size-4" /></button>}
          <button type="button" aria-label="Close chat" onClick={() => setOpen(false)} className="rounded p-1 hover:bg-sidebar-accent"><X className="size-4" /></button>
        </div>
      </div>
      <div className="min-h-0 flex-1 space-y-3 overflow-y-auto p-4 text-sm">
        <p className="text-muted-foreground">{c.hello}</p>
        {msgs.length === 0 && (
          <div className="flex flex-wrap gap-2">
            {c.chips.map((q) => q === "Talk to a person"
              ? <a key={q} href={whatsappLink()} target="_blank" rel="noopener noreferrer" className="rounded-full border px-3 py-1 text-xs hover:bg-muted">{q}</a>
              : <button key={q} type="button" onClick={() => send(q)} className="rounded-full border px-3 py-1 text-xs hover:bg-muted">{q}</button>)}
          </div>
        )}
        {msgs.map((m, i) => m.role === "user"
          ? <div key={i} className="ml-auto w-fit max-w-[85%] rounded-2xl rounded-br-sm bg-primary px-3 py-2 text-primary-foreground">{m.content}</div>
          : <div key={i} className="max-w-none text-foreground [&_a]:text-primary [&_a]:underline [&_ol]:list-decimal [&_ol]:pl-5 [&_ul]:list-disc [&_ul]:pl-5 [&_p]:my-1 [&_li]:my-0.5 [&_strong]:font-semibold">
              {m.content ? <ReactMarkdown>{m.content}</ReactMarkdown> : <span className="animate-pulse text-muted-foreground">Typing…</span>}
            </div>)}
        <div ref={endRef} />
      </div>
      {mode === "sales" && msgs.length > 0 && (
        <a href={whatsappLink(`Hi Tilla! Following up from your website chat:\n${transcript}`)} target="_blank" rel="noopener noreferrer"
          className="mx-4 mb-2 flex items-center justify-center gap-2 rounded-lg border px-3 py-1.5 text-xs font-medium hover:bg-muted">
          <WhatsAppIcon className="size-4" />Send to WhatsApp
        </a>
      )}
      <form onSubmit={(e) => { e.preventDefault(); send(text); }} className="flex items-end gap-2 border-t p-3">
        <textarea ref={inputRef} value={text} rows={1} maxLength={1500} placeholder="Type your question…" aria-label="Your question"
          onChange={(e) => setText(e.target.value)}
          onKeyDown={(e) => { if (e.key === "Enter" && !e.shiftKey) { e.preventDefault(); send(text); } }}
          className="max-h-28 min-h-10 flex-1 resize-none rounded-md border bg-background px-3 py-2 text-sm focus-visible:outline-2 focus-visible:outline-primary" />
        <Button type="submit" size="icon" disabled={busy || !text.trim()} aria-label="Send"><Send className="size-4" /></Button>
      </form>
    </div>
  );
}
