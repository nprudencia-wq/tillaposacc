import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

// The footer's logo downloads must stay wired to real files in public/downloads.
const FILES = [
  "tilla-logo-navy.png",
  "tilla-logo-white.png",
  "tilla-logo.svg",
  "tilla-logo-white.svg",
  "tilla-app-icon.png",
] as const;

const layout = readFileSync("src/components/home/HomeLayout.tsx", "utf8");

describe("Tilla POS logo downloads", () => {
  it("ships every file the footer offers", () => {
    for (const name of FILES) {
      const bytes = readFileSync(`public/downloads/${name}`);
      expect(bytes.byteLength, name).toBeGreaterThan(1000);
    }
  });

  it("links each file with a download attribute so the browser saves it", () => {
    for (const name of FILES) {
      expect(layout, name).toContain(`href="/downloads/${name}"`);
      expect(layout, name).toContain(`download="${name}"`);
    }
  });

  it("keeps the vector wordmark in the brand colours", () => {
    const svg = readFileSync("public/downloads/tilla-logo.svg", "utf8");
    expect(svg).toContain("#0B192C");
    expect(svg).toContain("#D4AF37");
  });
});
