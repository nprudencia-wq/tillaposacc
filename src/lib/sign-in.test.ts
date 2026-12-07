import { describe, expect, it } from "vitest";
import { needsPasswordSignIn, passwordErrorMessage, TIMEOUT_MESSAGE, withTimeout } from "./sign-in";

describe("sign-in helpers", () => {
  it("shows a clear message for a wrong password", () => {
    expect(passwordErrorMessage("Invalid login credentials")).toBe("Wrong username or password.");
  });
  it("stops waiting when the network hangs", async () => {
    await expect(withTimeout(new Promise(() => {}), 20)).rejects.toThrow(TIMEOUT_MESSAGE);
  });
  it("sends a cashier with no saved PIN on this till to password sign-in", () => {
    expect(needsPasswordSignIn("This cashier hasn't used their PIN on this till yet. Connect to the internet once to sign in with the PIN.")).toBe(true);
    expect(needsPasswordSignIn("Wrong username or PIN")).toBe(false);
  });
});
