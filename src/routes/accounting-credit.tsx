import { createFileRoute } from "@tanstack/react-router";
import { HomeLayout } from "@/components/home/HomeLayout";
import { AccountingCreditContent } from "@/components/home/HomeContent";

const title = "Accounting & customer credit — Tilla POS";
const description = "Discover connected Tilla POS accounting, financial statements, credit limits and interest on overdue debtors.";
export const Route = createFileRoute("/accounting-credit")({
  head: () => ({ meta: [
    { title }, { name: "description", content: description },
    { property: "og:title", content: title }, { property: "og:description", content: description },
    { property: "og:type", content: "website" }, { name: "twitter:card", content: "summary_large_image" },
  ] }),
  component: Page,
});
function Page() {
  return <HomeLayout detail><header className="home-container pt-7"><h1 className="font-display text-3xl font-semibold sm:text-4xl">Accounting & customer credit</h1></header><AccountingCreditContent /></HomeLayout>;
}
