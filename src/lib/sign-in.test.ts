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
    expect(needsPasswordSignIn("This person hasn't signed in on this till before. Connect to the internet for their first sign-in.")).toBe(true);
    expect(needsPasswordSignIn("Wrong username or PIN")).toBe(false);
  });
});
