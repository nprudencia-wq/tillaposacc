import { createFileRoute } from "@tanstack/react-router";
import { HomeLayout } from "@/components/home/HomeLayout";
import { MultiDeviceContent } from "@/components/home/HomeContent";

const title = "Multi-device — Tilla POS";
const description = "Use Tilla POS on PCs, tablets and phones, with browser installation and connected Till and Back Office access.";
export const Route = createFileRoute("/multi-device")({
  head: () => ({ meta: [
    { title }, { name: "description", content: description },
    { property: "og:title", content: title }, { property: "og:description", content: description },
    { property: "og:type", content: "website" }, { name: "twitter:card", content: "summary_large_image" },
  ] }),
  component: Page,
});
function Page() {
  return <HomeLayout detail><header className="home-container pt-7"><h1 className="font-display text-3xl font-semibold sm:text-4xl">Multi-device</h1></header><MultiDeviceContent /></HomeLayout>;
}
