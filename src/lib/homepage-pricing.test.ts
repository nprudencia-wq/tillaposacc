import { describe, expect, it } from "vitest";
import { subscriptionEstimate } from "./homepage-pricing";

describe("homepage subscription estimate", () => {
  it("charges US$20 per till per month", () => {
    expect(subscriptionEstimate(1, 1)).toBe(20);
    expect(subscriptionEstimate(4, 1)).toBe(80);
  });
  it("keeps the same per-till rate for twelve months", () => {
    expect(subscriptionEstimate(1, 12)).toBe(240);
    expect(subscriptionEstimate(4, 12)).toBe(960);
  });
  it("rejects invalid till or month counts", () => {
    expect(() => subscriptionEstimate(0, 1)).toThrow();
    expect(() => subscriptionEstimate(1, 0)).toThrow();
    expect(() => subscriptionEstimate(1.5, 1)).toThrow();
  });
});