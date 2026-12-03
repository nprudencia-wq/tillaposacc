import { useState } from "react";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Dialog, DialogContent, DialogHeader, DialogTitle } from "@/components/ui/dialog";
import { requestPasswordRecovery } from "@/lib/password-recovery";

export function PasswordRecoveryDialog({ email = "", onClose }: { email?: string; onClose: () => void }) {
  const [address, setAddress] = useState(email.includes("@") && !email.endsWith("@staff.tilla.local") ? email : "");
  const [busy, setBusy] = useState(false);
  const [sent, setSent] = useState(false);
  const [error, setError] = useState("");
  async function submit(event: React.FormEvent) {
    event.preventDefault();
    if (busy) return;
    setBusy(true); setError("");
    try { await requestPasswordRecovery(address, window.location.origin); setSent(true); }
    catch (err) { setError(err instanceof Error ? err.message : "Could not send the reset email. Try again."); }
    finally { setBusy(false); }
  }
  return <Dialog open onOpenChange={(open) => !open && onClose()}>
    <DialogContent className="max-w-sm">
      <DialogHeader><DialogTitle>{sent ? "Check your email" : "Forgot password?"}</DialogTitle></DialogHeader>
      {sent ? <div className="space-y-4"><p className="text-sm text-muted-foreground" role="status">If an account exists for {address.trim()}, a password reset link has been sent. Check your inbox and spam folder.</p><Button className="w-full" onClick={onClose}>Back to sign in</Button></div> :
        <form onSubmit={submit} className="space-y-4">
          <div className="space-y-1.5"><Label htmlFor="recovery-email">Registered email address</Label><Input id="recovery-email" type="email" autoComplete="email" value={address} onChange={(e) => setAddress(e.target.value)} required /></div>
          <p className="text-sm text-muted-foreground">Staff using a username: your shop owner or manager can reset your password or PIN in Staff & access.</p>
          {error && <p role="alert" className="text-sm text-destructive">{error}</p>}
          <Button type="submit" className="w-full" disabled={busy}>{busy ? "Sending…" : "Send reset link"}</Button>
        </form>}
    </DialogContent>
  </Dialog>;
}