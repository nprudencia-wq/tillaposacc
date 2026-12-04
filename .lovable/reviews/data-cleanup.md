# Data clean-up plan (nothing deleted yet)

## Keep
- **Products** (185), **categories** (35), **customers / debtors** (73)
- **Your admin login** plus its profile, role, permissions and shop membership
- **Your shop FIVE BHEWU INVESTMENTS** and its setup the app needs to run: settings, payment types (36), chart of accounts (163), branches, allowance types, ZIMRA settings, currency rate and Rand confirmation
- All structure, security rules, triggers and functions

## Clear (every row)
- Sales: sales, sale items, sale payments, refunds, sale-number reservations, sales documents, invoice allocations
- Customer history: customer payments, customer adjustments (balances become zero)
- Stock history: stock movements, price history, stock transfers, stocktakes, branch stock, bin locations
- Purchases: goods received (GRNs, items, drafts), supplier payments, supplier returns, **suppliers (17)**
- Money: expenses, journals, owner drawings, cashbook reconciliations, daily settlements, asset register/depreciation
- Shifts & tills: shifts, cash movements, register claims/heartbeats, time clock, cashier audit trails, system errors, activity log
- Staff: all other logins, profiles, roles, PINs, pay profiles, payroll runs/lines
- Billing: subscription payments
- The 6 test shops ("Test Trial Shop" x4, "TEST - delete", "TEST - delete Campaign Shop") and all their products, customers and settings
- Document number counters reset to start again at 1

## Notes
- Product stock quantities stay as they are now (their movement history is cleared). Tell me if you want them set to 0.
- No CASCADE is used; rows are removed child-first.
