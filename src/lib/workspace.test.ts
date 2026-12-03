import { describe, expect, it } from "vitest";
import { workspaceDestination, workspaceSignIn } from "./workspace";

describe("separate Till and Back Office entrances", () => {
  it("opens the POS from the Till entrance even for an owner", () => {
    expect(workspaceDestination(true, true)).toBe("/pos");
  });
  it("opens Back Office for staff with existing Back Office access", () => {
    expect(workspaceDestination(false, true)).toBe("/dashboard");
  });
  it("keeps till-only staff in POS", () => {
    expect(workspaceDestination(false, false)).toBe("/pos");
  });
  it("returns a locked POS to Till PIN sign-in", () => {
    expect(workspaceSignIn("/pos")).toBe("/till");
  });
  it("returns Back Office to its own sign-in", () => {
    expect(workspaceSignIn("/dashboard")).toBe("/auth");
  });
});