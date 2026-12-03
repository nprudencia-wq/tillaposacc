/** Presentation destinations only; database permissions remain authoritative. */
export function workspaceDestination(tillOnly: boolean, backOffice: boolean) {
  return !tillOnly && backOffice ? "/dashboard" : "/pos";
}

export function workspaceSignIn(pathname: string) {
  return pathname === "/pos" ? "/till" : "/auth";
}