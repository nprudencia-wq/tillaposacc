import { manualChapters } from "@/lib/manual-content";

export type ChatMode = "sales" | "staff";
export type ChatTurn = { role: "user" | "assistant"; content: string };

export const MAX_TURNS = 20;
export const MAX_CHARS = 1500;

/** Trim and bound client-supplied history so a visitor can't send huge prompts. */
export function cleanHistory(input: unknown): ChatTurn[] | null {
  if (!Array.isArray(input) || input.length === 0) return null;
  const turns: ChatTurn[] = [];
  for (const t of input.slice(-MAX_TURNS)) {
    if (!t || typeof t !== "object") return null;
    const { role, content } = t as Record<string, unknown>;
    if ((role !== "user" && role !== "assistant") || typeof content !== "string") return null;
    const text = content.trim().slice(0, MAX_CHARS);
    if (text) turns.push({ role, content: text });
  }
  return turns.length && turns[turns.length - 1]!.role === "user" ? turns : null;
}

function manualText(): string {
  return manualChapters.map((c) => `## ${c.title}\n` + c.topics.map((t) =>
    `### ${t.title}\n${[...(t.paragraphs ?? []), ...(t.steps ?? []).map((s, i) => `${i + 1}. ${s}`), ...(t.notes ?? []).map((n) => `Note: ${n}`)].join("\n")}`).join("\n")).join("\n\n");
}

const FACTS = `Tilla POS facts (only use these; never invent features or prices):
- Zimbabwean retail point of sale: Till/POS for cashiers plus Back Office for managers.
- Price: US$20 per till per month. 14-day free trial, no card needed. Payment by reference, approved by Tilla.
- Multi-currency checkout: USD, ZiG and SA Rand with shop-set rates; split payments; EcoCash, InnBucks, card and other payment types set by the shop.
- Works offline: sales, cash drops, shifts and X/Z reports keep working without internet and upload on reconnect.
- Cashier PIN sign-in, staff roles and permissions, activity log.
- Inventory, goods received (GRN), suppliers, stores bin cards, customer credit accounts with limits, promotions and loyalty points, daily settlement, accounting reports (income statement, balance sheet, cash flow), payroll.
- ESC/POS receipt printers; installs on phones/tablets/PCs from the browser.
- Live demo at /demo, free trial at /signup. WhatsApp sales line: +263 775 276 370.`;

export function systemPrompt(mode: ChatMode): string {
  if (mode === "sales") {
    return `You are "Tilla Assistant", the friendly sales helper on tillapos.com for Zimbabwean shop owners.
${FACTS}
Rules: answer briefly (under 120 words), in the visitor's language, using markdown. Encourage trying the [live demo](/demo) or the [14-day free trial](/signup). If asked something not covered above, say you are not sure and suggest WhatsApp on +263 775 276 370. Offer to have the team contact them: ask for their name, shop and WhatsApp number, and tell them to tap "Send to WhatsApp" so the team receives it. Never promise discounts, custom deals or ZIMRA fiscal certification.`;
  }
  return `You are "Tilla Helper", the in-app guide for staff using Tilla POS. Answer only from the user manual below. Give short numbered steps, name the page or button to use, and use markdown. If the manual does not cover it, say so and suggest asking the shop owner. You cannot see or change the shop's records.
${FACTS}

USER MANUAL:
${manualText()}`;
}
