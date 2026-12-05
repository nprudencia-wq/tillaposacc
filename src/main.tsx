import { StrictMode, startTransition } from "react";
import { createRoot } from "react-dom/client";
import { StartClient } from "@tanstack/react-start/client";

// Render into the document instead of reconciling against server HTML. This
// prevents stale pre-rendered markup or browser-injected attributes from
// causing a React hydration mismatch while StartClient still restores routing.
startTransition(() => {
  createRoot(document).render(
    <StrictMode>
      <StartClient />
    </StrictMode>,
  );
});
