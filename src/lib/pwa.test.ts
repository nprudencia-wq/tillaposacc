import { describe, expect, it } from "vitest";
import { isStorageSecurityError } from "./pwa";

describe("offline browser storage handling", () => {
  it("recognises browser policies that block offline storage", () => {
    expect(isStorageSecurityError(new DOMException("Blocked", "SecurityError"))).toBe(true);
    expect(isStorageSecurityError(new DOMException("Blocked", "NotAllowedError"))).toBe(true);
  });

  it("does not mistake ordinary offline failures for a storage block", () => {
    expect(isStorageSecurityError(new Error("Network unavailable"))).toBe(false);
    expect(isStorageSecurityError(new DOMException("Aborted", "AbortError"))).toBe(false);
  });
});
