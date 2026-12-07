import { defineConfig } from "vite";
import { tanstackStart } from "@tanstack/react-start/plugin/vite";
import viteReact from "@vitejs/plugin-react";
import { VitePWA } from "vite-plugin-pwa";
import tsconfigPaths from "vite-tsconfig-paths";

export default defineConfig(() => {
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
        outDir: "dist/client",
        buildBase: "/",
        manifest: false,
        workbox: {
          globDirectory: "dist/client",
          globPatterns: ["**/*.{js,css,html,ico,png,svg,webp,woff2}"],
          navigateFallback: "/index.html",
          mode: "production",
        },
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
