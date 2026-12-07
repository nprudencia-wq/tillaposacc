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

const NETWORK_WAIT_MS = 3500;
function withTimeout<T>(p: Promise<T>, ms = NETWORK_WAIT_MS): Promise<T> {
  return new Promise<T>((resolve, reject) => {
    const t = setTimeout(() => reject(new Error("Network request timed out")), ms);
    p.then((v) => { clearTimeout(t); resolve(v); }, (e) => { clearTimeout(t); reject(e); });
  });
}

export function AuthPage({ tillOnly = false }: { tillOnly?: boolean } = {}) {
  const navigate = useNavigate();
  const [mode, setMode] = useState<"in" | "pin">(tillOnly ? "pin" : "in");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [forgotPassword, setForgotPassword] = useState(false);
  const [busy, setBusy] = useState(false);
  const [pin, setPin] = useState("");
  const [activation, setActivation] = useState<Session | null>(null);
  const qc = useQueryClient();
  const [recent, setRecent] = useState<string[]>([]);

  useEffect(() => {
    try {
      const r = JSON.parse(localStorage.getItem("tilla-recent-users") || "[]");
      setRecent(r);
      if (r[0]) setEmail(r[0]);
    } catch { /* none */ }
  }, []);

  const remember = (u: string) => {
    const n = u.trim().toLowerCase();
    const list = [n, ...recent.filter((x) => x !== n)].slice(0, 8);
    localStorage.setItem("tilla-recent-users", JSON.stringify(list));
  };

  useEffect(() => {
    clearFailedAuthParams();
  }, []);

  useEffect(() => {
    let active = true;
    void hasDeviceLogin().then((signedIn) => {
      if (!signedIn || !active) return;
      if (tillOnly) {
        void navigate({ to: "/pos", replace: true });
        return;
      }
      void qc.fetchQuery({ queryKey: ["me"], queryFn: fetchStaff }).then((me) => {
        if (active) void navigate({ to: workspaceDestination(false, !!me?.backOffice), replace: true });
      }).catch(() => {});
    }).catch(() => {});
    return () => { active = false; };
  }, [navigate, qc, tillOnly]);

  async function prepareSession(session: Session, verifiedPin?: string) {
    rememberDeviceSession(session);
    await qc.cancelQueries();
    qc.invalidateQueries({ queryKey: ["me"] });
    qc.invalidateQueries({ queryKey: ["settings"] });

    const me = await withTimeout(qc.fetchQuery({ queryKey: ["me"], queryFn: fetchStaff }), 5000).catch(() => null);
    void qc.fetchQuery({ queryKey: ["settings"], queryFn: fetchSettings }).catch(() => null);

    if (verifiedPin) {
      await rememberPin(
        me?.username || email,
        verifiedPin,
        session.user.id,
        session,
        [me?.username || "", me?.name || "", session.user.email || ""]
      );
    }
    return me;
  }

  async function submit(e?: React.FormEvent) {
    e?.preventDefault();
    if (busy) return;
    if (!email.trim()) {
      toast.error("Choose or type your username");
      setPin("");
      return;
    }
    if (mode === "pin" && pin.length < 4) {
      toast.error("Enter your 4-digit PIN");
      return;
    }

    setBusy(true);
    try {
      if (mode === "pin") remember(email);

      const offlineUnlock = async () => {
        const r = await checkOfflinePin(email, pin);
        if (!r.ok) throw new Error(r.reason);
        restoreDeviceSession(r.session);
        setInternetAvailable(false);
        await qc.cancelQueries();
        navigate({ to: "/pos", replace: true });
      };

      if (mode === "pin" && (!navigator.onLine || !internetAvailable())) {
        await offlineUnlock();
        return;
      } else if (mode === "pin") {
        // 1. Keep the terminal's existing Supabase session active (no verifyOtp / magiclink needed)
        const { data: sessionData } = await supabase.auth.getSession();
        let activeSession = sessionData.session;

        // If terminal has no active Supabase session yet, try offline saved session first
        if (!activeSession) {
          const offlineCheck = await checkOfflinePin(email, pin);
          if (offlineCheck.ok) {
            activeSession = offlineCheck.session;
            restoreDeviceSession(activeSession);
          }
        }

        if (!activeSession) {
          throw new Error("Terminal not paired yet. Sign in once with password to activate this till.");
        }

        // 2. Verify PIN directly via fast PostgreSQL RPC (eliminates Edge Function CORS & verifyOtp errors)
        try {
          const { data: rpcRows, error: rpcErr } = await withTimeout(
            supabase.rpc("verify_cashier_pin_by_username", {
              p_username: email.trim(),
              p_pin: pin.trim(),
            })
          );

          if (rpcErr && isNetworkError(rpcErr)) throw rpcErr;
          if (rpcErr) throw new Error("Wrong username or PIN");

          const matchedUser = Array.isArray(rpcRows) ? rpcRows[0] : rpcRows;
          if (!matchedUser?.user_id) {
            throw new Error("Wrong username or PIN");
          }

          if (activation && matchedUser.user_id !== activation.user.id) {
            throw new Error("Use the PIN for the account you just signed in with.");
          }

          const me = await prepareSession(activeSession, pin);
          void supabase.rpc("log_event", { p_action: "pin_login" });
          navigate({ to: workspaceDestination(tillOnly, !!(me?.backOffice ?? matchedUser.back_office)), replace: true });
        } catch (err) {
          if (isNetworkError(err) || (err as Error).message === "Network request timed out") {
            await offlineUnlock();
            return;
          }
          throw err;
        }
      } else if (mode === "in") {
        const { data, error } = await supabase.auth.signInWithPassword({
          email: loginEmail(email),
          password,
        });
        if (error) {
          throw new Error(/invalid/i.test(error.message) ? "Wrong username or password" : error.message);
        }
        if (!data.session) {
          throw new Error("Couldn't save your sign-in. Try again.");
        }
        await prepareSession(data.session);
        void supabase.rpc("log_event", { p_action: "login" });
        setActivation(data.session);
        setEmail(data.session.user.email || email);
        setMode("pin");
        setPin("");
      }
    } catch (err) {
      toast.error((err as Error).message);
      if (mode === "pin") setPin("");
      clearFailedAuthParams();
    } finally {
      setBusy(false);
    }
  }
