import { defineConfig } from "vite";
import { tanstackStart } from "@tanstack/react-start/plugin/vite";
import viteReact from "@vitejs/plugin-react";
import { VitePWA } from "vite-plugin-pwa";
import tsconfigPaths from "vite-tsconfig-paths";

export default defineConfig({
  plugins: [
    tsconfigPaths(),
    // 1. TanStack Start MUST come first and run in SPA mode for static Firebase Hosting
    tanstackStart({
      spa: {
        enabled: true,
      },
    }),
    viteReact(),
    // 2. Restrict VitePWA so it doesn't spawn an un-crawled secondary build
    VitePWA({
      registerType: "autoUpdate",
      injectRegister: "auto",
      // Prevents VitePWA's sub-build from colliding with tanstack-start:route-tree-client-plugin
      buildBase: "/",
      workbox: {
        globPatterns: ["**/*.{js,css,html,ico,png,svg,woff2}"],
      },
      // Only attach PWA build hooks to the client environment
      applyToEnvironment(environment) {
        return environment.name === "client";
      },
    }),
  ],
});
