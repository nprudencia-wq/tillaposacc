import { BackBar } from "@/components/BackBar";
import { createFileRoute, useNavigate, Link } from "@tanstack/react-router";
import { useEffect, useState } from "react";
import { toast } from "sonner";
import { supabase } from "@/integrations/supabase/client";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { loginEmail } from "@/lib/username";
import { checkOfflinePin, rememberPin } from "@/lib/offline-pin";
import { hasDeviceLogin, rememberDeviceSession, restoreDeviceSession } from "@/lib/offline-session";
import { fetchStaff, fetchSettings } from "@/hooks/use-staff";
import type { Session } from "@supabase/supabase-js";
import { isNetworkError } from "@/lib/offline";
import { internetAvailable, setInternetAvailable } from "@/lib/connectivity";
import { useQueryClient } from "@tanstack/react-query";
import { getShopLabel } from "@/lib/till-pairing";
import { getDeviceName } from "@/lib/device-name";
import { workspaceDestination } from "@/lib/workspace";
import { PasswordRecoveryDialog } from "@/components/PasswordRecoveryDialog";
import { InstallButton } from "@/components/InstallButton";
import { Play } from "lucide-react";
import { passwordErrorMessage, TIMEOUT_MESSAGE, withTimeout } from "@/lib/sign-in";
import { pinLogin } from "@/lib/pin.functions";

export const Route = createFileRoute("/auth")({
  head: () => ({
    meta: [
      { title: "Back Office sign in — Tilla POS" },
      { name: "description", content: "Sign in to Tilla Back Office to manage your shop, inventory, staff and accounting." },
      { property: "og:title", content: "Back Office sign in — Tilla POS" },
      { property: "og:description", content: "Manage your shop, inventory, staff and accounting in Tilla Back Office." },
      { property: "og:type", content: "website" },
      { name: "twitter:card", content: "summary" },
    ],
  }),
  component: () => <AuthPage />,
});

function clearFailedAuthParams() {
  if (typeof window === "undefined") return;
  const { search, hash, pathname } = window.location;
  if (/[?&](code|error|error_description)=/.test(search) || /(^#|&)(error|code|error_description)=/.test(hash)) {
    window.history.replaceState({}, "", pathname);
  }
}

export function AuthPage({ tillOnly = false }: { tillOnly?: boolean } = {}) {
  const navigate = useNavigate();
  const qc = useQueryClient();
  const [mode, setMode] = useState<"in" | "pin">(tillOnly ? "pin" : "in");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [pin, setPin] = useState("");
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");
  const [forgotPassword, setForgotPassword] = useState(false);
  // Set after a password sign-in on the till: the next PIN entered becomes this cashier's till PIN.
  const [activation, setActivation] = useState<Session | null>(null);
  const [recent, setRecent] = useState<string[]>([]);
  const [picking, setPicking] = useState(false);
  const [online, setOnline] = useState(true);
  const [label, setLabel] = useState({ shop: "", till: "" });

  useEffect(() => {
    clearFailedAuthParams();
    try {
      const r = JSON.parse(localStorage.getItem("tilla-recent-users") || "[]") as string[];
      setRecent(r);
      if (tillOnly && r[0]) setEmail(r[0]);
    } catch { /* nothing saved */ }
    setLabel({ shop: getShopLabel(), till: getDeviceName() });
    const u = () => setOnline(navigator.onLine && internetAvailable());
    u();
    window.addEventListener("online", u); window.addEventListener("offline", u);
    const t = setInterval(u, 3000);
    return () => { window.removeEventListener("online", u); window.removeEventListener("offline", u); clearInterval(t); };
  }, [tillOnly]);

  // Already signed in on this device: go straight in.
  useEffect(() => {
    let active = true;
    void hasDeviceLogin().then(async (signedIn) => {
      if (!signedIn || !active) return;
      if (tillOnly) { void navigate({ to: "/pos", replace: true }); return; }
      const me = await withTimeout(qc.fetchQuery({ queryKey: ["me"], queryFn: fetchStaff }), 5000).catch(() => null);
      if (active) void navigate({ to: workspaceDestination(false, me?.backOffice ?? true), replace: true });
    }).catch(() => {});
    return () => { active = false; };
  }, [navigate, qc, tillOnly]);

  const remember = (u: string) => {
    const n = u.trim().toLowerCase();
    const list = [n, ...recent.filter((x) => x !== n)].slice(0, 8);
    try { localStorage.setItem("tilla-recent-users", JSON.stringify(list)); } catch { /* storage blocked */ }
    setRecent(list);
  };

  /** Load the signed-in person's profile without letting a slow connection freeze the screen. */
  async function loadProfile() {
    await qc.cancelQueries();
    qc.removeQueries({ queryKey: ["me"] });
    qc.removeQueries({ queryKey: ["settings"] });
    const me = await withTimeout(qc.fetchQuery({ queryKey: ["me"], queryFn: fetchStaff }), 5000).catch(() => null);
    void qc.fetchQuery({ queryKey: ["settings"], queryFn: fetchSettings }).catch(() => null);
    return me;
  }

  async function passwordSignIn() {
    const { data, error: err } = await withTimeout(
      supabase.auth.signInWithPassword({ email: loginEmail(email), password }), 10_000,
    );
    if (err) throw new Error(passwordErrorMessage(err.message));
    if (!data.session) throw new Error("Couldn't save your sign-in. Try again.");
    // On the till the sign-in only counts once the PIN is checked, so nothing is kept until then.
    if (!tillOnly) rememberDeviceSession(data.session);
    setInternetAvailable(true);
    const me = await loadProfile();
    void supabase.rpc("log_event", { p_action: "login" });
    if (tillOnly) {
      await supabase.auth.signOut({ scope: "local" }).catch(() => {});
      // First sign-in on this till: ask for a PIN so the cashier can unlock it quickly (and offline) next time.
      remember(me?.username || email);
      setEmail(me?.username || email);
      setActivation(data.session);
      setPassword("");
      setPin("");
      setMode("pin");
      return;
    }
    void navigate({ to: workspaceDestination(false, me?.backOffice ?? true), replace: true });
  }

  async function savePinAndOpen(session: Session) {
    // Check the PIN against the one the manager set, so it also works online.
    const { tokenHash } = await withTimeout(pinLogin({ data: { username: email, pin } }), 6000);
    const { data, error: err } = await withTimeout(supabase.auth.verifyOtp({ token_hash: tokenHash, type: "magiclink" }), 6000);
    if (err || !data.session) throw new Error(err?.message || "Couldn't check the PIN. Try again.");
    if (data.session.user.id !== session.user.id) {
      await supabase.auth.signOut({ scope: "local" }).catch(() => {});
      throw new Error("That PIN belongs to a different cashier.");
    }
    rememberDeviceSession(data.session);
    const me = await loadProfile();
    await rememberPin(me?.username || email, pin, data.session.user.id, data.session,
      [me?.username || "", me?.name || "", data.session.user.email || "", email]);
    toast.success("PIN saved on this till");
    void navigate({ to: "/pos", replace: true });
  }

  /** Online: the shop checks the PIN and signs the cashier in. Offline: this till's saved copy is used. */
  async function pinUnlock() {
    remember(email);
    if (navigator.onLine && internetAvailable()) {
      try {
        const { tokenHash } = await withTimeout(pinLogin({ data: { username: email, pin } }), 6000);
        const { data, error: err } = await withTimeout(supabase.auth.verifyOtp({ token_hash: tokenHash, type: "magiclink" }), 6000);
        if (err || !data.session) throw new Error(err?.message || "Couldn't sign in. Try again.");
        rememberDeviceSession(data.session);
        setInternetAvailable(true);
        const me = await loadProfile();
        // Save this cashier's PIN on the till so it also works with no internet.
        await rememberPin(me?.username || email, pin, data.session.user.id, data.session,
          [me?.username || "", me?.name || "", data.session.user.email || "", email]).catch(() => {});
        void supabase.rpc("log_event", { p_action: "pin_login" });
        void navigate({ to: "/pos", replace: true });
        return;
      } catch (e) {
        if (!(isNetworkError(e) || (e as Error).message === TIMEOUT_MESSAGE)) throw e;
        setInternetAvailable(false);
      }
    }
    const r = await checkOfflinePin(email, pin);
    if (!r.ok) throw new Error(r.reason);
    restoreDeviceSession(r.session);
    await loadProfile();
    void navigate({ to: "/pos", replace: true });
  }

  async function submit(e?: React.FormEvent) {
    e?.preventDefault();
    if (busy) return;
    setError("");
    if (mode === "pin" && showPicker) { if (email.trim()) setPicking(false); return; }
    if (!email.trim()) { setError("Choose or type your username."); return; }
    if (mode === "pin" && pin.length < 4) { setError("Enter your 4-digit PIN."); return; }
    if (mode === "in" && !password) { setError("Enter your password."); return; }
    setBusy(true);
    try {
      if (mode === "in") await passwordSignIn();
      else if (activation) await savePinAndOpen(activation);
      else await pinUnlock();
    } catch (err) {
      const msg = (err as Error).message === TIMEOUT_MESSAGE || isNetworkError(err)
        ? "No internet connection. Check the Wi-Fi and try again."
        : (err as Error).message || "Sign in failed. Try again.";
      setError(msg);
      toast.error(msg);
      setPin("");
      clearFailedAuthParams();
    } finally {
      setBusy(false);
    }
  }

  useEffect(() => {
    if (mode === "pin" && pin.length === 4 && !busy) void submit();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [pin]);

  const initials = (u: string) => u.replace(/@.*/, "").split(/[\s._-]+/).filter(Boolean).slice(0, 2).map((x) => x[0]).join("").toUpperCase() || "?";
  const press = (d: string) => { setError(""); setPin((p) => (p.length < 4 ? p + d : p)); };
  const showPicker = !activation && (picking || !email);
  const errorBox = error ? <p role="alert" className="rounded-md bg-destructive/10 px-3 py-2 text-center text-sm font-medium text-destructive">{error}</p> : null;

  return (
    <div className="flex min-h-screen flex-col bg-sidebar text-sidebar-foreground">
      <header className="flex items-center justify-between px-5 py-4">
        <div className="flex min-w-0 items-center gap-3"><BackBar home="/" inline /><Link to="/" className="font-display text-xl font-bold">Tilla<span className="text-sidebar-primary">POS</span> <span className="text-sm font-normal opacity-70">· {tillOnly ? [label.shop, label.till || "Till"].filter(Boolean).join(" · ") : "Back Office"}</span></Link></div>
        <div className="flex flex-wrap items-center justify-end gap-2">
          <InstallButton />
          <span className={`flex items-center gap-2 rounded-full px-3 py-1 text-xs font-semibold ${online ? "bg-sidebar-primary/15 text-sidebar-primary" : "bg-destructive/15 text-destructive"}`}>
            <span className={`h-2 w-2 rounded-full ${online ? "bg-sidebar-primary" : "bg-destructive"}`} />{online ? "Online" : tillOnly ? "Offline — till still works" : "Offline"}
          </span>
        </div>
      </header>
      <main className="grid flex-1 place-items-center px-4 pb-8">
        <div className="w-full max-w-sm rounded-lg bg-card p-6 text-card-foreground shadow-soft">
          {mode === "pin" ? (
            <form onSubmit={submit} className="space-y-4">
              <h1 className="text-center text-xl font-bold">{activation ? "Set your till PIN" : "Till sign in"}</h1>
              {activation && <p className="text-center text-sm text-muted-foreground">Enter the 4-digit PIN your manager gave you. It will then open this till next time, even offline.</p>}
              {showPicker ? (
                <div className="space-y-3">
                  <p className="text-center text-sm font-semibold">Who is signing in?</p>
                  {recent.length > 0 && (
                    <div className="grid grid-cols-3 gap-2">
                      {recent.map((u) => (
                        <button key={u} type="button" onClick={() => { setEmail(u); setPin(""); setError(""); setPicking(false); }} className="flex flex-col items-center gap-1 rounded-xl p-2 hover:bg-muted">
                          <span className="grid h-12 w-12 place-items-center rounded-full bg-primary text-base font-bold text-primary-foreground">{initials(u)}</span>
                          <span className="w-full truncate text-xs">{u}</span>
                        </button>
                      ))}
                    </div>
                  )}
                  <div className="space-y-1.5"><Label htmlFor="username">Or type username</Label>
                    <div className="flex gap-2"><Input id="username" autoComplete="username" autoCapitalize="none" value={email} onChange={(e) => { setEmail(e.target.value); setPicking(true); setError(""); }} />
                      <Button type="button" onClick={() => email.trim() && setPicking(false)}>OK</Button></div></div>
                </div>
              ) : (
                <div className="flex flex-col items-center gap-1">
                  <span className="grid h-16 w-16 place-items-center rounded-full bg-primary text-xl font-bold text-primary-foreground">{initials(email)}</span>
                  <p className="font-semibold">{email}</p>
                  {!activation && <button type="button" className="text-xs text-primary underline" onClick={() => { setPicking(true); setPin(""); setError(""); }}>Tap to switch cashier</button>}
                </div>
              )}
              {!showPicker && (
                <>
                  <div className="flex justify-center gap-4 py-1" aria-label={`${pin.length} digits entered`}>
                    {Array.from({ length: 4 }).map((_, i) => (
                      <span key={i} className={`h-4 w-4 rounded-full border-2 border-primary ${i < pin.length ? "bg-primary" : ""}`} />
                    ))}
                  </div>
                  <p className="text-center text-xs text-muted-foreground">{busy ? "Checking…" : "Enter your 4-digit PIN"}</p>
                  {errorBox}
                  <div className="grid grid-cols-3 gap-2">
                    {["1","2","3","4","5","6","7","8","9"].map((d) => (
                      <Button key={d} type="button" variant="outline" disabled={busy} className="h-16 text-2xl font-bold" onClick={() => press(d)}>{d}</Button>
                    ))}
                    <Button type="button" variant="ghost" className="h-16" onClick={() => setPin("")}>C</Button>
                    <Button type="button" variant="outline" disabled={busy} className="h-16 text-2xl font-bold" onClick={() => press("0")}>0</Button>
                    <Button type="button" variant="ghost" className="h-16 text-xl" aria-label="Delete digit" onClick={() => setPin((p) => p.slice(0, -1))}>⌫</Button>
                  </div>
                </>
              )}
              {showPicker && errorBox}
              {activation
                ? <Button type="button" variant="ghost" className="w-full" onClick={() => navigate({ to: "/pos", replace: true })}>Not now — Open till</Button>
                : tillOnly ? null : <Button type="button" variant="link" className="w-full" onClick={() => { setMode("in"); setError(""); setPin(""); }}>Sign in with password instead</Button>}
            </form>
          ) : (
            <form onSubmit={submit} className="space-y-4">
              <h1 className="text-xl font-bold">{tillOnly ? "Till sign in with password" : "Back Office sign in"}</h1>
              <div className="space-y-1.5"><Label htmlFor="username">Email or username</Label><Input id="username" autoComplete="username" autoCapitalize="none" value={email} onChange={(e) => { setEmail(e.target.value); setError(""); }} required /></div>
              <div className="space-y-1.5"><Label htmlFor="password">Password</Label><Input id="password" autoComplete="current-password" type="password" value={password} onChange={(e) => { setPassword(e.target.value); setError(""); }} required /></div>
              {errorBox}
              <Button type="button" variant="link" className="h-auto px-0" onClick={() => setForgotPassword(true)}>Forgot password?</Button>
              <Button type="submit" className="w-full" size="lg" disabled={busy}>{busy ? "Signing in…" : "Sign in"}</Button>
              {tillOnly
                ? <Button type="button" variant="ghost" className="w-full" onClick={() => { setMode("pin"); setError(""); }}>Use PIN instead</Button>
                : <Button asChild variant="ghost" className="w-full"><Link to="/till">Till sign in</Link></Button>}
            </form>
          )}
        </div>
        <div className="mt-4 flex flex-col items-center">{tillOnly && <Button asChild variant="ghost"><Link to="/auth">Back Office sign in</Link></Button>}<Button asChild variant="ghost"><Link to="/demo"><Play />Try live demo — no login</Link></Button></div>
      </main>
      {forgotPassword && <PasswordRecoveryDialog email={email} onClose={() => setForgotPassword(false)} />}
    </div>
  );
}
