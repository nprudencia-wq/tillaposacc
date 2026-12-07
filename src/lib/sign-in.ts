// Small helpers shared by the Back Office and till sign-in screens.
export const TIMEOUT_MESSAGE = "Network request timed out";

/** Stop waiting on a slow network so the sign-in button never spins forever. */
export function withTimeout<T>(p: PromiseLike<T>, ms = 8000): Promise<T> {
  return new Promise<T>((resolve, reject) => {
    const t = setTimeout(() => reject(new Error(TIMEOUT_MESSAGE)), ms);
    Promise.resolve(p).then((v) => { clearTimeout(t); resolve(v); }, (e) => { clearTimeout(t); reject(e); });
  });
}

/** Plain-language text for a failed password sign-in. */
export function passwordErrorMessage(raw: string): string {
  if (/invalid login|invalid credentials|invalid grant/i.test(raw)) return "Wrong username or password.";
  if (/email not confirmed/i.test(raw)) return "This account hasn't been confirmed yet. Ask the shop owner.";
  if (/rate limit|too many/i.test(raw)) return "Too many tries. Wait a minute and try again.";
  if (/fetch|network/i.test(raw)) return "No internet connection. Check the Wi-Fi and try again.";
  return raw || "Sign in failed. Try again.";
}

/** True when the till has no usable saved PIN for this person, so they must sign in with a password. */
export function needsPasswordSignIn(reason: string): boolean {
  return /hasn't used their PIN on this till|offline too long|saved sign-in unavailable/i.test(reason);
}
