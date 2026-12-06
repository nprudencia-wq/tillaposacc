// @lovable.dev/vite-tanstack-config already includes the following — do NOT add them manually
// or the app will break with duplicate plugins:
//   - TanStack devtools (dev-only, first), tanstackStart, viteReact, tailwindcss, tsConfigPaths,
//     nitro (build-only using cloudflare as a default target), VITE_* env injection, @ path alias,
//     React/TanStack dedupe, error logger plugins, and sandbox detection (port/host/strictPort).
// You can pass additional config via defineConfig({ vite: { ... }, etc... }) if needed.
import { defineConfig } from "@lovable.dev/vite-tanstack-config";
import { VitePWA } from "vite-plugin-pwa";

export default defineConfig({
  tanstackStart: {
    // Only export visitor-independent HTML; never snapshot private shop pages.
    pages: [{ path: "/" }],
    prerender: { enabled: true, autoStaticPathsDiscovery: false, crawlLinks: false },
    // Use a clean client render rather than hydrating potentially stale HTML.
    client: { entry: "main" },
    // Redirect TanStack Start's bundled server entry to src/server.ts (our SSR error wrapper).
    // nitro/vite builds from this
    server: { entry: "server" },
  },
  vite: {
    plugins: [
      VitePWA({
        outDir: "dist/client",
        strategies: "generateSW",
        registerType: "autoUpdate",
        injectRegister: null,
        filename: "sw.js",
        manifest: false,
        devOptions: { enabled: false },
        integration: {
          closeBundleOrder: "pre",
        },
        workbox: {
          clientsClaim: true,
          skipWaiting: true,
          globPatterns: ["**/*.{js,css,ico,png,webp,svg,woff2,webmanifest}"],
          navigateFallback: null,
          cleanupOutdatedCaches: true,
          // The build writes browser files under client/, but the site serves them from the root.
          modifyURLPrefix: { "client/": "" },
          runtimeCaching: [
            {
              // Sign-in and data calls must always reach the backend, never a saved copy.
              urlPattern: ({ url }) => url.hostname.endsWith(".supabase.co"),
              handler: "NetworkOnly",
            },
            {
              urlPattern: ({ request, url, sameOrigin }) =>
                sameOrigin &&
                request.method === "GET" &&
                !url.pathname.startsWith("/~oauth") &&
                !url.pathname.startsWith("/auth") &&
                (request.mode === "navigate" ||
                  url.pathname === "/pos" ||
                  url.pathname === "/till"),
              handler: "NetworkFirst",
              options: {
                cacheName: "pages",
                networkTimeoutSeconds: 2,
                expiration: { maxEntries: 30 },
                plugins: [
                  {
                    // Cold launch with no internet: serve any saved app page (till first) instead of the browser offline screen.
                    handlerDidError: async () => {
                      const c = await caches.open("pages");
                      for (const path of ["/pos", "/till", "/"]) {
                        const hit = await c.match(new URL(path, self.location.origin).href, {
                          ignoreSearch: true,
                        });
                        if (hit) return hit;
                      }
                      return undefined;
                    },
                  },
                ],
              },
            },
            {
              urlPattern: ({ url, sameOrigin }) =>
                sameOrigin && /\/assets\/[^/]+-[\w-]+\.(?:js|css|woff2|png|webp|svg)$/.test(url.pathname),
              handler: "CacheFirst",
              options: { cacheName: "assets", expiration: { maxEntries: 200 } },
            },
            {
              urlPattern: ({ url }) =>
                url.origin === "https://googleapis.com" || url.origin === "https://gstatic.com",
              handler: "StaleWhileRevalidate",
              options: { cacheName: "fonts" },
            },
          ],
        },
      }),
    ],
  },
});
