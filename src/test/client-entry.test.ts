import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { describe, expect, it } from "vitest";

describe("client entry", () => {
  it("uses createRoot instead of hydrating server HTML", () => {
    const entry = readFileSync(resolve(process.cwd(), "src/main.tsx"), "utf8");

    expect(entry).toContain('import { createRoot } from "react-dom/client"');
    expect(entry).toContain("createRoot(document).render(");
    expect(entry).not.toContain("hydrateRoot");
  });

  it("registers src/main.tsx as the TanStack Start client entry", () => {
    const config = readFileSync(resolve(process.cwd(), "vite.config.ts"), "utf8");

    expect(config).toContain('client: { entry: "main" }');
  });
});
