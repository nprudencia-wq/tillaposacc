import { BackBar } from "@/components/BackBar";
import { createFileRoute, Link } from "@tanstack/react-router";
import { useEffect, useState } from "react";
import { supabase } from "@/integrations/supabase/client";
import { clearDeviceSession } from "@/lib/offline-session";
import { RECOVERY_SESSION_KEY, updatePassword } from "@/lib/password-recovery";
import { PasswordRecoveryDialog } from "@/components/PasswordRecoveryDialog";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";

export const Route = createFileRoute("/reset-password")({
  head: () => ({ meta: [
    { title: "Reset your password — Tilla POS" },
    { name: "description", content: "Securely reset your Tilla POS account password using your emailed recovery link." },
    { property: "og:title", content: "Reset your password — Tilla POS" },
    { property: "og:description", content: "Set a new password for your Tilla POS account." },
    { property: "og:type", content: "website" }, { name: "twitter:card", content: "summary" },
    { name: "robots", content: "noindex, nofollow" },
  ] }),
  component: ResetPasswordPage,
});

function ResetPasswordPage() {
  const [state, setState] = useState<"checking" | "ready" | "invalid" | "done">("checking");
  const [password, setPassword] = useState("");
  const [confirmation, setConfirmation] = useState("");
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);
  const [requesting, setRequesting] = useState(false);
  useEffect(() => {
    let active = true;
    const hash = new URLSearchParams(window.location.hash.slice(1));
    // The recovery event, not a forgeable URL parameter, marks the verified user.
    if (hash.get("error") || (hash.has("type") && hash.get("type") !== "recovery")) {
      sessionStorage.removeItem(RECOVERY_SESSION_KEY);
      setState("invalid");
      return;
    }
    const check = async () => {
      // Wait for the auth client to consume the recovery link before verifying the session.
      const { data } = await supabase.auth.getSession();
      const { data: verified, error: authError } = await supabase.auth.getUser();
      const marker = sessionStorage.getItem(RECOVERY_SESSION_KEY);
      const matches = !!marker && marker === verified.user?.id;
      if (!active) return;
      if (data.session && verified.user && !authError && matches) {
        sessionStorage.setItem(RECOVERY_SESSION_KEY, verified.user.id);
        setState("ready");
      } else setState("invalid");
    };
    const checkSafely = () => { void check().catch(() => { if (active) setState("invalid"); }); };
    window.addEventListener("tilla-password-recovery", checkSafely);
    checkSafely();
    return () => { active = false; window.removeEventListener("tilla-password-recovery", checkSafely); };
  }, []);
  async function submit(event: React.FormEvent) {
    event.preventDefault(); if (busy || state !== "ready") return;
    setBusy(true); setError("");
    try {
      const { data, error: authError } = await supabase.auth.getUser();
      if (authError || !data.user || sessionStorage.getItem(RECOVERY_SESSION_KEY) !== data.user.id) throw new Error("This reset link is no longer valid. Request a new link.");
      await updatePassword(password, confirmation);
      sessionStorage.removeItem(RECOVERY_SESSION_KEY);
      clearDeviceSession();
      await supabase.auth.signOut({ scope: "local" });
      setPassword(""); setConfirmation(""); setState("done");
    } catch (err) { setError(err instanceof Error ? err.message : "Could not reset your password. Try again."); }
    finally { setBusy(false); }
  }
  return <main className="grid min-h-screen place-items-center bg-sidebar px-4 py-8 text-sidebar-foreground">
    <div className="w-full max-w-sm space-y-5">
      <BackBar home="/auth" inline />
      <Link to="/" className="block text-center font-display text-2xl font-bold">Tilla<span className="text-sidebar-primary">POS</span></Link>
      <section className="space-y-4 rounded-lg bg-card p-6 text-card-foreground shadow-soft">
        <h1 className="text-xl font-bold">{state === "done" ? "Password reset" : "Set new password"}</h1>
        {state === "checking" && <p role="status" className="text-sm text-muted-foreground">Checking your reset link…</p>}
        {state === "invalid" && <><p role="alert" className="text-sm text-muted-foreground">This reset link is missing, expired or already used.</p><Button onClick={() => setRequesting(true)} className="w-full">Request a new reset link</Button></>}
        {state === "done" && <p role="status" className="text-sm text-muted-foreground">Your password has been changed. Sign in with your new password.</p>}
        {state === "ready" && <form onSubmit={submit} className="space-y-4">
          <div className="space-y-1.5"><Label htmlFor="new-password">New password</Label><Input id="new-password" type="password" autoComplete="new-password" minLength={8} value={password} onChange={(e) => setPassword(e.target.value)} required /></div>
          <div className="space-y-1.5"><Label htmlFor="confirm-password">Confirm new password</Label><Input id="confirm-password" type="password" autoComplete="new-password" minLength={8} value={confirmation} onChange={(e) => setConfirmation(e.target.value)} required /></div>
          {error && <p role="alert" className="text-sm text-destructive">{error}</p>}
          <Button type="submit" disabled={busy} className="w-full">{busy ? "Saving…" : "Reset password"}</Button>
        </form>}
        <Button asChild variant="ghost" className="w-full"><Link to="/auth">Back to sign in</Link></Button>
      </section>
    </div>
    {requesting && <PasswordRecoveryDialog onClose={() => setRequesting(false)} />}
  </main>;
}