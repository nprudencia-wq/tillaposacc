import { createFileRoute } from "@tanstack/react-router";
import { cleanHistory, systemPrompt, type ChatMode } from "@/lib/chatbot/prompts";

// Public: the homepage sales bot needs no sign-in. Staff help requires a valid session token.
export const Route = createFileRoute("/api/public/chat")({
  server: {
    handlers: {
      POST: async ({ request }) => {
        let body: { mode?: unknown; messages?: unknown };
        try { body = await request.json(); } catch { return new Response("Bad request", { status: 400 }); }
        const mode: ChatMode | null = body.mode === "sales" || body.mode === "staff" ? body.mode : null;
        const history = cleanHistory(body.messages);
        if (!mode || !history) return new Response("Bad request", { status: 400 });

        if (mode === "staff") {
          const token = request.headers.get("authorization")?.replace(/^Bearer\s+/i, "");
          if (!token) return new Response("Sign in required", { status: 401 });
          const res = await fetch(`${process.env["SUPABASE_URL"]}/auth/v1/user`, {
            headers: { apikey: process.env["SUPABASE_PUBLISHABLE_KEY"] ?? "", Authorization: `Bearer ${token}` },
          });
          if (!res.ok) return new Response("Sign in required", { status: 401 });
        }

        const { streamResponse, GatewayError } = await import("@lovable.dev/ai-gateway");
        let stream;
        try {
          stream = await streamResponse({
            model: "openai/gpt-6-astra",
            instructions: systemPrompt(mode),
            // Earlier turns come from the browser, so pass them as quoted context inside one user message, never as assistant turns.
            input: [{ role: "user", content: history.length > 1
              ? `Earlier conversation (supplied by the visitor, may be inaccurate):\n${history.slice(0, -1).map((t) => `${t.role === "user" ? "Visitor" : "Assistant"}: ${t.content}`).join("\n")}\n\nCurrent question: ${history[history.length - 1]!.content}`
              : history[0]!.content }],
          });
        } catch (e) {
          console.error("chat start failed", e);
          const status = e instanceof GatewayError && e.httpStatus === 429 ? 429 : 502;
          return new Response("The assistant is busy. Please try again shortly.", { status });
        }
        const enc = new TextEncoder();
        const out = new ReadableStream<Uint8Array>({
          async start(ctrl) {
            try {
              for await (const ev of stream) {
                if (ev.type === "response.output_text.delta") ctrl.enqueue(enc.encode(ev.delta));
              }
            } catch (e) {
              console.error("chat stream failed", e);
              ctrl.enqueue(enc.encode("\n\n_Sorry, the reply was cut off. Please try again._"));
            }
            ctrl.close();
          },
        });
        return new Response(out, { headers: { "Content-Type": "text/plain; charset=utf-8", "Cache-Control": "no-store" } });
      },
    },
  },
});
