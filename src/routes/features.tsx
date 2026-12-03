import { createFileRoute } from "@tanstack/react-router";
import { HomeLayout } from "@/components/home/HomeLayout";
import { FeaturesContent } from "@/components/home/HomeContent";

const title = "Features — Tilla POS";
const description = "Explore Tilla POS checkout, offline sales, stock control, staff and Back Office features.";
export const Route = createFileRoute("/features")({
  head: () => ({ meta: [
    { title }, { name: "description", content: description },
    { property: "og:title", content: title }, { property: "og:description", content: description },
    { property: "og:type", content: "website" }, { name: "twitter:card", content: "summary_large_image" },
  ] }),
  component: Page,
});
function Page() {
  return <HomeLayout detail><header className="home-container pt-7"><h1 className="font-display text-3xl font-semibold sm:text-4xl">Features</h1></header><FeaturesContent /></HomeLayout>;
}
