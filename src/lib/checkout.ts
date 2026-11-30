/** Changed prices need live permission and cost validation; normal catalog prices remain usable offline. */
export function priceOverrideError(price: number, listPrice: number, cost: number, allowed: boolean, online: boolean) {
  if (price === listPrice) return null;
  if (!allowed) return "Price override permission required";
  if (!Number.isFinite(cost) || price < cost) return "A changed price cannot be below the cost price";
  if (!online) return "Changed prices need the internet";
  return null;
}

/** Business rejections never become offline successes. A lost response retries using the same reference. */
export async function submitCheckout<T>(options: {
  online: boolean;
  changedPrices: boolean;
  submit: () => Promise<T>;
  saveOffline: () => Promise<void>;
  networkError: (error: unknown) => boolean;
}): Promise<T | null> {
  if (!options.online) {
    if (options.changedPrices) throw new Error("Changed prices need the internet");
    await options.saveOffline();
    return null;
  }
  try { return await options.submit(); }
  catch (error) {
    if (!options.networkError(error) || options.changedPrices) throw error;
    await options.saveOffline();
    return null;
  }
}