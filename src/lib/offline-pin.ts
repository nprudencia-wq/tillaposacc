// Offline till PIN sign-in. After a cashier signs in with their PIN online, this device keeps a
// slow salted hash of the PIN (never the PIN itself) and their sign-in, so they can unlock the
// till again here when there is no internet. Only staff who signed in on this device can use it.
import { idbGet, idbSet } from "@/lib/local-db";

const KEY = "tilla-offline-pins";
const ITERATIONS = 150_000;
export const MAX_TRIES = 5;
export const LOCK_MS = 5 * 60_000;
/** Saved PINs stop working offline this long after the server last confirmed the cashier is active. */
export const MAX_OFFLINE_MS = 7 * 24 * 60 * 60_000;

type Entry = { username: string; aliases?: string[]; userId: string; salt: string; hash: string; session: string; iv?: string; tries: number; lockedUntil: number; verifiedAt?: number };

const norm = (u: string) => u.trim().toLowerCase();
const b64 = (b: ArrayBuffer | Uint8Array) => btoa(String.fromCharCode(...new Uint8Array(b)));
const unb64 = (s: string) => Uint8Array.from(atob(s), (c) => c.charCodeAt(0));

export async function hashPin(pin: string, salt: Uint8Array): Promise<string> {
  const key = await crypto.subtle.importKey("raw", new TextEncoder().encode(pin), "PBKDF2", false, ["deriveBits"]);
  const bits = await crypto.subtle.deriveBits({ name: "PBKDF2", salt: salt as BufferSource, iterations: ITERATIONS, hash: "SHA-256" }, key, 256);
  return b64(bits);
}

// The saved sign-in is encrypted with a key derived from the cashier's PIN, so another
// person at the till can't lift it from browser storage without knowing the PIN.
const keys = new Map<string, CryptoKey>();
async function pinKey(pin: string, salt: Uint8Array): Promise<CryptoKey> {
  const base = await crypto.subtle.importKey("raw", new TextEncoder().encode(pin), "PBKDF2", false, ["deriveKey"]);
  const enc = new Uint8Array([...salt, ...new TextEncoder().encode("session")]);
  return crypto.subtle.deriveKey({ name: "PBKDF2", salt: enc as BufferSource, iterations: ITERATIONS, hash: "SHA-256" }, base, { name: "AES-GCM", length: 256 }, false, ["encrypt", "decrypt"]);
}
async function seal(key: CryptoKey, text: string) {
  const iv = crypto.getRandomValues(new Uint8Array(12));
  const ct = await crypto.subtle.encrypt({ name: "AES-GCM", iv: iv as BufferSource }, key, new TextEncoder().encode(text));
  return { iv: b64(iv), session: b64(ct) };
}
async function open(key: CryptoKey, e: Entry): Promise<string> {
  const pt = await crypto.subtle.decrypt({ name: "AES-GCM", iv: unb64(e.iv!) as BufferSource }, key, unb64(e.session) as BufferSource);
  return new TextDecoder().decode(pt);
}

async function all(): Promise<Entry[]> {
  // Drop older entries that kept the sign-in unencrypted; those cashiers sign in online once more.
  const raw = (await idbGet<Entry[]>(KEY).catch(() => undefined)) ?? [];
  const list = raw.filter((e) => !!e.iv);
  if (list.length !== raw.length) await save(list);
  // Older saved PINs had no confirmation time: start their offline window now.
  if (list.some((e) => !e.verifiedAt)) { const t = Date.now(); list.forEach((e) => { e.verifiedAt ??= t; }); await save(list); }
  return list;
}
async function save(list: Entry[]) { await idbSet(KEY, list); }

/** Call after a successful online PIN sign-in. */
export async function rememberPin(username: string, pin: string, userId: string, session: unknown, aliases: string[] = []) {
  const salt = crypto.getRandomValues(new Uint8Array(16));
  const entry: Entry = { username: norm(username), aliases: aliases.map(norm).filter(Boolean), userId, salt: b64(salt), hash: await hashPin(pin, salt), session: "", tries: 0, lockedUntil: 0, verifiedAt: Date.now() };
  const key = await pinKey(pin, salt);
  Object.assign(entry, await seal(key, JSON.stringify(session)));
  keys.set(userId, key);
  const list = (await all()).filter((e) => e.username !== entry.username && e.userId !== userId);
  await save([...list, entry]);
}

/** Keep the saved sign-in fresh as the till renews it, so it still works when offline later. */
export async function refreshSavedSession(userId: string, session: unknown) {
  const list = await all();
  const e = list.find((x) => x.userId === userId);
  const key = keys.get(userId);
  if (!e || !key) return;
  Object.assign(e, await seal(key, JSON.stringify(session)));
  await save(list);
}

export async function forgetPinsFor(userId: string) {
  await save((await all()).filter((e) => e.userId !== userId));
}

/** Remove saved PINs whose user ids are in `revoked` (disabled or deleted staff). Returns how many were removed. */
export async function removeRevokedPins(revoked: string[]): Promise<number> {
  if (!revoked.length) return 0;
  const list = await all();
  const keep = list.filter((e) => !revoked.includes(e.userId));
  if (keep.length !== list.length) await save(keep);
  return list.length - keep.length;
}

/** On reconnect: ask the shop which saved cashiers are disabled and delete their PINs from this device. */
export async function purgeDisabledStaffPins(): Promise<number> {
  const { supabase: sb } = await import("@/integrations/supabase/client");
  const current = (await sb.auth.getSession()).data.session?.user.id;
  const ids = [...new Set([...(await all()).map((e) => e.userId), ...(current ? [current] : [])])];
  if (!ids.length) return 0;
  let revoked: string[] | null = null;
  try {
    // Works with nobody signed in, so a locked till drops disabled staff as soon as it reconnects.
    const { revokedOfflineStaff } = await import("@/lib/pin.functions");
    revoked = await revokedOfflineStaff({ data: { ids } });
  } catch {
    const { supabase } = await import("@/integrations/supabase/client");
    const { data, error } = await supabase.rpc("revoked_offline_staff", { p_ids: ids });
    if (!error && Array.isArray(data)) revoked = data as string[];
  }
  if (!revoked) return 0;
  const removed = await removeRevokedPins(revoked);
  // A disabled cashier who is still signed in on this till is signed out at once.
  if (current && revoked.includes(current)) {
    const { clearDeviceSession } = await import("@/lib/offline-session");
    clearDeviceSession();
    await sb.auth.signOut({ scope: "local" });
  }
  // Everyone still on this device was just confirmed active by the shop.
  const list = await all(); const t = Date.now();
  list.forEach((e) => { e.verifiedAt = t; });
  await save(list);
  return removed;
}

export type OfflineResult = { ok: true; session: string } | { ok: false; reason: string };

/** Check a PIN against this device's saved copy. 5 wrong tries lock that user here for 5 minutes. */
export async function checkOfflinePin(username: string, pin: string, now = Date.now()): Promise<OfflineResult> {
  const list = await all();
  const matches = list.filter((x) => x.username === norm(username) || x.aliases?.includes(norm(username)));
  if (matches.length > 1) return { ok: false, reason: "More than one cashier uses this name. Enter your unique username or email." };
  const e = matches[0];
  if (!e) return { ok: false, reason: "This cashier hasn't used their PIN on this till yet. Connect to the internet once to sign in with the PIN." };
  if (now - (e.verifiedAt ?? 0) > MAX_OFFLINE_MS) {
    await save(list.filter((x) => x !== e));
    return { ok: false, reason: "This till has been offline too long. Connect to the internet to sign in again." };
  }
  if (e.lockedUntil > now) return { ok: false, reason: "Too many wrong PINs. Try again in 5 minutes." };
  const good = (await hashPin(pin, unb64(e.salt))) === e.hash;
  let session = "";
  if (good) {
    e.tries = 0; e.lockedUntil = 0;
    try { const key = await pinKey(pin, unb64(e.salt)); session = await open(key, e); keys.set(e.userId, key); }
    catch { await save(list.filter((x) => x !== e)); return { ok: false, reason: "Saved sign-in unavailable. Connect to the internet to sign in again." }; }
  }
  else { e.tries += 1; if (e.tries >= MAX_TRIES) { e.tries = 0; e.lockedUntil = now + LOCK_MS; } }
  await save(list);
  return good ? { ok: true, session } : { ok: false, reason: "Wrong username or PIN" };
}
