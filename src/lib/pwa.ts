// The only place the offline service worker is registered. Never runs in dev, iframes or Lovable previews.
const PREVIEW_LABEL = /^(?:id-preview|preview)(?:-[a-z0-9]+)?--.+$/;
const LOVABLE_HOSTS = [".lovable.app", ".gpt-eng.com", ".gptengineer.run"];

// True inside the Lovable editor preview: an iframe, a preview hostname, or dev mode.
export function isPreviewContext(): boolean {
  if (typeof window === "undefined") return true;
  if (window.self !== window.top) return true;
  const h = window.location.hostname.toLowerCase();
  const label = h.split(".")[0] ?? "";
  if (LOVABLE_HOSTS.some((d) => h.endsWith(d)) && (PREVIEW_LABEL.test(label) || /^project--.+-dev$/.test(label))) return true;
  for (const d of ["lovableproject.com", "lovableproject-dev.com", "beta.lovable.dev"]) {
    if (h === d || h.endsWith("." + d)) return true;
  }
  return false;
}

function refused(): boolean {
  if (!import.meta.env.PROD) return true;
  if (isPreviewContext()) return true;
  if (new URLSearchParams(window.location.search).get("sw") === "off") return true;
  return false;
}

export function isStorageSecurityError(error: unknown): boolean {
  return error instanceof DOMException && (error.name === "SecurityError" || error.name === "NotAllowedError");
}

async function unregisterAppSW() {
  if (!("serviceWorker" in navigator)) return;
  try {
    const regs = await navigator.serviceWorker.getRegistrations();
    await Promise.all(regs.filter((r) => (r.active ?? r.installing ?? r.waiting)?.scriptURL.endsWith("/sw.js")).map((r) => r.unregister()));
  } catch (error) {
    // Some in-app browsers and blocked-storage modes deny even reading registrations.
    if (!isStorageSecurityError(error)) console.warn("Could not clear the old offline worker", error);
  }
}

// Till pages a cashier may open with no internet, even ones not visited yet on this phone.
const OFFLINE_PAGES = ["/", "/till", "/pos"];

async function saveCurrentPage(reg: ServiceWorkerRegistration) {
  const here = window.location.pathname;
  const paths = [...new Set([here, ...OFFLINE_PAGES])].filter((p) => !p.startsWith("/auth") && !p.startsWith("/~oauth"));
  try {
    // NetworkFirst uses this default runtime cache. Saving the till pages makes cold launches work offline.
    const cache = await caches.open(`workbox-runtime-${reg.scope}`);
    await Promise.allSettled(paths.map(async (p) => {
      const url = new URL(p, window.location.origin).href;
      if (p !== here && (await cache.match(url))) return;
      const res = await fetch(url, { credentials: "same-origin" });
      if (res.ok) await cache.put(url, res);
    }));
  } catch {
    // Online use continues when a browser policy disables offline storage.
  }
}

export async function setupPWA() {
  if (typeof window === "undefined" || !("serviceWorker" in navigator)) return;
  try {
    if (refused()) { await unregisterAppSW(); return; }
    // This wrapper is the only registrar; dev, editor previews and ?sw=off never register.
    const reg = await navigator.serviceWorker.register("/sw.js", { scope: "/" });
    void reg.update().catch(() => undefined);
    await saveCurrentPage(reg);
    const save = () => { void saveCurrentPage(reg); };
    navigator.serviceWorker.addEventListener("controllerchange", save, { once: true });
    window.addEventListener("online", save);
  } catch (error) {
    // Installation cannot override a browser's storage policy, so do not alarm cashiers with a DOMException.
    if (!isStorageSecurityError(error)) console.warn("Offline mode is not available in this browser", error);
  }
}
