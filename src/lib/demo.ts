export const DEMO_STORAGE_KEY = "tilla-live-demo-v1";
export const DEMO_OPENING_FLOAT_USD = 20;
export const DEMO_ZIG_RATE = 26.5;
export const DEMO_RAND_RATE = 20;

export type DemoMethod = "USD" | "ZIG" | "ZAR" | "ECOCASH" | "INNBUCKS" | "ACCOUNT";
export type DemoTenders = Partial<Record<DemoMethod, number>>;

export interface DemoProduct {
  id: string;
  name: string;
  category: string;
  barcode: string;
  price: number;
  cost: number;
  stock: number;
  location: string;
}

export interface DemoCustomer {
  id: string;
  name: string;
  phone: string;
  balance: number;
  creditLimit: number;
  daysOverdue: number;
}

export interface DemoCartLine {
  productId: string;
  quantity: number;
}

export interface DemoPayment {
  method: DemoMethod;
  currency: "USD" | "ZiG" | "ZAR";
  amount: number;
  usd: number;
}

export interface DemoSale {
  id: string;
  receipt: string;
  createdAt: string;
  items: Array<{ productId: string; name: string; quantity: number; price: number; cost: number }>;
  total: number;
  cost: number;
  payments: DemoPayment[];
  customerId?: string;
  customerName?: string;
}

export interface DemoState {
  version: 1;
  products: DemoProduct[];
  customers: DemoCustomer[];
  sales: DemoSale[];
  receiptSequence: number;
}

export const demoMethods: Array<{
  code: DemoMethod;
  label: string;
  currency: "USD" | "ZiG" | "ZAR";
  rate: number;
  kind: "cash" | "electronic" | "account";
}> = [
  { code: "USD", label: "USD cash", currency: "USD", rate: 1, kind: "cash" },
  { code: "ZIG", label: "ZiG cash", currency: "ZiG", rate: DEMO_ZIG_RATE, kind: "cash" },
  { code: "ZAR", label: "Rand cash", currency: "ZAR", rate: DEMO_RAND_RATE, kind: "cash" },
  { code: "ECOCASH", label: "EcoCash", currency: "USD", rate: 1, kind: "electronic" },
  { code: "INNBUCKS", label: "InnBucks", currency: "USD", rate: 1, kind: "electronic" },
  { code: "ACCOUNT", label: "Customer account", currency: "USD", rate: 1, kind: "account" },
];

export const roundDemoMoney = (value: number) => Math.round((value + Number.EPSILON) * 100) / 100;
export const demoUsd = (value: number) => `US$${value.toFixed(2)}`;
export const demoNative = (value: number, currency: "USD" | "ZiG" | "ZAR") =>
  currency === "USD" ? demoUsd(value) : currency === "ZiG" ? `ZiG ${value.toFixed(2)}` : `R${value.toFixed(2)}`;

export function createInitialDemoState(): DemoState {
  return {
    version: 1,
    receiptSequence: 1001,
    products: [
      { id: "bread", name: "Baker's Inn Bread", category: "Bakery", barcode: "6001108700013", price: 1, cost: 0.72, stock: 24, location: "A1" },
      { id: "milk", name: "Dairibord Chimombe Milk 500ml", category: "Dairy", barcode: "6001108700020", price: 0.85, cost: 0.6, stock: 36, location: "B2" },
      { id: "mazoe", name: "Mazoe Orange Crush 2L", category: "Drinks", barcode: "6001108700037", price: 3.5, cost: 2.55, stock: 18, location: "C1" },
      { id: "oil", name: "Pure Drop Cooking Oil 2L", category: "Groceries", barcode: "6001108700044", price: 4.2, cost: 3.35, stock: 15, location: "D3" },
      { id: "flour", name: "Gloria Self-Raising Flour 2kg", category: "Groceries", barcode: "6001108700051", price: 2.4, cost: 1.75, stock: 20, location: "D4" },
      { id: "cola", name: "Coca-Cola 330ml Can", category: "Drinks", barcode: "6001108700068", price: 0.75, cost: 0.48, stock: 48, location: "C2" },
      { id: "washing-powder", name: "Washing Powder 1kg", category: "Household", barcode: "6001108700075", price: 1.8, cost: 1.25, stock: 22, location: "E1" },
    ],
    customers: [
      { id: "tinashe", name: "Tinashe Moyo", phone: "0772 000 001", balance: 45, creditLimit: 45, daysOverdue: 38 },
      { id: "rudo", name: "Rudo Chikore", phone: "0772 000 002", balance: 12, creditLimit: 100, daysOverdue: 0 },
    ],
    sales: [],
  };
}

export function methodDetails(method: DemoMethod) {
  const details = demoMethods.find((item) => item.code === method);
  if (!details) throw new Error("Unknown demo payment method.");
  return details;
}

export function amountForUsd(method: DemoMethod, usd: number) {
  return roundDemoMoney(Math.max(0, usd) * methodDetails(method).rate);
}

export function paymentQuote(total: number, tenders: DemoTenders) {
  const payments = demoMethods.flatMap((method) => {
    const amount = tenders[method.code] ?? 0;
    if (amount === 0) return [];
    if (!Number.isFinite(amount) || amount < 0) throw new Error("Payment amounts must be positive numbers.");
    return [{ method: method.code, currency: method.currency, amount, usd: roundDemoMoney(amount / method.rate) }];
  });
  const paid = roundDemoMoney(payments.reduce((sum, payment) => sum + payment.usd, 0));
  return { payments, paid, remaining: roundDemoMoney(total - paid) };
}

export function customerInterest(balance: number, daysOverdue: number) {
  return daysOverdue > 30 ? roundDemoMoney(balance * 0.05) : 0;
}

export function completeDemoSale(
  state: DemoState,
  cart: DemoCartLine[],
  tenders: DemoTenders,
  customerId?: string,
  now = new Date(),
): { state: DemoState; sale: DemoSale } {
  if (cart.length === 0) throw new Error("Add at least one product.");
  const items = cart.map((line) => {
    const product = state.products.find((item) => item.id === line.productId);
    if (!product || !Number.isInteger(line.quantity) || line.quantity <= 0) throw new Error("Check the products and quantities in this sale.");
    if (line.quantity > product.stock) throw new Error(`${product.name} has only ${product.stock} left in demo stock.`);
    return { productId: product.id, name: product.name, quantity: line.quantity, price: product.price, cost: product.cost };
  });
  const total = roundDemoMoney(items.reduce((sum, item) => sum + item.price * item.quantity, 0));
  const cost = roundDemoMoney(items.reduce((sum, item) => sum + item.cost * item.quantity, 0));
  const quote = paymentQuote(total, tenders);
  if (quote.payments.length === 0 || Math.abs(quote.remaining) > 0.011) throw new Error("Full payment is required before saving the demo sale.");
  const payments = quote.payments.map((payment) => ({ ...payment }));
  const last = payments.at(-1);
  if (last) last.usd = roundDemoMoney(last.usd + quote.remaining);
  const account = payments.find((payment) => payment.method === "ACCOUNT");
  const customer = state.customers.find((item) => item.id === customerId);
  if (account && !customer) throw new Error("Choose a customer for an account sale.");
  if (account && customer && roundDemoMoney(customer.balance + account.usd) > customer.creditLimit) {
    const available = Math.max(0, roundDemoMoney(customer.creditLimit - customer.balance));
    throw new Error(`${customer.name} has ${demoUsd(available)} credit available. This sale would exceed the limit.`);
  }
  const sale: DemoSale = {
    id: `demo-sale-${state.receiptSequence}`,
    receipt: `DEMO-${state.receiptSequence}`,
    createdAt: now.toISOString(),
    items,
    total,
    cost,
    payments,
    ...(account && customer ? { customerId: customer.id, customerName: customer.name } : {}),
  };
  return {
    sale,
    state: {
      ...state,
      products: state.products.map((product) => {
        const item = items.find((line) => line.productId === product.id);
        return item ? { ...product, stock: product.stock - item.quantity } : product;
      }),
      customers: state.customers.map((item) => account && item.id === customer?.id ? { ...item, balance: roundDemoMoney(item.balance + account.usd) } : item),
      sales: [...state.sales, sale],
      receiptSequence: state.receiptSequence + 1,
    },
  };
}

export function demoMetrics(state: DemoState) {
  const sales = roundDemoMoney(state.sales.reduce((sum, sale) => sum + sale.total, 0));
  const cost = roundDemoMoney(state.sales.reduce((sum, sale) => sum + sale.cost, 0));
  const tenders = Object.fromEntries(demoMethods.map((method) => [method.code, roundDemoMoney(state.sales.flatMap((sale) => sale.payments).filter((payment) => payment.method === method.code).reduce((sum, payment) => sum + payment.amount, 0))])) as Record<DemoMethod, number>;
  return {
    sales,
    cost,
    grossProfit: roundDemoMoney(sales - cost),
    itemsSold: state.sales.reduce((sum, sale) => sum + sale.items.reduce((count, item) => count + item.quantity, 0), 0),
    customerBalances: roundDemoMoney(state.customers.reduce((sum, customer) => sum + customer.balance, 0)),
    drawerUsd: roundDemoMoney(DEMO_OPENING_FLOAT_USD + tenders.USD),
    tenders,
  };
}

export function productBinCard(state: DemoState, productId: string) {
  const initial = createInitialDemoState().products.find((product) => product.id === productId);
  if (!initial) return [];
  let balance = initial.stock;
  const rows: Array<{ id: string; reference: string; label: string; received: number; issued: number; balance: number }> = [
    { id: "opening", reference: "OPENING", label: "Opening demo stock", received: initial.stock, issued: 0, balance },
  ];
  for (const sale of state.sales) {
    for (const item of sale.items.filter((line) => line.productId === productId)) {
      balance -= item.quantity;
      rows.push({ id: sale.id, reference: sale.receipt, label: "Till sale", received: 0, issued: item.quantity, balance });
    }
  }
  return rows;
}

export function demoReceiptText(sale: DemoSale) {
  return [
    "TILLA POS — LIVE DEMO",
    "Mabvuku Sample Grocers",
    sale.receipt,
    ...sale.items.map((item) => `${item.name} x${item.quantity}  ${demoUsd(item.price * item.quantity)}`),
    `TOTAL ${demoUsd(sale.total)}`,
    ...sale.payments.map((payment) => `${methodDetails(payment.method).label}: ${demoNative(payment.amount, payment.currency)}`),
    "Sample sale only — no real shop records changed.",
  ].join("\n");
}

export function parseDemoState(rawlayout: string | null): DemoState {
  if (!rawlayout) return createInitialDemoState();
  try {
    const value = JSON.parse(rawlayout) as Partial<DemoState>;
    if (value.version !== 1 || !Array.isArray(value.products) || !Array.isArray(value.customers) || !Array.isArray(value.sales) || !Number.isInteger(value.receiptSequence)) return createInitialDemoState();
    return value as DemoState;
  } catch {
    return createInitialDemoState();
  }
}
