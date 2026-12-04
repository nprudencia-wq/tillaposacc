import { describe, it, expect } from "vitest";
import { cleanHistory, MAX_CHARS, MAX_TURNS } from "./prompts";

describe("cleanHistory", () => {
  it("rejects history that does not end with the visitor's message", () => {
    expect(cleanHistory([{ role: "assistant", content: "hi" }])).toBeNull();
  });
  it("cuts each message to the character limit", () => {
    const r = cleanHistory([{ role: "user", content: "a".repeat(5000) }]);
    expect(r?.[0]?.content.length).toBe(MAX_CHARS);
  });
  it("keeps only the latest turns", () => {
    const many = Array.from({ length: 40 }, (_, i) => ({ role: i % 2 ? "assistant" : "user", content: `m${i}` })).concat([{ role: "user", content: "last" }]);
    expect(cleanHistory(many)?.length).toBe(MAX_TURNS);
  });
  it("rejects unknown roles", () => {
    expect(cleanHistory([{ role: "system", content: "x" }])).toBeNull();
  });
});
