import { supabase } from "@/integrations/supabase/client";
import { withTimeout } from "@/lib/sign-in";

export const RECOVERY_SESSION_KEY = "tilla-password-recovery";

export function recoveryEmail(value: string): string {
  const email = value.trim().toLowerCase();
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) || email.endsWith("@staff.tilla.local")) {
    throw new Error("Use your registered email address. For a staff username, ask your shop owner or manager to reset your password or PIN in Staff & access.");
  }
  return email;
}

export function validateNewPassword(password: string, confirmation: string) {
  if (password.length < 8) throw new Error("Use at least 8 characters for your new password.");
  if (password !== confirmation) throw new Error("The passwords do not match.");
}

export async function requestPasswordRecovery(email: string, origin: string) {
  const { error } = await withTimeout(supabase.auth.resetPasswordForEmail(recoveryEmail(email), {
    redirectTo: `${origin}/reset-password`,
  }), 10_000).catch((e: Error) => { throw new Error(/timed out|fetch|network/i.test(e.message) ? "No internet connection. Check the Wi-Fi and try again." : e.message); });
  if (error) throw error;
}

export async function updatePassword(password: string, confirmation: string, currentPassword?: string) {
  validateNewPassword(password, confirmation);
  if (currentPassword !== undefined && !currentPassword) throw new Error("Enter your current password.");
  const { error } = await withTimeout(supabase.auth.updateUser(currentPassword === undefined
    ? { password }
    : { password, current_password: currentPassword }), 10_000).catch((e: Error) => { throw new Error(/timed out|fetch|network/i.test(e.message) ? "No internet connection. Check the Wi-Fi and try again." : e.message); });
  if (error) throw error;
}