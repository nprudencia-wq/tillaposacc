export function subscriptionEstimate(tills: number, months: number) {
  if (!Number.isInteger(tills) || tills < 1 || !Number.isInteger(months) || months < 1) {
    throw new Error("Choose a positive number of tills and months");
  }
  return 20 * tills * months;
}