import { useRouter, useRouterState, useCanGoBack } from "@tanstack/react-router";
import { ArrowLeft } from "lucide-react";
import { Button } from "@/components/ui/button";

/** Uses in-app history, or a safe home destination for a directly opened page. */
export function BackBar({ home = "/dashboard", inline = false }: { home?: string; inline?: boolean }) {
  const router = useRouter();
  const pathname = useRouterState({ select: (s) => s.location.pathname });
  const canGoBack = useCanGoBack();
  if (pathname === "/") return null;
  const goBack = () => {
    if (canGoBack) router.history.back();
    else void router.navigate({ to: pathname === home ? "/" : home });
  };
  const button = <Button onClick={goBack} aria-label="Go back" title="Go back" variant="outline" size={inline ? "icon" : "sm"} className="shrink-0 text-foreground print:hidden"><ArrowLeft className="size-4" />{!inline && "Back"}</Button>;
  return inline ? button : <div className="px-4 pt-3 lg:px-8 print:hidden">{button}</div>;
}
