import { beforeEach, describe, expect, it, vi } from "vitest";
const auth = vi.hoisted(() => ({ resetPasswordForEmail: vi.fn(), updateUser: vi.fn() }));
vi.mock("@/integrations/supabase/client", () => ({ supabase: { auth } }));
import { recoveryEmail, requestPasswordRecovery, updatePassword } from "./password-recovery";

beforeEach(() => {
  vi.clearAllMocks();
  auth.resetPasswordForEmail.mockResolvedValue({ error: null });
  auth.updateUser.mockResolvedValue({ error: null });
});

describe("password recovery and changes", () => {
  it("sends a real-email recovery link to the public reset page", async () => {
    await requestPasswordRecovery(" Owner@Example.com ", "https://tillaposacc.lovable.app");
    expect(auth.resetPasswordForEmail).toHaveBeenCalledWith("owner@example.com", { redirectTo: "https://tillaposacc.lovable.app/reset-password" });
  });
  it("rejects staff usernames with no mailbox", () => {
    expect(() => recoveryEmail("cashier")).toThrow();
    expect(() => recoveryEmail("cashier@staff.tilla.local")).toThrow();
  });
  it("does not send recovery mail to internal staff addresses", async () => {
    await expect(requestPasswordRecovery("cashier@staff.tilla.local", "https://tillaposacc.lovable.app")).rejects.toThrow();
    expect(auth.resetPasswordForEmail).not.toHaveBeenCalled();
  });
  it("uses recovery without requesting the forgotten current password", async () => {
    await updatePassword("New-test-password", "New-test-password");
    expect(auth.updateUser).toHaveBeenCalledWith({ password: "New-test-password" });
  });
  it("requires the current password for a signed-in change", async () => {
    await updatePassword("New-test-password", "New-test-password", "Old-test-password");
    expect(auth.updateUser).toHaveBeenCalledWith({ password: "New-test-password", current_password: "Old-test-password" });
    await expect(updatePassword("New-test-password", "New-test-password", "")).rejects.toThrow();
  });
  it("does not submit mismatched password confirmation", async () => {
    await expect(updatePassword("New-test-password", "Different-test-password")).rejects.toThrow();
    expect(auth.updateUser).not.toHaveBeenCalled();
  });
  it("rejects weak replacement passwords before calling auth", async () => {
    await expect(updatePassword("short", "short")).rejects.toThrow();
    expect(auth.updateUser).not.toHaveBeenCalled();
  });
  it("propagates failed sending and update responses instead of reporting success", async () => {
    auth.resetPasswordForEmail.mockResolvedValue({ error: new Error("Rate limited") });
    await expect(requestPasswordRecovery("owner@example.com", "https://tillaposacc.lovable.app")).rejects.toThrow("Rate limited");
    auth.updateUser.mockResolvedValue({ error: new Error("Invalid recovery session") });
    await expect(updatePassword("New-test-password", "New-test-password")).rejects.toThrow("Invalid recovery session");
  });
});