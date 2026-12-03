import { useState } from "react";
import { toast } from "sonner";
import { supabase } from "@/integrations/supabase/client";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Dialog, DialogContent, DialogHeader, DialogTitle } from "@/components/ui/dialog";
import { PasswordRecoveryDialog } from "@/components/PasswordRecoveryDialog";
import { updatePassword } from "@/lib/password-recovery";

export function ChangePasswordDialog({ onClose }: { onClose: () => void }) {
  const [current, setCurrent] = useState("");
  const [password, setPassword] = useState("");
  const [confirmation, setConfirmation] = useState("");
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");
  const [recovery, setRecovery] = useState<string | null>(null);
  async function submit(event: React.FormEvent) {
    event.preventDefault(); if (busy) return;
    setBusy(true); setError("");
    try { await updatePassword(password, confirmation, current); toast.success("Your password has been changed."); onClose(); }
    catch (err) { setError(err instanceof Error ? err.message : "Could not change your password."); }
    finally { setBusy(false); }
  }
  async function forgot() {
    setBusy(true);
    try {
      const { data, error: authError } = await supabase.auth.getUser();
      if (authError) throw authError;
      setRecovery(data.user?.email ?? "");
    } catch { setError("Connect to the internet and try again."); }
    finally { setBusy(false); }
  }
  if (recovery !== null) return <PasswordRecoveryDialog email={recovery} onClose={onClose} />;
  return <Dialog open onOpenChange={(open) => !open && onClose()}><DialogContent className="max-w-sm">
    <DialogHeader><DialogTitle>Change my password</DialogTitle></DialogHeader>
    <form onSubmit={submit} className="space-y-4">
      <div className="space-y-1.5"><Label htmlFor="current-password">Current password</Label><Input id="current-password" type="password" autoComplete="current-password" value={current} onChange={(e) => setCurrent(e.target.value)} required /></div>
      <div className="space-y-1.5"><Label htmlFor="my-new-password">New password</Label><Input id="my-new-password" type="password" autoComplete="new-password" minLength={8} value={password} onChange={(e) => setPassword(e.target.value)} required /></div>
      <div className="space-y-1.5"><Label htmlFor="my-confirm-password">Confirm new password</Label><Input id="my-confirm-password" type="password" autoComplete="new-password" minLength={8} value={confirmation} onChange={(e) => setConfirmation(e.target.value)} required /></div>
      {error && <p role="alert" className="text-sm text-destructive">{error}</p>}
      <Button type="submit" className="w-full" disabled={busy}>{busy ? "Saving…" : "Change password"}</Button>
      <Button type="button" variant="link" className="w-full" disabled={busy} onClick={forgot}>Forgot current password?</Button>
    </form>
  </DialogContent></Dialog>;
}