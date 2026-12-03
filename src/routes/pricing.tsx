import { createFileRoute } from "@tanstack/react-router";
import { HomeLayout } from "@/components/home/HomeLayout";
import { PricingContent } from "@/components/home/HomeContent";

const title = "Pricing — Tilla POS";
const description = "Tilla POS costs US$10 per till per month. Estimate your monthly or annual subscription and start a 14-day free trial.";
export const Route = createFileRoute("/pricing")({
  head: () => ({ meta: [
    { title }, { name: "description", content: description },
    { property: "og:title", content: title }, { property: "og:description", content: description },
    { property: "og:type", content: "website" }, { name: "twitter:card", content: "summary_large_image" },
  ] }),
  component: Page,
});
function Page() {
  return <HomeLayout detail><header className="home-container pt-7"><h1 className="font-display text-3xl font-semibold sm:text-4xl">Pricing</h1></header><PricingContent /></HomeLayout>;
}
