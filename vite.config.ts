import { defineConfig } from "vite";
import { tanstackStart } from "@tanstack/react-start/plugin/vite";
import viteReact from "@vitejs/plugin-react";
import { VitePWA } from "vite-plugin-pwa";
import tsconfigPaths from "vite-tsconfig-paths";

export default defineConfig(({ isSsrBuild }) => {
  // Detect when vite-plugin-pwa spawns its standalone service-worker sub-build
  // (during the main TanStack Start buildApp pass, Vite sets builder/environment context;
  // during VitePWA's internal vite.build() call, isSsrBuild is undefined and no buildApp ran)
  const isPwaSubBuild = process.env.VITE_PWA_SUBBUILD === "1";

  return {
    plugins: [
      tsconfigPaths(),
      ...(!isPwaSubBuild
        ? [
            tanstackStart({
              spa: {
                enabled: true,
              },
            }),
          ]
        : []),
      viteReact(),
      VitePWA({
        registerType: "autoUpdate",
        injectRegister: "auto",
        buildBase: "/",
        workbox: {
          globPatterns: ["**/*.{js,css,html,ico,png,svg,woff2}"],
          // Prevent workbox from spawning a nested Vite build that re-triggers tanstackStart
          mode: "production",
        },
        // Use simple GenerateSW without re-invoking Vite's full plugin pipeline
        integration: {
          beforeBuildServiceWorker() {
            process.env.VITE_PWA_SUBBUILD = "1";
          },
          closeBundleOrder: "post",
        },
        applyToEnvironment(environment) {
          return environment.name === "client";
        },
      }),
    ],
  };
});
