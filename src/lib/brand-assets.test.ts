import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

// The footer offers the app icon; the wordmark files stay in the downloads folder.
const SHIPPED = [
  "tilla-logo-navy.png",
  "tilla-logo-white.png",
  "tilla-logo.svg",
  "tilla-logo-white.svg",
  "tilla-app-icon.png",
] as const;

const LINKED = ["tilla-app-icon.png"] as const;

const REMOVED = [
  "tilla-logo-navy.png",
  "tilla-logo-white.png",
  "tilla-logo.svg",
  "tilla-logo-white.svg",
] as const;

const layout = readFileSync("src/components/home/HomeLayout.tsx", "utf8");

describe("Tilla POS logo downloads", () => {
  it("ships every file in the downloads folder", () => {
    for (const name of SHIPPED) {
      const bytes = readFileSync(`public/downloads/${name}`);
      expect(bytes.byteLength, name).toBeGreaterThan(1000);
    }
  });

  it("links the app icon with a download attribute so the browser saves it", () => {
    for (const name of LINKED) {
      expect(layout, name).toContain(`href="/downloads/${name}"`);
      expect(layout, name).toContain(`download="${name}"`);
    }
  });

  it("keeps the wordmark files out of the footer", () => {
    for (const name of REMOVED) {
      expect(layout, name).not.toContain(`/downloads/${name}`);
    }
    expect(layout).not.toContain("Tilla POS logo");
  });

  it("keeps the vector wordmark in the brand colours", () => {
    const svg = readFileSync("public/downloads/tilla-logo.svg", "utf8");
    expect(svg).toContain("#0B192C");
    expect(svg).toContain("#D4AF37");
  });
});
