-- Tilla POS public schema backup (structure only, no data)
-- Generated 2026-12-04 09:22:03.746017+00
SET check_function_bodies = false;
-- ENUMS
CREATE TYPE public.app_role AS ENUM ('admin', 'owner', 'manager', 'supervisor', 'cashier', 'stock_controller', 'accountant');
-- SEQUENCES
CREATE SEQUENCE IF NOT EXISTS public.shift_number_seq;
CREATE SEQUENCE IF NOT EXISTS public.sale_number_seq;
CREATE SEQUENCE IF NOT EXISTS public.transfer_number_seq;
CREATE SEQUENCE IF NOT EXISTS public.supplier_return_seq;
CREATE SEQUENCE IF NOT EXISTS public.grn_number_seq;
CREATE SEQUENCE IF NOT EXISTS public.stocktake_seq;
CREATE SEQUENCE IF NOT EXISTS public.journal_number_seq;
CREATE SEQUENCE IF NOT EXISTS public.sub_payment_seq;
CREATE SEQUENCE IF NOT EXISTS public.product_number_seq;
CREATE SEQUENCE IF NOT EXISTS public.settings_row_id_seq;
-- TABLES
CREATE TABLE public.activity_log (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  user_id uuid,
  action text NOT NULL,
  details text,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  store_id uuid DEFAULT current_store_id()
);
CREATE TABLE public.asset_depreciation (
  store_id uuid DEFAULT current_store_id() NOT NULL,
  account_code text NOT NULL,
  rate numeric NOT NULL,
  last_year integer,
  updated_at timestamp with time zone DEFAULT now() NOT NULL,
  start_date date,
  last_month date
);
CREATE TABLE public.asset_register (
  store_id uuid DEFAULT current_store_id() NOT NULL,
  account_code text NOT NULL,
  purchase_date date,
  updated_at timestamp with time zone DEFAULT now() NOT NULL
);
CREATE TABLE public.branch_stock (
  branch_id uuid NOT NULL,
  product_id uuid NOT NULL,
  quantity numeric(14,3) DEFAULT 0 NOT NULL,
  store_id uuid DEFAULT current_store_id()
);
CREATE TABLE public.branches (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  name text NOT NULL,
  is_main boolean DEFAULT false NOT NULL,
  active boolean DEFAULT true NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  store_id uuid DEFAULT current_store_id()
);
CREATE TABLE public.cashbook_reconciliations (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  store_id uuid DEFAULT current_store_id() NOT NULL,
  account_code text NOT NULL,
  statement_date date NOT NULL,
  statement_balance numeric DEFAULT 0 NOT NULL,
  cashbook_balance numeric DEFAULT 0 NOT NULL,
  difference numeric DEFAULT 0 NOT NULL,
  cleared jsonb DEFAULT '[]'::jsonb NOT NULL,
  reconciled_by uuid NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL
);
CREATE TABLE public.cashier_audit_trails (
  id uuid NOT NULL,
  store_id uuid NOT NULL,
  cashier_id uuid NOT NULL,
  register_id text NOT NULL,
  action text NOT NULL,
  details jsonb DEFAULT '{}'::jsonb NOT NULL,
  occurred_at timestamp with time zone NOT NULL,
  received_at timestamp with time zone DEFAULT now() NOT NULL
);
CREATE TABLE public.cashier_shifts (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  shift_number text DEFAULT ('SH-'::text || nextval('shift_number_seq'::regclass)) NOT NULL,
  cashier_id uuid NOT NULL,
  status text DEFAULT 'open'::text NOT NULL,
  opened_at timestamp with time zone DEFAULT now() NOT NULL,
  opening_float_usd numeric DEFAULT 0 NOT NULL,
  opening_float_zig numeric DEFAULT 0 NOT NULL,
  closed_at timestamp with time zone,
  actual_cash_usd numeric,
  actual_cash_zig numeric,
  expected_cash_usd numeric,
  expected_cash_zig numeric,
  variance_usd numeric,
  variance_zig numeric,
  notes text,
  store_id uuid DEFAULT current_store_id(),
  opening_float_zar numeric DEFAULT 0 NOT NULL,
  actual_cash_zar numeric,
  expected_cash_zar numeric,
  variance_zar numeric,
  manager_notes text,
  handover_summary text,
  handover_by uuid,
  handover_at timestamp with time zone,
  device_name text
);
CREATE TABLE public.categories (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  name text NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  parent_id uuid,
  store_id uuid DEFAULT current_store_id()
);
CREATE TABLE public.currency_confirmations (
  store_id uuid NOT NULL,
  rand_rate numeric NOT NULL,
  confirmed_by uuid NOT NULL,
  confirmed_at timestamp with time zone DEFAULT now() NOT NULL
);
CREATE TABLE public.customer_adjustments (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  customer_id uuid NOT NULL,
  kind text NOT NULL,
  amount numeric(12,2) NOT NULL,
  note text DEFAULT ''::text NOT NULL,
  created_by uuid,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  store_id uuid DEFAULT current_store_id(),
  period text
);
CREATE TABLE public.customer_payments (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  payment_number text DEFAULT ('RCPT-'::text || (floor((EXTRACT(epoch FROM clock_timestamp()) * (1000)::numeric)))::text) NOT NULL,
  customer_id uuid NOT NULL,
  amount numeric NOT NULL,
  currency text DEFAULT 'USD'::text NOT NULL,
  original_amount numeric NOT NULL,
  exchange_rate numeric DEFAULT 1 NOT NULL,
  method text NOT NULL,
  reference text,
  shift_id uuid,
  received_by uuid NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  store_id uuid DEFAULT current_store_id(),
  client_ref text
);
CREATE TABLE public.customers (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  name text NOT NULL,
  phone text,
  email text,
  address text,
  credit_limit numeric DEFAULT 0 NOT NULL,
  notes text,
  active boolean DEFAULT true NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  store_id uuid DEFAULT current_store_id()
);
CREATE TABLE public.daily_settlements (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  store_id uuid DEFAULT current_store_id() NOT NULL,
  day date NOT NULL,
  lines jsonb DEFAULT '[]'::jsonb NOT NULL,
  notes text DEFAULT ''::text NOT NULL,
  settled_by uuid DEFAULT auth.uid() NOT NULL,
  settled_at timestamp with time zone DEFAULT now() NOT NULL,
  auto boolean DEFAULT false NOT NULL,
  approved_by uuid,
  approved_at timestamp with time zone
);
CREATE TABLE public.document_counters (
  store_id uuid NOT NULL,
  kind text NOT NULL,
  value bigint DEFAULT 0 NOT NULL
);
CREATE TABLE public.expenses (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  expense_date date DEFAULT CURRENT_DATE NOT NULL,
  category text NOT NULL,
  description text,
  amount numeric NOT NULL,
  currency text DEFAULT 'USD'::text NOT NULL,
  original_amount numeric NOT NULL,
  exchange_rate numeric DEFAULT 1 NOT NULL,
  method text DEFAULT 'cash'::text NOT NULL,
  reference text,
  posted_by uuid NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  store_id uuid DEFAULT current_store_id()
);
CREATE TABLE public.gl_accounts (
  code text NOT NULL,
  name text NOT NULL,
  type text NOT NULL,
  system boolean DEFAULT false NOT NULL,
  active boolean DEFAULT true NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  store_id uuid DEFAULT current_store_id() NOT NULL
);
CREATE TABLE public.grn_drafts (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  store_id uuid DEFAULT current_store_id() NOT NULL,
  created_by uuid DEFAULT auth.uid() NOT NULL,
  payload jsonb DEFAULT '{}'::jsonb NOT NULL,
  version integer DEFAULT 1 NOT NULL,
  posted_grn_id uuid,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL
);
CREATE TABLE public.grn_items (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  grn_id uuid NOT NULL,
  product_id uuid NOT NULL,
  name text NOT NULL,
  quantity numeric(14,3) NOT NULL,
  unit_cost numeric(14,2) NOT NULL,
  line_total numeric(14,2) NOT NULL,
  original_unit_cost numeric DEFAULT 0 NOT NULL,
  store_id uuid DEFAULT current_store_id()
);
CREATE TABLE public.grns (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  grn_number text DEFAULT ('GRN-'::text || nextval('grn_number_seq'::regclass)) NOT NULL,
  supplier_id uuid NOT NULL,
  invoice_number text,
  total numeric(14,2) NOT NULL,
  note text,
  received_by uuid NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  currency text DEFAULT 'USD'::text NOT NULL,
  exchange_rate numeric DEFAULT 1 NOT NULL,
  original_total numeric DEFAULT 0 NOT NULL,
  store_id uuid DEFAULT current_store_id()
);
CREATE TABLE public.invoice_payment_allocations (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  store_id uuid DEFAULT current_store_id() NOT NULL,
  document_id uuid NOT NULL,
  payment_id uuid NOT NULL,
  amount numeric NOT NULL,
  client_ref uuid NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL
);
CREATE TABLE public.journal_entries (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  journal_number text DEFAULT ('JV-'::text || nextval('journal_number_seq'::regclass)) NOT NULL,
  entry_date date NOT NULL,
  memo text NOT NULL,
  posted_by uuid NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  store_id uuid DEFAULT current_store_id()
);
CREATE TABLE public.journal_lines (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  entry_id uuid NOT NULL,
  account_code text NOT NULL,
  debit numeric DEFAULT 0 NOT NULL,
  credit numeric DEFAULT 0 NOT NULL,
  store_id uuid DEFAULT current_store_id()
);
CREATE TABLE public.owner_drawings (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  store_id uuid DEFAULT current_store_id() NOT NULL,
  kind text NOT NULL,
  currency text DEFAULT 'USD'::text NOT NULL,
  original_amount numeric DEFAULT 0 NOT NULL,
  exchange_rate numeric DEFAULT 1 NOT NULL,
  value_usd numeric NOT NULL,
  items jsonb DEFAULT '[]'::jsonb NOT NULL,
  note text DEFAULT ''::text NOT NULL,
  shift_id uuid,
  journal_number text,
  taken_by uuid NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL
);
CREATE TABLE public.payment_types (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  code text NOT NULL,
  name text NOT NULL,
  is_cash boolean DEFAULT false NOT NULL,
  active boolean DEFAULT true NOT NULL,
  sort_order integer DEFAULT 0 NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  is_account boolean DEFAULT false NOT NULL,
  store_id uuid DEFAULT current_store_id(),
  is_staff boolean DEFAULT false NOT NULL
);
CREATE TABLE public.payroll_allowance_types (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  store_id uuid DEFAULT current_store_id() NOT NULL,
  name text NOT NULL,
  default_amount numeric DEFAULT 0 NOT NULL,
  active boolean DEFAULT true NOT NULL
);
CREATE TABLE public.payroll_lines (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  run_id uuid NOT NULL,
  store_id uuid DEFAULT current_store_id() NOT NULL,
  user_id uuid NOT NULL,
  name text NOT NULL,
  basic numeric DEFAULT 0 NOT NULL,
  allowances numeric DEFAULT 0 NOT NULL,
  bonus numeric DEFAULT 0 NOT NULL,
  gross numeric DEFAULT 0 NOT NULL,
  nssa_employee numeric DEFAULT 0 NOT NULL,
  nssa_employer numeric DEFAULT 0 NOT NULL,
  paye numeric DEFAULT 0 NOT NULL,
  aids_levy numeric DEFAULT 0 NOT NULL,
  advances numeric DEFAULT 0 NOT NULL,
  net numeric DEFAULT 0 NOT NULL,
  allowance_items jsonb DEFAULT '[]'::jsonb NOT NULL
);
CREATE TABLE public.payroll_runs (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  store_id uuid DEFAULT current_store_id() NOT NULL,
  period date NOT NULL,
  status text DEFAULT 'draft'::text NOT NULL,
  journal_number text,
  created_by uuid DEFAULT auth.uid() NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  finalized_at timestamp with time zone
);
CREATE TABLE public.price_history (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  product_id uuid NOT NULL,
  selling_price numeric NOT NULL,
  cost_price numeric NOT NULL,
  effective_from timestamp with time zone DEFAULT now() NOT NULL,
  store_id uuid DEFAULT current_store_id()
);
CREATE TABLE public.product_bin_locations (
  product_id uuid NOT NULL,
  store_id uuid NOT NULL,
  location text DEFAULT ''::text NOT NULL,
  updated_by uuid NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL
);
CREATE TABLE public.products (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  name text NOT NULL,
  sku text,
  barcode text,
  description text,
  category_id uuid,
  image_url text,
  cost_price numeric(14,2) DEFAULT 0 NOT NULL,
  selling_price numeric(14,2) DEFAULT 0 NOT NULL,
  wholesale_price numeric(14,2) DEFAULT 0 NOT NULL,
  stock numeric(14,3) DEFAULT 0 NOT NULL,
  min_stock numeric(14,3) DEFAULT 0 NOT NULL,
  max_stock numeric(14,3) DEFAULT 0 NOT NULL,
  active boolean DEFAULT true NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  store_id uuid DEFAULT current_store_id()
);
CREATE TABLE public.profiles (
  id uuid NOT NULL,
  full_name text DEFAULT ''::text NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  username text,
  active boolean DEFAULT true NOT NULL,
  store_id uuid DEFAULT current_store_id()
);
CREATE TABLE public.rate_history (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  zig_rate numeric NOT NULL,
  effective_from timestamp with time zone DEFAULT now() NOT NULL,
  store_id uuid DEFAULT current_store_id(),
  rand_rate numeric DEFAULT 0 NOT NULL
);
CREATE TABLE public.refunds (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  sale_id uuid NOT NULL,
  amount numeric(14,2) NOT NULL,
  reason text NOT NULL,
  method text DEFAULT 'cash'::text NOT NULL,
  refunded_by uuid NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  shift_id uuid,
  store_id uuid DEFAULT current_store_id(),
  returned_lines jsonb DEFAULT '[]'::jsonb NOT NULL
);
CREATE TABLE public.register_device_claims (
  store_id uuid NOT NULL,
  register_id text NOT NULL,
  device_id uuid NOT NULL,
  claimed_by uuid NOT NULL,
  claimed_at timestamp with time zone DEFAULT now() NOT NULL
);
CREATE TABLE public.register_heartbeats (
  store_id uuid NOT NULL,
  register_id text NOT NULL,
  device_id uuid NOT NULL,
  assigned_by uuid NOT NULL,
  printer_status text DEFAULT 'unknown'::text NOT NULL,
  scanner_status text DEFAULT 'unknown'::text NOT NULL,
  offline_queue_count integer DEFAULT 0 NOT NULL,
  app_version text DEFAULT ''::text NOT NULL,
  last_seen timestamp with time zone DEFAULT now() NOT NULL
);
CREATE TABLE public.sale_items (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  sale_id uuid NOT NULL,
  product_id uuid,
  name text NOT NULL,
  quantity numeric(14,3) NOT NULL,
  unit_price numeric(14,2) NOT NULL,
  cost_price numeric(14,2) DEFAULT 0 NOT NULL,
  line_total numeric(14,2) NOT NULL,
  refunded_qty numeric(14,3) DEFAULT 0 NOT NULL,
  original_price numeric(14,2),
  store_id uuid DEFAULT current_store_id()
);
CREATE TABLE public.sale_number_reservations (
  number bigint NOT NULL,
  store_id uuid NOT NULL,
  user_id uuid NOT NULL,
  reserved_at timestamp with time zone DEFAULT now() NOT NULL,
  used_at timestamp with time zone
);
CREATE TABLE public.sale_payments (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  sale_id uuid NOT NULL,
  method text NOT NULL,
  currency text NOT NULL,
  amount numeric(14,2) NOT NULL,
  verified boolean DEFAULT true NOT NULL,
  store_id uuid DEFAULT current_store_id(),
  exchange_rate numeric DEFAULT 1 NOT NULL,
  reference text
);
CREATE TABLE public.sales (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  sale_number text DEFAULT ('TXN-'::text || nextval('sale_number_seq'::regclass)) NOT NULL,
  cashier_id uuid NOT NULL,
  subtotal numeric(14,2) NOT NULL,
  discount numeric(14,2) DEFAULT 0 NOT NULL,
  total numeric(14,2) NOT NULL,
  currency text NOT NULL,
  exchange_rate numeric(14,4) DEFAULT 1 NOT NULL,
  amount_paid numeric(14,2) NOT NULL,
  change_given numeric(14,2) DEFAULT 0 NOT NULL,
  status text DEFAULT 'completed'::text NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  shift_id uuid,
  client_ref text,
  offline boolean DEFAULT false NOT NULL,
  synced_at timestamp with time zone,
  customer_id uuid,
  store_id uuid DEFAULT current_store_id(),
  rand_rate numeric DEFAULT 0 NOT NULL,
  zig_rate numeric,
  register_id text
);
CREATE TABLE public.sales_documents (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  store_id uuid DEFAULT current_store_id() NOT NULL,
  number text NOT NULL,
  kind text NOT NULL,
  status text DEFAULT 'draft'::text NOT NULL,
  customer_id uuid,
  customer_name text DEFAULT ''::text NOT NULL,
  currency text DEFAULT 'USD'::text NOT NULL,
  exchange_rate numeric DEFAULT 1 NOT NULL,
  lines jsonb DEFAULT '[]'::jsonb NOT NULL,
  subtotal numeric DEFAULT 0 NOT NULL,
  discount numeric DEFAULT 0 NOT NULL,
  total numeric DEFAULT 0 NOT NULL,
  due_date date,
  notes text DEFAULT ''::text NOT NULL,
  sale_id uuid,
  refund_id uuid,
  source_id uuid,
  created_by uuid DEFAULT auth.uid() NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL,
  client_ref uuid
);
CREATE TABLE public.settings (
  id integer DEFAULT nextval('settings_row_id_seq'::regclass) NOT NULL,
  business_name text DEFAULT 'My Store'::text NOT NULL,
  zig_rate numeric(14,4) DEFAULT 26.80 NOT NULL,
  vat_rate numeric(5,2) DEFAULT 15.00 NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL,
  address text DEFAULT ''::text NOT NULL,
  phone text DEFAULT ''::text NOT NULL,
  email text DEFAULT ''::text NOT NULL,
  tax_number text DEFAULT ''::text NOT NULL,
  receipt_footer text DEFAULT 'Thank you for shopping with us!'::text NOT NULL,
  logo_url text DEFAULT ''::text NOT NULL,
  plan_name text DEFAULT 'Monthly plan'::text NOT NULL,
  plan_price_usd numeric DEFAULT 20 NOT NULL,
  paid_until date DEFAULT (CURRENT_DATE + 14) NOT NULL,
  grace_days integer DEFAULT 5 NOT NULL,
  vendor_name text DEFAULT ''::text NOT NULL,
  vendor_pay_details text DEFAULT ''::text NOT NULL,
  till_count integer DEFAULT 1 NOT NULL,
  billing_exempt boolean DEFAULT false NOT NULL,
  store_id uuid,
  rand_rate numeric DEFAULT 0 NOT NULL,
  debtor_interest_rate numeric DEFAULT 5 NOT NULL,
  interest_after_days integer DEFAULT 30 NOT NULL,
  bad_debt_provision_rate numeric DEFAULT 1 NOT NULL,
  provision_after_days integer DEFAULT 120 NOT NULL,
  interest_auto boolean DEFAULT true NOT NULL,
  vat_enabled boolean DEFAULT false NOT NULL,
  prices_include_vat boolean DEFAULT true NOT NULL,
  receipt_config jsonb DEFAULT '{}'::jsonb NOT NULL
);
CREATE TABLE public.shift_cash_movements (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  shift_id uuid NOT NULL,
  type text NOT NULL,
  currency text NOT NULL,
  amount numeric NOT NULL,
  reason text NOT NULL,
  user_id uuid NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  store_id uuid DEFAULT current_store_id(),
  client_ref text
);
CREATE TABLE public.staff_pay_profiles (
  store_id uuid DEFAULT current_store_id() NOT NULL,
  user_id uuid NOT NULL,
  basic_salary numeric DEFAULT 0 NOT NULL,
  allowances numeric DEFAULT 0 NOT NULL,
  nssa_exempt boolean DEFAULT false NOT NULL,
  paye_exempt boolean DEFAULT false NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL,
  allowance_items jsonb DEFAULT '[]'::jsonb NOT NULL
);
CREATE TABLE public.staff_pins (
  user_id uuid NOT NULL,
  pin_hash text NOT NULL,
  failed_attempts integer DEFAULT 0 NOT NULL,
  locked_until timestamp with time zone,
  updated_at timestamp with time zone DEFAULT now() NOT NULL,
  store_id uuid DEFAULT current_store_id()
);
CREATE TABLE public.stock_movements (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  product_id uuid NOT NULL,
  type text NOT NULL,
  quantity numeric(14,3) NOT NULL,
  balance_after numeric(14,3) NOT NULL,
  reference text,
  note text,
  user_id uuid,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  branch_id uuid,
  store_id uuid DEFAULT current_store_id(),
  unit_cost_usd numeric
);
CREATE TABLE public.stock_transfers (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  transfer_number text DEFAULT ('TR-'::text || nextval('transfer_number_seq'::regclass)) NOT NULL,
  from_branch uuid NOT NULL,
  to_branch uuid NOT NULL,
  note text,
  items jsonb NOT NULL,
  created_by uuid NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  store_id uuid DEFAULT current_store_id()
);
CREATE TABLE public.stocktake_items (
  stocktake_id uuid NOT NULL,
  product_id uuid NOT NULL,
  name text NOT NULL,
  system_qty numeric(14,3) NOT NULL,
  counted_qty numeric(14,3),
  unit_cost numeric(14,2) DEFAULT 0 NOT NULL,
  store_id uuid DEFAULT current_store_id()
);
CREATE TABLE public.stocktakes (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  stocktake_number text DEFAULT ('ST-'::text || nextval('stocktake_seq'::regclass)) NOT NULL,
  category_id uuid,
  status text DEFAULT 'counting'::text NOT NULL,
  note text,
  started_by uuid NOT NULL,
  started_at timestamp with time zone DEFAULT now() NOT NULL,
  completed_at timestamp with time zone,
  store_id uuid DEFAULT current_store_id()
);
CREATE TABLE public.store_memberships (
  user_id uuid NOT NULL,
  store_id uuid NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL
);
CREATE TABLE public.stores (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  name text NOT NULL,
  is_vendor_store boolean DEFAULT false NOT NULL,
  billing_exempt boolean DEFAULT false NOT NULL,
  trial_started_at timestamp with time zone,
  trial_ends_at timestamp with time zone,
  created_at timestamp with time zone DEFAULT now() NOT NULL
);
CREATE TABLE public.subscription_payments (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  invoice_number text DEFAULT ('SUB-'::text || nextval('sub_payment_seq'::regclass)) NOT NULL,
  months integer NOT NULL,
  amount numeric NOT NULL,
  method text NOT NULL,
  reference text NOT NULL,
  payer_phone text,
  status text DEFAULT 'pending'::text NOT NULL,
  period_from date,
  period_to date,
  submitted_by uuid NOT NULL,
  submitted_at timestamp with time zone DEFAULT now() NOT NULL,
  decided_at timestamp with time zone,
  decision_note text,
  tills integer DEFAULT 1 NOT NULL,
  store_id uuid DEFAULT current_store_id()
);
CREATE TABLE public.supplier_payments (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  supplier_id uuid NOT NULL,
  amount numeric(14,2) NOT NULL,
  method text NOT NULL,
  reference text,
  paid_by uuid NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  store_id uuid DEFAULT current_store_id()
);
CREATE TABLE public.supplier_returns (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  return_number text DEFAULT ('RTN-'::text || nextval('supplier_return_seq'::regclass)) NOT NULL,
  supplier_id uuid NOT NULL,
  reason text NOT NULL,
  total numeric(14,2) DEFAULT 0 NOT NULL,
  items jsonb NOT NULL,
  created_by uuid NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  store_id uuid DEFAULT current_store_id()
);
CREATE TABLE public.suppliers (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  name text NOT NULL,
  contact_person text,
  phone text,
  email text,
  address text,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  store_id uuid DEFAULT current_store_id()
);
CREATE TABLE public.system_errors (
  id uuid NOT NULL,
  store_id uuid NOT NULL,
  cashier_id uuid NOT NULL,
  register_id text NOT NULL,
  category text NOT NULL,
  message text NOT NULL,
  occurred_at timestamp with time zone NOT NULL,
  received_at timestamp with time zone DEFAULT now() NOT NULL
);
CREATE TABLE public.time_clock (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  user_id uuid NOT NULL,
  clock_in timestamp with time zone DEFAULT now() NOT NULL,
  clock_out timestamp with time zone,
  note text,
  store_id uuid DEFAULT current_store_id()
);
CREATE TABLE public.user_permissions (
  user_id uuid NOT NULL,
  permission text NOT NULL,
  allowed boolean NOT NULL,
  store_id uuid DEFAULT current_store_id()
);
CREATE TABLE public.user_roles (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  user_id uuid NOT NULL,
  role app_role NOT NULL,
  store_id uuid DEFAULT current_store_id()
);
CREATE TABLE public.zimra_config (
  store_id uuid DEFAULT current_store_id() NOT NULL,
  enabled boolean DEFAULT false NOT NULL,
  environment text DEFAULT 'test'::text NOT NULL,
  device_id text DEFAULT ''::text NOT NULL,
  device_serial text DEFAULT ''::text NOT NULL,
  device_model text DEFAULT ''::text NOT NULL,
  device_version text DEFAULT ''::text NOT NULL,
  taxpayer_name text DEFAULT ''::text NOT NULL,
  taxpayer_tin text DEFAULT ''::text NOT NULL,
  vat_number text DEFAULT ''::text NOT NULL,
  bp_number text DEFAULT ''::text NOT NULL,
  activation_key_set boolean DEFAULT false NOT NULL,
  certificate_set boolean DEFAULT false NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL
);
CREATE TABLE public.zimra_fiscal_days (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  store_id uuid DEFAULT current_store_id() NOT NULL,
  day_no integer NOT NULL,
  status text DEFAULT 'open'::text NOT NULL,
  opened_at timestamp with time zone DEFAULT now() NOT NULL,
  closed_at timestamp with time zone,
  receipt_counter integer DEFAULT 0 NOT NULL,
  opened_by uuid,
  closed_by uuid
);
CREATE TABLE public.zimra_receipts (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  store_id uuid NOT NULL,
  sale_id uuid,
  refund_id uuid,
  fiscal_day_id uuid NOT NULL,
  day_no integer NOT NULL,
  receipt_counter integer NOT NULL,
  global_no integer NOT NULL,
  receipt_type text NOT NULL,
  currency text NOT NULL,
  total numeric NOT NULL,
  tax_amount numeric DEFAULT 0 NOT NULL,
  tax_rate numeric DEFAULT 0 NOT NULL,
  receipt_hash text NOT NULL,
  previous_hash text,
  status text DEFAULT 'awaiting_device'::text NOT NULL,
  signature text,
  zimra_receipt_id text,
  error text,
  attempts integer DEFAULT 0 NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  submitted_at timestamp with time zone
);
CREATE TABLE public.zimra_secrets (
  store_id uuid NOT NULL,
  activation_key text,
  certificate text,
  private_key text,
  updated_at timestamp with time zone DEFAULT now() NOT NULL
);
-- PRIMARY KEYS, UNIQUE, CHECK
ALTER TABLE public.branches ADD CONSTRAINT branches_store_name_key UNIQUE (store_id, name);
ALTER TABLE public.cashbook_reconciliations ADD CONSTRAINT cashbook_reconciliations_store_id_account_code_statement_da_key UNIQUE (store_id, account_code, statement_date);
ALTER TABLE public.categories ADD CONSTRAINT categories_store_name_key UNIQUE (store_id, name);
ALTER TABLE public.daily_settlements ADD CONSTRAINT daily_settlements_store_id_day_key UNIQUE (store_id, day);
ALTER TABLE public.grns ADD CONSTRAINT grns_grn_number_key UNIQUE (grn_number);
ALTER TABLE public.invoice_payment_allocations ADD CONSTRAINT invoice_payment_allocations_store_id_client_ref_key UNIQUE (store_id, client_ref);
ALTER TABLE public.invoice_payment_allocations ADD CONSTRAINT invoice_payment_allocations_payment_id_key UNIQUE (payment_id);
ALTER TABLE public.journal_entries ADD CONSTRAINT journal_entries_journal_number_key UNIQUE (journal_number);
ALTER TABLE public.payment_types ADD CONSTRAINT payment_types_store_code_key UNIQUE (store_id, code);
ALTER TABLE public.payroll_allowance_types ADD CONSTRAINT payroll_allowance_types_store_id_name_key UNIQUE (store_id, name);
ALTER TABLE public.payroll_lines ADD CONSTRAINT payroll_lines_run_id_user_id_key UNIQUE (run_id, user_id);
ALTER TABLE public.payroll_runs ADD CONSTRAINT payroll_runs_store_id_period_key UNIQUE (store_id, period);
ALTER TABLE public.products ADD CONSTRAINT products_store_sku_key UNIQUE (store_id, sku);
ALTER TABLE public.products ADD CONSTRAINT products_store_barcode_key UNIQUE (store_id, barcode);
ALTER TABLE public.register_heartbeats ADD CONSTRAINT register_heartbeats_store_id_device_id_key UNIQUE (store_id, device_id);
ALTER TABLE public.sales ADD CONSTRAINT sales_sale_number_key UNIQUE (sale_number);
ALTER TABLE public.sales ADD CONSTRAINT sales_client_ref_key UNIQUE (client_ref);
ALTER TABLE public.sales_documents ADD CONSTRAINT sales_documents_store_id_number_key UNIQUE (store_id, number);
ALTER TABLE public.stock_transfers ADD CONSTRAINT stock_transfers_transfer_number_key UNIQUE (transfer_number);
ALTER TABLE public.stocktakes ADD CONSTRAINT stocktakes_stocktake_number_key UNIQUE (stocktake_number);
ALTER TABLE public.supplier_returns ADD CONSTRAINT supplier_returns_return_number_key UNIQUE (return_number);
ALTER TABLE public.user_roles ADD CONSTRAINT user_roles_user_id_role_key UNIQUE (user_id, role);
ALTER TABLE public.zimra_fiscal_days ADD CONSTRAINT zimra_fiscal_days_store_id_day_no_key UNIQUE (store_id, day_no);
ALTER TABLE public.zimra_receipts ADD CONSTRAINT zimra_receipts_sale_id_key UNIQUE (sale_id);
ALTER TABLE public.zimra_receipts ADD CONSTRAINT zimra_receipts_store_id_global_no_key UNIQUE (store_id, global_no);
ALTER TABLE public.zimra_receipts ADD CONSTRAINT zimra_receipts_refund_id_key UNIQUE (refund_id);
ALTER TABLE public.activity_log ADD CONSTRAINT activity_log_pkey PRIMARY KEY (id);
ALTER TABLE public.asset_depreciation ADD CONSTRAINT asset_depreciation_pkey PRIMARY KEY (store_id, account_code);
ALTER TABLE public.asset_register ADD CONSTRAINT asset_register_pkey PRIMARY KEY (store_id, account_code);
ALTER TABLE public.branch_stock ADD CONSTRAINT branch_stock_pkey PRIMARY KEY (branch_id, product_id);
ALTER TABLE public.branches ADD CONSTRAINT branches_pkey PRIMARY KEY (id);
ALTER TABLE public.cashbook_reconciliations ADD CONSTRAINT cashbook_reconciliations_pkey PRIMARY KEY (id);
ALTER TABLE public.cashier_audit_trails ADD CONSTRAINT cashier_audit_trails_pkey PRIMARY KEY (id);
ALTER TABLE public.cashier_shifts ADD CONSTRAINT cashier_shifts_pkey PRIMARY KEY (id);
ALTER TABLE public.categories ADD CONSTRAINT categories_pkey PRIMARY KEY (id);
ALTER TABLE public.currency_confirmations ADD CONSTRAINT currency_confirmations_pkey PRIMARY KEY (store_id);
ALTER TABLE public.customer_adjustments ADD CONSTRAINT customer_adjustments_pkey PRIMARY KEY (id);
ALTER TABLE public.customer_payments ADD CONSTRAINT customer_payments_pkey PRIMARY KEY (id);
ALTER TABLE public.customers ADD CONSTRAINT customers_pkey PRIMARY KEY (id);
ALTER TABLE public.daily_settlements ADD CONSTRAINT daily_settlements_pkey PRIMARY KEY (id);
ALTER TABLE public.document_counters ADD CONSTRAINT document_counters_pkey PRIMARY KEY (store_id, kind);
ALTER TABLE public.expenses ADD CONSTRAINT expenses_pkey PRIMARY KEY (id);
ALTER TABLE public.gl_accounts ADD CONSTRAINT gl_accounts_pkey PRIMARY KEY (store_id, code);
ALTER TABLE public.grn_drafts ADD CONSTRAINT grn_drafts_pkey PRIMARY KEY (id);
ALTER TABLE public.grn_items ADD CONSTRAINT grn_items_pkey PRIMARY KEY (id);
ALTER TABLE public.grns ADD CONSTRAINT grns_pkey PRIMARY KEY (id);
ALTER TABLE public.invoice_payment_allocations ADD CONSTRAINT invoice_payment_allocations_pkey PRIMARY KEY (id);
ALTER TABLE public.journal_entries ADD CONSTRAINT journal_entries_pkey PRIMARY KEY (id);
ALTER TABLE public.journal_lines ADD CONSTRAINT journal_lines_pkey PRIMARY KEY (id);
ALTER TABLE public.owner_drawings ADD CONSTRAINT owner_drawings_pkey PRIMARY KEY (id);
ALTER TABLE public.payment_types ADD CONSTRAINT payment_types_pkey PRIMARY KEY (id);
ALTER TABLE public.payroll_allowance_types ADD CONSTRAINT payroll_allowance_types_pkey PRIMARY KEY (id);
ALTER TABLE public.payroll_lines ADD CONSTRAINT payroll_lines_pkey PRIMARY KEY (id);
ALTER TABLE public.payroll_runs ADD CONSTRAINT payroll_runs_pkey PRIMARY KEY (id);
ALTER TABLE public.price_history ADD CONSTRAINT price_history_pkey PRIMARY KEY (id);
ALTER TABLE public.product_bin_locations ADD CONSTRAINT product_bin_locations_pkey PRIMARY KEY (product_id);
ALTER TABLE public.products ADD CONSTRAINT products_pkey PRIMARY KEY (id);
ALTER TABLE public.profiles ADD CONSTRAINT profiles_pkey PRIMARY KEY (id);
ALTER TABLE public.rate_history ADD CONSTRAINT rate_history_pkey PRIMARY KEY (id);
ALTER TABLE public.refunds ADD CONSTRAINT refunds_pkey PRIMARY KEY (id);
ALTER TABLE public.register_device_claims ADD CONSTRAINT register_device_claims_pkey PRIMARY KEY (store_id, register_id, device_id);
ALTER TABLE public.register_heartbeats ADD CONSTRAINT register_heartbeats_pkey PRIMARY KEY (store_id, register_id);
ALTER TABLE public.sale_items ADD CONSTRAINT sale_items_pkey PRIMARY KEY (id);
ALTER TABLE public.sale_number_reservations ADD CONSTRAINT sale_number_reservations_pkey PRIMARY KEY (number);
ALTER TABLE public.sale_payments ADD CONSTRAINT sale_payments_pkey PRIMARY KEY (id);
ALTER TABLE public.sales ADD CONSTRAINT sales_pkey PRIMARY KEY (id);
ALTER TABLE public.sales_documents ADD CONSTRAINT sales_documents_pkey PRIMARY KEY (id);
ALTER TABLE public.settings ADD CONSTRAINT settings_pkey PRIMARY KEY (id);
ALTER TABLE public.shift_cash_movements ADD CONSTRAINT shift_cash_movements_pkey PRIMARY KEY (id);
ALTER TABLE public.staff_pay_profiles ADD CONSTRAINT staff_pay_profiles_pkey PRIMARY KEY (store_id, user_id);
ALTER TABLE public.staff_pins ADD CONSTRAINT staff_pins_pkey PRIMARY KEY (user_id);
ALTER TABLE public.stock_movements ADD CONSTRAINT stock_movements_pkey PRIMARY KEY (id);
ALTER TABLE public.stock_transfers ADD CONSTRAINT stock_transfers_pkey PRIMARY KEY (id);
ALTER TABLE public.stocktake_items ADD CONSTRAINT stocktake_items_pkey PRIMARY KEY (stocktake_id, product_id);
ALTER TABLE public.stocktakes ADD CONSTRAINT stocktakes_pkey PRIMARY KEY (id);
ALTER TABLE public.store_memberships ADD CONSTRAINT store_memberships_pkey PRIMARY KEY (user_id);
ALTER TABLE public.stores ADD CONSTRAINT stores_pkey PRIMARY KEY (id);
ALTER TABLE public.subscription_payments ADD CONSTRAINT subscription_payments_pkey PRIMARY KEY (id);
ALTER TABLE public.supplier_payments ADD CONSTRAINT supplier_payments_pkey PRIMARY KEY (id);
ALTER TABLE public.supplier_returns ADD CONSTRAINT supplier_returns_pkey PRIMARY KEY (id);
ALTER TABLE public.suppliers ADD CONSTRAINT suppliers_pkey PRIMARY KEY (id);
ALTER TABLE public.system_errors ADD CONSTRAINT system_errors_pkey PRIMARY KEY (id);
ALTER TABLE public.time_clock ADD CONSTRAINT time_clock_pkey PRIMARY KEY (id);
ALTER TABLE public.user_permissions ADD CONSTRAINT user_permissions_pkey PRIMARY KEY (user_id, permission);
ALTER TABLE public.user_roles ADD CONSTRAINT user_roles_pkey PRIMARY KEY (id);
ALTER TABLE public.zimra_config ADD CONSTRAINT zimra_config_pkey PRIMARY KEY (store_id);
ALTER TABLE public.zimra_fiscal_days ADD CONSTRAINT zimra_fiscal_days_pkey PRIMARY KEY (id);
ALTER TABLE public.zimra_receipts ADD CONSTRAINT zimra_receipts_pkey PRIMARY KEY (id);
ALTER TABLE public.zimra_secrets ADD CONSTRAINT zimra_secrets_pkey PRIMARY KEY (store_id);
ALTER TABLE public.asset_depreciation ADD CONSTRAINT asset_depreciation_rate_check CHECK (((rate > (0)::numeric) AND (rate <= (100)::numeric)));
ALTER TABLE public.cashier_audit_trails ADD CONSTRAINT cashier_audit_trails_action_check CHECK ((action = ANY (ARRAY['VOID_ITEM'::text, 'PRICE_OVERRIDE'::text, 'NO_SALE_DRAWER_OPEN'::text, 'REFUND'::text, 'SHIFT_OPEN'::text, 'SHIFT_CLOSE'::text])));
ALTER TABLE public.currency_confirmations ADD CONSTRAINT currency_confirmations_rand_rate_check CHECK ((rand_rate > (0)::numeric));
ALTER TABLE public.customer_adjustments ADD CONSTRAINT customer_adjustments_amount_check CHECK ((amount > (0)::numeric));
ALTER TABLE public.customer_adjustments ADD CONSTRAINT customer_adjustments_kind_check CHECK ((kind = ANY (ARRAY['charge'::text, 'credit'::text, 'interest'::text])));
ALTER TABLE public.expenses ADD CONSTRAINT expenses_amount_check CHECK ((amount > (0)::numeric));
ALTER TABLE public.gl_accounts ADD CONSTRAINT gl_accounts_type_check CHECK ((type = ANY (ARRAY['asset'::text, 'liability'::text, 'equity'::text, 'income'::text, 'expense'::text])));
ALTER TABLE public.invoice_payment_allocations ADD CONSTRAINT invoice_payment_allocations_amount_check CHECK ((amount > (0)::numeric));
ALTER TABLE public.journal_lines ADD CONSTRAINT journal_lines_credit_check CHECK ((credit >= (0)::numeric));
ALTER TABLE public.journal_lines ADD CONSTRAINT journal_lines_debit_check CHECK ((debit >= (0)::numeric));
ALTER TABLE public.owner_drawings ADD CONSTRAINT owner_drawings_kind_check CHECK ((kind = ANY (ARRAY['cash'::text, 'goods'::text])));
ALTER TABLE public.payroll_allowance_types ADD CONSTRAINT payroll_allowance_types_name_check CHECK (((length(TRIM(BOTH FROM name)) >= 1) AND (length(TRIM(BOTH FROM name)) <= 80)));
ALTER TABLE public.payroll_allowance_types ADD CONSTRAINT payroll_allowance_types_default_amount_check CHECK ((default_amount >= (0)::numeric));
ALTER TABLE public.payroll_runs ADD CONSTRAINT payroll_runs_status_check CHECK ((status = ANY (ARRAY['draft'::text, 'finalized'::text])));
ALTER TABLE public.register_heartbeats ADD CONSTRAINT register_heartbeats_offline_queue_count_check CHECK ((offline_queue_count >= 0));
ALTER TABLE public.register_heartbeats ADD CONSTRAINT register_heartbeats_register_id_check CHECK ((register_id = ANY (ARRAY['REG-01'::text, 'REG-02'::text, 'REG-03'::text, 'REG-04'::text, 'REG-05'::text])));
ALTER TABLE public.sale_payments ADD CONSTRAINT sale_payments_reference_len CHECK (((reference IS NULL) OR (length(reference) <= 80))) NOT VALID;
ALTER TABLE public.sale_payments ADD CONSTRAINT sale_payments_currency_check CHECK ((currency = ANY (ARRAY['USD'::text, 'ZiG'::text, 'ZAR'::text])));
ALTER TABLE public.sales ADD CONSTRAINT sales_status_check CHECK ((status = ANY (ARRAY['completed'::text, 'partially_refunded'::text, 'refunded'::text])));
ALTER TABLE public.sales ADD CONSTRAINT sales_currency_check CHECK ((currency = ANY (ARRAY['USD'::text, 'ZiG'::text, 'ZAR'::text])));
ALTER TABLE public.sales_documents ADD CONSTRAINT sales_documents_status_check CHECK ((status = ANY (ARRAY['draft'::text, 'issued'::text, 'converted'::text, 'cancelled'::text])));
ALTER TABLE public.sales_documents ADD CONSTRAINT sales_documents_currency_check CHECK ((currency = ANY (ARRAY['USD'::text, 'ZiG'::text, 'ZAR'::text])));
ALTER TABLE public.sales_documents ADD CONSTRAINT sales_documents_kind_check CHECK ((kind = ANY (ARRAY['quotation'::text, 'invoice'::text, 'credit_note'::text])));
ALTER TABLE public.settings ADD CONSTRAINT settings_bad_debt_provision_rate_check CHECK (((bad_debt_provision_rate >= (0)::numeric) AND (bad_debt_provision_rate <= (100)::numeric)));
ALTER TABLE public.settings ADD CONSTRAINT settings_provision_after_days_check CHECK ((provision_after_days >= 0));
ALTER TABLE public.settings ADD CONSTRAINT settings_interest_after_days_check CHECK ((interest_after_days >= 0));
ALTER TABLE public.settings ADD CONSTRAINT settings_vat_rate_range CHECK (((vat_rate >= (0)::numeric) AND (vat_rate <= (100)::numeric))) NOT VALID;
ALTER TABLE public.settings ADD CONSTRAINT settings_debtor_interest_rate_check CHECK ((debtor_interest_rate >= (0)::numeric));
ALTER TABLE public.staff_pay_profiles ADD CONSTRAINT staff_pay_profiles_basic_salary_check CHECK ((basic_salary >= (0)::numeric));
ALTER TABLE public.staff_pay_profiles ADD CONSTRAINT staff_pay_profiles_allowances_check CHECK ((allowances >= (0)::numeric));
ALTER TABLE public.stock_movements ADD CONSTRAINT stock_movements_type_check CHECK ((type = ANY (ARRAY['opening'::text, 'sale'::text, 'purchase'::text, 'adjustment'::text, 'damaged'::text, 'expired'::text, 'return'::text, 'refund'::text, 'transfer_out'::text, 'transfer_in'::text, 'supplier_return'::text, 'stocktake'::text, 'drawing'::text])));
ALTER TABLE public.stocktakes ADD CONSTRAINT stocktakes_status_check CHECK ((status = ANY (ARRAY['counting'::text, 'completed'::text, 'cancelled'::text])));
ALTER TABLE public.subscription_payments ADD CONSTRAINT subscription_payments_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'approved'::text, 'rejected'::text])));
ALTER TABLE public.subscription_payments ADD CONSTRAINT subscription_payments_months_check CHECK (((months >= 1) AND (months <= 24)));
ALTER TABLE public.subscription_payments ADD CONSTRAINT subscription_payments_amount_check CHECK ((amount > (0)::numeric));
ALTER TABLE public.system_errors ADD CONSTRAINT system_errors_category_check CHECK ((category = ANY (ARRAY['hardware'::text, 'sync'::text, 'runtime'::text])));
ALTER TABLE public.user_permissions ADD CONSTRAINT user_permissions_permission_check CHECK ((permission = ANY (ARRAY['give_discount'::text, 'refund'::text, 'manage_stock'::text, 'post_expense'::text, 'view_reports'::text, 'override_price'::text, 'module_dashboard'::text, 'module_inventory'::text, 'module_stock'::text, 'module_suppliers'::text, 'module_sales'::text, 'module_documents'::text, 'module_customers'::text, 'module_staff'::text, 'module_shifts'::text, 'module_expenses'::text, 'module_accounting'::text, 'module_settings'::text, 'report_pl'::text, 'report_expenses'::text, 'report_daily'::text, 'report_product'::text, 'report_category'::text, 'report_cashier'::text, 'report_payment'::text, 'report_stock'::text, 'report_low'::text, 'report_movers'::text, 'report_cashier_items'::text, 'report_movement'::text])));
ALTER TABLE public.zimra_config ADD CONSTRAINT zimra_config_environment_check CHECK ((environment = ANY (ARRAY['test'::text, 'production'::text])));
ALTER TABLE public.zimra_fiscal_days ADD CONSTRAINT zimra_fiscal_days_status_check CHECK ((status = ANY (ARRAY['open'::text, 'closed'::text])));
ALTER TABLE public.zimra_receipts ADD CONSTRAINT zimra_receipts_status_check CHECK ((status = ANY (ARRAY['awaiting_device'::text, 'queued'::text, 'submitted'::text, 'failed'::text])));
ALTER TABLE public.zimra_receipts ADD CONSTRAINT zimra_receipts_receipt_type_check CHECK ((receipt_type = ANY (ARRAY['FiscalInvoice'::text, 'CreditNote'::text])));
-- FUNCTIONS
CREATE OR REPLACE FUNCTION public.add_staff_takings_defaults()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  INSERT INTO public.gl_accounts(store_id,code,name,type,system) VALUES(NEW.id,'1160','Staff takings (staff debtors)','asset',true),(NEW.id,'2300','Bottle deposits held','liability',true),(NEW.id,'4350','Unclaimed bottle deposits','income',true) ON CONFLICT DO NOTHING;
  RETURN NEW;
END $function$
;
CREATE OR REPLACE FUNCTION public.adjust_customer_balance(p_customer uuid, p_kind text, p_amount numeric, p_note text DEFAULT ''::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE v_id UUID; v_store uuid := public.current_store_id();
BEGIN
  IF v_store IS NULL OR NOT public.can_adjust_customer_balance() THEN
    RAISE EXCEPTION 'You do not have permission to adjust customer balances';
  END IF;
  IF p_kind NOT IN ('charge', 'credit') THEN RAISE EXCEPTION 'Adjustment must be a charge or a credit'; END IF;
  IF p_amount IS NULL OR p_amount <= 0 THEN RAISE EXCEPTION 'Amount must be greater than zero'; END IF;
  IF NOT EXISTS (SELECT 1 FROM public.customers WHERE id = p_customer AND store_id = v_store) THEN
    RAISE EXCEPTION 'Customer not found';
  END IF;
  INSERT INTO public.customer_adjustments (customer_id, kind, amount, note, created_by, store_id)
  VALUES (p_customer, p_kind, p_amount, COALESCE(p_note, ''), auth.uid(), v_store)
  RETURNING id INTO v_id;
  RETURN v_id;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.adjust_stock(p_product uuid, p_qty numeric, p_type text, p_note text)
 RETURNS numeric
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE result numeric; BEGIN IF NOT public.can_manage_stock(auth.uid()) THEN RAISE EXCEPTION 'Not authorised'; END IF; IF p_type NOT IN ('opening','purchase','adjustment','damaged','expired','return') OR p_qty IS NULL OR p_qty::text IN ('NaN','Infinity','-Infinity') THEN RAISE EXCEPTION 'Invalid stock adjustment'; END IF; UPDATE public.products SET stock=stock+p_qty WHERE id=p_product AND store_id=public.current_store_id() RETURNING stock INTO result; IF NOT FOUND THEN RAISE EXCEPTION 'Product not found'; END IF; INSERT INTO public.stock_movements(product_id,type,quantity,balance_after,note,user_id) VALUES(p_product,p_type,p_qty,result,p_note,auth.uid()); RETURN result; END $function$
;
CREATE OR REPLACE FUNCTION public.apply_reserved_sale_number()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE v_n bigint;
BEGIN
  IF NEW.client_ref ~ '^RSV-[0-9]{1,15}-' THEN
    v_n := substring(NEW.client_ref from '^RSV-([0-9]+)-')::bigint;
    UPDATE sale_number_reservations SET used_at = now()
      WHERE number = v_n AND store_id = NEW.store_id AND user_id = NEW.cashier_id AND used_at IS NULL;
    IF FOUND THEN NEW.sale_number := 'TXN-' || v_n; END IF;
  END IF;
  RETURN NEW;
END $function$
;
CREATE OR REPLACE FUNCTION public.asset_depreciation_amount(p_cost numeric, p_acc numeric, p_rate numeric, p_start date, p_year integer, p_asof date)
 RETURNS numeric
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO 'public'
AS $function$
 SELECT CASE WHEN p_start IS NULL OR p_year < 1 OR p_year > 9998 OR p_asof IS NULL THEN 0::numeric ELSE
 round(greatest(0, least(p_cost-p_acc, p_cost*p_rate/100 *
 greatest(0, least(make_date(p_year,12,31),p_asof)-greatest(make_date(p_year,1,1),p_start)+1)::numeric /
 (make_date(p_year+1,1,1)-make_date(p_year,1,1)))),2) END
$function$
;
CREATE OR REPLACE FUNCTION public.asset_month_depreciation(p_cost numeric, p_acc numeric, p_rate numeric, p_start date, p_month date, p_asof date)
 RETURNS numeric
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO 'public'
AS $function$
 SELECT CASE WHEN p_start IS NULL OR p_month IS NULL OR p_asof IS NULL THEN 0::numeric ELSE
 round(greatest(0, least(p_cost-p_acc, p_cost*p_rate/1200 *
  greatest(0, least((date_trunc('month',p_month)+interval '1 month -1 day')::date, p_asof) - greatest(date_trunc('month',p_month)::date, p_start) + 1)::numeric /
  extract(day FROM date_trunc('month',p_month)+interval '1 month -1 day'))),2) END
$function$
;
CREATE OR REPLACE FUNCTION public.assign_register(p_register_id text, p_device_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE s uuid := public.current_store_id(); cur record; mine record; BEGIN
 IF s IS NULL OR NOT public.is_staff(auth.uid()) THEN RAISE EXCEPTION 'Staff permission required'; END IF;
 IF p_register_id NOT IN ('REG-01','REG-02','REG-03','REG-04','REG-05') THEN RAISE EXCEPTION 'Invalid register'; END IF;
 SELECT * INTO cur FROM public.register_heartbeats WHERE store_id=s AND register_id=p_register_id FOR UPDATE;
 IF FOUND AND cur.device_id<>p_device_id AND public.register_in_use(s,p_register_id) THEN
  RAISE EXCEPTION '% has an open shift on another device. Close that shift first.', p_register_id;
 END IF;
 SELECT * INTO mine FROM public.register_heartbeats WHERE store_id=s AND device_id=p_device_id AND register_id<>p_register_id FOR UPDATE;
 IF FOUND THEN
  IF public.register_in_use(s,mine.register_id) THEN RAISE EXCEPTION 'Close the open shift on % before switching register', mine.register_id; END IF;
  DELETE FROM public.register_heartbeats WHERE store_id=s AND register_id=mine.register_id;
 END IF;
 INSERT INTO public.register_heartbeats(store_id,register_id,device_id,assigned_by) VALUES(s,p_register_id,p_device_id,auth.uid())
  ON CONFLICT(store_id,register_id) DO UPDATE SET device_id=EXCLUDED.device_id, assigned_by=EXCLUDED.assigned_by, last_seen=now(), offline_queue_count=0;
 INSERT INTO public.register_device_claims(store_id,register_id,device_id,claimed_by) VALUES(s,p_register_id,p_device_id,auth.uid()) ON CONFLICT DO NOTHING;
END $function$
;
CREATE OR REPLACE FUNCTION public.assign_store_ownership()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE expected uuid;
BEGIN
 IF TG_OP='UPDATE' AND NEW.store_id IS DISTINCT FROM OLD.store_id THEN RAISE EXCEPTION 'Store ownership cannot be changed'; END IF;
 -- Trusted trial-store provisioning (create_trial_store, service role only): derived rows inherit the new store.
 IF TG_OP='INSERT' AND auth.uid() IS NULL AND NEW.store_id IS NULL AND coalesce(current_setting('app.provisioning_store',true),'')<>'' THEN
  NEW.store_id := current_setting('app.provisioning_store',true)::uuid; RETURN NEW;
 END IF;
 IF TG_OP='INSERT' AND current_setting('app.provisioning_user',true) IS NOT NULL AND current_setting('app.provisioning_user',true)<>'' AND NEW.store_id IS NOT NULL THEN RETURN NEW; END IF;
 expected := public.current_store_id();
 IF auth.uid() IS NOT NULL THEN
  IF expected IS NULL THEN RAISE EXCEPTION 'No active store membership'; END IF;
  IF NEW.store_id IS NULL THEN NEW.store_id:=expected; END IF;
  IF NEW.store_id IS DISTINCT FROM expected THEN RAISE EXCEPTION 'This record belongs to another store'; END IF;
 END IF;
 IF NEW.store_id IS NULL THEN RAISE EXCEPTION 'Store ownership is required'; END IF;
 RETURN NEW;
END $function$
;
CREATE OR REPLACE FUNCTION public.auto_close_daily_settlements(p_day date DEFAULT (((now() AT TIME ZONE 'Africa/Harare'::text))::date - 1))
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  st record; n integer := 0; v_start timestamptz; v_end timestamptz;
  v_cash text; v_cash_types int; v_shift_cash numeric; v_shifts int; v_zig numeric; v_zar numeric;
  v_lines jsonb; v_owed numeric; v_over numeric; v_note text;
BEGIN
  v_start := p_day::timestamp AT TIME ZONE 'Africa/Harare';
  v_end := (p_day + 1)::timestamp AT TIME ZONE 'Africa/Harare';
  FOR st IN
    SELECT s.id FROM public.stores s
    WHERE EXISTS (SELECT 1 FROM public.sales x WHERE x.store_id = s.id AND x.created_at >= v_start AND x.created_at < v_end)
      AND EXISTS (SELECT 1 FROM public.store_memberships m WHERE m.store_id = s.id)
      AND NOT EXISTS (SELECT 1 FROM public.daily_settlements d WHERE d.store_id = s.id AND d.day = p_day)
  LOOP
    SELECT code INTO v_cash FROM public.payment_types WHERE store_id = st.id AND is_cash ORDER BY sort_order LIMIT 1;
    v_cash := coalesce(v_cash, 'cash');
    SELECT count(*) INTO v_cash_types FROM public.payment_types WHERE store_id = st.id AND is_cash;
    SELECT coalesce(nullif(zig_rate,0),1), coalesce(nullif(rand_rate,0),1) INTO v_zig, v_zar FROM public.settings WHERE store_id = st.id;
    v_zig := coalesce(v_zig,1); v_zar := coalesce(v_zar,1);
    SELECT count(*), sum((coalesce(actual_cash_usd,0)-coalesce(opening_float_usd,0))
             + (coalesce(actual_cash_zig,0)-coalesce(opening_float_zig,0))/v_zig
             + (coalesce(actual_cash_zar,0)-coalesce(opening_float_zar,0))/v_zar)
      INTO v_shifts, v_shift_cash
      FROM public.cashier_shifts WHERE store_id = st.id AND status = 'closed' AND closed_at >= v_start AND closed_at < v_end;

    WITH sale_rows AS (
      SELECT sp.method, sum(sp.amount / coalesce(nullif(sp.exchange_rate,0),1)) AS usd
      FROM public.sale_payments sp JOIN public.sales s ON s.id = sp.sale_id
      WHERE s.store_id = st.id AND s.created_at >= v_start AND s.created_at < v_end
        AND s.status IN ('completed','refunded','partially_refunded')
      GROUP BY sp.method
      UNION ALL
      SELECT v_cash, -sum(coalesce(s.change_given,0)) FROM public.sales s
      WHERE s.store_id = st.id AND s.created_at >= v_start AND s.created_at < v_end
        AND s.status IN ('completed','refunded','partially_refunded')
    ), parts AS (
      SELECT method, usd AS sales, 0::numeric AS rep, 0::numeric AS ref, 0::numeric AS mov FROM sale_rows
      UNION ALL SELECT method, 0, amount, 0, 0 FROM public.customer_payments WHERE store_id = st.id AND created_at >= v_start AND created_at < v_end
      UNION ALL SELECT method, 0, 0, amount, 0 FROM public.refunds WHERE store_id = st.id AND created_at >= v_start AND created_at < v_end
      UNION ALL SELECT v_cash, 0, 0, 0, (CASE WHEN type = 'paid_in' THEN 1 ELSE -1 END) * amount /
          (CASE WHEN currency IN ('ZiG','ZIG') THEN v_zig WHEN currency = 'ZAR' THEN v_zar ELSE 1 END)
        FROM public.shift_cash_movements WHERE store_id = st.id AND created_at >= v_start AND created_at < v_end
          AND NOT (type = 'paid_in' AND coalesce(reason,'') LIKE 'Debt payment from%')
    ), rows AS (
      SELECT p.method, coalesce(pt.name, p.method) AS label,
        CASE WHEN pt.is_account THEN 'account' WHEN pt.is_cash OR (pt.code IS NULL AND p.method = 'cash') THEN 'cash' ELSE 'other' END AS grp,
        round(sum(p.sales + p.rep - p.ref + p.mov), 2) AS expected
      FROM parts p LEFT JOIN public.payment_types pt ON pt.store_id = st.id AND pt.code = p.method
      GROUP BY p.method, pt.name, pt.is_account, pt.is_cash, pt.code
    ), counted AS (
      SELECT *, CASE WHEN grp = 'cash' AND v_cash_types = 1 AND v_shifts > 0 THEN round(v_shift_cash, 2) ELSE expected END AS cnt FROM rows
    )
    SELECT coalesce(jsonb_agg(jsonb_build_object('method', method, 'label', label, 'group', grp, 'expected', expected,
             'counted', cnt, 'difference', round(cnt - expected, 2)) ORDER BY grp, label), '[]'::jsonb),
           coalesce(sum(cnt - expected), 0)
      INTO v_lines, v_over FROM counted;

    SELECT round(coalesce(sum(public.customer_balance(c.id)), 0), 2) INTO v_owed FROM public.customers c WHERE c.store_id = st.id AND c.active;
    v_lines := v_lines || jsonb_build_array(jsonb_build_object('method', '_owed', 'label', 'Total owed by customers', 'group', 'owed', 'expected', v_owed, 'counted', v_owed, 'difference', 0));
    v_note := format('Auto-settled at midnight. Cash counted from %s closed shift(s); card and mobile at till figures. Over/short: %s US$%s. Customers owed US$%s at close.',
      coalesce(v_shifts,0), CASE WHEN v_over < 0 THEN 'short' WHEN v_over > 0 THEN 'over' ELSE 'balanced' END, to_char(abs(round(v_over,2)), 'FM999999990.00'), to_char(v_owed, 'FM999999990.00'));

    INSERT INTO public.daily_settlements (store_id, day, lines, notes, settled_by, settled_at, auto)
    VALUES (st.id, p_day, v_lines, v_note, (SELECT m.user_id FROM public.store_memberships m WHERE m.store_id = st.id ORDER BY m.created_at LIMIT 1), now(), true)
    ON CONFLICT (store_id, day) DO NOTHING;
    n := n + 1;
  END LOOP;
  RETURN n;
END $function$
;
CREATE OR REPLACE FUNCTION public.can_adjust_customer_balance()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM public.user_roles
    WHERE user_id = auth.uid() AND role IN ('admin', 'owner', 'manager', 'accountant')
  )
$function$
;
CREATE OR REPLACE FUNCTION public.can_manage_payment_types(_user_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ SELECT public.can_manage_staff(_user_id) $function$
;
CREATE OR REPLACE FUNCTION public.can_manage_staff(_user_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select public.is_staff(_user_id) and exists (select 1 from user_roles where user_id=_user_id and role in ('admin','owner','manager'))
$function$
;
CREATE OR REPLACE FUNCTION public.can_manage_stock(_user_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ select public.has_permission(_user_id, 'manage_stock') $function$
;
CREATE OR REPLACE FUNCTION public.can_manage_store_member(p_target uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
 SELECT public.can_manage_staff(auth.uid()) AND EXISTS(
  SELECT 1 FROM public.store_memberships caller JOIN public.store_memberships target ON target.store_id=caller.store_id
  WHERE caller.user_id=auth.uid() AND target.user_id=p_target
 );
$function$
;
CREATE OR REPLACE FUNCTION public.can_post_expense(_user_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ select public.has_permission(_user_id, 'post_expense') $function$
;
CREATE OR REPLACE FUNCTION public.can_refund(_user_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ SELECT CASE WHEN auth.uid() IS NOT NULL AND _user_id = auth.uid() THEN public.has_permission(auth.uid(), 'refund') ELSE false END $function$
;
CREATE OR REPLACE FUNCTION public.can_set_pay_for(p_target uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT public.can_manage_store_member(p_target) AND (p_target <> auth.uid() OR public.has_role(auth.uid(),'owner'::app_role));
$function$
;
CREATE OR REPLACE FUNCTION public.can_view_accounts(_user_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ SELECT CASE WHEN auth.uid() IS NOT NULL AND _user_id = auth.uid() THEN public.is_staff(auth.uid()) AND EXISTS (SELECT 1 FROM public.user_roles WHERE user_id = auth.uid() AND role IN ('admin','owner','manager','accountant')) ELSE false END $function$
;
CREATE OR REPLACE FUNCTION public.cancel_sales_document(p_document uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ BEGIN IF NOT public.is_staff(auth.uid()) THEN RAISE EXCEPTION 'Not authorised'; END IF; UPDATE public.sales_documents SET status='cancelled',updated_at=now() WHERE id=p_document AND store_id=public.current_store_id() AND status='draft' AND sale_id IS NULL; IF NOT FOUND THEN RAISE EXCEPTION 'Only draft documents can be cancelled'; END IF; END $function$
;
CREATE OR REPLACE FUNCTION public.check_payment_method_known()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ BEGIN IF NOT EXISTS(SELECT 1 FROM public.payment_types WHERE code=NEW.method AND store_id=NEW.store_id) THEN RAISE EXCEPTION 'Unknown payment type for this shop'; END IF; RETURN NEW; END $function$
;
CREATE OR REPLACE FUNCTION public.check_staff_pin(p_username text, p_pin text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$ DECLARE r record; BEGIN SELECT sp.*,p.active INTO r FROM public.staff_pins sp JOIN public.profiles p ON p.id=sp.user_id JOIN public.store_memberships m ON m.user_id=p.id AND m.store_id=sp.store_id WHERE p.username=lower(trim(p_username)) AND p.store_id=sp.store_id FOR UPDATE OF sp; IF NOT FOUND OR NOT r.active THEN RETURN NULL; END IF; IF r.locked_until>now() THEN RETURN NULL; END IF; IF r.pin_hash=crypt(p_pin,r.pin_hash) THEN UPDATE public.staff_pins SET failed_attempts=0,locked_until=NULL WHERE user_id=r.user_id; RETURN r.user_id; END IF; UPDATE public.staff_pins SET failed_attempts=CASE WHEN failed_attempts+1>=5 THEN 0 ELSE failed_attempts+1 END,locked_until=CASE WHEN failed_attempts+1>=5 THEN now()+interval '5 minutes' ELSE locked_until END WHERE user_id=r.user_id; INSERT INTO public.activity_log(user_id,action,store_id) VALUES(r.user_id,'pin_failed',r.store_id); RETURN NULL; END $function$
;
CREATE OR REPLACE FUNCTION public.check_store_references()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE edge record; ref_value text; ref_store uuid; row_data jsonb:=to_jsonb(NEW);
BEGIN
 FOR edge IN SELECT * FROM (VALUES
 ('products','category_id','categories','id'),('categories','parent_id','categories','id'),
 ('branch_stock','branch_id','branches','id'),('branch_stock','product_id','products','id'),
 ('stock_movements','product_id','products','id'),('stock_movements','branch_id','branches','id'),
 ('stock_transfers','from_branch','branches','id'),('stock_transfers','to_branch','branches','id'),
 ('sales','customer_id','customers','id'),('sales','shift_id','cashier_shifts','id'),
 ('sale_items','sale_id','sales','id'),('sale_items','product_id','products','id'),('sale_payments','sale_id','sales','id'),
 ('refunds','sale_id','sales','id'),('refunds','shift_id','cashier_shifts','id'),
 ('grns','supplier_id','suppliers','id'),('grn_items','grn_id','grns','id'),('grn_items','product_id','products','id'),
 ('supplier_payments','supplier_id','suppliers','id'),('supplier_returns','supplier_id','suppliers','id'),
 ('customer_payments','customer_id','customers','id'),('customer_payments','shift_id','cashier_shifts','id'),
 ('customer_adjustments','customer_id','customers','id'),('shift_cash_movements','shift_id','cashier_shifts','id'),
 ('stocktakes','category_id','categories','id'),('stocktake_items','stocktake_id','stocktakes','id'),('stocktake_items','product_id','products','id'),
 ('price_history','product_id','products','id'),('journal_lines','entry_id','journal_entries','id'),('journal_lines','account_code','gl_accounts','code'),
 ('user_roles','user_id','profiles','id'),('user_permissions','user_id','profiles','id'),('staff_pins','user_id','profiles','id')
 ) AS refs(child,col,parent,parent_key) WHERE child=TG_TABLE_NAME LOOP
  ref_value:=row_data->>edge.col;
  IF ref_value IS NOT NULL THEN
   EXECUTE format('SELECT store_id FROM public.%I WHERE %I::text=$1 AND store_id=$2',edge.parent,edge.parent_key) INTO ref_store USING ref_value,NEW.store_id;
   IF ref_store IS DISTINCT FROM NEW.store_id THEN RAISE EXCEPTION 'Referenced record does not belong to this store'; END IF;
  END IF;
 END LOOP;
 RETURN NEW;
END $function$
;
CREATE OR REPLACE FUNCTION public.clear_changed_rand_confirmation()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ BEGIN IF NEW.rand_rate IS DISTINCT FROM OLD.rand_rate THEN DELETE FROM public.currency_confirmations WHERE store_id=NEW.store_id; END IF; RETURN NEW; END $function$
;
CREATE OR REPLACE FUNCTION public.clock_in()
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE v uuid;
BEGIN
  IF NOT public.is_staff(auth.uid()) THEN RAISE EXCEPTION 'Not allowed'; END IF;
  IF EXISTS (SELECT 1 FROM time_clock WHERE user_id = auth.uid() AND clock_out IS NULL) THEN RAISE EXCEPTION 'You are already clocked in'; END IF;
  INSERT INTO time_clock(user_id) VALUES (auth.uid()) RETURNING id INTO v;
  INSERT INTO activity_log(user_id, action) VALUES (auth.uid(), 'clock_in');
  RETURN v;
END $function$
;
CREATE OR REPLACE FUNCTION public.clock_out()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  UPDATE time_clock SET clock_out = now() WHERE user_id = auth.uid() AND clock_out IS NULL;
  IF NOT FOUND THEN RAISE EXCEPTION 'You are not clocked in'; END IF;
  INSERT INTO activity_log(user_id, action) VALUES (auth.uid(), 'clock_out');
END $function$
;
CREATE OR REPLACE FUNCTION public.close_offline_shift(p_id uuid, p_closed_at timestamp with time zone, p_actual_usd numeric, p_actual_zig numeric, p_actual_zar numeric, p_notes text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE s record; result jsonb;
BEGIN
  IF NOT public.is_staff(auth.uid()) OR public.current_store_id() IS NULL THEN RAISE EXCEPTION 'Not authorised'; END IF;
  IF p_actual_usd IS NULL OR p_actual_zig IS NULL OR p_actual_zar IS NULL OR least(p_actual_usd,p_actual_zig,p_actual_zar) < 0 THEN RAISE EXCEPTION 'Count all three currencies (zero if none)'; END IF;
  SELECT * INTO s FROM public.cashier_shifts WHERE id = p_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Shift not found'; END IF;
  IF s.cashier_id <> auth.uid() OR s.store_id IS DISTINCT FROM public.current_store_id() THEN RAISE EXCEPTION 'Shift belongs to someone else'; END IF;
  IF s.status <> 'open' THEN RETURN s.id; END IF; -- already closed: retry is harmless
  UPDATE public.cashier_shifts SET status = 'closed',
    closed_at = least(greatest(coalesce(p_closed_at, now()), s.opened_at), now())
  WHERE id = s.id;
  result := public.shift_summary(s.id);
  UPDATE public.cashier_shifts SET actual_cash_usd=p_actual_usd, actual_cash_zig=p_actual_zig, actual_cash_zar=p_actual_zar,
    expected_cash_usd=(result->>'expected_usd')::numeric, expected_cash_zig=(result->>'expected_zig')::numeric, expected_cash_zar=(result->>'expected_zar')::numeric,
    variance_usd=p_actual_usd-(result->>'expected_usd')::numeric, variance_zig=p_actual_zig-(result->>'expected_zig')::numeric, variance_zar=p_actual_zar-(result->>'expected_zar')::numeric,
    notes=nullif(trim(p_notes),'')
  WHERE id = s.id;
  RETURN s.id;
END $function$
;
CREATE OR REPLACE FUNCTION public.close_shift(p_actual_usd numeric, p_actual_zig numeric, p_notes text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ BEGIN IF EXISTS(SELECT 1 FROM public.cashier_shifts WHERE cashier_id=auth.uid() AND status='open' AND (opening_float_zar<>0 OR EXISTS(SELECT 1 FROM public.sale_payments p JOIN public.sales s ON s.id=p.sale_id WHERE s.shift_id=cashier_shifts.id AND p.currency='ZAR'))) THEN RAISE EXCEPTION 'Use the three-currency cash count to close this shift'; END IF; RETURN public.close_shift_three(p_actual_usd,p_actual_zig,0,p_notes); END $function$
;
CREATE OR REPLACE FUNCTION public.close_shift_three(p_actual_usd numeric, p_actual_zig numeric, p_actual_zar numeric, p_notes text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE s record; result jsonb; BEGIN
IF p_actual_usd IS NULL OR p_actual_zig IS NULL OR p_actual_zar IS NULL OR least(p_actual_usd,p_actual_zig,p_actual_zar)<0 THEN RAISE EXCEPTION 'Count all three currencies (zero if none)'; END IF;
SELECT * INTO s FROM public.cashier_shifts WHERE cashier_id=auth.uid() AND status='open' AND store_id=public.current_store_id() FOR UPDATE;
IF NOT FOUND THEN RAISE EXCEPTION 'No open shift'; END IF;
UPDATE public.cashier_shifts SET status='closed',closed_at=now() WHERE id=s.id;
result:=public.shift_summary(s.id);
UPDATE public.cashier_shifts SET actual_cash_usd=p_actual_usd,actual_cash_zig=p_actual_zig,actual_cash_zar=p_actual_zar,expected_cash_usd=(result->>'expected_usd')::numeric,expected_cash_zig=(result->>'expected_zig')::numeric,expected_cash_zar=(result->>'expected_zar')::numeric,variance_usd=p_actual_usd-(result->>'expected_usd')::numeric,variance_zig=p_actual_zig-(result->>'expected_zig')::numeric,variance_zar=p_actual_zar-(result->>'expected_zar')::numeric,notes=nullif(trim(p_notes),'') WHERE id=s.id; RETURN s.id; END $function$
;
CREATE OR REPLACE FUNCTION public.complete_offline_sale(p_client_ref text, p_items jsonb, p_payments jsonb, p_discount numeric, p_currency text, p_sold_at timestamp with time zone, p_shift uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_uid uuid := auth.uid(); v_rate numeric; v_rand numeric; v_shift uuid; v_opened timestamptz; v_existing record;
  v_sale_id uuid; v_sale_no text; v_sub numeric := 0; v_total numeric; v_paid numeric := 0; v_change numeric;
  it jsonb; p record; v_qty numeric; v_new numeric; v_when timestamptz; v_price numeric; v_cost numeric;
begin
  if not public.is_staff(v_uid) then raise exception 'Not authorised'; end if;
  IF p_discount IS NULL OR p_discount::text IN ('NaN','Infinity','-Infinity') OR p_discount < 0 THEN RAISE EXCEPTION 'Invalid discount'; END IF;
  IF p_discount > 0 AND NOT public.has_permission(v_uid, 'give_discount') THEN RAISE EXCEPTION 'You are not allowed to give discounts'; END IF;
  if coalesce(p_client_ref,'') = '' then raise exception 'Missing offline reference'; end if;
  PERFORM pg_advisory_xact_lock(hashtextextended(public.current_store_id()::text || ':' || auth.uid()::text || ':' || p_client_ref,0)); select id, sale_number into v_existing from sales where client_ref = p_client_ref and store_id=public.current_store_id() and cashier_id=auth.uid();
  if found then return jsonb_build_object('id', v_existing.id, 'sale_number', v_existing.sale_number, 'duplicate', true); end if;
  select id, opened_at into v_shift, v_opened from cashier_shifts where id = p_shift and cashier_id = v_uid;
  if v_shift is null then select id, opened_at into v_shift, v_opened from cashier_shifts where cashier_id = v_uid and status='open'; end if;
  if v_shift is null then raise exception 'No shift found for this offline sale'; end if;
  if jsonb_array_length(p_items) = 0 then raise exception 'Cart is empty'; end if;
  v_when := least(greatest(coalesce(p_sold_at, now()), v_opened), now());
  select zig_rate,rand_rate into v_rate,v_rand from rate_history where store_id=public.current_store_id() and effective_from <= v_when order by effective_from desc limit 1;
  if v_rate is null then select zig_rate,rand_rate into v_rate,v_rand from settings where store_id=public.current_store_id(); end if; PERFORM public.currency_rate(p_currency,v_rate,v_rand); IF EXISTS(SELECT 1 FROM jsonb_array_elements(p_payments) x WHERE public.is_account_method(x->>'method')) THEN RAISE EXCEPTION 'Account sales require online checkout'; END IF;
  create temp table if not exists _offline_lines (product_id uuid, name text, qty numeric, price numeric, cost numeric) on commit drop;
  truncate _offline_lines;
  for it in select * from jsonb_array_elements(p_items) loop
    select * into p from products where id=(it->>'product_id')::uuid and store_id=public.current_store_id() and active for update;
    if not found then raise exception 'Product not found'; end if;
    v_qty := (it->>'quantity')::numeric;
    if v_qty <= 0 then raise exception 'Invalid quantity'; end if;
    select h.selling_price, h.cost_price into v_price, v_cost from price_history h
      where h.product_id = p.id and h.effective_from <= v_when order by h.effective_from desc limit 1;
    v_price := coalesce(v_price, p.selling_price); v_cost := coalesce(v_cost, p.cost_price);
    insert into _offline_lines values (p.id, p.name, v_qty, v_price, v_cost);
    v_sub := v_sub + round(v_price * v_qty, 2);
  end loop;
  v_total := v_sub - least(greatest(coalesce(p_discount,0),0), v_sub);
  IF EXISTS(SELECT 1 FROM jsonb_array_elements(p_payments) x WHERE coalesce((x->>'amount')::numeric,0) < 0) THEN RAISE EXCEPTION 'Payment amounts cannot be negative'; END IF;
  select coalesce(sum((x->>'amount')::numeric / public.currency_rate(x->>'currency',v_rate,v_rand)),0)
    into v_paid from jsonb_array_elements(p_payments) x;
  IF round(v_paid, 2) < round(v_total, 2) THEN RAISE EXCEPTION 'Offline sale is not fully paid'; END IF;
  v_change := greatest(round(v_paid - v_total, 2), 0);
  insert into sales (cashier_id, subtotal, discount, total, currency, exchange_rate, amount_paid, change_given, shift_id, created_at, client_ref, offline, synced_at,zig_rate,rand_rate)
  values (v_uid, v_sub, v_sub - v_total, v_total, p_currency, CASE WHEN p_currency='ZAR' THEN v_rand ELSE v_rate END, round(v_paid,2), v_change, v_shift, v_when, p_client_ref, true, now(),v_rate,v_rand)
  returning id, sale_number into v_sale_id, v_sale_no;
  for p in select * from _offline_lines loop
    insert into sale_items (sale_id, product_id, name, quantity, unit_price, cost_price, line_total)
    values (v_sale_id, p.product_id, p.name, p.qty, p.price, p.cost, round(p.price*p.qty,2));
    update products set stock = stock - p.qty where id=p.product_id returning stock into v_new;
    insert into stock_movements (product_id, type, quantity, balance_after, reference, note, user_id)
    values (p.product_id, 'sale', -p.qty, v_new, v_sale_no, 'Offline sale ' || p_client_ref, v_uid);
  end loop;
  insert into sale_payments (sale_id, method, currency, amount, verified,exchange_rate)
  select v_sale_id, x->>'method', x->>'currency', (x->>'amount')::numeric, public.is_cash_method(x->>'method'),public.currency_rate(x->>'currency',v_rate,v_rand) from jsonb_array_elements(p_payments) x;
  return jsonb_build_object('id', v_sale_id, 'sale_number', v_sale_no, 'total', v_total, 'rate', CASE WHEN p_currency='ZAR' THEN v_rand ELSE v_rate END, 'underpaid', false);
end $function$
;
CREATE OR REPLACE FUNCTION public.complete_offline_sale_v2(p_client_ref text, p_items jsonb, p_payments jsonb, p_discount numeric, p_currency text, p_sold_at timestamp with time zone, p_shift uuid, p_customer uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_uid uuid := auth.uid(); v_rate numeric; v_rand numeric; v_shift uuid; v_opened timestamptz; v_existing record;
  v_sale_id uuid; v_sale_no text; v_sub numeric := 0; v_total numeric; v_paid numeric := 0; v_change numeric;
  it jsonb; p record; v_on_acc numeric := 0; v_qty numeric; v_new numeric; v_when timestamptz; v_price numeric; v_cost numeric;
begin
  if not public.is_staff(v_uid) then raise exception 'Not authorised'; end if;
  IF p_discount IS NULL OR p_discount::text IN ('NaN','Infinity','-Infinity') OR p_discount < 0 THEN RAISE EXCEPTION 'Invalid discount'; END IF;
  IF p_discount > 0 AND NOT public.has_permission(v_uid, 'give_discount') THEN RAISE EXCEPTION 'You are not allowed to give discounts'; END IF;
  if coalesce(p_client_ref,'') = '' then raise exception 'Missing offline reference'; end if;
  PERFORM pg_advisory_xact_lock(hashtextextended(public.current_store_id()::text || ':' || auth.uid()::text || ':' || p_client_ref,0)); select id, sale_number into v_existing from sales where client_ref = p_client_ref and store_id=public.current_store_id() and cashier_id=auth.uid();
  if found then return jsonb_build_object('id', v_existing.id, 'sale_number', v_existing.sale_number, 'duplicate', true); end if;
  select id, opened_at into v_shift, v_opened from cashier_shifts where id = p_shift and cashier_id = v_uid;
  if v_shift is null then select id, opened_at into v_shift, v_opened from cashier_shifts where cashier_id = v_uid and status='open'; end if;
  if v_shift is null then raise exception 'No shift found for this offline sale'; end if;
  if jsonb_array_length(p_items) = 0 then raise exception 'Cart is empty'; end if;
  v_when := least(greatest(coalesce(p_sold_at, now()), v_opened), now());
  select zig_rate,rand_rate into v_rate,v_rand from rate_history where store_id=public.current_store_id() and effective_from <= v_when order by effective_from desc limit 1;
  if v_rate is null then select zig_rate,rand_rate into v_rate,v_rand from settings where store_id=public.current_store_id(); end if; PERFORM public.currency_rate(p_currency,v_rate,v_rand);
  create temp table if not exists _offline_lines (product_id uuid, name text, qty numeric, price numeric, cost numeric) on commit drop;
  truncate _offline_lines;
  for it in select * from jsonb_array_elements(p_items) loop
    select * into p from products where id=(it->>'product_id')::uuid and store_id=public.current_store_id() and active for update;
    if not found then raise exception 'Product not found'; end if;
    v_qty := (it->>'quantity')::numeric;
    if v_qty <= 0 then raise exception 'Invalid quantity'; end if;
    select h.selling_price, h.cost_price into v_price, v_cost from price_history h
      where h.product_id = p.id and h.effective_from <= v_when order by h.effective_from desc limit 1;
    v_price := coalesce(v_price, p.selling_price); v_cost := coalesce(v_cost, p.cost_price);
    IF coalesce((it->>'override')::boolean,false) THEN
 IF NOT public.has_permission(v_uid,'override_price') THEN RAISE EXCEPTION 'Price override permission required'; END IF;
 v_price:=(it->>'unit_price')::numeric;
 IF v_price IS NULL OR v_price<0 OR v_price::text IN ('NaN','Infinity','-Infinity') THEN RAISE EXCEPTION 'Invalid override price'; END IF;
 END IF;
 insert into _offline_lines values (p.id, p.name, v_qty, v_price, v_cost);
    v_sub := v_sub + round(v_price * v_qty, 2);
  end loop;
  v_total := v_sub - least(greatest(coalesce(p_discount,0),0), v_sub);
  IF EXISTS(SELECT 1 FROM jsonb_array_elements(p_payments) x WHERE coalesce((x->>'amount')::numeric,0) < 0) THEN RAISE EXCEPTION 'Payment amounts cannot be negative'; END IF;
  select coalesce(sum((x->>'amount')::numeric / public.currency_rate(x->>'currency',v_rate,v_rand)),0)
    into v_paid from jsonb_array_elements(p_payments) x;
  IF round(v_paid, 2) < round(v_total, 2) THEN RAISE EXCEPTION 'Offline sale is not fully paid'; END IF;
  v_change := greatest(round(v_paid - v_total, 2), 0);
  select coalesce(sum((x->>'amount')::numeric / public.currency_rate(x->>'currency',v_rate,v_rand)),0) into v_on_acc
    from jsonb_array_elements(p_payments) x where public.is_account_method(x->>'method');
  IF v_on_acc > 0 THEN
    IF p_customer IS NULL THEN RAISE EXCEPTION 'Choose a customer to put this sale on account'; END IF;
    IF v_change > 0 THEN RAISE EXCEPTION 'An on-account sale cannot give change'; END IF;
  END IF;
  IF p_customer IS NOT NULL AND NOT EXISTS (SELECT 1 FROM customers WHERE id=p_customer AND store_id=public.current_store_id()) THEN RAISE EXCEPTION 'Customer not found'; END IF;
  insert into sales (cashier_id, subtotal, discount, total, currency, exchange_rate, amount_paid, change_given, shift_id, created_at, client_ref, offline, synced_at,zig_rate,rand_rate, customer_id)
  values (v_uid, v_sub, v_sub - v_total, v_total, p_currency, CASE WHEN p_currency='ZAR' THEN v_rand ELSE v_rate END, round(v_paid,2), v_change, v_shift, v_when, p_client_ref, true, now(),v_rate,v_rand, p_customer)
  returning id, sale_number into v_sale_id, v_sale_no;
  for p in select * from _offline_lines loop
    insert into sale_items (sale_id, product_id, name, quantity, unit_price, cost_price, line_total)
    values (v_sale_id, p.product_id, p.name, p.qty, p.price, p.cost, round(p.price*p.qty,2));
    update products set stock = stock - p.qty where id=p.product_id returning stock into v_new;
    insert into stock_movements (product_id, type, quantity, balance_after, reference, note, user_id)
    values (p.product_id, 'sale', -p.qty, v_new, v_sale_no, 'Offline sale ' || p_client_ref, v_uid);
  end loop;
  insert into sale_payments (sale_id, method, currency, amount, verified,exchange_rate,reference)
  select v_sale_id, x->>'method', x->>'currency', (x->>'amount')::numeric, public.is_cash_method(x->>'method'),public.currency_rate(x->>'currency',v_rate,v_rand),
    CASE WHEN NOT public.is_cash_method(x->>'method') THEN nullif(left(trim(x->>'reference'),80),'') END
    from jsonb_array_elements(p_payments) x;
  return jsonb_build_object('id', v_sale_id, 'sale_number', v_sale_no, 'total', v_total, 'rate', CASE WHEN p_currency='ZAR' THEN v_rand ELSE v_rate END, 'underpaid', false);
end $function$
;
CREATE OR REPLACE FUNCTION public.complete_register_sale(p_register_id text, p_device_id uuid, p_client_ref text, p_items jsonb, p_payments jsonb, p_discount numeric, p_currency text, p_sold_at timestamp with time zone, p_shift uuid, p_customer uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE s uuid:=public.current_store_id(); result jsonb; BEGIN
 IF NOT public.is_staff(auth.uid()) OR NOT EXISTS(SELECT 1 FROM public.register_device_claims WHERE store_id=s AND register_id=p_register_id AND device_id=p_device_id) THEN RAISE EXCEPTION 'Assigned register required'; END IF;
 result:=public.complete_offline_sale_v2(p_client_ref,p_items,p_payments,p_discount,p_currency,p_sold_at,p_shift,p_customer);
 UPDATE public.sales SET register_id=p_register_id WHERE id=(result->>'id')::uuid AND store_id=s AND cashier_id=auth.uid() AND register_id IS NULL;
 RETURN result;
END $function$
;
CREATE OR REPLACE FUNCTION public.complete_sale(p_items jsonb, p_payments jsonb, p_discount numeric, p_currency text, p_customer uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_uid uuid := auth.uid();
  v_rate numeric; v_rand numeric; v_shift uuid;
  v_sale_id uuid; v_sale_no text;
  v_sub numeric := 0; v_total numeric; v_paid numeric := 0; v_change numeric; v_on_acc numeric := 0;
  it jsonb; p record; v_qty numeric; v_new numeric; pay jsonb; c record; v_amt numeric; v_price numeric;
begin
  if not public.is_staff(v_uid) then raise exception 'Not authorised'; end if;
  IF p_discount IS NULL OR p_discount::text IN ('NaN','Infinity','-Infinity') OR p_discount < 0 THEN RAISE EXCEPTION 'Invalid discount'; END IF;
  IF p_discount > 0 AND NOT public.has_permission(v_uid, 'give_discount') THEN RAISE EXCEPTION 'You are not allowed to give discounts'; END IF;
  select id into v_shift from cashier_shifts where cashier_id = v_uid and status = 'open';
  if v_shift is null then raise exception 'Open a shift before selling'; end if;
  if jsonb_array_length(p_items) = 0 then raise exception 'Cart is empty'; end if;
  select zig_rate, rand_rate into v_rate,v_rand from settings where store_id=public.current_store_id(); PERFORM public.currency_rate(p_currency,v_rate,v_rand);

  for it in select * from jsonb_array_elements(p_items) loop
    select * into p from products where id=(it->>'product_id')::uuid and store_id=public.current_store_id() and active for update;
    if not found then raise exception 'Product not available'; end if;
    v_qty := (it->>'quantity')::numeric;
    if v_qty <= 0 then raise exception 'Invalid quantity'; end if;
    v_price := coalesce((it->>'price')::numeric, p.selling_price);
    if v_price <> p.selling_price then
      if not public.has_permission(v_uid, 'override_price') then raise exception 'You are not allowed to change prices'; end if;
      if v_price < 0 then raise exception 'Price cannot be negative'; end if;
    end if;
    v_sub := v_sub + round(v_price * v_qty, 2);
  end loop;

  if p_discount < 0 or p_discount > v_sub then raise exception 'Invalid discount'; end if;
  v_total := v_sub - p_discount;

  for pay in select * from jsonb_array_elements(p_payments) loop
    IF NOT EXISTS(SELECT 1 FROM public.payment_types WHERE code=pay->>'method' AND active AND store_id=public.current_store_id()) OR (pay->>'amount')::numeric < 0 THEN RAISE EXCEPTION 'Invalid payment'; END IF; v_amt := (pay->>'amount')::numeric / public.currency_rate(pay->>'currency',v_rate,v_rand);
    v_paid := v_paid + v_amt;
    if public.is_account_method(pay->>'method') then v_on_acc := v_on_acc + v_amt; end if;
  end loop;
  if round(v_paid,2) < round(v_total,2) then raise exception 'Payment is less than total'; end if;
  v_change := round(v_paid - v_total, 2);

  if v_on_acc > 0 then
    if p_customer is null then raise exception 'Choose a customer to put this sale on account'; end if;
    select * into c from customers where id = p_customer and store_id=public.current_store_id() and active for update;
    if not found then raise exception 'Customer not found or switched off'; end if;
    if v_change > 0 then raise exception 'An on-account sale cannot give change'; end if;
    if c.credit_limit > 0 and public.customer_balance(p_customer) + v_on_acc > c.credit_limit + 0.005 then
      raise exception 'This would take % over their credit limit of $%', c.name, c.credit_limit;
    end if;
  end if;

  insert into sales (cashier_id, subtotal, discount, total, currency, exchange_rate, amount_paid, change_given, shift_id, customer_id,zig_rate,rand_rate)
  values (v_uid, v_sub, p_discount, v_total, p_currency, CASE WHEN p_currency='ZAR' THEN v_rand ELSE v_rate END, round(v_paid,2), v_change, v_shift, p_customer,v_rate,v_rand)
  returning id, sale_number into v_sale_id, v_sale_no;

  for it in select * from jsonb_array_elements(p_items) loop
    select * into p from products where id=(it->>'product_id')::uuid;
    v_qty := (it->>'quantity')::numeric;
    v_price := coalesce((it->>'price')::numeric, p.selling_price);
    insert into sale_items (sale_id, product_id, name, quantity, unit_price, cost_price, line_total, original_price)
    values (v_sale_id, p.id, p.name, v_qty, v_price, p.cost_price, round(v_price*v_qty,2), case when v_price <> p.selling_price then p.selling_price end);
    update products set stock = stock - v_qty where id=p.id returning stock into v_new;
    insert into stock_movements (product_id, type, quantity, balance_after, reference, user_id)
    values (p.id, 'sale', -v_qty, v_new, v_sale_no, v_uid);
  end loop;

  insert into sale_payments (sale_id, method, currency, amount,exchange_rate)
  select v_sale_id, x->>'method', x->>'currency', (x->>'amount')::numeric,public.currency_rate(x->>'currency',v_rate,v_rand) from jsonb_array_elements(p_payments) x;

  return jsonb_build_object('id', v_sale_id, 'sale_number', v_sale_no, 'total', v_total, 'change', v_change, 'rate', CASE WHEN p_currency='ZAR' THEN v_rand ELSE v_rate END, 'shift_id', v_shift);
end $function$
;
CREATE OR REPLACE FUNCTION public.complete_sale_once(p_client_ref text, p_items jsonb, p_payments jsonb, p_discount numeric, p_currency text, p_customer uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE s public.sales; result jsonb; BEGIN IF NOT public.is_staff(auth.uid()) THEN RAISE EXCEPTION 'Not authorised'; END IF; IF coalesce(p_client_ref,'')='' OR length(p_client_ref)>120 THEN RAISE EXCEPTION 'Invalid sale reference'; END IF; PERFORM pg_advisory_xact_lock(hashtextextended(public.current_store_id()::text || ':' || auth.uid()::text || ':' || p_client_ref,0)); SELECT * INTO s FROM public.sales WHERE store_id=public.current_store_id() AND cashier_id=auth.uid() AND client_ref=p_client_ref; IF FOUND THEN RETURN jsonb_build_object('id',s.id,'sale_number',s.sale_number,'total',s.total,'change',s.change_given,'rate',s.exchange_rate,'duplicate',true); END IF; result:=public.complete_sale(p_items,p_payments,p_discount,p_currency,p_customer); UPDATE public.sales SET client_ref=p_client_ref WHERE id=(result->>'id')::uuid AND cashier_id=auth.uid() AND store_id=public.current_store_id(); IF NOT FOUND THEN RAISE EXCEPTION 'Sale reference could not be saved'; END IF; RETURN result; END $function$
;
CREATE OR REPLACE FUNCTION public.convert_quote_to_invoice(p_document uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE d record; result uuid; BEGIN SELECT * INTO d FROM public.sales_documents WHERE id=p_document AND store_id=public.current_store_id() FOR UPDATE; IF NOT FOUND OR d.kind<>'quotation' OR d.status='cancelled' OR NOT public.is_staff(auth.uid()) THEN RAISE EXCEPTION 'Quotation not available'; END IF; SELECT id INTO result FROM public.sales_documents WHERE source_id=d.id AND kind='invoice'; IF FOUND THEN RETURN result; END IF; IF d.due_date<current_date THEN RAISE EXCEPTION 'Quotation has expired'; END IF; INSERT INTO public.sales_documents(number,kind,customer_id,customer_name,currency,exchange_rate,lines,subtotal,discount,total,due_date,notes,source_id) VALUES(public.next_document_number('invoice'),'invoice',d.customer_id,d.customer_name,d.currency,d.exchange_rate,d.lines,d.subtotal,d.discount,d.total,NULL,d.notes,d.id) RETURNING id INTO result; UPDATE public.sales_documents SET status='converted',updated_at=now() WHERE id=d.id; RETURN result; END $function$
;
CREATE OR REPLACE FUNCTION public.create_trial_store(p_name text, p_phone text DEFAULT ''::text, p_email text DEFAULT ''::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE sid uuid; cat_bakery uuid; cat_dairy uuid; cat_grocery uuid; r record; pid uuid;
BEGIN
  IF coalesce(trim(p_name),'')='' OR length(trim(p_name))>80 THEN RAISE EXCEPTION 'Enter your shop name'; END IF;
  INSERT INTO public.stores(name,is_vendor_store,billing_exempt,trial_started_at,trial_ends_at)
  VALUES(trim(p_name),false,false,now(),now()+interval '14 days') RETURNING id INTO sid;
  PERFORM set_config('app.provisioning_store',sid::text,true);
  INSERT INTO public.settings(store_id,business_name,phone,email,paid_until,grace_days,till_count,billing_exempt,vendor_name,vendor_pay_details)
  SELECT sid,trim(p_name),left(coalesce(p_phone,''),40),left(coalesce(p_email,''),120),current_date+13,0,1,false,v.vendor_name,v.vendor_pay_details
  FROM public.settings v JOIN public.stores s ON s.id=v.store_id AND s.is_vendor_store;
  INSERT INTO public.payment_types(store_id,code,name,is_cash,is_account,sort_order) VALUES
    (sid,'cash','Cash',true,false,1),(sid,'mobile_money','Ecocash',false,false,2),(sid,'card','Card / Swipe',false,false,3),(sid,'account','On account (credit)',false,true,4);
  INSERT INTO public.branches(store_id,name,is_main,active) VALUES(sid,'Main shop',true,true);
  INSERT INTO public.categories(store_id,name) VALUES(sid,'Bakery') RETURNING id INTO cat_bakery;
  INSERT INTO public.categories(store_id,name) VALUES(sid,'Dairy') RETURNING id INTO cat_dairy;
  INSERT INTO public.categories(store_id,name) VALUES(sid,'Groceries') RETURNING id INTO cat_grocery;
  FOR r IN SELECT * FROM (VALUES ('Bread',cat_bakery,0.70,1.00),('Milk 1L',cat_dairy,0.90,1.30),('Cooking Oil 2L',cat_grocery,3.20,4.50)) v(n,c,cost,price) LOOP
    INSERT INTO public.products(store_id,name,category_id,cost_price,selling_price,wholesale_price,stock,min_stock,max_stock,active)
    VALUES(sid,r.n,r.c,r.cost,r.price,r.price,20,5,100,true) RETURNING id INTO pid;
    INSERT INTO public.stock_movements(store_id,product_id,type,quantity,balance_after,note) VALUES(sid,pid,'opening',20,20,'Starter catalog');
  END LOOP;
  PERFORM set_config('app.provisioning_store','',true);
  RETURN sid;
END $function$
;
CREATE OR REPLACE FUNCTION public.credit_note_refund(p_sale uuid, p_items jsonb, p_reason text, p_method text, p_client_ref uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE s record; existing record; result jsonb; note uuid; line jsonb; item record; BEGIN
IF p_client_ref IS NULL OR NOT public.can_refund(auth.uid()) THEN RAISE EXCEPTION 'Not authorised or missing reference'; END IF;
SELECT * INTO s FROM public.sales WHERE id=p_sale AND store_id=public.current_store_id() FOR UPDATE; IF NOT FOUND THEN RAISE EXCEPTION 'Sale not found'; END IF;
SELECT * INTO existing FROM public.sales_documents WHERE store_id=public.current_store_id() AND client_ref=p_client_ref; IF FOUND THEN RETURN jsonb_build_object('document_id',existing.id,'amount',existing.total,'duplicate',true); END IF;
IF EXISTS(SELECT 1 FROM jsonb_array_elements(p_items) x WHERE x->>'condition' NOT IN ('sellable','damaged')) THEN RAISE EXCEPTION 'Invalid return condition'; END IF;
result:=public.refund_sale(p_sale,p_items,p_reason,p_method);
FOR line IN SELECT * FROM jsonb_array_elements(p_items) LOOP IF line->>'condition'='damaged' AND (line->>'quantity')::numeric>0 THEN SELECT * INTO item FROM public.sale_items WHERE id=(line->>'sale_item_id')::uuid AND sale_id=p_sale; IF item.product_id IS NOT NULL THEN PERFORM public.adjust_stock(item.product_id,-(line->>'quantity')::numeric,'damaged','Credit note damaged return: '||p_reason); END IF; END IF; END LOOP;
note:=public.issue_credit_note((result->>'refund_id')::uuid); UPDATE public.sales_documents SET client_ref=p_client_ref WHERE id=note;
RETURN result||jsonb_build_object('document_id',note); END $function$
;
CREATE OR REPLACE FUNCTION public.currency_rate(p_currency text, p_zig numeric, p_rand numeric)
 RETURNS numeric
 LANGUAGE plpgsql
 IMMUTABLE
 SET search_path TO 'public'
AS $function$ DECLARE r numeric; BEGIN r:=CASE p_currency WHEN 'USD' THEN 1 WHEN 'ZiG' THEN p_zig WHEN 'ZAR' THEN p_rand ELSE NULL END; IF r IS NULL OR r<=0 OR r::text IN ('NaN','Infinity','-Infinity') THEN RAISE EXCEPTION 'Set a positive exchange rate for % before trading',p_currency; END IF; RETURN r; END $function$
;
CREATE OR REPLACE FUNCTION public.current_store_id()
 RETURNS uuid
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ SELECT m.store_id FROM public.store_memberships m JOIN public.profiles p ON p.id=m.user_id WHERE m.user_id=auth.uid() AND p.active $function$
;
CREATE OR REPLACE FUNCTION public.customer_balance(p_customer uuid)
 RETURNS numeric
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE result numeric; sid uuid:=public.current_store_id();
BEGIN
  IF sid IS NULL OR NOT public.is_staff(auth.uid()) OR NOT EXISTS(SELECT 1 FROM public.customers WHERE id=p_customer AND store_id=sid) THEN RAISE EXCEPTION 'Customer not found'; END IF;
  SELECT round(
    coalesce((SELECT sum(p.amount/nullif(p.exchange_rate,0)) FROM public.sale_payments p JOIN public.sales s ON s.id=p.sale_id WHERE s.customer_id=p_customer AND s.store_id=sid AND public.is_account_method(p.method)),0)
    - coalesce((SELECT sum(amount) FROM public.customer_payments WHERE customer_id=p_customer AND store_id=sid),0)
    - coalesce((SELECT sum(r.amount) FROM public.refunds r JOIN public.sales s ON s.id=r.sale_id WHERE s.customer_id=p_customer AND r.store_id=sid AND public.is_account_method(r.method)),0)
    + coalesce((SELECT sum(CASE WHEN kind='credit' THEN -amount ELSE amount END) FROM public.customer_adjustments WHERE customer_id=p_customer AND store_id=sid),0)
  ,2) INTO result;
  RETURN result;
END $function$
;
CREATE OR REPLACE FUNCTION public.customer_credit_snapshot()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare sid uuid := public.current_store_id(); res jsonb;
begin
  if sid is null or not public.is_staff(auth.uid()) then raise exception 'Not authorised'; end if;
  select jsonb_build_object(
    'at', now(),
    'balances', coalesce((select jsonb_object_agg(c.id, public.customer_balance(c.id)) from customers c where c.store_id = sid and c.active), '{}'::jsonb),
    'sale_refs', coalesce((select jsonb_agg(s.client_ref) from sales s where s.store_id = sid and s.customer_id is not null and s.client_ref is not null and s.created_at > now() - interval '90 days'), '[]'::jsonb),
    'pay_refs', coalesce((select jsonb_agg(p.client_ref) from customer_payments p where p.store_id = sid and p.client_ref is not null and p.created_at > now() - interval '90 days'), '[]'::jsonb)
  ) into res;
  return res;
end $function$
;
CREATE OR REPLACE FUNCTION public.debtor_overdue(p_asof date, p_days integer)
 RETURNS TABLE(customer_id uuid, amount numeric)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  WITH sid AS (SELECT public.current_store_id() id),
  charges AS (
    SELECT s.customer_id cid, s.created_at d, p.amount/nullif(p.exchange_rate,0) amt
    FROM public.sale_payments p JOIN public.sales s ON s.id=p.sale_id, sid
    WHERE s.store_id=sid.id AND s.customer_id IS NOT NULL AND public.is_account_method(p.method) AND s.created_at::date<=p_asof
    UNION ALL
    SELECT a.customer_id, a.created_at, a.amount FROM public.customer_adjustments a, sid
    WHERE a.store_id=sid.id AND a.kind='charge' AND a.created_at::date<=p_asof
  ),
  credits AS (
    SELECT cid, sum(amt) total FROM (
      SELECT customer_id cid, amount amt FROM public.customer_payments, sid WHERE store_id=sid.id AND created_at::date<=p_asof
      UNION ALL SELECT s.customer_id, r.amount FROM public.refunds r JOIN public.sales s ON s.id=r.sale_id, sid
        WHERE r.store_id=sid.id AND public.is_account_method(r.method) AND r.created_at::date<=p_asof
      UNION ALL SELECT customer_id, amount FROM public.customer_adjustments, sid WHERE store_id=sid.id AND kind='credit' AND created_at::date<=p_asof
    ) x GROUP BY cid
  ),
  fifo AS (
    SELECT c.cid, c.d, c.amt, sum(c.amt) OVER (PARTITION BY c.cid ORDER BY c.d ROWS UNBOUNDED PRECEDING) cum, coalesce(cr.total,0) paid
    FROM charges c LEFT JOIN credits cr ON cr.cid=c.cid
  )
  SELECT cid, round(sum(greatest(0, least(amt, cum-paid))),2)
  FROM fifo WHERE d::date <= p_asof - p_days GROUP BY cid
  HAVING sum(greatest(0, least(amt, cum-paid))) > 0.004
$function$
;
CREATE OR REPLACE FUNCTION public.decide_subscription_payment(p_payment uuid, p_approve boolean, p_note text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare p record; v_start date; v_end date;
begin
  select * into p from subscription_payments where id = p_payment for update;
  if not found then raise exception 'Payment not found'; end if;
  if p.status <> 'pending' then raise exception 'Already decided'; end if;
  if p.store_id is null then raise exception 'Payment has no shop'; end if;
  if p_approve then
    select greatest(st.paid_until, coalesce(s.trial_ends_at::date - 1, st.paid_until), current_date - 1) + 1 into v_start
      from settings st join stores s on s.id = st.store_id where st.store_id = p.store_id;
    if v_start is null then raise exception 'Shop settings not found'; end if;
    v_end := (v_start + make_interval(months => p.months))::date - 1;
    update settings set paid_until = v_end where store_id = p.store_id;
    update subscription_payments set status='approved', period_from=v_start, period_to=v_end, decided_at=now(), decision_note=p_note where id = p_payment;
  else
    update subscription_payments set status='rejected', decided_at=now(), decision_note=p_note where id = p_payment;
  end if;
end $function$
;
CREATE OR REPLACE FUNCTION public.delete_supplier(p_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE v_name text;
BEGIN
 IF NOT public.can_manage_stock(auth.uid()) THEN RAISE EXCEPTION 'Not authorised'; END IF;
 SELECT name INTO v_name FROM suppliers WHERE id=p_id AND store_id=public.current_store_id() FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Supplier not found'; END IF;
 IF EXISTS(SELECT 1 FROM grns WHERE supplier_id=p_id) OR EXISTS(SELECT 1 FROM supplier_payments WHERE supplier_id=p_id) OR EXISTS(SELECT 1 FROM supplier_returns WHERE supplier_id=p_id) THEN RAISE EXCEPTION 'This supplier has transaction history and cannot be deleted. Edit its details instead.'; END IF;
 DELETE FROM suppliers WHERE id=p_id;
 INSERT INTO activity_log(user_id, action, details, store_id) VALUES (auth.uid(), 'supplier_deleted', left(coalesce(v_name,'')||' ('||p_id::text||')',200), public.current_store_id());
END $function$
;
CREATE OR REPLACE FUNCTION public.discard_trial_store(p_store uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.stores WHERE id=p_store AND NOT is_vendor_store AND created_at > now()-interval '10 minutes')
     OR EXISTS (SELECT 1 FROM public.store_memberships WHERE store_id=p_store) THEN
    RAISE EXCEPTION 'Only a brand-new unclaimed trial store can be discarded';
  END IF;
  DELETE FROM public.activity_log WHERE store_id=p_store;
  DELETE FROM public.stock_movements WHERE store_id=p_store;
  DELETE FROM public.price_history WHERE store_id=p_store;
  DELETE FROM public.branch_stock WHERE store_id=p_store;
  DELETE FROM public.products WHERE store_id=p_store;
  DELETE FROM public.categories WHERE store_id=p_store;
  DELETE FROM public.branches WHERE store_id=p_store;
  DELETE FROM public.payment_types WHERE store_id=p_store;
  DELETE FROM public.rate_history WHERE store_id=p_store;
  DELETE FROM public.settings WHERE store_id=p_store;
  DELETE FROM public.gl_accounts WHERE store_id=p_store;
  DELETE FROM public.document_counters WHERE store_id=p_store;
  DELETE FROM public.stores WHERE id=p_store;
END $function$
;
CREATE OR REPLACE FUNCTION public.document_reference_guard()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE sid uuid; BEGIN
IF NEW.customer_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM public.customers WHERE id=NEW.customer_id AND store_id=NEW.store_id) THEN RAISE EXCEPTION 'Customer belongs to another shop'; END IF;
IF NEW.sale_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM public.sales WHERE id=NEW.sale_id AND store_id=NEW.store_id) THEN RAISE EXCEPTION 'Sale belongs to another shop'; END IF;
IF NEW.refund_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM public.refunds WHERE id=NEW.refund_id AND store_id=NEW.store_id AND sale_id=NEW.sale_id) THEN RAISE EXCEPTION 'Refund reference mismatch'; END IF;
IF NEW.source_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM public.sales_documents WHERE id=NEW.source_id AND store_id=NEW.store_id) THEN RAISE EXCEPTION 'Source belongs to another shop'; END IF;
RETURN NEW; END $function$
;
CREATE OR REPLACE FUNCTION public.enforce_discount_permission()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if new.discount > 0 and not public.has_permission(new.cashier_id, 'give_discount') then
    raise exception 'You are not allowed to give discounts'; end if;
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.enforce_subscription()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not new.offline and public.subscription_state() = 'locked' then
    raise exception 'Subscription expired. Ask the owner to renew on the Billing page.';
  end if;
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.finalize_payroll_run(p_run uuid)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE r public.payroll_runs; v_store uuid := public.current_store_id(); v_id uuid; v_no text;
  g numeric; ne numeric; nr numeric; tx numeric; adv numeric; net numeric; v_date date;
BEGIN
  IF auth.uid() IS NULL OR NOT public.can_manage_staff(auth.uid()) THEN RAISE EXCEPTION 'Only an owner, administrator or manager can finalise payroll'; END IF;
  SELECT * INTO r FROM public.payroll_runs WHERE id = p_run AND store_id = v_store FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Pay run not found'; END IF;
  IF r.status <> 'draft' THEN RAISE EXCEPTION 'This pay run is already finalised'; END IF;
  SELECT coalesce(sum(gross),0), coalesce(sum(nssa_employee),0), coalesce(sum(nssa_employer),0), coalesce(sum(paye+aids_levy),0), coalesce(sum(advances),0), coalesce(sum(net),0)
    INTO g, ne, nr, tx, adv, net FROM public.payroll_lines WHERE run_id = p_run AND store_id = v_store;
  IF g <= 0 THEN RAISE EXCEPTION 'The pay run has no pay to finalise'; END IF;
  IF round(g - ne - tx - adv, 2) <> round(net, 2) THEN RAISE EXCEPTION 'Pay run totals do not add up; recalculate it'; END IF;
  INSERT INTO public.gl_accounts(store_id, code, name, type, system, active) VALUES
    (v_store,'6050','Salaries & wages','expense',true,true), (v_store,'6060','Employer NSSA','expense',true,true),
    (v_store,'2200','PAYE & AIDS levy payable','liability',true,true), (v_store,'2210','NSSA payable','liability',true,true)
  ON CONFLICT DO NOTHING;
  v_date := least((r.period + interval '1 month' - interval '1 day')::date, current_date);
  INSERT INTO public.journal_entries(entry_date, memo, posted_by, store_id) VALUES (v_date, 'Payroll ' || to_char(r.period,'Mon YYYY'), auth.uid(), v_store) RETURNING id, journal_number INTO v_id, v_no;
  INSERT INTO public.journal_lines(entry_id, account_code, debit, credit, store_id)
  SELECT v_id, a, round(d,2), round(c,2), v_store FROM (VALUES
    ('6050', g, 0::numeric), ('6060', nr, 0), ('2200', 0, tx), ('2210', 0, ne + nr), ('1160', 0, adv), ('1000', 0, net)) x(a,d,c)
  WHERE round(d,2) > 0 OR round(c,2) > 0;
  UPDATE public.payroll_runs SET status = 'finalized', finalized_at = now(), journal_number = v_no WHERE id = p_run;
  RETURN v_no;
END $function$
;
CREATE OR REPLACE FUNCTION public.finish_stocktake(p_stocktake uuid, p_apply boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare r record; v_num text; v_new numeric;
begin
  if not public.can_manage_stock(auth.uid()) then raise exception 'Not authorised'; end if;
  select stocktake_number into v_num from stocktakes where id=p_stocktake AND store_id=public.current_store_id() and status='counting' for update;
  if not found then raise exception 'Stocktake is closed'; end if;
  if p_apply then
    for r in select * from stocktake_items where stocktake_id=p_stocktake and counted_qty is not null and counted_qty <> system_qty loop
      update products set stock = stock + (r.counted_qty - r.system_qty) where id=r.product_id returning stock into v_new;
      insert into stock_movements(product_id,type,quantity,balance_after,reference,note,user_id) values (r.product_id,'stocktake',r.counted_qty - r.system_qty,v_new,v_num,'Stocktake variance',auth.uid());
    end loop;
  end if;
  update stocktakes set status = case when p_apply then 'completed' else 'cancelled' end, completed_at=now() where id=p_stocktake;
end $function$
;
CREATE OR REPLACE FUNCTION public.force_close_shift(p_shift uuid, p_actual_usd numeric, p_actual_zig numeric, p_actual_zar numeric, p_notes text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE s record; result jsonb; BEGIN
IF NOT (public.is_staff(auth.uid()) AND public.has_permission(auth.uid(),'module_shifts') AND public.can_refund(auth.uid())) THEN RAISE EXCEPTION 'Only managers can force close a shift'; END IF;
IF p_actual_usd IS NULL OR p_actual_zig IS NULL OR p_actual_zar IS NULL OR least(p_actual_usd,p_actual_zig,p_actual_zar)<0 THEN RAISE EXCEPTION 'Count all three currencies (zero if none)'; END IF;
SELECT * INTO s FROM public.cashier_shifts WHERE id=p_shift AND status='open' AND store_id=public.current_store_id() FOR UPDATE;
IF NOT FOUND THEN RAISE EXCEPTION 'Shift is not open'; END IF;
UPDATE public.cashier_shifts SET status='closed',closed_at=now() WHERE id=s.id;
result:=public.shift_summary(s.id);
UPDATE public.cashier_shifts SET actual_cash_usd=p_actual_usd,actual_cash_zig=p_actual_zig,actual_cash_zar=p_actual_zar,expected_cash_usd=(result->>'expected_usd')::numeric,expected_cash_zig=(result->>'expected_zig')::numeric,expected_cash_zar=(result->>'expected_zar')::numeric,variance_usd=p_actual_usd-(result->>'expected_usd')::numeric,variance_zig=p_actual_zig-(result->>'expected_zig')::numeric,variance_zar=p_actual_zar-(result->>'expected_zar')::numeric,notes=nullif(trim(p_notes),''),manager_notes=trim(coalesce(manager_notes,'')||' Force closed by manager.') WHERE id=s.id;
INSERT INTO public.activity_log(user_id,action,details,store_id) VALUES(auth.uid(),'shift_force_closed',s.shift_number,s.store_id);
RETURN s.id; END $function$
;
CREATE OR REPLACE FUNCTION public.gl_lines(p_to date)
 RETURNS TABLE(entry_date date, source text, reference text, memo text, account_code text, debit numeric, credit numeric)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE v_rate numeric; v_days int; v_prov numeric;
BEGIN
  RETURN QUERY SELECT * FROM public.gl_lines_base(p_to);
  -- Bottle deposits: cash in the drawer owed back to customers, never sales.
  RETURN QUERY SELECT (m.created_at AT TIME ZONE 'Africa/Harare')::date, 'deposit'::text, 'DEP'::text, m.reason, x.acc,
      CASE WHEN x.dr THEN u.usd ELSE 0 END, CASE WHEN x.dr THEN 0 ELSE u.usd END
    FROM public.shift_cash_movements m
    CROSS JOIN LATERAL (SELECT round(m.amount / nullif(CASE m.currency WHEN 'USD' THEN 1 ELSE (SELECT CASE m.currency WHEN 'ZiG' THEN st.zig_rate ELSE st.rand_rate END FROM public.settings st WHERE st.store_id=m.store_id LIMIT 1) END,0),2) usd) u
    CROSS JOIN LATERAL (VALUES ('1000', m.type='paid_in'), ('2300', m.type<>'paid_in')) x(acc,dr)
    WHERE m.store_id=public.current_store_id() AND m.reason LIKE 'Bottle deposit%' AND (m.created_at AT TIME ZONE 'Africa/Harare')::date <= p_to;
  SELECT bad_debt_provision_rate, provision_after_days INTO v_rate, v_days FROM public.settings WHERE store_id=public.current_store_id() LIMIT 1;
  SELECT round(coalesce(sum(o.amount),0)*coalesce(v_rate,0)/100,2) INTO v_prov FROM public.debtor_overdue(p_to, coalesce(v_days,120)) o;
  IF v_prov > 0 THEN
    RETURN QUERY VALUES
      (p_to, 'provision'::text, 'PROV'::text, ('Bad debt provision '||v_rate||'% on debt '||v_days||'+ days')::text, '6200'::text, v_prov, 0::numeric),
      (p_to, 'provision', 'PROV', ('Bad debt provision '||v_rate||'% on debt '||v_days||'+ days'), '1150', 0::numeric, v_prov);
  END IF;
END $function$
;
CREATE OR REPLACE FUNCTION public.gl_lines_base(p_to date)
 RETURNS TABLE(entry_date date, source text, reference text, memo text, account_code text, debit numeric, credit numeric)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  IF NOT public.can_view_accounts(auth.uid()) THEN RAISE EXCEPTION 'Only the Owner, Manager or Accountant can view the books'; END IF;
  RETURN QUERY
  WITH scope_sales AS (SELECT * FROM public.sales WHERE store_id=public.current_store_id()),scope_sale_payments AS (SELECT * FROM public.sale_payments WHERE store_id=public.current_store_id()),scope_sale_items AS (SELECT * FROM public.sale_items WHERE store_id=public.current_store_id()),scope_refunds AS (SELECT * FROM public.refunds WHERE store_id=public.current_store_id()),scope_grns AS (SELECT * FROM public.grns WHERE store_id=public.current_store_id()),scope_supplier_payments AS (SELECT * FROM public.supplier_payments WHERE store_id=public.current_store_id()),scope_supplier_returns AS (SELECT * FROM public.supplier_returns WHERE store_id=public.current_store_id()),scope_expenses AS (SELECT * FROM public.expenses WHERE store_id=public.current_store_id()),scope_customer_payments AS (SELECT * FROM public.customer_payments WHERE store_id=public.current_store_id()),scope_customer_adjustments AS (SELECT * FROM public.customer_adjustments WHERE store_id=public.current_store_id()),scope_stock_movements AS (SELECT * FROM public.stock_movements WHERE store_id=public.current_store_id()),scope_products AS (SELECT * FROM public.products WHERE store_id=public.current_store_id()),scope_journal_entries AS (SELECT * FROM public.journal_entries WHERE store_id=public.current_store_id()),scope_journal_lines AS (SELECT * FROM public.journal_lines WHERE store_id=public.current_store_id()), s AS (SELECT * FROM scope_sales WHERE created_at::date <= p_to),
  pay AS (
    SELECT sp.sale_id, sp.method, sum(sp.amount/nullif(sp.exchange_rate,0)) usd
    FROM scope_sale_payments sp JOIN s ON s.id=sp.sale_id GROUP BY sp.sale_id, sp.method
  ),
  noncash AS (SELECT p.sale_id, sum(p.usd) usd FROM pay p WHERE public.gl_method_account(p.method) <> '1000' GROUP BY p.sale_id),
  lines AS (
    -- sale revenue & discount
    SELECT s.created_at::date d, 'sale' src, s.sale_number ref, 'Till sale' m, '4000' acc, 0::numeric dr, s.subtotal cr FROM s
    UNION ALL SELECT s.created_at::date, 'sale', s.sale_number, 'Till sale', '4100', s.discount, 0 FROM s WHERE s.discount <> 0
    UNION ALL SELECT s.created_at::date, 'sale', s.sale_number, 'Till sale', public.gl_method_account(p.method), round(p.usd,2), 0
      FROM pay p JOIN s ON s.id=p.sale_id WHERE public.gl_method_account(p.method) <> '1000'
    UNION ALL SELECT s.created_at::date, 'sale', s.sale_number, 'Till sale', '1000', s.total - coalesce(round(n.usd,2),0), 0
      FROM s LEFT JOIN noncash n ON n.sale_id=s.id WHERE s.total - coalesce(round(n.usd,2),0) <> 0
    -- cost of sales
    UNION ALL SELECT s.created_at::date, 'sale', s.sale_number, 'Cost of goods sold', '5000', c.cost, 0
      FROM s JOIN (SELECT sale_id, round(sum(quantity*cost_price),2) cost FROM scope_sale_items GROUP BY sale_id) c ON c.sale_id=s.id WHERE c.cost<>0
    UNION ALL SELECT s.created_at::date, 'sale', s.sale_number, 'Cost of goods sold', '1200', 0, c.cost
      FROM s JOIN (SELECT sale_id, round(sum(quantity*cost_price),2) cost FROM scope_sale_items GROUP BY sale_id) c ON c.sale_id=s.id WHERE c.cost<>0
    -- refunds
    UNION ALL SELECT r.created_at::date, 'refund', s2.sale_number, 'Refund: '||r.reason, '4200', r.amount, 0 FROM scope_refunds r JOIN scope_sales s2 ON s2.id=r.sale_id WHERE r.created_at::date<=p_to
    UNION ALL SELECT r.created_at::date, 'refund', s2.sale_number, 'Refund: '||r.reason, public.gl_method_account(r.method), 0, r.amount FROM scope_refunds r JOIN scope_sales s2 ON s2.id=r.sale_id WHERE r.created_at::date<=p_to
    -- goods returned by customers go back into stock (dated at the first refund)
    UNION ALL SELECT f.d, 'refund', s3.sale_number, 'Returned stock', '1200', c.cost, 0
      FROM (SELECT sale_id, min(created_at)::date d FROM scope_refunds GROUP BY sale_id) f JOIN scope_sales s3 ON s3.id=f.sale_id
      JOIN (SELECT sale_id, round(sum(refunded_qty*cost_price),2) cost FROM scope_sale_items GROUP BY sale_id) c ON c.sale_id=f.sale_id WHERE f.d<=p_to AND c.cost<>0
    UNION ALL SELECT f.d, 'refund', s3.sale_number, 'Returned stock', '5000', 0, c.cost
      FROM (SELECT sale_id, min(created_at)::date d FROM scope_refunds GROUP BY sale_id) f JOIN scope_sales s3 ON s3.id=f.sale_id
      JOIN (SELECT sale_id, round(sum(refunded_qty*cost_price),2) cost FROM scope_sale_items GROUP BY sale_id) c ON c.sale_id=f.sale_id WHERE f.d<=p_to AND c.cost<>0
    -- goods received
    UNION ALL SELECT g.created_at::date, 'grn', g.grn_number, 'Goods received', '1200', g.total, 0 FROM scope_grns g WHERE g.created_at::date<=p_to
    UNION ALL SELECT g.created_at::date, 'grn', g.grn_number, 'Goods received', '2000', 0, g.total FROM scope_grns g WHERE g.created_at::date<=p_to
    -- supplier payments & returns
    UNION ALL SELECT x.created_at::date, 'supplier_payment', coalesce(x.reference,'Supplier payment'), 'Paid supplier', '2000', x.amount, 0 FROM scope_supplier_payments x WHERE x.created_at::date<=p_to
    UNION ALL SELECT x.created_at::date, 'supplier_payment', coalesce(x.reference,'Supplier payment'), 'Paid supplier', public.gl_method_account(x.method), 0, x.amount FROM scope_supplier_payments x WHERE x.created_at::date<=p_to
    UNION ALL SELECT x.created_at::date, 'supplier_return', x.return_number, 'Returned to supplier', '2000', x.total, 0 FROM scope_supplier_returns x WHERE x.created_at::date<=p_to
    UNION ALL SELECT x.created_at::date, 'supplier_return', x.return_number, 'Returned to supplier', '1200', 0, x.total FROM scope_supplier_returns x WHERE x.created_at::date<=p_to
    -- expenses
    UNION ALL SELECT e.expense_date, 'expense', coalesce(e.reference, e.category), e.category, '6000', e.amount, 0 FROM scope_expenses e WHERE e.expense_date<=p_to
    UNION ALL SELECT e.expense_date, 'expense', coalesce(e.reference, e.category), e.category, public.gl_method_account(e.method), 0, e.amount FROM scope_expenses e WHERE e.expense_date<=p_to
    -- customer payments & balance adjustments
    UNION ALL SELECT c.created_at::date, 'customer_payment', c.payment_number, 'Customer paid', public.gl_method_account(c.method), c.amount, 0 FROM scope_customer_payments c WHERE c.created_at::date<=p_to
    UNION ALL SELECT c.created_at::date, 'customer_payment', c.payment_number, 'Customer paid', '1100', 0, c.amount FROM scope_customer_payments c WHERE c.created_at::date<=p_to
    UNION ALL SELECT a.created_at::date, 'customer_adjustment', 'ADJ', a.note, CASE WHEN a.kind IN ('charge','interest') THEN '1100' ELSE '6100' END, a.amount, 0 FROM scope_customer_adjustments a WHERE a.created_at::date<=p_to
    UNION ALL SELECT a.created_at::date, 'customer_adjustment', 'ADJ', a.note, CASE WHEN a.kind='interest' THEN '4400' WHEN a.kind='charge' THEN '4300' ELSE '1100' END, 0, a.amount FROM scope_customer_adjustments a WHERE a.created_at::date<=p_to
    -- stock write-offs, adjustments, stocktake variances and opening stock
    UNION ALL SELECT sm.created_at::date, 'stock', coalesce(sm.reference, sm.type), sm.type,
        CASE WHEN sm.quantity < 0 THEN '5100' WHEN sm.type='opening' THEN '1200' ELSE '1200' END,
        CASE WHEN sm.quantity < 0 THEN round(-sm.quantity*sm.unit_cost_usd,2) ELSE round(sm.quantity*sm.unit_cost_usd,2) END, 0
      FROM scope_stock_movements sm JOIN scope_products p ON p.id=sm.product_id
      WHERE sm.type IN ('opening','adjustment','damaged','expired','stocktake') AND sm.created_at::date<=p_to AND sm.quantity<>0
    UNION ALL SELECT sm.created_at::date, 'stock', coalesce(sm.reference, sm.type), sm.type,
        CASE WHEN sm.quantity < 0 THEN '1200' WHEN sm.type='opening' THEN '3000' ELSE '5100' END,
        0, round(abs(sm.quantity)*sm.unit_cost_usd,2)
      FROM scope_stock_movements sm JOIN scope_products p ON p.id=sm.product_id
      WHERE sm.type IN ('opening','adjustment','damaged','expired','stocktake') AND sm.created_at::date<=p_to AND sm.quantity<>0
    -- manual journals
    UNION ALL SELECT j.entry_date, 'journal', j.journal_number, j.memo, jl.account_code, jl.debit, jl.credit
      FROM scope_journal_entries j JOIN scope_journal_lines jl ON jl.entry_id=j.id WHERE j.entry_date<=p_to
  )
  SELECT l.d, l.src, l.ref, l.m, l.acc, round(l.dr,2), round(l.cr,2) FROM lines l WHERE l.dr<>0 OR l.cr<>0;
END $function$
;
CREATE OR REPLACE FUNCTION public.gl_method_account(p text)
 RETURNS text
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT CASE WHEN public.is_account_method(p) THEN '1100'
    WHEN coalesce((SELECT is_staff FROM public.payment_types WHERE code=p AND store_id=public.current_store_id()),false) THEN '1160'
    WHEN public.is_cash_method(p) THEN '1000' ELSE '1010' END
$function$
;
CREATE OR REPLACE FUNCTION public.guard_billing_fields()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
begin
  if current_user in ('authenticated','anon') and (
     new.plan_price_usd is distinct from old.plan_price_usd or new.paid_until is distinct from old.paid_until
     or new.grace_days is distinct from old.grace_days or new.vendor_name is distinct from old.vendor_name
     or new.vendor_pay_details is distinct from old.vendor_pay_details or new.plan_name is distinct from old.plan_name
     or new.till_count is distinct from old.till_count or new.billing_exempt is distinct from old.billing_exempt) then
    raise exception 'Billing details can only be changed by your software provider';
  end if;
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.guard_customer_credit()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if auth.uid() is null or public.can_manage_payment_types(auth.uid()) then return new; end if;
  if tg_op = 'INSERT' then
    new.credit_limit := 0; new.active := false;
  else
    new.credit_limit := old.credit_limit; new.active := old.active;
  end if;
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.guard_debtor_rule_fields()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
begin
  if current_user in ('authenticated','anon') and (
     new.debtor_interest_rate is distinct from old.debtor_interest_rate
     or new.interest_after_days is distinct from old.interest_after_days
     or new.bad_debt_provision_rate is distinct from old.bad_debt_provision_rate
     or new.provision_after_days is distinct from old.provision_after_days
     or new.interest_auto is distinct from old.interest_auto)
     and not public.is_owner_admin(auth.uid()) then
    raise exception 'Only the owner can change debtor rules';
  end if;
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.guard_payment_type_deactivate()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if old.active and not new.active
     and not exists (select 1 from public.payment_types where store_id=OLD.store_id AND active and id <> old.id) then
    raise exception 'At least one payment type must stay switched on.';
  end if;
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.guard_payment_type_delete()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if exists (select 1 from public.sale_payments where store_id=OLD.store_id AND method = old.code)
     or exists (select 1 from public.refunds where store_id=OLD.store_id AND method = old.code)
     or exists (select 1 from public.expenses where store_id=OLD.store_id AND method = old.code)
     or exists (select 1 from public.supplier_payments where store_id=OLD.store_id AND method = old.code) then
    raise exception 'This payment type has already been used, so it cannot be deleted. Switch it off instead.';
  end if;
  return old;
end $function$
;
CREATE OR REPLACE FUNCTION public.guard_payroll_finalize()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  IF NEW.status = 'finalized' AND OLD.status = 'draft' THEN
    IF NOT public.has_role(auth.uid(),'owner'::app_role) AND EXISTS (SELECT 1 FROM public.payroll_lines WHERE run_id = NEW.id AND user_id = auth.uid()) THEN
      RAISE EXCEPTION 'Only the owner can finalise a pay run that includes your own pay';
    END IF;
    IF EXISTS (SELECT 1 FROM public.payroll_lines l LEFT JOIN public.staff_pay_profiles s ON s.store_id = l.store_id AND s.user_id = l.user_id
               WHERE l.run_id = NEW.id AND (round(l.basic,2) <> round(coalesce(s.basic_salary,0),2) OR round(l.allowances,2) <> round(coalesce(s.allowances,0),2))) THEN
      RAISE EXCEPTION 'Pay run does not match saved salaries; recalculate it';
    END IF;
  END IF;
  RETURN NEW;
END $function$
;
CREATE OR REPLACE FUNCTION public.guard_price_override_floor()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE v_sell numeric;
BEGIN
  SELECT selling_price INTO v_sell FROM public.products WHERE id = NEW.product_id;
  IF NEW.unit_price <> COALESCE(NEW.original_price, v_sell, NEW.unit_price)
     AND NEW.unit_price < COALESCE(NEW.cost_price, 0) THEN
    RAISE EXCEPTION 'A changed price cannot be below the cost price';
  END IF;
  RETURN NEW;
END $function$
;
CREATE OR REPLACE FUNCTION public.guard_profile_protected_fields()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
BEGIN
  IF current_user IN ('authenticated','anon') AND (NEW.active IS DISTINCT FROM OLD.active OR NEW.username IS DISTINCT FROM OLD.username OR NEW.store_id IS DISTINCT FROM OLD.store_id OR NEW.id IS DISTINCT FROM OLD.id) THEN
    RAISE EXCEPTION 'Protected profile fields can only be changed by a manager';
  END IF;
  RETURN NEW;
END $function$
;
CREATE OR REPLACE FUNCTION public.guard_sale_customer_store()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  IF NEW.customer_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.customers c WHERE c.id = NEW.customer_id AND c.store_id = NEW.store_id) THEN
    RAISE EXCEPTION 'Customer not found';
  END IF;
  RETURN NEW;
END $function$
;
CREATE OR REPLACE FUNCTION public.handle_new_user()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE v_role text:=NEW.raw_app_meta_data->>'initial_role'; sid uuid;
BEGIN
 -- Auth may write app metadata after the initial insert; provision once the trusted role is present.
 IF v_role IS NULL THEN
  IF TG_OP='INSERT' THEN RETURN NEW; END IF;
  RETURN NEW;
 END IF;
 IF EXISTS(SELECT 1 FROM public.profiles WHERE id=NEW.id) THEN RETURN NEW; END IF;
 IF v_role NOT IN ('admin','owner','manager','supervisor','cashier','stock_controller','accountant') THEN RAISE EXCEPTION 'Public staff registration is closed'; END IF;
 sid:=nullif(NEW.raw_app_meta_data->>'store_id','')::uuid;
 IF sid IS NULL THEN SELECT id INTO sid FROM public.stores WHERE is_vendor_store; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.stores WHERE id=sid) THEN RAISE EXCEPTION 'Store not found'; END IF;
 PERFORM set_config('app.provisioning_user',NEW.id::text,true);
 INSERT INTO public.profiles(id,full_name,username,store_id) VALUES(NEW.id,coalesce(nullif(NEW.raw_user_meta_data->>'full_name',''),split_part(NEW.email,'@',1)),lower(coalesce(nullif(NEW.raw_user_meta_data->>'username',''),split_part(NEW.email,'@',1))),sid);
 INSERT INTO public.store_memberships(user_id,store_id) VALUES(NEW.id,sid);
 INSERT INTO public.user_roles(user_id,role,store_id) VALUES(NEW.id,v_role::public.app_role,sid);
 PERFORM set_config('app.provisioning_user','',true);
 RETURN NEW;
END $function$
;
CREATE OR REPLACE FUNCTION public.has_permission(_user_id uuid, _perm text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ SELECT public.is_staff(_user_id) AND coalesce((SELECT allowed FROM public.user_permissions WHERE user_id=_user_id AND permission=_perm AND store_id=public.current_store_id()),public.role_allows(_user_id,_perm)) $function$
;
CREATE OR REPLACE FUNCTION public.has_role(_user_id uuid, _role app_role)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ SELECT EXISTS(SELECT 1 FROM public.user_roles r JOIN public.profiles p ON p.id=r.user_id WHERE r.user_id=_user_id AND r.role=_role AND p.active AND r.store_id=public.current_store_id()) $function$
;
CREATE OR REPLACE FUNCTION public.has_staff_pin(p_user uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ SELECT (p_user=auth.uid() OR public.can_manage_store_member(p_user)) AND EXISTS(SELECT 1 FROM public.staff_pins WHERE user_id=p_user AND store_id=public.current_store_id()) $function$
;
CREATE OR REPLACE FUNCTION public.invoice_outstanding(p_document uuid)
 RETURNS numeric
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE d record; amount numeric; credits numeric; paid numeric; BEGIN SELECT * INTO d FROM public.sales_documents WHERE id=p_document AND kind='invoice' AND store_id=public.current_store_id(); IF NOT FOUND OR NOT public.is_staff(auth.uid()) THEN RAISE EXCEPTION 'Invoice not found'; END IF; IF d.sale_id IS NULL THEN RETURN NULL; END IF; SELECT coalesce(sum(p.amount/nullif(p.exchange_rate,0)),0) INTO amount FROM public.sale_payments p WHERE sale_id=d.sale_id AND public.is_account_method(method); SELECT coalesce(sum(r.amount),0) INTO credits FROM public.refunds r WHERE r.sale_id=d.sale_id AND public.is_account_method(method); SELECT coalesce(sum(a.amount),0) INTO paid FROM public.invoice_payment_allocations a WHERE document_id=d.id; RETURN greatest(round(amount-credits-paid,2),0); END $function$
;
CREATE OR REPLACE FUNCTION public.is_account_method(p text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ SELECT coalesce((SELECT is_account FROM public.payment_types WHERE code=p AND store_id=public.current_store_id()),false) $function$
;
CREATE OR REPLACE FUNCTION public.is_cash_method(p text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ SELECT coalesce((SELECT is_cash FROM public.payment_types WHERE code=p AND store_id=public.current_store_id()),false) $function$
;
CREATE OR REPLACE FUNCTION public.is_owner_admin(_user_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ SELECT public.is_staff(_user_id) AND EXISTS(SELECT 1 FROM public.user_roles WHERE user_id=_user_id AND store_id=public.current_store_id() AND role IN ('admin','owner')) $function$
;
CREATE OR REPLACE FUNCTION public.is_staff(_user_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ SELECT EXISTS(SELECT 1 FROM public.user_roles r JOIN public.profiles p ON p.id=r.user_id JOIN public.store_memberships m ON m.user_id=p.id WHERE r.user_id=_user_id AND p.active AND m.store_id=r.store_id AND (auth.uid() IS NULL OR m.store_id=public.current_store_id())) $function$
;
CREATE OR REPLACE FUNCTION public.issue_credit_note(p_refund uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE r record; s record; result uuid; cname text; BEGIN SELECT * INTO r FROM public.refunds WHERE id=p_refund AND store_id=public.current_store_id() FOR UPDATE; IF NOT FOUND OR NOT public.can_refund(auth.uid()) THEN RAISE EXCEPTION 'Refund not available'; END IF; SELECT id INTO result FROM public.sales_documents WHERE refund_id=p_refund; IF FOUND THEN RETURN result; END IF; IF jsonb_array_length(r.returned_lines)=0 THEN RAISE EXCEPTION 'This older refund has no item snapshot; issuance is blocked'; END IF; SELECT * INTO s FROM public.sales WHERE id=r.sale_id; SELECT name INTO cname FROM public.customers WHERE id=s.customer_id; INSERT INTO public.sales_documents(number,kind,status,customer_id,customer_name,currency,exchange_rate,lines,subtotal,total,notes,sale_id,refund_id) VALUES(public.next_document_number('credit_note'),'credit_note','issued',s.customer_id,coalesce(cname,''),s.currency,s.exchange_rate,r.returned_lines,r.amount,r.amount,r.reason,s.id,r.id) RETURNING id INTO result; RETURN result; END $function$
;
CREATE OR REPLACE FUNCTION public.issue_sale_invoice(p_sale uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE s record; result uuid; snap jsonb; cname text; BEGIN SELECT * INTO s FROM public.sales WHERE id=p_sale AND store_id=public.current_store_id() FOR UPDATE; IF NOT FOUND OR NOT public.is_staff(auth.uid()) THEN RAISE EXCEPTION 'Sale not found'; END IF; SELECT id INTO result FROM public.sales_documents WHERE sale_id=p_sale AND kind='invoice'; IF FOUND THEN RETURN result; END IF; SELECT coalesce(jsonb_agg(jsonb_build_object('product_id',product_id,'name',name,'quantity',quantity,'unit_price',unit_price,'line_total',line_total)),'[]'::jsonb) INTO snap FROM public.sale_items WHERE sale_id=p_sale; SELECT name INTO cname FROM public.customers WHERE id=s.customer_id; INSERT INTO public.sales_documents(number,kind,status,customer_id,customer_name,currency,exchange_rate,lines,subtotal,discount,total,sale_id) VALUES(public.next_document_number('invoice'),'invoice','issued',s.customer_id,coalesce(cname,''),s.currency,s.exchange_rate,snap,s.subtotal,s.discount,s.total,s.id) RETURNING id INTO result; RETURN result; END $function$
;
CREATE OR REPLACE FUNCTION public.log_activity()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE d text; a text; u uuid := auth.uid();
BEGIN
  CASE TG_TABLE_NAME
    WHEN 'sales' THEN a := 'sale'; d := NEW.sale_number || ' $' || NEW.total;
    WHEN 'refunds' THEN a := 'refund'; d := '$' || NEW.amount || ' — ' || NEW.reason;
    WHEN 'cashier_shifts' THEN
      IF TG_OP = 'INSERT' THEN a := 'shift_open'; d := NEW.shift_number;
      ELSIF NEW.status = 'closed' AND OLD.status <> 'closed' THEN a := 'shift_close'; d := NEW.shift_number || ' variance $' || coalesce(NEW.variance_usd, 0);
      ELSE RETURN NEW; END IF;
    WHEN 'shift_cash_movements' THEN a := NEW.type; d := NEW.currency || ' ' || NEW.amount || ' — ' || NEW.reason;
    WHEN 'expenses' THEN a := 'expense'; d := NEW.category || ' $' || NEW.amount;
    WHEN 'stock_movements' THEN
      IF NEW.type IN ('sale','refund') THEN RETURN NEW; END IF;
      a := 'stock_' || NEW.type; d := (SELECT name FROM products WHERE id = NEW.product_id) || ' ' || NEW.quantity;
    WHEN 'price_history' THEN a := 'price_change'; d := (SELECT name FROM products WHERE id = NEW.product_id) || ' → $' || NEW.selling_price;
    WHEN 'user_roles' THEN a := 'role_change'; d := (SELECT coalesce(username, full_name) FROM profiles WHERE id = NEW.user_id) || ' → ' || NEW.role;
    WHEN 'user_permissions' THEN a := 'access_change'; d := (SELECT coalesce(username, full_name) FROM profiles WHERE id = NEW.user_id) || ' ' || NEW.permission || '=' || NEW.allowed;
    WHEN 'customer_payments' THEN a := 'debt_payment'; d := NEW.payment_number || ' $' || NEW.amount;
    WHEN 'customer_adjustments' THEN a := 'balance_' || NEW.kind; d := '$' || NEW.amount || ' — ' || NEW.note;
    ELSE a := TG_TABLE_NAME;
  END CASE;
  INSERT INTO activity_log(user_id, action, details,store_id) VALUES (u, a, left(d, 200),NEW.store_id);
  RETURN NEW;
END $function$
;
CREATE OR REPLACE FUNCTION public.log_bin_location_change()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
 INSERT INTO public.activity_log(user_id,action,details,store_id) VALUES(auth.uid(),'bin_location_change',left((SELECT name FROM public.products WHERE id=NEW.product_id AND store_id=NEW.store_id) || ': ' || CASE WHEN TG_OP='UPDATE' THEN coalesce(nullif(OLD.location,''),'Unassigned') ELSE 'Unassigned' END || ' → ' || coalesce(nullif(NEW.location,''),'Unassigned'),200),NEW.store_id);
 RETURN NEW;
END $function$
;
CREATE OR REPLACE FUNCTION public.log_event(p_action text, p_details text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Not signed in'; END IF;
  IF p_action NOT IN ('login','logout','pin_login','drawer_open') THEN RAISE EXCEPTION 'Unknown event'; END IF;
  INSERT INTO activity_log(user_id, action, details) VALUES (auth.uid(), p_action, left(p_details, 200));
END $function$
;
CREATE OR REPLACE FUNCTION public.log_price_change()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if tg_op = 'INSERT' or new.selling_price is distinct from old.selling_price or new.cost_price is distinct from old.cost_price then
    insert into price_history (product_id, selling_price, cost_price) values (new.id, new.selling_price, new.cost_price);
  end if;
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.log_rate_change()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ BEGIN IF TG_OP='INSERT' OR NEW.zig_rate IS DISTINCT FROM OLD.zig_rate OR NEW.rand_rate IS DISTINCT FROM OLD.rand_rate THEN INSERT INTO public.rate_history(zig_rate,rand_rate,store_id) VALUES(NEW.zig_rate,NEW.rand_rate,NEW.store_id); END IF; RETURN NEW; END $function$
;
CREATE OR REPLACE FUNCTION public.next_document_number(p_kind text)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE v bigint; sid uuid:=public.current_store_id(); BEGIN IF sid IS NULL OR NOT public.is_staff(auth.uid()) THEN RAISE EXCEPTION 'Not authorised'; END IF; IF p_kind NOT IN ('quotation','invoice','credit_note') THEN RAISE EXCEPTION 'Invalid document type'; END IF; INSERT INTO public.document_counters(store_id,kind,value) VALUES(sid,p_kind,1) ON CONFLICT(store_id,kind) DO UPDATE SET value=document_counters.value+1 RETURNING value INTO v; RETURN CASE p_kind WHEN 'quotation' THEN 'QT-' WHEN 'invoice' THEN 'INV-' ELSE 'CN-' END||lpad(v::text,6,'0'); END $function$
;
CREATE OR REPLACE FUNCTION public.open_offline_shift(p_id uuid, p_opened_at timestamp with time zone, p_float_usd numeric, p_float_zig numeric, p_float_zar numeric)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE v record;
BEGIN
  IF NOT public.is_staff(auth.uid()) OR public.current_store_id() IS NULL THEN RAISE EXCEPTION 'Not authorised'; END IF;
  IF p_id IS NULL THEN RAISE EXCEPTION 'Missing shift reference'; END IF;
  IF least(coalesce(p_float_usd,0), coalesce(p_float_zig,0), coalesce(p_float_zar,0)) < 0 THEN RAISE EXCEPTION 'Float cannot be negative'; END IF;
  SELECT * INTO v FROM cashier_shifts WHERE id = p_id;
  IF found THEN
    IF v.cashier_id <> auth.uid() OR v.store_id IS DISTINCT FROM public.current_store_id() THEN RAISE EXCEPTION 'Shift belongs to someone else'; END IF;
    RETURN to_jsonb(v) || jsonb_build_object('duplicate', true);
  END IF;
  SELECT * INTO v FROM cashier_shifts WHERE cashier_id = auth.uid() AND status = 'open' AND store_id = public.current_store_id();
  IF found THEN RETURN to_jsonb(v) || jsonb_build_object('merged', true); END IF;
  INSERT INTO cashier_shifts (id, cashier_id, store_id, opened_at, opening_float_usd, opening_float_zig, opening_float_zar)
  VALUES (p_id, auth.uid(), public.current_store_id(),
          least(greatest(coalesce(p_opened_at, now()), now() - interval '7 days'), now()),
          coalesce(p_float_usd,0), coalesce(p_float_zig,0), coalesce(p_float_zar,0))
  RETURNING * INTO v;
  RETURN to_jsonb(v);
END $function$
;
CREATE OR REPLACE FUNCTION public.open_shift(p_float_usd numeric, p_float_zig numeric)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v record;
begin
  if not public.is_staff(auth.uid()) then raise exception 'Not authorised'; end if;
  if coalesce(p_float_usd,0) < 0 or coalesce(p_float_zig,0) < 0 then raise exception 'Float cannot be negative'; end if;
  if exists (select 1 from cashier_shifts where cashier_id = auth.uid() and status = 'open') then raise exception 'You already have an open shift'; end if;
  insert into cashier_shifts (cashier_id, opening_float_usd, opening_float_zig)
  values (auth.uid(), coalesce(p_float_usd,0), coalesce(p_float_zig,0)) returning * into v;
  return to_jsonb(v);
end $function$
;
CREATE OR REPLACE FUNCTION public.open_shift_three(p_float_usd numeric, p_float_zig numeric, p_float_zar numeric)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE r jsonb; BEGIN IF p_float_zar IS NULL OR p_float_zar<0 THEN RAISE EXCEPTION 'Invalid Rand float'; END IF; r:=public.open_shift(p_float_usd,p_float_zig); UPDATE public.cashier_shifts SET opening_float_zar=p_float_zar WHERE id=(r->>'id')::uuid AND store_id=public.current_store_id(); RETURN r||jsonb_build_object('opening_float_zar',p_float_zar); END $function$
;
CREATE OR REPLACE FUNCTION public.pay_supplier(p_supplier uuid, p_amount numeric, p_method text, p_reference text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not (public.can_manage_stock(auth.uid()) or public.has_role(auth.uid(),'accountant')) then raise exception 'Not authorised'; end if;
  if p_amount <= 0 then raise exception 'Amount must be positive'; end if;
  insert into supplier_payments (supplier_id, amount, method, reference, paid_by) values (p_supplier, p_amount, p_method, p_reference, auth.uid());
end $function$
;
CREATE OR REPLACE FUNCTION public.post_expense(p_date date, p_category text, p_description text, p_amount numeric, p_currency text, p_method text, p_reference text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE v_rate numeric := 1; v_id uuid;
BEGIN
  IF NOT public.can_post_expense(auth.uid()) THEN RAISE EXCEPTION 'You are not allowed to post expenses'; END IF;
  IF p_amount IS NULL OR p_amount <= 0 THEN RAISE EXCEPTION 'Amount must be more than zero'; END IF;
  IF coalesce(trim(p_category),'') = '' THEN RAISE EXCEPTION 'Choose a category'; END IF;
  SELECT public.currency_rate(p_currency,zig_rate,rand_rate) INTO v_rate FROM public.settings WHERE store_id=public.current_store_id();
  INSERT INTO public.expenses(expense_date, category, description, amount, currency, original_amount, exchange_rate, method, reference, posted_by)
  VALUES (coalesce(p_date, current_date), trim(p_category), nullif(trim(p_description),''), round(p_amount / v_rate, 2), p_currency, p_amount, v_rate, p_method, nullif(trim(p_reference),''), auth.uid())
  RETURNING id INTO v_id;
  RETURN v_id;
END $function$
;
CREATE OR REPLACE FUNCTION public.post_grn_draft(p_id uuid, p_version integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE d public.grn_drafts; result jsonb; items jsonb; v_date date; v_today date := (now() AT TIME ZONE 'Africa/Harare')::date; v_at timestamptz; BEGIN IF public.current_store_id() IS NULL OR NOT public.can_manage_stock(auth.uid()) THEN RAISE EXCEPTION 'Not authorised'; END IF; SELECT * INTO d FROM public.grn_drafts WHERE id=p_id AND store_id=public.current_store_id() FOR UPDATE; IF NOT FOUND THEN RAISE EXCEPTION 'Draft not found'; END IF; IF d.posted_grn_id IS NOT NULL THEN SELECT jsonb_build_object('id',id,'grn_number',grn_number) INTO result FROM public.grns WHERE id=d.posted_grn_id AND store_id=d.store_id; RETURN result; END IF; IF d.version<>p_version THEN RAISE EXCEPTION 'Draft changed. Reopen and review it again.'; END IF;
v_date := coalesce(nullif(d.payload->>'delivery_date','')::date, v_today);
IF v_date > v_today THEN RAISE EXCEPTION 'Delivery date cannot be in the future'; END IF;
IF v_date < v_today - 366 THEN RAISE EXCEPTION 'Delivery date cannot be more than a year ago'; END IF;
SELECT jsonb_agg(jsonb_build_object('product_id',x->>'product_id','quantity',(x->>'quantity')::numeric,'unit_cost',(x->>'unit_cost')::numeric)) INTO items FROM jsonb_array_elements(d.payload->'lines') x WHERE coalesce(x->>'product_id','')<>'' OR coalesce(x->>'quantity','')<>'' OR coalesce(x->>'unit_cost','')<>'';
result:=public.receive_goods_currency((d.payload->>'supplier')::uuid,d.payload->>'invoice',items,coalesce(nullif(d.payload->>'paid',''),'0')::numeric,d.payload->>'note',d.payload->>'currency',(d.payload->>'rate')::numeric,d.payload->>'method'); IF (result->>'id') IS NULL THEN RAISE EXCEPTION 'Receipt could not be linked'; END IF;
IF v_date < v_today THEN
  v_at := (v_date::timestamp + time '12:00') AT TIME ZONE 'Africa/Harare';
  UPDATE public.grns SET created_at=v_at WHERE id=(result->>'id')::uuid AND store_id=d.store_id;
  UPDATE public.stock_movements SET created_at=v_at WHERE store_id=d.store_id AND type='purchase' AND reference=result->>'grn_number';
END IF;
UPDATE public.grn_drafts SET posted_grn_id=(result->>'id')::uuid,version=version+1,updated_at=now() WHERE id=d.id; RETURN result; END $function$
;
CREATE OR REPLACE FUNCTION public.post_journal(p_date date, p_memo text, p_lines jsonb)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE v_id uuid; v_no text; v_dr numeric; v_cr numeric; l jsonb;
BEGIN
  IF NOT public.can_view_accounts(auth.uid()) THEN RAISE EXCEPTION 'Only the Owner, Manager or Accountant can post journals'; END IF;
  IF coalesce(trim(p_memo),'')='' THEN RAISE EXCEPTION 'Give the journal a description'; END IF;
  IF p_date > current_date THEN RAISE EXCEPTION 'Journal date cannot be in the future'; END IF;
  SELECT coalesce(sum((x->>'debit')::numeric),0), coalesce(sum((x->>'credit')::numeric),0) INTO v_dr, v_cr FROM jsonb_array_elements(p_lines) x;
  IF jsonb_array_length(p_lines) < 2 THEN RAISE EXCEPTION 'A journal needs at least two lines'; END IF;
  IF v_dr <= 0 OR round(v_dr,2) <> round(v_cr,2) THEN RAISE EXCEPTION 'Debits (%) must equal credits (%)', round(v_dr,2), round(v_cr,2); END IF;
  INSERT INTO public.journal_entries(entry_date,memo,posted_by) VALUES (p_date,trim(p_memo),auth.uid()) RETURNING id, journal_number INTO v_id, v_no;
  FOR l IN SELECT * FROM jsonb_array_elements(p_lines) LOOP
    IF NOT EXISTS (SELECT 1 FROM public.gl_accounts WHERE code=l->>'account' AND store_id=public.current_store_id() AND active) THEN RAISE EXCEPTION 'Unknown account %', l->>'account'; END IF;
    IF coalesce((l->>'debit')::numeric,0) > 0 AND coalesce((l->>'credit')::numeric,0) > 0 THEN RAISE EXCEPTION 'A line can be a debit or a credit, not both'; END IF;
    INSERT INTO public.journal_lines(entry_id,account_code,debit,credit) VALUES (v_id, l->>'account', round(coalesce((l->>'debit')::numeric,0),2), round(coalesce((l->>'credit')::numeric,0),2));
  END LOOP;
  RETURN v_no;
END $function$
;
CREATE OR REPLACE FUNCTION public.post_sales_invoice(p_document uuid, p_payments jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE d record; result jsonb; items jsonb; s record; BEGIN SELECT * INTO d FROM public.sales_documents WHERE id=p_document AND store_id=public.current_store_id() FOR UPDATE; IF NOT FOUND OR d.kind<>'invoice' OR NOT public.is_staff(auth.uid()) THEN RAISE EXCEPTION 'Invoice not found'; END IF; IF d.sale_id IS NOT NULL THEN RETURN jsonb_build_object('id',d.sale_id,'duplicate',true); END IF; IF d.status<>'draft' THEN RAISE EXCEPTION 'Invoice is not a draft'; END IF; IF d.customer_id IS NULL THEN RAISE EXCEPTION 'Choose a customer for this invoice'; END IF; SELECT jsonb_agg(jsonb_build_object('product_id',x->>'product_id','quantity',x->'quantity','price',x->'unit_price')) INTO items FROM jsonb_array_elements(d.lines) x; result:=public.complete_sale(items,p_payments,d.discount,d.currency,d.customer_id); SELECT * INTO s FROM public.sales WHERE id=(result->>'id')::uuid; UPDATE public.sales_documents SET sale_id=s.id,status='issued',exchange_rate=s.exchange_rate,subtotal=s.subtotal,total=s.total,updated_at=now() WHERE id=d.id; RETURN result; END $function$
;
CREATE OR REPLACE FUNCTION public.prevent_oversold_sale_line()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE available numeric; product_name text; reserved numeric;
BEGIN
 SELECT stock,name INTO available,product_name FROM public.products WHERE id=NEW.product_id AND store_id=NEW.store_id FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Product is unavailable in this store'; END IF;
 IF NEW.quantity IS NULL OR NEW.quantity<=0 THEN RAISE EXCEPTION 'Enter a positive quantity'; END IF;
 SELECT coalesce(sum(quantity),0) INTO reserved FROM public.sale_items WHERE sale_id=NEW.sale_id AND product_id=NEW.product_id;
 -- Every existing sale routine deducts stock after inserting each line. available already reflects prior lines.
 IF available<=0 OR NEW.quantity>available THEN RAISE EXCEPTION 'Cannot sell %: only % available',product_name,available; END IF;
 RETURN NEW;
END $function$
;
CREATE OR REPLACE FUNCTION public.protect_vendor_store_billing()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
BEGIN
 IF EXISTS(SELECT 1 FROM public.stores s WHERE s.id=OLD.store_id AND s.is_vendor_store) THEN
  IF NEW.store_id IS DISTINCT FROM OLD.store_id OR NEW.billing_exempt IS DISTINCT FROM true THEN
   RAISE EXCEPTION 'The vendor store is permanently free for every till';
  END IF;
 END IF;
 RETURN NEW;
END $function$
;
CREATE OR REPLACE FUNCTION public.protect_vendor_store_identity()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$ BEGIN IF OLD.is_vendor_store AND (NOT NEW.is_vendor_store OR NOT NEW.billing_exempt) THEN RAISE EXCEPTION 'The vendor store stays permanently free'; END IF; IF auth.uid() IS NOT NULL AND (NEW.is_vendor_store IS DISTINCT FROM OLD.is_vendor_store OR NEW.billing_exempt IS DISTINCT FROM OLD.billing_exempt OR NEW.trial_started_at IS DISTINCT FROM OLD.trial_started_at OR NEW.trial_ends_at IS DISTINCT FROM OLD.trial_ends_at) THEN RAISE EXCEPTION 'Trial and exemption fields require vendor approval'; END IF; RETURN NEW; END $function$
;
CREATE OR REPLACE FUNCTION public.raise_debtor_interest()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE sid uuid := public.current_store_id(); v_rate numeric; v_days int; v_period text := to_char(current_date,'YYYY-MM'); n int := 0; r record;
BEGIN
  IF sid IS NULL OR NOT public.can_adjust_customer_balance() THEN RAISE EXCEPTION 'You do not have permission to raise debtor interest'; END IF;
  SELECT debtor_interest_rate, interest_after_days INTO v_rate, v_days FROM public.settings WHERE store_id=sid LIMIT 1;
  IF coalesce(v_rate,0) <= 0 THEN RETURN 0; END IF;
  FOR r IN SELECT * FROM public.debtor_overdue(current_date, v_days) LOOP
    IF round(r.amount*v_rate/100,2) > 0 THEN
      INSERT INTO public.customer_adjustments (customer_id, kind, amount, note, created_by, period, store_id)
      VALUES (r.customer_id, 'interest', round(r.amount*v_rate/100,2),
        'Interest '||v_rate||'% on overdue $'||to_char(r.amount,'FM999999990.00')||' for '||v_period, auth.uid(), v_period, sid)
      ON CONFLICT DO NOTHING;
      IF FOUND THEN n := n + 1; END IF;
    END IF;
  END LOOP;
  RETURN n;
END $function$
;
CREATE OR REPLACE FUNCTION public.receive_customer_payment(p_customer uuid, p_amount numeric, p_currency text, p_method text, p_reference text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_uid uuid := auth.uid(); v_rate numeric; v_usd numeric; v_shift uuid; v_id uuid; v_name text;
begin
  if not public.is_staff(v_uid) then raise exception 'Not authorised'; end if;
  if p_amount is null or p_amount <= 0 then raise exception 'Enter an amount above zero'; end if;
  select name into v_name from customers where id = p_customer and store_id=public.current_store_id();
  if v_name is null then raise exception 'Customer not found'; end if;
  if not exists (select 1 from payment_types where code = p_method and not is_account) then raise exception 'Unknown payment type: %', p_method; end if;
  select public.currency_rate(p_currency,zig_rate,rand_rate) into v_rate from settings where store_id=public.current_store_id();
  v_usd := round(p_amount / v_rate,2);
  if public.is_cash_method(p_method) then
    select id into v_shift from cashier_shifts where cashier_id = v_uid and status = 'open';
    if v_shift is null then raise exception 'Open a shift to take cash from a customer'; end if;
    insert into shift_cash_movements (shift_id, type, currency, amount, reason, user_id)
    values (v_shift, 'paid_in', p_currency, p_amount, 'Debt payment from ' || v_name, v_uid);
  end if;
  insert into customer_payments (customer_id, amount, currency, original_amount, exchange_rate, method, reference, shift_id, received_by)
  values (p_customer, v_usd, coalesce(p_currency,'USD'), p_amount, v_rate, p_method, p_reference, v_shift, v_uid)
  returning id into v_id;
  return v_id;
end $function$
;
CREATE OR REPLACE FUNCTION public.receive_goods(p_supplier uuid, p_invoice text, p_items jsonb, p_paid numeric, p_note text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_uid uuid := auth.uid(); v_id uuid; v_no text; v_total numeric := 0; it jsonb; p record; v_qty numeric; v_cost numeric; v_new numeric;
BEGIN
 IF NOT EXISTS(SELECT 1 FROM public.suppliers WHERE id=p_supplier AND store_id=public.current_store_id()) THEN RAISE EXCEPTION 'Supplier not found'; END IF;
  if not public.can_manage_stock(v_uid) then raise exception 'Not authorised'; end if;
  if jsonb_array_length(p_items) = 0 then raise exception 'Add at least one item'; end if;
  for it in select * from jsonb_array_elements(p_items) loop
    v_qty := (it->>'quantity')::numeric; v_cost := (it->>'unit_cost')::numeric;
    if v_qty <= 0 or v_cost < 0 then raise exception 'Invalid quantity or cost'; end if;
    v_total := v_total + round(v_qty * v_cost, 2);
  end loop;
  insert into grns (supplier_id, invoice_number, total, note, received_by) values (p_supplier, p_invoice, v_total, p_note, v_uid)
  returning id, grn_number into v_id, v_no;
  for it in select * from jsonb_array_elements(p_items) loop
    select * into p from products where store_id=public.current_store_id() AND id = (it->>'product_id')::uuid for update;
    if not found then raise exception 'Product not found'; end if;
    v_qty := (it->>'quantity')::numeric; v_cost := (it->>'unit_cost')::numeric;
    insert into grn_items (grn_id, product_id, name, quantity, unit_cost, line_total) values (v_id, p.id, p.name, v_qty, v_cost, round(v_qty*v_cost,2));
    update products set stock = stock + v_qty, cost_price = v_cost where id = p.id returning stock into v_new;
    insert into stock_movements (product_id, type, quantity, balance_after, reference, user_id) values (p.id, 'purchase', v_qty, v_new, v_no, v_uid);
  end loop;
  if coalesce(p_paid,0) > 0 then
    insert into supplier_payments (supplier_id, amount, method, reference, paid_by) values (p_supplier, p_paid, 'cash', v_no, v_uid);
  end if;
  return jsonb_build_object('id', v_id, 'grn_number', v_no, 'total', v_total);
end $function$
;
CREATE OR REPLACE FUNCTION public.receive_goods_currency(p_supplier uuid, p_invoice text, p_items jsonb, p_paid numeric, p_note text, p_currency text, p_rate numeric, p_method text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE v_items jsonb; v_result jsonb; v_total numeric; v_id uuid; it jsonb;
BEGIN
 IF NOT public.can_manage_stock(auth.uid()) THEN RAISE EXCEPTION 'Not authorised'; END IF;
 IF p_currency NOT IN ('USD','ZiG','ZAR') OR p_currency IS NULL THEN RAISE EXCEPTION 'Invalid currency'; END IF;
 IF p_rate IS NULL OR p_rate<=0 OR p_rate::text IN ('NaN','Infinity','-Infinity') OR (p_currency='USD' AND p_rate<>1) THEN RAISE EXCEPTION 'Enter a positive exchange rate (USD must be 1)'; END IF;
 IF p_items IS NULL OR jsonb_typeof(p_items)<>'array' THEN RAISE EXCEPTION 'Add receipt lines'; END IF;
 IF jsonb_array_length(p_items)=0 THEN RAISE EXCEPTION 'Add receipt lines'; END IF;
 FOR it IN SELECT * FROM jsonb_array_elements(p_items) LOOP
  IF (it->>'product_id') IS NULL OR (it->>'quantity') IS NULL OR (it->>'unit_cost') IS NULL OR (it->>'quantity')::numeric<=0 OR (it->>'unit_cost')::numeric<0 OR (it->>'quantity')::numeric::text IN ('NaN','Infinity','-Infinity') OR (it->>'unit_cost')::numeric::text IN ('NaN','Infinity','-Infinity') THEN RAISE EXCEPTION 'Complete every quantity and cost'; END IF;
 END LOOP;
 SELECT sum(round((x->>'quantity')::numeric*(x->>'unit_cost')::numeric,2)),jsonb_agg(jsonb_build_object('product_id',x->>'product_id','quantity',(x->>'quantity')::numeric,'unit_cost',(x->>'unit_cost')::numeric/p_rate)) INTO v_total,v_items FROM jsonb_array_elements(p_items) x;
 IF p_paid IS NULL OR p_paid<0 OR p_paid>v_total OR p_paid::text IN ('NaN','Infinity','-Infinity') THEN RAISE EXCEPTION 'Payment must be between zero and the invoice total'; END IF;
 IF p_paid>0 AND NOT EXISTS(SELECT 1 FROM payment_types WHERE code=p_method AND active AND NOT is_account) THEN RAISE EXCEPTION 'Choose an active payment type'; END IF;
 v_result:=public.receive_goods(p_supplier,p_invoice,v_items,0,p_note);
 v_id:=(v_result->>'id')::uuid;
 UPDATE grns SET currency=p_currency,exchange_rate=p_rate,original_total=v_total WHERE id=v_id;
 UPDATE grn_items SET original_unit_cost=unit_cost*p_rate WHERE grn_id=v_id;
 IF p_paid>0 THEN INSERT INTO supplier_payments(supplier_id,amount,method,reference,paid_by) VALUES(p_supplier,round(p_paid/p_rate,2),p_method,v_result->>'grn_number',auth.uid()); END IF;
 RETURN v_result;
END $function$
;
CREATE OR REPLACE FUNCTION public.receive_invoice_payment(p_document uuid, p_amount numeric, p_currency text, p_method text, p_reference text, p_client_ref uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE d record; result uuid; rate numeric; usd numeric; existing record; BEGIN SELECT * INTO d FROM public.sales_documents WHERE id=p_document AND store_id=public.current_store_id() AND kind='invoice' AND status='issued' FOR UPDATE; IF NOT FOUND OR NOT public.is_staff(auth.uid()) OR p_client_ref IS NULL THEN RAISE EXCEPTION 'Invoice not available'; END IF; SELECT payment_id INTO result FROM public.invoice_payment_allocations WHERE store_id=public.current_store_id() AND client_ref=p_client_ref; IF FOUND THEN RETURN result; END IF; SELECT public.currency_rate(p_currency,zig_rate,rand_rate) INTO rate FROM public.settings WHERE store_id=public.current_store_id(); usd:=round(p_amount/rate,2); IF usd<=0 OR usd>public.invoice_outstanding(d.id)+0.005 THEN RAISE EXCEPTION 'Payment exceeds this invoice outstanding balance'; END IF; result:=public.receive_customer_payment(d.customer_id,p_amount,p_currency,p_method,p_reference); INSERT INTO public.invoice_payment_allocations(document_id,payment_id,amount,client_ref) VALUES(d.id,result,usd,p_client_ref); RETURN result; END $function$
;
CREATE OR REPLACE FUNCTION public.receive_offline_customer_payment(p_client_ref text, p_customer uuid, p_amount numeric, p_currency text, p_method text, p_reference text, p_paid_at timestamp with time zone, p_shift uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_uid uuid := auth.uid(); sid uuid := public.current_store_id(); v_rate numeric; v_rand numeric; v_zig numeric; v_usd numeric; v_shift uuid; v_opened timestamptz; v_id uuid; v_name text; v_when timestamptz;
begin
  if not public.is_staff(v_uid) then raise exception 'Not authorised'; end if;
  if coalesce(p_client_ref,'') = '' then raise exception 'Missing offline reference'; end if;
  PERFORM pg_advisory_xact_lock(hashtextextended(sid::text || ':pay:' || p_client_ref, 0));
  select id into v_id from customer_payments where store_id = sid and client_ref = p_client_ref;
  if v_id is not null then return v_id; end if;
  if p_amount is null or p_amount <= 0 then raise exception 'Enter an amount above zero'; end if;
  select name into v_name from customers where id = p_customer and store_id = sid;
  if v_name is null then raise exception 'Customer not found'; end if;
  if not exists (select 1 from payment_types where code = p_method and store_id = sid and not is_account) then raise exception 'Unknown payment type: %', p_method; end if;
  v_when := least(coalesce(p_paid_at, now()), now());
  select zig_rate, rand_rate into v_zig, v_rand from rate_history where store_id = sid and effective_from <= v_when order by effective_from desc limit 1;
  if v_zig is null then select zig_rate, rand_rate into v_zig, v_rand from settings where store_id = sid; end if;
  v_rate := public.currency_rate(coalesce(p_currency,'USD'), v_zig, v_rand);
  v_usd := round(p_amount / v_rate, 2);
  select id, opened_at into v_shift, v_opened from cashier_shifts where id = p_shift and cashier_id = v_uid and store_id = sid;
  if v_shift is null then select id, opened_at into v_shift, v_opened from cashier_shifts where cashier_id = v_uid and status = 'open' and store_id = sid; end if;
  if public.is_cash_method(p_method) then
    if v_shift is null then raise exception 'No shift found for this offline cash payment'; end if;
    v_when := greatest(v_when, v_opened);
    insert into shift_cash_movements (shift_id, type, currency, amount, reason, user_id, created_at)
    values (v_shift, 'paid_in', coalesce(p_currency,'USD'), p_amount, 'Debt payment from ' || v_name, v_uid, v_when);
  end if;
  insert into customer_payments (customer_id, amount, currency, original_amount, exchange_rate, method, reference, shift_id, received_by, created_at, client_ref)
  values (p_customer, v_usd, coalesce(p_currency,'USD'), p_amount, v_rate, p_method, p_reference, v_shift, v_uid, v_when, p_client_ref)
  returning id into v_id;
  return v_id;
end $function$
;
CREATE OR REPLACE FUNCTION public.record_cash_movement(p_type text, p_currency text, p_amount numeric, p_reason text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_shift uuid;
begin
  if p_type not in ('cash_drop','paid_out','paid_in') then raise exception 'Bad type'; end if;
  if p_currency not in ('USD','ZiG','ZAR') then raise exception 'Bad currency'; end if;
  if coalesce(p_amount,0) <= 0 then raise exception 'Amount must be more than zero'; end if;
  if coalesce(trim(p_reason),'') = '' then raise exception 'A reason is required'; end if;
  select id into v_shift from cashier_shifts where cashier_id = auth.uid() and status = 'open';
  if v_shift is null then raise exception 'Open a shift first'; end if;
  insert into shift_cash_movements (shift_id, type, currency, amount, reason, user_id)
  values (v_shift, p_type, p_currency, round(p_amount,2), p_reason, auth.uid());
end $function$
;
CREATE OR REPLACE FUNCTION public.record_count(p_stocktake uuid, p_product uuid, p_qty numeric)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not public.can_manage_stock(auth.uid()) then raise exception 'Not authorised'; end if;
  if not exists (select 1 from stocktakes where id=p_stocktake AND store_id=public.current_store_id() and status='counting') then raise exception 'Stocktake is closed'; end if;
  if p_qty is not null and p_qty < 0 then raise exception 'Count cannot be negative'; end if;
  update stocktake_items set counted_qty=p_qty where stocktake_id=p_stocktake and product_id=p_product;
end $function$
;
CREATE OR REPLACE FUNCTION public.record_drawing(p_kind text, p_currency text, p_amount numeric, p_items jsonb, p_note text)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE v_store uuid := public.current_store_id(); v_rate numeric := 1; v_usd numeric := 0; v_shift uuid;
  v_items jsonb := '[]'::jsonb; it jsonb; v_p record; v_qty numeric; v_bal numeric; v_jid uuid; v_no text;
BEGIN
  IF NOT public.is_owner_admin(auth.uid()) THEN RAISE EXCEPTION 'Only the owner can record drawings'; END IF;
  IF p_kind = 'cash' THEN
    IF p_currency NOT IN ('USD','ZiG','ZAR') THEN RAISE EXCEPTION 'Bad currency'; END IF;
    IF coalesce(p_amount,0) <= 0 THEN RAISE EXCEPTION 'Amount must be more than zero'; END IF;
    SELECT CASE p_currency WHEN 'ZiG' THEN zig_rate WHEN 'ZAR' THEN rand_rate ELSE 1 END INTO v_rate FROM settings WHERE store_id = v_store LIMIT 1;
    IF coalesce(v_rate,0) <= 0 THEN RAISE EXCEPTION 'Set the % rate first', p_currency; END IF;
    v_usd := round(p_amount / v_rate, 2);
    SELECT id INTO v_shift FROM cashier_shifts WHERE cashier_id = auth.uid() AND status = 'open' AND store_id = v_store LIMIT 1;
    IF v_shift IS NOT NULL THEN
      INSERT INTO shift_cash_movements (shift_id, type, currency, amount, reason, user_id, store_id)
      VALUES (v_shift, 'paid_out', p_currency, round(p_amount,2), 'Owner drawing' || coalesce(': '||nullif(trim(p_note),''),''), auth.uid(), v_store);
    END IF;
  ELSIF p_kind = 'goods' THEN
    IF jsonb_typeof(p_items) <> 'array' OR jsonb_array_length(p_items) = 0 THEN RAISE EXCEPTION 'Add at least one product'; END IF;
    FOR it IN SELECT * FROM jsonb_array_elements(p_items) LOOP
      v_qty := (it->>'quantity')::numeric;
      IF v_qty IS NULL OR v_qty <= 0 THEN RAISE EXCEPTION 'Quantities must be more than zero'; END IF;
      SELECT id, name, cost_price INTO v_p FROM products WHERE id = (it->>'product_id')::uuid AND store_id = v_store FOR UPDATE;
      IF NOT FOUND THEN RAISE EXCEPTION 'Product not found'; END IF;
      UPDATE products SET stock = stock - v_qty WHERE id = v_p.id RETURNING stock INTO v_bal;
      INSERT INTO stock_movements(product_id, type, quantity, balance_after, note, user_id, store_id)
      VALUES (v_p.id, 'drawing', -v_qty, v_bal, 'Owner drawing' || coalesce(': '||nullif(trim(p_note),''),''), auth.uid(), v_store);
      v_usd := v_usd + round(v_qty * v_p.cost_price, 2);
      v_items := v_items || jsonb_build_array(jsonb_build_object('product_id', v_p.id, 'name', v_p.name, 'quantity', v_qty, 'unit_cost', v_p.cost_price));
    END LOOP;
    IF v_usd <= 0 THEN RAISE EXCEPTION 'These products have no cost price'; END IF;
  ELSE RAISE EXCEPTION 'Choose cash or goods'; END IF;

  INSERT INTO journal_entries(entry_date, memo, posted_by, store_id)
  VALUES (current_date, 'Owner drawing (' || p_kind || ')' || coalesce(': '||nullif(trim(p_note),''),''), auth.uid(), v_store)
  RETURNING id, journal_number INTO v_jid, v_no;
  INSERT INTO journal_lines(entry_id, account_code, debit, credit, store_id) VALUES
    (v_jid, '3200', v_usd, 0, v_store),
    (v_jid, CASE WHEN p_kind = 'cash' THEN '1000' ELSE '1200' END, 0, v_usd, v_store);

  INSERT INTO owner_drawings(store_id, kind, currency, original_amount, exchange_rate, value_usd, items, note, shift_id, journal_number, taken_by)
  VALUES (v_store, p_kind, CASE WHEN p_kind='cash' THEN p_currency ELSE 'USD' END, CASE WHEN p_kind='cash' THEN round(p_amount,2) ELSE v_usd END,
    v_rate, v_usd, v_items, coalesce(trim(p_note),''), v_shift, v_no, auth.uid());
  RETURN v_no;
END $function$
;
CREATE OR REPLACE FUNCTION public.record_offline_cash_movement(p_client_ref text, p_shift uuid, p_type text, p_currency text, p_amount numeric, p_reason text, p_at timestamp with time zone)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_uid uuid := auth.uid(); sid uuid := public.current_store_id(); v_id uuid; v_shift uuid; v_opened timestamptz; v_closed timestamptz; v_when timestamptz;
begin
  if not public.is_staff(v_uid) then raise exception 'Not authorised'; end if;
  if coalesce(p_client_ref,'') = '' then raise exception 'Missing offline reference'; end if;
  PERFORM pg_advisory_xact_lock(hashtextextended(sid::text || ':move:' || p_client_ref, 0));
  select id into v_id from shift_cash_movements where store_id = sid and client_ref = p_client_ref;
  if v_id is not null then return v_id; end if;
  if p_type not in ('cash_drop','paid_out','paid_in') then raise exception 'Bad type'; end if;
  if p_currency not in ('USD','ZiG','ZAR') then raise exception 'Bad currency'; end if;
  if coalesce(p_amount,0) <= 0 then raise exception 'Amount must be more than zero'; end if;
  if coalesce(trim(p_reason),'') = '' then raise exception 'A reason is required'; end if;
  select id, opened_at, closed_at into v_shift, v_opened, v_closed from cashier_shifts where id = p_shift and cashier_id = v_uid and store_id = sid;
  if v_shift is null then raise exception 'No shift found for this offline cash movement'; end if;
  v_when := greatest(least(coalesce(p_at, now()), now(), coalesce(v_closed, now())), v_opened);
  insert into shift_cash_movements (shift_id, type, currency, amount, reason, user_id, created_at, client_ref, store_id)
  values (v_shift, p_type, p_currency, round(p_amount,2), p_reason, v_uid, v_when, p_client_ref, sid)
  returning id into v_id;
  return v_id;
end $function$
;
CREATE OR REPLACE FUNCTION public.record_register_event(p_id uuid, p_register_id text, p_device_id uuid, p_action text, p_details jsonb, p_occurred_at timestamp with time zone)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE s uuid:=public.current_store_id(); BEGIN
 IF NOT public.is_staff(auth.uid()) OR NOT EXISTS(SELECT 1 FROM public.register_device_claims WHERE store_id=s AND register_id=p_register_id AND device_id=p_device_id) THEN RAISE EXCEPTION 'Assigned register required'; END IF;
 IF pg_column_size(p_details)>16384 THEN RAISE EXCEPTION 'Event too large'; END IF;
 INSERT INTO public.cashier_audit_trails(id,store_id,cashier_id,register_id,action,details,occurred_at) VALUES(p_id,s,auth.uid(),p_register_id,p_action,p_details,p_occurred_at) ON CONFLICT(id) DO NOTHING;
END $function$
;
CREATE OR REPLACE FUNCTION public.record_system_error(p_id uuid, p_register_id text, p_device_id uuid, p_category text, p_message text, p_occurred_at timestamp with time zone)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE s uuid:=public.current_store_id(); BEGIN
 IF NOT public.is_staff(auth.uid()) OR NOT EXISTS(SELECT 1 FROM public.register_device_claims WHERE store_id=s AND register_id=p_register_id AND device_id=p_device_id) THEN RAISE EXCEPTION 'Assigned register required'; END IF;
 INSERT INTO public.system_errors(id,store_id,cashier_id,register_id,category,message,occurred_at) VALUES(p_id,s,auth.uid(),p_register_id,p_category,left(p_message,1000),p_occurred_at) ON CONFLICT(id) DO NOTHING;
END $function$
;
CREATE OR REPLACE FUNCTION public.refund_sale(p_sale uuid, p_items jsonb, p_reason text, p_method text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_uid uuid := auth.uid(); v_sale record; it jsonb; si record; v_qty numeric; v_amt numeric := 0; v_new numeric; v_left numeric; v_shift uuid; v_refund uuid; v_lines jsonb:='[]';
begin
  if not public.can_refund(v_uid) then raise exception 'Only a supervisor or manager can process refunds'; end if;
  if coalesce(trim(p_reason),'') = '' then raise exception 'A reason is required'; end if;
  select * into v_sale from sales where id = p_sale AND store_id=public.current_store_id() for update;
  if not found then raise exception 'Sale not found'; end if;
  IF public.is_cash_method(p_method) AND NOT EXISTS(SELECT 1 FROM public.cashier_shifts WHERE cashier_id=v_uid AND status='open' AND store_id=public.current_store_id()) THEN RAISE EXCEPTION 'Open your shift for cash refunds'; END IF; IF public.is_account_method(p_method) AND (v_sale.customer_id IS NULL OR NOT EXISTS(SELECT 1 FROM public.sale_payments WHERE sale_id=p_sale AND public.is_account_method(method))) THEN RAISE EXCEPTION 'Account credit requires an account sale'; END IF; for it in select * from jsonb_array_elements(p_items) loop
    v_qty := (it->>'quantity')::numeric;
    if v_qty <= 0 then continue; end if;
    select * into si from sale_items where id = (it->>'sale_item_id')::uuid and sale_id = p_sale for update;
    if not found then raise exception 'Item not on this sale'; end if;
    if v_qty > si.quantity - si.refunded_qty then raise exception 'Cannot refund more than was sold for %', si.name; end if;
    v_lines:=v_lines||jsonb_build_array(jsonb_build_object('sale_item_id',si.id,'product_id',si.product_id,'name',si.name,'quantity',v_qty,'unit_price',si.unit_price,'line_total',round(si.unit_price*v_qty,2))); update sale_items set refunded_qty = refunded_qty + v_qty where id = si.id;
    v_amt := v_amt + round(si.unit_price * v_qty, 2);
    if si.product_id is not null then
      update products set stock = stock + v_qty where id = si.product_id returning stock into v_new;
      insert into stock_movements (product_id, type, quantity, balance_after, reference, note, user_id)
      values (si.product_id, 'return', v_qty, v_new, v_sale.sale_number, p_reason, v_uid);
    end if;
  end loop;
  if v_amt = 0 then raise exception 'Choose at least one item to refund'; end if;
  if v_sale.subtotal > 0 then v_amt := round(v_amt * v_sale.total / v_sale.subtotal, 2); end if;
  select id into v_shift from cashier_shifts where cashier_id = v_uid and status = 'open';
  if v_shift is null then
    select id into v_shift from cashier_shifts where id = v_sale.shift_id and status = 'open';
  end if;
  insert into refunds (sale_id, amount, reason, method, refunded_by, shift_id,returned_lines) values (p_sale, v_amt, p_reason, coalesce(p_method,'cash'), v_uid, v_shift,v_lines) RETURNING id INTO v_refund;
  select sum(quantity - refunded_qty) into v_left from sale_items where sale_id = p_sale;
  update sales set status = case when v_left <= 0 then 'refunded' else 'partially_refunded' end where id = p_sale;
  return jsonb_build_object('amount', v_amt,'refund_id',v_refund);
end $function$
;
CREATE OR REPLACE FUNCTION public.register_availability(p_device_id uuid)
 RETURNS TABLE(register_id text, assigned_here boolean, in_use boolean, last_seen timestamp with time zone)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
 SELECT r.id, coalesce(h.device_id=p_device_id,false), public.register_in_use(public.current_store_id(), r.id), h.last_seen
 FROM unnest(ARRAY['REG-01','REG-02','REG-03','REG-04','REG-05']) AS r(id)
 LEFT JOIN public.register_heartbeats h ON h.store_id=public.current_store_id() AND h.register_id=r.id
 WHERE public.is_staff(auth.uid()) AND public.current_store_id() IS NOT NULL
 ORDER BY r.id
$function$
;
CREATE OR REPLACE FUNCTION public.register_in_use(p_store uuid, p_register_id text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
 SELECT EXISTS(SELECT 1 FROM public.cashier_shifts WHERE store_id=p_store AND status='open' AND device_name=p_register_id)
$function$
;
CREATE OR REPLACE FUNCTION public.require_confirmed_rand_checkout()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ BEGIN IF NEW.currency='ZAR' AND NOT EXISTS(SELECT 1 FROM public.currency_confirmations c JOIN public.settings s ON s.store_id=c.store_id AND s.rand_rate=c.rand_rate WHERE c.store_id=NEW.store_id) THEN RAISE EXCEPTION 'Confirm the Rand conversion in Currency settings before Rand checkout'; END IF; RETURN NEW; END $function$
;
CREATE OR REPLACE FUNCTION public.reserve_sale_numbers(p_count integer)
 RETURNS bigint[]
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE v_store uuid := public.current_store_id(); v_out bigint[] := '{}'; v_n bigint; i int;
BEGIN
  IF NOT public.is_staff(auth.uid()) OR v_store IS NULL THEN RAISE EXCEPTION 'Not authorised'; END IF;
  IF p_count IS NULL OR p_count < 1 OR p_count > 100 THEN RAISE EXCEPTION 'Invalid count'; END IF;
  IF (SELECT count(*) FROM sale_number_reservations WHERE store_id = v_store AND user_id = auth.uid() AND used_at IS NULL) >= 200 THEN RAISE EXCEPTION 'Too many unused receipt numbers'; END IF;
  FOR i IN 1..p_count LOOP
    v_n := nextval('public.sale_number_seq');
    INSERT INTO sale_number_reservations(number, store_id, user_id) VALUES (v_n, v_store, auth.uid());
    v_out := v_out || v_n;
  END LOOP;
  RETURN v_out;
END $function$
;
CREATE OR REPLACE FUNCTION public.return_to_supplier(p_supplier uuid, p_items jsonb, p_reason text)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare it jsonb; v_pid uuid; v_qty numeric; v_cost numeric; v_have numeric; v_name text; v_num text; v_total numeric := 0; v_items jsonb := '[]';
BEGIN
 IF NOT EXISTS(SELECT 1 FROM public.suppliers WHERE id=p_supplier AND store_id=public.current_store_id()) THEN RAISE EXCEPTION 'Supplier not found'; END IF;
  if not public.can_manage_stock(auth.uid()) then raise exception 'Not authorised'; end if;
  if coalesce(trim(p_reason),'') = '' then raise exception 'Give a reason'; end if;
  perform 1 from suppliers where id=p_supplier; if not found then raise exception 'Supplier not found'; end if;
  if jsonb_array_length(coalesce(p_items,'[]')) = 0 then raise exception 'Add at least one product'; end if;
  insert into supplier_returns(supplier_id,reason,items,created_by) values (p_supplier,p_reason,'[]',auth.uid()) returning return_number into v_num;
  for it in select * from jsonb_array_elements(p_items) loop
    v_pid := (it->>'product_id')::uuid; v_qty := (it->>'quantity')::numeric;
    if v_qty is null or v_qty <= 0 then raise exception 'Quantities must be above zero'; end if;
    update products set stock = stock - v_qty where id=v_pid returning stock, cost_price, name into v_have, v_cost, v_name;
    if not found then raise exception 'Product not found'; end if;
    if v_have < 0 then raise exception 'Not enough % in stock to return', v_name; end if;
    insert into stock_movements(product_id,type,quantity,balance_after,reference,note,user_id) values (v_pid,'supplier_return',-v_qty,v_have,v_num,p_reason,auth.uid());
    v_total := v_total + round(v_qty*v_cost,2);
    v_items := v_items || jsonb_build_object('product_id',v_pid,'name',v_name,'quantity',v_qty,'unit_cost',v_cost);
  end loop;
  update supplier_returns set items=v_items, total=v_total where return_number=v_num;
  return v_num;
end $function$
;
CREATE OR REPLACE FUNCTION public.revoked_offline_staff(p_ids uuid[])
 RETURNS uuid[]
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  WITH me AS (SELECT p.store_id FROM public.profiles p WHERE p.id = auth.uid())
  SELECT COALESCE(array_agg(i), '{}') FROM unnest(COALESCE(p_ids, '{}')) AS i
  WHERE auth.uid() IS NOT NULL AND cardinality(p_ids) <= 200
    AND (
      (i = auth.uid() AND EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = i AND p.active = false))
      OR (public.current_store_id() IS NOT NULL AND (
        NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = i)
        OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = i AND p.store_id = public.current_store_id() AND p.active = false)))
    );
$function$
;
CREATE OR REPLACE FUNCTION public.role_allows(_user_id uuid, _perm text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select exists (select 1 from user_roles where user_id=_user_id and role::text = any (case
    when _perm like 'report\_%' then array['admin','owner','manager','accountant']
    else case _perm
    when 'give_discount' then array['admin','owner','manager','supervisor']
    when 'refund' then array['admin','owner','manager','supervisor']
    when 'manage_stock' then array['admin','owner','manager','stock_controller']
    when 'post_expense' then array['admin','owner','manager','accountant']
    when 'view_reports' then array['admin','owner','manager','accountant']
    when 'override_price' then array['admin','owner','manager','supervisor']
    when 'module_dashboard' then array['admin','owner','manager','supervisor','accountant','stock_controller']
    when 'module_inventory' then array['admin','owner','manager','stock_controller']
    when 'module_stock' then array['admin','owner','manager','stock_controller']
    when 'module_suppliers' then array['admin','owner','manager','stock_controller','accountant']
    when 'module_sales' then array['admin','owner','manager','supervisor','accountant']
    when 'module_documents' then array['admin','owner','manager','supervisor','accountant']
    when 'module_customers' then array['admin','owner','manager','supervisor','accountant']
    when 'module_staff' then array['admin','owner','manager']
    when 'module_shifts' then array['admin','owner','manager','supervisor']
    when 'module_expenses' then array['admin','owner','manager','accountant']
    when 'module_accounting' then array['admin','owner','manager','accountant']
    when 'module_settings' then array['admin','owner','manager']
    else array[]::text[] end end))
$function$
;
CREATE OR REPLACE FUNCTION public.run_depreciation(p_year integer)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE v_today date := (now() AT TIME ZONE 'Africa/Harare')::date; v_last date;
BEGIN
 IF p_year IS NULL OR p_year < 1 OR p_year > extract(year FROM v_today)::int THEN RAISE EXCEPTION 'Choose a valid year, not a future year'; END IF;
 v_last := least(make_date(p_year,12,1), (date_trunc('month',v_today) - interval '1 month')::date);
 IF v_last < make_date(p_year,1,1) THEN RAISE EXCEPTION 'No finished month to post yet for %', p_year; END IF;
 RETURN public.run_depreciation_through(extract(year FROM v_last)::int, extract(month FROM v_last)::int);
END $function$
;
CREATE OR REPLACE FUNCTION public.run_depreciation_through(p_year integer, p_month integer)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE v_today date := (now() AT TIME ZONE 'Africa/Harare')::date; m int := p_month; y int := p_year;
BEGIN
 IF p_year IS NULL OR p_month IS NULL OR p_month < 1 OR p_month > 12 OR p_year < 1 THEN RAISE EXCEPTION 'Choose a valid month'; END IF;
 IF (make_date(y,m,1) + interval '1 month -1 day')::date >= v_today AND make_date(y,m,1) <= v_today THEN
   RAISE EXCEPTION 'That month has not finished yet; post it after month end'; END IF;
 IF make_date(y,m,1) > v_today THEN RAISE EXCEPTION 'Cannot depreciate a future month'; END IF;
 RETURN public.run_depreciation_through_impl(y,m);
END $function$
;
CREATE OR REPLACE FUNCTION public.run_depreciation_through_impl(p_year integer, p_month integer)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE s uuid := public.current_store_id(); a record; v_today date := (now() AT TIME ZONE 'Africa/Harare')::date;
 v_target date; m date; v_end date; v_cost numeric; v_acc numeric; v_amt numeric; v_ad text; n int := 0;
BEGIN
 IF s IS NULL OR NOT public.can_view_accounts(auth.uid()) THEN RAISE EXCEPTION 'Not authorised'; END IF;
 v_target := make_date(p_year,p_month,1);
 IF EXISTS(SELECT 1 FROM public.asset_depreciation WHERE store_id=s AND start_date IS NULL) THEN RAISE EXCEPTION 'Set the first-used date for every asset before posting depreciation'; END IF;
 FOR a IN SELECT d.*, g.name FROM public.asset_depreciation d JOIN public.gl_accounts g ON g.store_id=d.store_id AND g.code=d.account_code
   WHERE d.store_id=s AND d.start_date <= (v_target + interval '1 month -1 day')::date FOR UPDATE OF d LOOP
  v_ad := a.account_code||'-AD';
  m := greatest(date_trunc('month',a.start_date)::date,
       coalesce((a.last_month + interval '1 month')::date, '0001-01-01'),
       coalesce(make_date(a.last_year+1,1,1), '0001-01-01'));
  WHILE m <= v_target LOOP
   v_end := (m + interval '1 month -1 day')::date;
   SELECT coalesce(sum(l.debit-l.credit),0) INTO v_cost FROM public.journal_lines l JOIN public.journal_entries e ON e.id=l.entry_id
    WHERE l.store_id=s AND e.store_id=s AND l.account_code=a.account_code AND e.entry_date<=v_end;
   SELECT coalesce(sum(credit-debit),0) INTO v_acc FROM public.journal_lines WHERE store_id=s AND account_code=v_ad;
   v_amt := public.asset_month_depreciation(v_cost,v_acc,a.rate,a.start_date,m,v_end);
   IF v_amt > 0 THEN
    PERFORM public.save_gl_account('6300','Depreciation expense','expense',true);
    PERFORM public.save_gl_account(v_ad,'Accumulated depreciation - '||a.name,'asset',true);
    PERFORM public.post_journal(v_end,'Depreciation '||to_char(m,'Mon YYYY')||' - '||a.name||' at '||a.rate||'% p.a. (pro-rata)',
     jsonb_build_array(jsonb_build_object('account','6300','debit',v_amt,'credit',0),jsonb_build_object('account',v_ad,'debit',0,'credit',v_amt)));
    n := n + 1;
   END IF;
   UPDATE public.asset_depreciation SET last_month=m, last_year=CASE WHEN extract(month FROM m)=12 THEN extract(year FROM m)::int ELSE last_year END, updated_at=now()
    WHERE store_id=s AND account_code=a.account_code;
   m := (m + interval '1 month')::date;
  END LOOP;
 END LOOP;
 RETURN n;
END $function$
;
CREATE OR REPLACE FUNCTION public.save_asset_purchase_date(p_code text, p_purchase_date date)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE s uuid:=public.current_store_id();
BEGIN
 IF s IS NULL OR NOT public.can_view_accounts(auth.uid()) THEN RAISE EXCEPTION 'Not authorised'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.gl_accounts WHERE store_id=s AND code=p_code AND type='asset' AND NOT system AND code NOT LIKE '%-AD') THEN RAISE EXCEPTION 'Asset account not found in your store'; END IF;
 INSERT INTO public.asset_register(store_id,account_code,purchase_date) VALUES(s,p_code,p_purchase_date)
 ON CONFLICT(store_id,account_code) DO UPDATE SET purchase_date=excluded.purchase_date,updated_at=now();
END $function$
;
CREATE OR REPLACE FUNCTION public.save_branch(p_id uuid, p_name text, p_active boolean)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v uuid;
begin
  if not public.can_manage_stock(auth.uid()) then raise exception 'Not authorised'; end if;
  if coalesce(trim(p_name),'') = '' then raise exception 'Name is required'; end if;
  if p_id is null then insert into branches(name) values (trim(p_name)) returning id into v;
  else update branches set name=trim(p_name), active = case when is_main then true else p_active end where id=p_id AND store_id=public.current_store_id() returning id into v; end if;
  return v;
end $function$
;
CREATE OR REPLACE FUNCTION public.save_currency_settings(p_zig_rate numeric, p_rand_rate numeric, p_confirm_rand boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE sid uuid:=public.current_store_id(); BEGIN IF sid IS NULL OR NOT public.can_manage_payment_types(auth.uid()) THEN RAISE EXCEPTION 'Only owners and managers can change currencies'; END IF; IF p_zig_rate IS NULL OR p_rand_rate IS NULL OR p_zig_rate<=0 OR p_rand_rate<=0 OR p_zig_rate::text IN ('NaN','Infinity','-Infinity') OR p_rand_rate::text IN ('NaN','Infinity','-Infinity') THEN RAISE EXCEPTION 'Enter positive exchange rates'; END IF; UPDATE public.settings SET zig_rate=p_zig_rate,rand_rate=p_rand_rate,updated_at=now() WHERE store_id=sid; IF NOT FOUND THEN RAISE EXCEPTION 'Store settings not found'; END IF; DELETE FROM public.currency_confirmations WHERE store_id=sid; IF p_confirm_rand IS TRUE THEN INSERT INTO public.currency_confirmations(store_id,rand_rate,confirmed_by) VALUES(sid,p_rand_rate,auth.uid()); END IF; END $function$
;
CREATE OR REPLACE FUNCTION public.save_debtor_rules(p_interest numeric, p_interest_days integer, p_provision numeric, p_provision_days integer)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  IF public.current_store_id() IS NULL OR NOT public.is_owner_admin(auth.uid()) THEN RAISE EXCEPTION 'Only the owner can change debtor rules'; END IF;
  UPDATE public.settings SET debtor_interest_rate=p_interest, interest_after_days=p_interest_days,
    bad_debt_provision_rate=p_provision, provision_after_days=p_provision_days WHERE store_id=public.current_store_id();
END $function$
;
CREATE OR REPLACE FUNCTION public.save_gl_account(p_code text, p_name text, p_type text, p_active boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ BEGIN IF NOT public.can_view_accounts(auth.uid()) THEN RAISE EXCEPTION 'Not authorised'; END IF; IF coalesce(trim(p_code),'')='' OR coalesce(trim(p_name),'')='' THEN RAISE EXCEPTION 'Account code and name are required'; END IF; INSERT INTO public.gl_accounts(store_id,code,name,type,active) VALUES(public.current_store_id(),trim(p_code),trim(p_name),p_type,coalesce(p_active,true)) ON CONFLICT(store_id,code) DO UPDATE SET name=excluded.name,active=excluded.active,type=CASE WHEN gl_accounts.system THEN gl_accounts.type ELSE excluded.type END; END $function$
;
CREATE OR REPLACE FUNCTION public.save_grn_draft(p_id uuid, p_version integer, p_payload jsonb)
 RETURNS grn_drafts
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE d public.grn_drafts; sid uuid:=public.current_store_id(); BEGIN IF sid IS NULL OR NOT public.can_manage_stock(auth.uid()) THEN RAISE EXCEPTION 'Not authorised'; END IF; IF jsonb_typeof(p_payload) IS DISTINCT FROM 'object' THEN RAISE EXCEPTION 'Invalid draft'; END IF; IF p_version=0 THEN INSERT INTO public.grn_drafts(id,store_id,created_by,payload) VALUES(coalesce(p_id,gen_random_uuid()),sid,auth.uid(),p_payload) RETURNING * INTO d; ELSE UPDATE public.grn_drafts SET payload=p_payload,version=version+1,updated_at=now() WHERE id=p_id AND store_id=sid AND version=p_version AND posted_grn_id IS NULL RETURNING * INTO d; IF NOT FOUND THEN RAISE EXCEPTION 'Draft changed or was already received. Reopen it before saving.'; END IF; END IF; RETURN d; END $function$
;
CREATE OR REPLACE FUNCTION public.save_interest_mode(p_auto boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  IF public.current_store_id() IS NULL OR NOT public.is_owner_admin(auth.uid()) THEN RAISE EXCEPTION 'Only the owner can change debtor rules'; END IF;
  UPDATE public.settings SET interest_auto=p_auto WHERE store_id=public.current_store_id();
END $function$
;
CREATE OR REPLACE FUNCTION public.save_inventory_product(p_id uuid, p_fields jsonb, p_stock numeric, p_expected_stock numeric, p_reason text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE v_id uuid; v_stock numeric; v_name text; v_cost numeric;
BEGIN
 IF NOT public.can_manage_stock(auth.uid()) THEN RAISE EXCEPTION 'Not authorised'; END IF;
 v_name := trim(p_fields->>'name');
 IF v_name IS NULL OR v_name='' THEN RAISE EXCEPTION 'Name is required'; END IF;
 IF p_stock IS NULL OR p_stock<0 OR p_stock::text IN ('NaN','Infinity','-Infinity') THEN RAISE EXCEPTION 'Stock must be zero or positive'; END IF;
 FOR v_cost IN SELECT (p_fields->>k)::numeric FROM unnest(ARRAY['cost_price','selling_price','wholesale_price','min_stock','max_stock']) k LOOP
  IF v_cost IS NULL OR v_cost<0 OR v_cost::text IN ('NaN','Infinity','-Infinity') THEN RAISE EXCEPTION 'Prices and stock limits must be zero or positive'; END IF;
 END LOOP;
 IF p_id IS NULL THEN
  INSERT INTO products(name,sku,barcode,description,category_id,image_url,cost_price,selling_price,wholesale_price,min_stock,max_stock,active)
  VALUES(v_name,nullif(p_fields->>'sku',''),nullif(p_fields->>'barcode',''),p_fields->>'description',nullif(p_fields->>'category_id','')::uuid,p_fields->>'image_url',(p_fields->>'cost_price')::numeric,(p_fields->>'selling_price')::numeric,(p_fields->>'wholesale_price')::numeric,(p_fields->>'min_stock')::numeric,(p_fields->>'max_stock')::numeric,coalesce((p_fields->>'active')::boolean,true)) RETURNING id INTO v_id;
  IF p_stock>0 THEN PERFORM public.adjust_stock(v_id,p_stock,'opening','Opening stock'); END IF;
 ELSE
  SELECT stock INTO v_stock FROM products WHERE id=p_id AND store_id=public.current_store_id() FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Product not found'; END IF;
  IF v_stock IS DISTINCT FROM p_expected_stock THEN RAISE EXCEPTION 'Stock changed since this product was opened. Reopen it before saving.'; END IF;
  IF p_stock<>v_stock AND coalesce(trim(p_reason),'')='' THEN RAISE EXCEPTION 'Enter a reason for the stock correction'; END IF;
  UPDATE products SET name=v_name,sku=nullif(p_fields->>'sku',''),barcode=nullif(p_fields->>'barcode',''),description=p_fields->>'description',category_id=nullif(p_fields->>'category_id','')::uuid,image_url=p_fields->>'image_url',cost_price=(p_fields->>'cost_price')::numeric,selling_price=(p_fields->>'selling_price')::numeric,wholesale_price=(p_fields->>'wholesale_price')::numeric,min_stock=(p_fields->>'min_stock')::numeric,max_stock=(p_fields->>'max_stock')::numeric,active=coalesce((p_fields->>'active')::boolean,true) WHERE id=p_id;
  v_id:=p_id;
  IF p_stock<>v_stock THEN PERFORM public.adjust_stock(v_id,p_stock-v_stock,'adjustment',p_reason); END IF;
 END IF;
 RETURN v_id;
END $function$
;
CREATE OR REPLACE FUNCTION public.save_product_bin_location(p_product uuid, p_location text)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE sid uuid := public.current_store_id(); loc text := btrim(coalesce(p_location,''));
BEGIN
 IF sid IS NULL OR NOT public.has_permission(auth.uid(), 'module_stock') OR NOT public.can_manage_stock(auth.uid()) THEN RAISE EXCEPTION 'Not authorised to change bin locations'; END IF;
 IF length(loc) > 80 THEN RAISE EXCEPTION 'Bin location must be 80 characters or fewer'; END IF;
 PERFORM 1 FROM public.products WHERE id=p_product AND store_id=sid FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Product not found in your shop'; END IF;
 INSERT INTO public.product_bin_locations(product_id,store_id,location,updated_by) VALUES(p_product,sid,loc,auth.uid()) ON CONFLICT(product_id) DO UPDATE SET location=excluded.location, updated_by=excluded.updated_by, updated_at=now() WHERE product_bin_locations.store_id=sid;
 RETURN loc;
END $function$
;
CREATE OR REPLACE FUNCTION public.save_sales_document(p_id uuid, p_kind text, p_customer uuid, p_currency text, p_lines jsonb, p_discount numeric, p_due date, p_notes text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE sid uuid:=public.current_store_id(); d record; line jsonb; product record; snap jsonb:='[]'; sub numeric:=0; qty numeric; price numeric; rate numeric; cname text:=''; result uuid; BEGIN
IF NOT public.is_staff(auth.uid()) OR p_kind NOT IN ('quotation','invoice') THEN RAISE EXCEPTION 'Not authorised'; END IF;
IF p_id IS NOT NULL THEN SELECT * INTO d FROM public.sales_documents WHERE id=p_id AND store_id=sid FOR UPDATE; IF NOT FOUND OR d.status<>'draft' OR d.kind<>p_kind THEN RAISE EXCEPTION 'Only your draft documents can be edited'; END IF; END IF;
IF p_customer IS NOT NULL THEN SELECT name INTO cname FROM public.customers WHERE id=p_customer AND store_id=sid AND active; IF NOT FOUND THEN RAISE EXCEPTION 'Customer not found'; END IF; END IF;
SELECT public.currency_rate(p_currency,zig_rate,rand_rate) INTO rate FROM public.settings WHERE store_id=sid;
IF jsonb_typeof(p_lines)<>'array' OR jsonb_array_length(p_lines)=0 OR jsonb_array_length(p_lines)>200 THEN RAISE EXCEPTION 'Add between 1 and 200 lines'; END IF;
FOR line IN SELECT * FROM jsonb_array_elements(p_lines) LOOP SELECT * INTO product FROM public.products WHERE id=(line->>'product_id')::uuid AND store_id=sid AND active; IF NOT FOUND THEN RAISE EXCEPTION 'Product not found'; END IF; qty:=(line->>'quantity')::numeric; price:=coalesce((line->>'unit_price')::numeric,product.selling_price); IF qty IS NULL OR qty<=0 OR price<0 OR qty::text='NaN' OR price::text='NaN' THEN RAISE EXCEPTION 'Invalid quantity or price'; END IF; IF price<>product.selling_price AND NOT public.has_permission(auth.uid(),'override_price') THEN RAISE EXCEPTION 'Price override not allowed'; END IF; sub:=sub+round(qty*price,2); snap:=snap||jsonb_build_array(jsonb_build_object('product_id',product.id,'name',product.name,'quantity',qty,'unit_price',price,'line_total',round(qty*price,2))); END LOOP;
IF p_discount IS NULL OR p_discount<0 OR p_discount>sub OR (p_discount>0 AND NOT public.has_permission(auth.uid(),'give_discount')) THEN RAISE EXCEPTION 'Invalid or unauthorised discount'; END IF;
IF p_id IS NULL THEN INSERT INTO public.sales_documents(number,kind,customer_id,customer_name,currency,exchange_rate,lines,subtotal,discount,total,due_date,notes) VALUES(public.next_document_number(p_kind),p_kind,p_customer,coalesce(cname,''),p_currency,rate,snap,sub,p_discount,sub-p_discount,p_due,coalesce(p_notes,'')) RETURNING id INTO result; ELSE UPDATE public.sales_documents SET customer_id=p_customer,customer_name=coalesce(cname,''),currency=p_currency,exchange_rate=rate,lines=snap,subtotal=sub,discount=p_discount,total=sub-p_discount,due_date=p_due,notes=coalesce(p_notes,''),updated_at=now() WHERE id=p_id RETURNING id INTO result; END IF; RETURN result; END $function$
;
CREATE OR REPLACE FUNCTION public.save_shift_handover(p_shift uuid, p_notes text, p_summary text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  IF NOT (public.can_refund(auth.uid()) OR public.can_post_expense(auth.uid())) THEN RAISE EXCEPTION 'Only managers or supervisors can write handover notes'; END IF;
  UPDATE public.cashier_shifts SET manager_notes=nullif(trim(p_notes),''), handover_summary=nullif(trim(p_summary),''), handover_by=auth.uid(), handover_at=now()
   WHERE id=p_shift AND store_id=public.current_store_id();
  IF NOT FOUND THEN RAISE EXCEPTION 'Shift not found'; END IF;
END $function$
;
CREATE OR REPLACE FUNCTION public.save_zimra_config(p jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE sid uuid := public.current_store_id();
BEGIN
 IF sid IS NULL OR NOT public.is_owner_admin(auth.uid()) THEN RAISE EXCEPTION 'Only the owner can change ZIMRA settings'; END IF;
 INSERT INTO zimra_config(store_id) VALUES (sid) ON CONFLICT DO NOTHING;
 UPDATE zimra_config SET enabled=coalesce((p->>'enabled')::boolean,enabled), environment=coalesce(p->>'environment',environment),
  device_id=coalesce(trim(p->>'device_id'),device_id), device_serial=coalesce(trim(p->>'device_serial'),device_serial),
  device_model=coalesce(trim(p->>'device_model'),device_model), device_version=coalesce(trim(p->>'device_version'),device_version),
  taxpayer_name=coalesce(trim(p->>'taxpayer_name'),taxpayer_name), taxpayer_tin=coalesce(trim(p->>'taxpayer_tin'),taxpayer_tin),
  vat_number=coalesce(trim(p->>'vat_number'),vat_number), bp_number=coalesce(trim(p->>'bp_number'),bp_number), updated_at=now()
 WHERE store_id=sid;
 IF coalesce(p->>'activation_key','')<>'' THEN
  INSERT INTO zimra_secrets(store_id,activation_key) VALUES (sid,p->>'activation_key') ON CONFLICT (store_id) DO UPDATE SET activation_key=excluded.activation_key, updated_at=now();
  UPDATE zimra_config SET activation_key_set=true WHERE store_id=sid;
 END IF;
END $function$
;
CREATE OR REPLACE FUNCTION public.seed_payroll_allowance_types()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ BEGIN
 INSERT INTO public.payroll_allowance_types(store_id,name) SELECT NEW.id,n FROM (VALUES ('Transport'),('Housing'),('Food / Lunch'),('Airtime / Mobile'),('Responsibility'),('Night shift')) v(n); RETURN NEW; END $function$
;
CREATE OR REPLACE FUNCTION public.seed_store_accounts()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  INSERT INTO public.gl_accounts (store_id, code, name, type, system, active)
  SELECT NEW.id, v.code, v.name, v.type, true, true FROM (VALUES
    ('1000','Cash on hand','asset'),('1010','Bank & mobile money','asset'),('1100','Debtors (customers)','asset'),
    ('1150','Allowance for doubtful debts','asset'),('1200','Stock (inventory)','asset'),
    ('2000','Creditors (suppliers)','liability'),('2100','VAT payable','liability'),
    ('3000','Owner''s capital','equity'),('3100','Retained earnings','equity'),('3200','Owner''s drawings','equity'),
    ('4000','Sales','income'),('4100','Sales discounts','income'),('4200','Sales returns','income'),
    ('4300','Other income','income'),('4400','Interest income','income'),
    ('5000','Cost of sales','expense'),('5100','Stock losses & write-offs','expense'),
    ('6000','Operating expenses','expense'),('6100','Debts written off','expense'),('6200','Bad debt provision','expense')
  ) v(code,name,type)
  ON CONFLICT DO NOTHING;
  RETURN NEW;
END $function$
;
CREATE OR REPLACE FUNCTION public.set_asset_depreciation(p_code text, p_rate numeric, p_start_date date)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE s uuid := public.current_store_id(); existing public.asset_depreciation;
BEGIN
 IF s IS NULL OR NOT public.can_view_accounts(auth.uid()) THEN RAISE EXCEPTION 'Not authorised'; END IF;
 IF NOT EXISTS (SELECT 1 FROM public.gl_accounts WHERE store_id=s AND code=p_code AND type='asset' AND NOT system AND code NOT LIKE '%-AD') THEN RAISE EXCEPTION 'Depreciation can only be set on your own asset accounts'; END IF;
 PERFORM pg_advisory_xact_lock(hashtextextended(s::text || ':depreciation:' || p_code,0));
 SELECT * INTO existing FROM public.asset_depreciation WHERE store_id=s AND account_code=p_code FOR UPDATE;
 IF p_rate IS NULL OR p_rate::text IN ('NaN','Infinity','-Infinity') OR p_rate < 0 OR p_rate > 100 THEN RAISE EXCEPTION 'Rate must be between 0 and 100%%'; END IF;
 IF existing.last_year IS NOT NULL AND existing.start_date IS NOT NULL AND p_start_date IS DISTINCT FROM existing.start_date THEN RAISE EXCEPTION 'First-used date cannot change after depreciation has been posted'; END IF;
 IF p_rate=0 THEN DELETE FROM public.asset_depreciation WHERE store_id=s AND account_code=p_code; RETURN; END IF;
 IF p_start_date IS NULL THEN RAISE EXCEPTION 'Enter the date the asset was first used'; END IF;
 INSERT INTO public.asset_depreciation(store_id,account_code,rate,start_date) VALUES(s,p_code,p_rate,p_start_date)
 ON CONFLICT(store_id,account_code) DO UPDATE SET rate=excluded.rate,start_date=excluded.start_date,updated_at=now();
END $function$
;
CREATE OR REPLACE FUNCTION public.set_asset_depreciation(p_code text, p_rate numeric)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE v_start date;
BEGIN
 SELECT start_date INTO v_start FROM public.asset_depreciation WHERE store_id=public.current_store_id() AND account_code=p_code;
 PERFORM public.set_asset_depreciation(p_code,p_rate,v_start);
END $function$
;
CREATE OR REPLACE FUNCTION public.set_payment_type_code()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE base text; candidate text; n int:=0; BEGIN IF coalesce(trim(NEW.code),'')='' THEN base:=lower(trim(regexp_replace(coalesce(NEW.name,''),'[^a-zA-Z0-9]+','_','g'),'_')); IF base='' THEN base:='method'; END IF; candidate:=base; WHILE EXISTS(SELECT 1 FROM public.payment_types WHERE code=candidate AND store_id=NEW.store_id AND id<>NEW.id) LOOP n:=n+1; candidate:=base||'_'||n; END LOOP; NEW.code:=candidate; END IF; RETURN NEW; END $function$
;
CREATE OR REPLACE FUNCTION public.set_product_number()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  IF NEW.sku IS NULL OR btrim(NEW.sku) = '' THEN
    LOOP
      NEW.sku := 'P' || nextval('public.product_number_seq');
      EXIT WHEN NOT EXISTS (SELECT 1 FROM public.products WHERE sku = NEW.sku);
    END LOOP;
  END IF;
  RETURN NEW;
END $function$
;
CREATE OR REPLACE FUNCTION public.set_sale_payment_references(p_sale_number text, p_refs jsonb)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE v_sale uuid; v_n integer := 0; r jsonb;
BEGIN
  SELECT s.id INTO v_sale FROM sales s
   WHERE s.sale_number = p_sale_number AND s.cashier_id = auth.uid()
     AND s.created_at > now() - interval '1 day'
     AND public.is_staff(auth.uid());
  IF v_sale IS NULL THEN RAISE EXCEPTION 'Sale not found'; END IF;
  FOR r IN SELECT * FROM jsonb_array_elements(coalesce(p_refs, '[]'::jsonb)) LOOP
    UPDATE sale_payments sp SET reference = left(trim(r->>'reference'), 80)
     WHERE sp.id = (SELECT sp2.id FROM sale_payments sp2
                     WHERE sp2.sale_id = v_sale AND sp2.method = r->>'method' AND sp2.currency = r->>'currency'
                       AND sp2.reference IS NULL AND NOT public.is_cash_method(sp2.method)
                     ORDER BY sp2.id LIMIT 1)
       AND coalesce(trim(r->>'reference'), '') <> '';
    IF FOUND THEN v_n := v_n + 1; END IF;
  END LOOP;
  RETURN v_n;
END $function$
;
CREATE OR REPLACE FUNCTION public.set_shift_device(p_shift uuid, p_name text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  IF length(trim(coalesce(p_name,''))) = 0 OR length(p_name) > 40 THEN RAISE EXCEPTION 'Till name must be 1-40 characters'; END IF;
  UPDATE public.cashier_shifts SET device_name = trim(p_name)
   WHERE id = p_shift AND cashier_id = auth.uid() AND store_id = public.current_store_id();
END $function$
;
CREATE OR REPLACE FUNCTION public.set_staff_pin(p_user uuid, p_pin text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
BEGIN
 IF NOT public.can_manage_store_member(p_user) THEN RAISE EXCEPTION 'That staff member belongs to another shop'; END IF;
  IF p_pin !~ '^[0-9]{4,6}$' THEN RAISE EXCEPTION 'PIN must be 4 to 6 digits'; END IF;
  IF p_user <> auth.uid() THEN
    IF NOT public.can_manage_staff(auth.uid()) THEN RAISE EXCEPTION 'Not allowed'; END IF;
    IF NOT public.is_owner_admin(auth.uid()) AND EXISTS (SELECT 1 FROM user_roles WHERE user_id = p_user AND role IN ('admin','owner','manager')) THEN
      RAISE EXCEPTION 'Managers can only set PINs for their staff'; END IF;
  END IF;
  INSERT INTO staff_pins(user_id, pin_hash) VALUES (p_user, crypt(p_pin, gen_salt('bf')))
  ON CONFLICT (user_id) DO UPDATE SET pin_hash = excluded.pin_hash, failed_attempts = 0, locked_until = NULL, updated_at = now();
  INSERT INTO activity_log(user_id, action, details) VALUES (auth.uid(), 'pin_set', (SELECT coalesce(username, full_name) FROM profiles WHERE id = p_user));
END $function$
;
CREATE OR REPLACE FUNCTION public.set_user_active(p_user uuid, p_active boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
 IF NOT public.can_manage_store_member(p_user) THEN RAISE EXCEPTION 'That staff member belongs to another shop'; END IF;
  if not public.can_manage_staff(auth.uid()) then raise exception 'Not allowed'; end if;
  if p_user = auth.uid() then raise exception 'You cannot disable your own account'; end if;
  if not public.is_owner_admin(auth.uid()) and exists (select 1 from user_roles where user_id=p_user and role in ('admin','owner','manager')) then
    raise exception 'Managers can only disable their staff'; end if;
  update profiles set active = p_active where id = p_user;
end $function$
;
CREATE OR REPLACE FUNCTION public.set_user_permission(p_user uuid, p_perm text, p_allowed boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
 IF NOT public.can_manage_store_member(p_user) THEN RAISE EXCEPTION 'That staff member belongs to another shop'; END IF;
  if not public.can_manage_staff(auth.uid()) then raise exception 'Only an owner, administrator or manager can change access rights'; end if;
  if p_user = auth.uid() then raise exception 'You cannot change your own access rights'; end if;
  if not public.is_owner_admin(auth.uid()) and exists (select 1 from user_roles where user_id=p_user and role in ('admin','owner','manager')) then
    raise exception 'Managers can only change access for their staff'; end if;
  if p_allowed is null then delete from user_permissions where user_id=p_user and permission=p_perm;
  else insert into user_permissions values (p_user, p_perm, p_allowed) on conflict (user_id, permission) do update set allowed = excluded.allowed; end if;
end $function$
;
CREATE OR REPLACE FUNCTION public.set_user_role(p_user uuid, p_role app_role)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
 IF NOT public.can_manage_store_member(p_user) THEN RAISE EXCEPTION 'That staff member belongs to another shop'; END IF;
  if not public.can_manage_staff(auth.uid()) then raise exception 'Only an owner, administrator or manager can change roles'; end if;
  if p_user = auth.uid() then raise exception 'You cannot change your own role'; end if;
  if not public.is_owner_admin(auth.uid()) and (p_role in ('admin','owner','manager')
     or exists (select 1 from user_roles where user_id=p_user and role in ('admin','owner','manager'))) then
    raise exception 'Managers can only assign staff roles below manager'; end if;
  delete from user_roles where user_id = p_user;
  insert into user_roles (user_id, role) values (p_user, p_role);
end $function$
;
CREATE OR REPLACE FUNCTION public.shift_summary(p_shift uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE s record; result jsonb; c text; suffix text; cash numeric; chg numeric; ref numeric; pin numeric; pout numeric; fl numeric;
BEGIN
SELECT * INTO s FROM public.cashier_shifts WHERE id=p_shift AND store_id=public.current_store_id(); IF NOT FOUND THEN RAISE EXCEPTION 'Shift not found'; END IF;
IF auth.uid() IS NULL OR NOT (public.can_refund(auth.uid()) OR public.can_post_expense(auth.uid()) OR s.cashier_id=auth.uid()) THEN RAISE EXCEPTION 'Not authorised to read this shift'; END IF;
result:=jsonb_build_object('shift',to_jsonb(s),'sales_count',(SELECT count(*) FROM public.sales WHERE shift_id=p_shift),'sales_total_usd',(SELECT coalesce(sum(total),0) FROM public.sales WHERE shift_id=p_shift),'payments',(SELECT coalesce(jsonb_agg(to_jsonb(t)),'[]'::jsonb) FROM (SELECT p.method,p.currency,sum(p.amount) amount FROM public.sale_payments p JOIN public.sales x ON x.id=p.sale_id WHERE x.shift_id=p_shift GROUP BY p.method,p.currency) t),'movements',(SELECT coalesce(jsonb_agg(to_jsonb(m) ORDER BY m.created_at),'[]'::jsonb) FROM public.shift_cash_movements m WHERE shift_id=p_shift));
FOREACH c IN ARRAY ARRAY['USD','ZiG','ZAR'] LOOP
suffix:=CASE c WHEN 'USD' THEN 'usd' WHEN 'ZiG' THEN 'zig' ELSE 'zar' END;
SELECT coalesce(sum(p.amount),0) INTO cash FROM public.sale_payments p JOIN public.sales x ON x.id=p.sale_id WHERE x.shift_id=p_shift AND p.currency=c AND public.is_cash_method(p.method);
SELECT coalesce(sum(change_given*CASE WHEN c='USD' THEN 1 ELSE exchange_rate END),0) INTO chg FROM public.sales WHERE shift_id=p_shift AND currency=c;
SELECT coalesce(sum(r.amount*CASE WHEN c='USD' THEN 1 ELSE x.exchange_rate END),0) INTO ref FROM public.refunds r JOIN public.sales x ON x.id=r.sale_id WHERE r.shift_id=p_shift AND x.currency=c AND public.is_cash_method(r.method);
SELECT coalesce(sum(amount) FILTER(WHERE type='paid_in'),0),coalesce(sum(amount) FILTER(WHERE type<>'paid_in'),0) INTO pin,pout FROM public.shift_cash_movements WHERE shift_id=p_shift AND currency=c;
fl:=(to_jsonb(s)->>('opening_float_'||suffix))::numeric;
result:=result||jsonb_build_object('cash_in_'||suffix,cash,'change_'||suffix,round(chg,2),'refunds_'||suffix,round(ref,2),'paid_in_'||suffix,pin,'paid_out_'||suffix,pout,'expected_'||suffix,round(fl+cash-chg-ref+pin-pout,2));
END LOOP; RETURN result; END $function$
;
CREATE OR REPLACE FUNCTION public.snapshot_payroll_allowance_items()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$ BEGIN
 SELECT allowance_items INTO NEW.allowance_items FROM public.staff_pay_profiles WHERE store_id=NEW.store_id AND user_id=NEW.user_id;
 NEW.allowance_items:=coalesce(NEW.allowance_items,'[]'::jsonb); RETURN NEW; END $function$
;
CREATE OR REPLACE FUNCTION public.snapshot_stock_movement_cost()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_cost numeric;
BEGIN
 IF TG_OP='UPDATE' THEN
   IF NEW.unit_cost_usd IS DISTINCT FROM OLD.unit_cost_usd THEN RAISE EXCEPTION 'Recorded stock cost cannot be changed'; END IF;
   RETURN NEW;
 END IF;
 SELECT p.cost_price INTO v_cost FROM public.products p WHERE p.id=NEW.product_id AND p.store_id=NEW.store_id;
 IF NOT FOUND THEN RAISE EXCEPTION 'Product does not belong to this shop'; END IF;
 -- Derive cost inside the protected stock transaction, never from client input.
 NEW.unit_cost_usd := v_cost;
 RETURN NEW;
END $function$
;
CREATE OR REPLACE FUNCTION public.start_stocktake(p_category uuid, p_note text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v uuid;
begin
  if not public.can_manage_stock(auth.uid()) then raise exception 'Not authorised'; end if;
  if exists (select 1 from stocktakes where store_id=public.current_store_id() AND status='counting') then raise exception 'Finish the stocktake already in progress first'; end if;
  insert into stocktakes(category_id,note,started_by) values (p_category,p_note,auth.uid()) returning id into v;
  insert into stocktake_items(stocktake_id,product_id,name,system_qty,unit_cost)
  select v, id, name, stock, cost_price from products where store_id=public.current_store_id() AND active and (p_category is null or category_id=p_category or category_id in (select id from categories where parent_id=p_category));
  return v;
end $function$
;
CREATE OR REPLACE FUNCTION public.submit_subscription_payment(p_months integer, p_method text, p_reference text, p_phone text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_id uuid; v_price numeric; v_tills int; v_exempt boolean;
begin
  if not public.is_owner_admin(auth.uid()) and not public.has_role(auth.uid(),'manager') then
    raise exception 'Only the owner or a manager can pay the subscription';
  end if;
  select plan_price_usd, till_count, billing_exempt into v_price, v_tills, v_exempt from settings where store_id=public.current_store_id();
  if v_exempt then raise exception 'This shop does not pay a subscription'; end if;
  if p_months is null or p_months < 1 or p_months > 24 then raise exception 'Choose 1 to 24 months'; end if;
  if coalesce(trim(p_reference),'') = '' then raise exception 'Enter the payment reference'; end if;
  insert into subscription_payments(months, tills, amount, method, reference, payer_phone, submitted_by)
  values (p_months, v_tills, v_price * v_tills * p_months, p_method, trim(p_reference), nullif(trim(p_phone),''), auth.uid())
  returning id into v_id;
  return v_id;
end $function$
;
CREATE OR REPLACE FUNCTION public.subscription_state()
 RETURNS text
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ SELECT CASE WHEN s.is_vendor_store OR s.billing_exempt THEN 'active' WHEN s.trial_ends_at IS NOT NULL AND now()<s.trial_ends_at THEN 'active' WHEN current_date<=st.paid_until THEN 'active' WHEN s.trial_ends_at IS NOT NULL AND st.paid_until<s.trial_ends_at::date THEN 'locked' WHEN current_date<=st.paid_until+st.grace_days THEN 'grace' ELSE 'locked' END FROM public.stores s JOIN public.settings st ON st.store_id=s.id WHERE s.id=public.current_store_id() $function$
;
CREATE OR REPLACE FUNCTION public.sync_staff_allowance_items()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE item jsonb; total numeric:=0; ids text[]:='{}'; v_name text; cleaned jsonb:='[]';
BEGIN
 IF jsonb_typeof(NEW.allowance_items)<>'array' THEN RAISE EXCEPTION 'Allowances must be a list'; END IF;
 FOR item IN SELECT value FROM jsonb_array_elements(NEW.allowance_items) LOOP
  IF item->>'id' IS NULL OR item->>'id'=ANY(ids) OR jsonb_typeof(item->'amount')<>'number' OR (item->>'amount')::numeric<0 THEN RAISE EXCEPTION 'Invalid or duplicate allowance'; END IF;
  ids:=array_append(ids,item->>'id');
  IF item->>'id'='legacy' THEN v_name:='General allowance';
  ELSE SELECT name INTO v_name FROM public.payroll_allowance_types WHERE id=(item->>'id')::uuid AND store_id=NEW.store_id;
   IF NOT FOUND THEN RAISE EXCEPTION 'Allowance does not belong to this shop'; END IF;
  END IF;
  total:=total+round((item->>'amount')::numeric,2);
  cleaned:=cleaned||jsonb_build_array(jsonb_build_object('id',item->>'id','name',v_name,'amount',round((item->>'amount')::numeric,2)));
 END LOOP;
 NEW.allowance_items:=cleaned; NEW.allowances:=total; RETURN NEW;
END $function$
;
CREATE OR REPLACE FUNCTION public.transfer_stock(p_from uuid, p_to uuid, p_items jsonb, p_note text)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare it jsonb; v_pid uuid; v_qty numeric; v_from_main boolean; v_to_main boolean; v_have numeric; v_num text; v_name text; v_items jsonb := '[]';
begin
  if not public.can_manage_stock(auth.uid()) then raise exception 'Not authorised'; end if;
  if p_from = p_to then raise exception 'Choose two different branches'; end if;
  select is_main into v_from_main from branches where store_id=public.current_store_id() AND id=p_from; if not found then raise exception 'Branch not found'; end if;
  select is_main into v_to_main from branches where store_id=public.current_store_id() AND id=p_to; if not found then raise exception 'Branch not found'; end if;
  if jsonb_array_length(coalesce(p_items,'[]')) = 0 then raise exception 'Add at least one product'; end if;
  insert into stock_transfers(from_branch,to_branch,note,items,created_by) values (p_from,p_to,p_note,'[]',auth.uid()) returning transfer_number into v_num;
  for it in select * from jsonb_array_elements(p_items) loop
    v_pid := (it->>'product_id')::uuid; v_qty := (it->>'quantity')::numeric;
    if v_qty is null or v_qty <= 0 then raise exception 'Quantities must be above zero'; end if;
    select name into v_name from products where store_id=public.current_store_id() AND id=v_pid; if not found then raise exception 'Product not found'; end if;
    if v_from_main then
      update products set stock = stock - v_qty where id=v_pid returning stock into v_have;
    else
      update branch_stock set quantity = quantity - v_qty where branch_id=p_from and product_id=v_pid returning quantity into v_have;
      if not found then v_have := -v_qty; end if;
    end if;
    if v_have < 0 then raise exception 'Not enough % at the sending branch', v_name; end if;
    insert into stock_movements(product_id,type,quantity,balance_after,reference,note,user_id,branch_id) values (v_pid,'transfer_out',-v_qty,v_have,v_num,p_note,auth.uid(),p_from);
    if v_to_main then
      update products set stock = stock + v_qty where id=v_pid returning stock into v_have;
    else
      insert into branch_stock(branch_id,product_id,quantity) values (p_to,v_pid,v_qty)
      on conflict (branch_id,product_id) do update set quantity = branch_stock.quantity + excluded.quantity returning quantity into v_have;
    end if;
    insert into stock_movements(product_id,type,quantity,balance_after,reference,note,user_id,branch_id) values (v_pid,'transfer_in',v_qty,v_have,v_num,p_note,auth.uid(),p_to);
    v_items := v_items || jsonb_build_object('product_id',v_pid,'name',v_name,'quantity',v_qty);
  end loop;
  update stock_transfers set items=v_items where transfer_number=v_num;
  return v_num;
end $function$
;
CREATE OR REPLACE FUNCTION public.upsert_register_heartbeat(p_register_id text, p_device_id uuid, p_printer_status text, p_scanner_status text, p_offline_queue_count integer, p_app_version text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
 IF NOT public.is_staff(auth.uid()) THEN RAISE EXCEPTION 'Staff permission required'; END IF;
 UPDATE public.register_heartbeats SET printer_status=left(p_printer_status,40),scanner_status=left(p_scanner_status,40),offline_queue_count=p_offline_queue_count,app_version=left(p_app_version,80),last_seen=now() WHERE store_id=public.current_store_id() AND register_id=p_register_id AND device_id=p_device_id;
 IF NOT FOUND THEN RAISE EXCEPTION 'Register not assigned to this device'; END IF;
END $function$
;
CREATE OR REPLACE FUNCTION public.vendor_update_billing(p_price numeric, p_tills integer, p_exempt boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if p_tills < 1 then raise exception 'At least 1 till'; end if;
  update settings set plan_price_usd = p_price, till_count = p_tills, billing_exempt = p_exempt where id = 1;
end $function$
;
CREATE OR REPLACE FUNCTION public.vendor_update_plan(p_price numeric, p_grace integer, p_paid_until date, p_vendor text, p_details text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  update settings set plan_price_usd = p_price, grace_days = p_grace, paid_until = p_paid_until,
    vendor_name = coalesce(p_vendor,''), vendor_pay_details = coalesce(p_details,'') where id = 1;
end $function$
;
CREATE OR REPLACE FUNCTION public.verify_payment(p_payment uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not public.can_refund(auth.uid()) then raise exception 'Only a supervisor or manager can verify payments'; end if;
  update sale_payments sp set verified = true from sales s
   where sp.id = p_payment and s.id = sp.sale_id and s.store_id = public.current_store_id();
  if not found then raise exception 'Payment not found'; end if;
end $function$
;
CREATE OR REPLACE FUNCTION public.zimra_close_fiscal_day()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE sid uuid := public.current_store_id();
BEGIN
 IF sid IS NULL OR NOT public.can_manage_staff(auth.uid()) THEN RAISE EXCEPTION 'Only an owner or manager can close the fiscal day'; END IF;
 UPDATE zimra_fiscal_days SET status='closed', closed_at=now(), closed_by=auth.uid() WHERE store_id=sid AND status='open';
END $function$
;
CREATE OR REPLACE FUNCTION public.zimra_on_refund()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN PERFORM public.zimra_record_receipt(NEW.store_id, NULL, NEW.id, 'CreditNote', 'USD', NEW.amount); RETURN NEW; END $function$
;
CREATE OR REPLACE FUNCTION public.zimra_on_sale()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN PERFORM public.zimra_record_receipt(NEW.store_id, NEW.id, NULL, 'FiscalInvoice', 'USD', NEW.total); RETURN NEW; END $function$
;
CREATE OR REPLACE FUNCTION public.zimra_record_receipt(p_store uuid, p_sale uuid, p_refund uuid, p_type text, p_currency text, p_total numeric)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE cfg public.zimra_config; d public.zimra_fiscal_days; g integer; prev text; h text; vr numeric; ve boolean; tax numeric;
BEGIN
 SELECT * INTO cfg FROM zimra_config WHERE store_id=p_store;
 IF NOT FOUND OR NOT cfg.enabled THEN RETURN; END IF;
 PERFORM pg_advisory_xact_lock(hashtext('zimra:'||p_store));
 SELECT * INTO d FROM zimra_fiscal_days WHERE store_id=p_store AND status='open';
 IF NOT FOUND THEN
  INSERT INTO zimra_fiscal_days(store_id,day_no) VALUES (p_store, coalesce((SELECT max(day_no) FROM zimra_fiscal_days WHERE store_id=p_store),0)+1) RETURNING * INTO d;
 END IF;
 UPDATE zimra_fiscal_days SET receipt_counter=receipt_counter+1 WHERE id=d.id RETURNING * INTO d;
 SELECT coalesce(max(global_no),0)+1 INTO g FROM zimra_receipts WHERE store_id=p_store;
 SELECT receipt_hash INTO prev FROM zimra_receipts WHERE fiscal_day_id=d.id ORDER BY receipt_counter DESC LIMIT 1;
 SELECT vat_rate, vat_enabled INTO vr, ve FROM settings WHERE store_id=p_store;
 tax := CASE WHEN ve THEN round(p_total*vr/(100+vr),2) ELSE 0 END;
 h := encode(sha256(convert_to(concat_ws('|',cfg.device_id,p_type,p_currency,g,to_char(now() AT TIME ZONE 'Africa/Harare','YYYY-MM-DD"T"HH24:MI:SS'),round(p_total*100)::bigint,round(tax*100)::bigint,coalesce(prev,'')),'UTF8')),'hex');
 INSERT INTO zimra_receipts(store_id,sale_id,refund_id,fiscal_day_id,day_no,receipt_counter,global_no,receipt_type,currency,total,tax_amount,tax_rate,receipt_hash,previous_hash,status)
 VALUES (p_store,p_sale,p_refund,d.id,d.day_no,d.receipt_counter,g,p_type,p_currency,p_total,tax,CASE WHEN ve THEN vr ELSE 0 END,h,prev,
  CASE WHEN cfg.activation_key_set AND cfg.certificate_set AND cfg.device_id<>'' THEN 'queued' ELSE 'awaiting_device' END);
END $function$
;
-- FOREIGN KEYS
ALTER TABLE public.activity_log ADD CONSTRAINT activity_log_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.asset_depreciation ADD CONSTRAINT asset_depreciation_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.asset_register ADD CONSTRAINT asset_register_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.asset_register ADD CONSTRAINT asset_register_store_id_account_code_fkey FOREIGN KEY (store_id, account_code) REFERENCES gl_accounts(store_id, code);
ALTER TABLE public.branch_stock ADD CONSTRAINT branch_stock_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.branch_stock ADD CONSTRAINT branch_stock_product_id_fkey FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE;
ALTER TABLE public.branch_stock ADD CONSTRAINT branch_stock_branch_id_fkey FOREIGN KEY (branch_id) REFERENCES branches(id) ON DELETE CASCADE;
ALTER TABLE public.branches ADD CONSTRAINT branches_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.cashbook_reconciliations ADD CONSTRAINT cashbook_reconciliations_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.cashier_audit_trails ADD CONSTRAINT cashier_audit_trails_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.cashier_shifts ADD CONSTRAINT cashier_shifts_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.categories ADD CONSTRAINT categories_parent_id_fkey FOREIGN KEY (parent_id) REFERENCES categories(id) ON DELETE SET NULL;
ALTER TABLE public.categories ADD CONSTRAINT categories_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.currency_confirmations ADD CONSTRAINT currency_confirmations_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.customer_adjustments ADD CONSTRAINT customer_adjustments_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.customer_adjustments ADD CONSTRAINT customer_adjustments_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES customers(id) ON DELETE CASCADE;
ALTER TABLE public.customer_payments ADD CONSTRAINT customer_payments_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.customer_payments ADD CONSTRAINT customer_payments_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES customers(id);
ALTER TABLE public.customer_payments ADD CONSTRAINT customer_payments_shift_id_fkey FOREIGN KEY (shift_id) REFERENCES cashier_shifts(id);
ALTER TABLE public.customers ADD CONSTRAINT customers_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.daily_settlements ADD CONSTRAINT daily_settlements_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.document_counters ADD CONSTRAINT document_counters_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.expenses ADD CONSTRAINT expenses_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.gl_accounts ADD CONSTRAINT gl_accounts_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.grn_drafts ADD CONSTRAINT grn_drafts_posted_grn_id_fkey FOREIGN KEY (posted_grn_id) REFERENCES grns(id);
ALTER TABLE public.grn_drafts ADD CONSTRAINT grn_drafts_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.grn_items ADD CONSTRAINT grn_items_grn_id_fkey FOREIGN KEY (grn_id) REFERENCES grns(id) ON DELETE CASCADE;
ALTER TABLE public.grn_items ADD CONSTRAINT grn_items_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.grn_items ADD CONSTRAINT grn_items_product_id_fkey FOREIGN KEY (product_id) REFERENCES products(id);
ALTER TABLE public.grns ADD CONSTRAINT grns_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES suppliers(id);
ALTER TABLE public.grns ADD CONSTRAINT grns_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.invoice_payment_allocations ADD CONSTRAINT invoice_payment_allocations_payment_id_fkey FOREIGN KEY (payment_id) REFERENCES customer_payments(id);
ALTER TABLE public.invoice_payment_allocations ADD CONSTRAINT invoice_payment_allocations_document_id_fkey FOREIGN KEY (document_id) REFERENCES sales_documents(id);
ALTER TABLE public.invoice_payment_allocations ADD CONSTRAINT invoice_payment_allocations_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.journal_entries ADD CONSTRAINT journal_entries_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.journal_lines ADD CONSTRAINT journal_lines_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.journal_lines ADD CONSTRAINT journal_lines_store_account_fkey FOREIGN KEY (store_id, account_code) REFERENCES gl_accounts(store_id, code);
ALTER TABLE public.journal_lines ADD CONSTRAINT journal_lines_entry_id_fkey FOREIGN KEY (entry_id) REFERENCES journal_entries(id) ON DELETE CASCADE;
ALTER TABLE public.owner_drawings ADD CONSTRAINT owner_drawings_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.owner_drawings ADD CONSTRAINT owner_drawings_shift_id_fkey FOREIGN KEY (shift_id) REFERENCES cashier_shifts(id);
ALTER TABLE public.payment_types ADD CONSTRAINT payment_types_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.payroll_allowance_types ADD CONSTRAINT payroll_allowance_types_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.payroll_lines ADD CONSTRAINT payroll_lines_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.payroll_lines ADD CONSTRAINT payroll_lines_run_id_fkey FOREIGN KEY (run_id) REFERENCES payroll_runs(id) ON DELETE CASCADE;
ALTER TABLE public.payroll_runs ADD CONSTRAINT payroll_runs_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.price_history ADD CONSTRAINT price_history_product_id_fkey FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE;
ALTER TABLE public.price_history ADD CONSTRAINT price_history_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.product_bin_locations ADD CONSTRAINT product_bin_locations_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.product_bin_locations ADD CONSTRAINT product_bin_locations_product_id_fkey FOREIGN KEY (product_id) REFERENCES products(id);
ALTER TABLE public.products ADD CONSTRAINT products_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.products ADD CONSTRAINT products_category_id_fkey FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL;
ALTER TABLE public.profiles ADD CONSTRAINT profiles_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE public.profiles ADD CONSTRAINT profiles_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.rate_history ADD CONSTRAINT rate_history_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.refunds ADD CONSTRAINT refunds_sale_id_fkey FOREIGN KEY (sale_id) REFERENCES sales(id);
ALTER TABLE public.refunds ADD CONSTRAINT refunds_shift_id_fkey FOREIGN KEY (shift_id) REFERENCES cashier_shifts(id);
ALTER TABLE public.refunds ADD CONSTRAINT refunds_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.register_device_claims ADD CONSTRAINT register_device_claims_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.register_heartbeats ADD CONSTRAINT register_heartbeats_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.sale_items ADD CONSTRAINT sale_items_product_id_fkey FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE SET NULL;
ALTER TABLE public.sale_items ADD CONSTRAINT sale_items_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.sale_items ADD CONSTRAINT sale_items_sale_id_fkey FOREIGN KEY (sale_id) REFERENCES sales(id) ON DELETE CASCADE;
ALTER TABLE public.sale_payments ADD CONSTRAINT sale_payments_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.sale_payments ADD CONSTRAINT sale_payments_sale_id_fkey FOREIGN KEY (sale_id) REFERENCES sales(id) ON DELETE CASCADE;
ALTER TABLE public.sales ADD CONSTRAINT sales_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.sales ADD CONSTRAINT sales_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES customers(id);
ALTER TABLE public.sales ADD CONSTRAINT sales_shift_id_fkey FOREIGN KEY (shift_id) REFERENCES cashier_shifts(id);
ALTER TABLE public.sales_documents ADD CONSTRAINT sales_documents_sale_id_fkey FOREIGN KEY (sale_id) REFERENCES sales(id);
ALTER TABLE public.sales_documents ADD CONSTRAINT sales_documents_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.sales_documents ADD CONSTRAINT sales_documents_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES customers(id);
ALTER TABLE public.sales_documents ADD CONSTRAINT sales_documents_refund_id_fkey FOREIGN KEY (refund_id) REFERENCES refunds(id);
ALTER TABLE public.sales_documents ADD CONSTRAINT sales_documents_source_id_fkey FOREIGN KEY (source_id) REFERENCES sales_documents(id);
ALTER TABLE public.settings ADD CONSTRAINT settings_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.shift_cash_movements ADD CONSTRAINT shift_cash_movements_shift_id_fkey FOREIGN KEY (shift_id) REFERENCES cashier_shifts(id);
ALTER TABLE public.shift_cash_movements ADD CONSTRAINT shift_cash_movements_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.staff_pay_profiles ADD CONSTRAINT staff_pay_profiles_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.staff_pay_profiles ADD CONSTRAINT staff_pay_profiles_user_id_fkey FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE CASCADE;
ALTER TABLE public.staff_pins ADD CONSTRAINT staff_pins_user_id_fkey FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE CASCADE;
ALTER TABLE public.staff_pins ADD CONSTRAINT staff_pins_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.stock_movements ADD CONSTRAINT stock_movements_product_id_fkey FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE;
ALTER TABLE public.stock_movements ADD CONSTRAINT stock_movements_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.stock_transfers ADD CONSTRAINT stock_transfers_from_branch_fkey FOREIGN KEY (from_branch) REFERENCES branches(id);
ALTER TABLE public.stock_transfers ADD CONSTRAINT stock_transfers_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.stock_transfers ADD CONSTRAINT stock_transfers_to_branch_fkey FOREIGN KEY (to_branch) REFERENCES branches(id);
ALTER TABLE public.stocktake_items ADD CONSTRAINT stocktake_items_product_id_fkey FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE;
ALTER TABLE public.stocktake_items ADD CONSTRAINT stocktake_items_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.stocktake_items ADD CONSTRAINT stocktake_items_stocktake_id_fkey FOREIGN KEY (stocktake_id) REFERENCES stocktakes(id) ON DELETE CASCADE;
ALTER TABLE public.stocktakes ADD CONSTRAINT stocktakes_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.stocktakes ADD CONSTRAINT stocktakes_category_id_fkey FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL;
ALTER TABLE public.store_memberships ADD CONSTRAINT store_memberships_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.store_memberships ADD CONSTRAINT store_memberships_user_id_fkey FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE CASCADE;
ALTER TABLE public.subscription_payments ADD CONSTRAINT subscription_payments_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.supplier_payments ADD CONSTRAINT supplier_payments_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.supplier_payments ADD CONSTRAINT supplier_payments_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES suppliers(id);
ALTER TABLE public.supplier_returns ADD CONSTRAINT supplier_returns_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.supplier_returns ADD CONSTRAINT supplier_returns_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES suppliers(id);
ALTER TABLE public.suppliers ADD CONSTRAINT suppliers_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.system_errors ADD CONSTRAINT system_errors_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.time_clock ADD CONSTRAINT time_clock_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.user_permissions ADD CONSTRAINT user_permissions_user_id_fkey FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE CASCADE;
ALTER TABLE public.user_permissions ADD CONSTRAINT user_permissions_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.user_roles ADD CONSTRAINT user_roles_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE public.user_roles ADD CONSTRAINT user_roles_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.zimra_config ADD CONSTRAINT zimra_config_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.zimra_fiscal_days ADD CONSTRAINT zimra_fiscal_days_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.zimra_receipts ADD CONSTRAINT zimra_receipts_refund_id_fkey FOREIGN KEY (refund_id) REFERENCES refunds(id);
ALTER TABLE public.zimra_receipts ADD CONSTRAINT zimra_receipts_fiscal_day_id_fkey FOREIGN KEY (fiscal_day_id) REFERENCES zimra_fiscal_days(id);
ALTER TABLE public.zimra_receipts ADD CONSTRAINT zimra_receipts_sale_id_fkey FOREIGN KEY (sale_id) REFERENCES sales(id);
ALTER TABLE public.zimra_receipts ADD CONSTRAINT zimra_receipts_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
ALTER TABLE public.zimra_secrets ADD CONSTRAINT zimra_secrets_store_id_fkey FOREIGN KEY (store_id) REFERENCES stores(id);
-- INDEXES
CREATE INDEX activity_log_created_idx ON public.activity_log USING btree (created_at DESC);
CREATE INDEX activity_log_store_scope_idx ON public.activity_log USING btree (store_id);
CREATE INDEX branch_stock_store_scope_idx ON public.branch_stock USING btree (store_id);
CREATE INDEX branches_store_scope_idx ON public.branches USING btree (store_id);
CREATE UNIQUE INDEX branches_one_main ON public.branches USING btree (store_id) WHERE is_main;
CREATE INDEX register_audit_day ON public.cashier_audit_trails USING btree (store_id, register_id, occurred_at);
CREATE INDEX cashier_shifts_store_scope_idx ON public.cashier_shifts USING btree (store_id);
CREATE UNIQUE INDEX cashier_one_open_shift ON public.cashier_shifts USING btree (cashier_id) WHERE (status = 'open'::text);
CREATE INDEX categories_store_scope_idx ON public.categories USING btree (store_id);
CREATE UNIQUE INDEX customer_interest_once_per_month ON public.customer_adjustments USING btree (customer_id, period) WHERE (kind = 'interest'::text);
CREATE INDEX customer_adjustments_store_scope_idx ON public.customer_adjustments USING btree (store_id);
CREATE INDEX customer_payments_store_scope_idx ON public.customer_payments USING btree (store_id);
CREATE UNIQUE INDEX customer_payments_client_ref_key ON public.customer_payments USING btree (store_id, client_ref) WHERE (client_ref IS NOT NULL);
CREATE INDEX customers_store_scope_idx ON public.customers USING btree (store_id);
CREATE INDEX expenses_store_scope_idx ON public.expenses USING btree (store_id);
CREATE INDEX gl_accounts_store_scope_idx ON public.gl_accounts USING btree (store_id);
CREATE INDEX grn_items_store_scope_idx ON public.grn_items USING btree (store_id);
CREATE INDEX grns_store_scope_idx ON public.grns USING btree (store_id);
CREATE INDEX journal_entries_store_scope_idx ON public.journal_entries USING btree (store_id);
CREATE INDEX journal_lines_store_scope_idx ON public.journal_lines USING btree (store_id);
CREATE INDEX payment_types_store_scope_idx ON public.payment_types USING btree (store_id);
CREATE INDEX price_history_store_scope_idx ON public.price_history USING btree (store_id);
CREATE INDEX price_history_lookup ON public.price_history USING btree (product_id, effective_from DESC);
CREATE INDEX products_store_scope_idx ON public.products USING btree (store_id);
CREATE INDEX profiles_store_scope_idx ON public.profiles USING btree (store_id);
CREATE UNIQUE INDEX profiles_username_key ON public.profiles USING btree (lower(username));
CREATE INDEX rate_history_lookup ON public.rate_history USING btree (effective_from DESC);
CREATE INDEX rate_history_store_scope_idx ON public.rate_history USING btree (store_id);
CREATE INDEX refunds_store_scope_idx ON public.refunds USING btree (store_id);
CREATE INDEX sale_items_store_scope_idx ON public.sale_items USING btree (store_id);
CREATE INDEX sale_payments_store_scope_idx ON public.sale_payments USING btree (store_id);
CREATE INDEX sales_customer_idx ON public.sales USING btree (customer_id);
CREATE INDEX sales_store_scope_idx ON public.sales USING btree (store_id);
CREATE UNIQUE INDEX one_invoice_per_sale ON public.sales_documents USING btree (sale_id) WHERE (kind = 'invoice'::text);
CREATE UNIQUE INDEX credit_note_retry_key ON public.sales_documents USING btree (store_id, client_ref) WHERE (client_ref IS NOT NULL);
CREATE UNIQUE INDEX one_credit_per_refund ON public.sales_documents USING btree (refund_id) WHERE (kind = 'credit_note'::text);
CREATE UNIQUE INDEX settings_one_row_per_store ON public.settings USING btree (store_id);
CREATE UNIQUE INDEX shift_cash_movements_store_client_ref ON public.shift_cash_movements USING btree (store_id, client_ref) WHERE (client_ref IS NOT NULL);
CREATE INDEX shift_cash_movements_store_scope_idx ON public.shift_cash_movements USING btree (store_id);
CREATE INDEX staff_pins_store_scope_idx ON public.staff_pins USING btree (store_id);
CREATE INDEX stock_movements_store_scope_idx ON public.stock_movements USING btree (store_id);
CREATE INDEX stock_transfers_store_scope_idx ON public.stock_transfers USING btree (store_id);
CREATE INDEX stocktake_items_store_scope_idx ON public.stocktake_items USING btree (store_id);
CREATE INDEX stocktakes_store_scope_idx ON public.stocktakes USING btree (store_id);
CREATE INDEX store_memberships_store_id ON public.store_memberships USING btree (store_id);
CREATE UNIQUE INDEX one_vendor_store ON public.stores USING btree (is_vendor_store) WHERE is_vendor_store;
CREATE INDEX subscription_payments_store_scope_idx ON public.subscription_payments USING btree (store_id);
CREATE INDEX supplier_payments_store_scope_idx ON public.supplier_payments USING btree (store_id);
CREATE INDEX supplier_returns_store_scope_idx ON public.supplier_returns USING btree (store_id);
CREATE INDEX suppliers_store_scope_idx ON public.suppliers USING btree (store_id);
CREATE INDEX register_error_day ON public.system_errors USING btree (store_id, occurred_at);
CREATE UNIQUE INDEX time_clock_one_open ON public.time_clock USING btree (user_id) WHERE (clock_out IS NULL);
CREATE INDEX time_clock_store_scope_idx ON public.time_clock USING btree (store_id);
CREATE INDEX time_clock_in_idx ON public.time_clock USING btree (clock_in);
CREATE INDEX user_permissions_store_scope_idx ON public.user_permissions USING btree (store_id);
CREATE INDEX user_roles_store_scope_idx ON public.user_roles USING btree (store_id);
CREATE UNIQUE INDEX zimra_one_open_day ON public.zimra_fiscal_days USING btree (store_id) WHERE (status = 'open'::text);
-- VIEWS
-- TRIGGERS
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.activity_log FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER asset_register_ownership BEFORE INSERT OR UPDATE ON public.asset_register FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER z_store_reference_guard BEFORE INSERT OR UPDATE ON public.branch_stock FOR EACH ROW EXECUTE FUNCTION check_store_references();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.branch_stock FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.branches FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.cashier_shifts FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER trg_log_shifts AFTER INSERT OR UPDATE ON public.cashier_shifts FOR EACH ROW EXECUTE FUNCTION log_activity();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.categories FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER z_store_reference_guard BEFORE INSERT OR UPDATE ON public.categories FOR EACH ROW EXECUTE FUNCTION check_store_references();
CREATE TRIGGER trg_log_custadj AFTER INSERT ON public.customer_adjustments FOR EACH ROW EXECUTE FUNCTION log_activity();
CREATE TRIGGER z_store_reference_guard BEFORE INSERT OR UPDATE ON public.customer_adjustments FOR EACH ROW EXECUTE FUNCTION check_store_references();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.customer_adjustments FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER z_store_reference_guard BEFORE INSERT OR UPDATE ON public.customer_payments FOR EACH ROW EXECUTE FUNCTION check_store_references();
CREATE TRIGGER trg_log_custpay AFTER INSERT ON public.customer_payments FOR EACH ROW EXECUTE FUNCTION log_activity();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.customer_payments FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.customers FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER guard_customer_credit BEFORE INSERT OR UPDATE ON public.customers FOR EACH ROW EXECUTE FUNCTION guard_customer_credit();
CREATE TRIGGER trg_log_expenses AFTER INSERT ON public.expenses FOR EACH ROW EXECUTE FUNCTION log_activity();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.expenses FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.gl_accounts FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.grn_items FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER z_store_reference_guard BEFORE INSERT OR UPDATE ON public.grn_items FOR EACH ROW EXECUTE FUNCTION check_store_references();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.grns FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER z_store_reference_guard BEFORE INSERT OR UPDATE ON public.grns FOR EACH ROW EXECUTE FUNCTION check_store_references();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.journal_entries FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER z_store_reference_guard BEFORE INSERT OR UPDATE ON public.journal_lines FOR EACH ROW EXECUTE FUNCTION check_store_references();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.journal_lines FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER payment_types_code BEFORE INSERT ON public.payment_types FOR EACH ROW EXECUTE FUNCTION set_payment_type_code();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.payment_types FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER payment_types_deactivate_guard BEFORE UPDATE OF active ON public.payment_types FOR EACH ROW EXECUTE FUNCTION guard_payment_type_deactivate();
CREATE TRIGGER payment_types_delete_guard BEFORE DELETE ON public.payment_types FOR EACH ROW EXECUTE FUNCTION guard_payment_type_delete();
CREATE TRIGGER snapshot_payroll_allowance_items BEFORE INSERT OR UPDATE OF allowance_items ON public.payroll_lines FOR EACH ROW EXECUTE FUNCTION snapshot_payroll_allowance_items();
CREATE TRIGGER guard_payroll_finalize BEFORE UPDATE ON public.payroll_runs FOR EACH ROW EXECUTE FUNCTION guard_payroll_finalize();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.price_history FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER z_store_reference_guard BEFORE INSERT OR UPDATE ON public.price_history FOR EACH ROW EXECUTE FUNCTION check_store_references();
CREATE TRIGGER trg_log_price AFTER INSERT ON public.price_history FOR EACH ROW EXECUTE FUNCTION log_activity();
CREATE TRIGGER product_bin_location_activity AFTER INSERT OR UPDATE ON public.product_bin_locations FOR EACH ROW EXECUTE FUNCTION log_bin_location_change();
CREATE TRIGGER products_price_history AFTER INSERT OR UPDATE ON public.products FOR EACH ROW EXECUTE FUNCTION log_price_change();
CREATE TRIGGER trg_set_product_number BEFORE INSERT ON public.products FOR EACH ROW EXECUTE FUNCTION set_product_number();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.products FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER z_store_reference_guard BEFORE INSERT OR UPDATE ON public.products FOR EACH ROW EXECUTE FUNCTION check_store_references();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.profiles FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER profile_protected_fields_guard BEFORE UPDATE ON public.profiles FOR EACH ROW EXECUTE FUNCTION guard_profile_protected_fields();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.rate_history FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.refunds FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER trg_log_refunds AFTER INSERT ON public.refunds FOR EACH ROW EXECUTE FUNCTION log_activity();
CREATE TRIGGER z_store_reference_guard BEFORE INSERT OR UPDATE ON public.refunds FOR EACH ROW EXECUTE FUNCTION check_store_references();
CREATE TRIGGER refunds_method_known BEFORE INSERT ON public.refunds FOR EACH ROW EXECUTE FUNCTION check_payment_method_known();
CREATE TRIGGER zz_zimra_refund AFTER INSERT ON public.refunds FOR EACH ROW EXECUTE FUNCTION zimra_on_refund();
CREATE TRIGGER sale_items_price_override_floor BEFORE INSERT OR UPDATE OF unit_price ON public.sale_items FOR EACH ROW EXECUTE FUNCTION guard_price_override_floor();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.sale_items FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER zz_sale_stock_guard BEFORE INSERT ON public.sale_items FOR EACH ROW EXECUTE FUNCTION prevent_oversold_sale_line();
CREATE TRIGGER z_store_reference_guard BEFORE INSERT OR UPDATE ON public.sale_items FOR EACH ROW EXECUTE FUNCTION check_store_references();
CREATE TRIGGER sale_payments_method_known BEFORE INSERT ON public.sale_payments FOR EACH ROW EXECUTE FUNCTION check_payment_method_known();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.sale_payments FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER require_confirmed_rand_payment BEFORE INSERT ON public.sale_payments FOR EACH ROW EXECUTE FUNCTION require_confirmed_rand_checkout();
CREATE TRIGGER z_store_reference_guard BEFORE INSERT OR UPDATE ON public.sale_payments FOR EACH ROW EXECUTE FUNCTION check_store_references();
CREATE TRIGGER a_apply_reserved_sale_number BEFORE INSERT ON public.sales FOR EACH ROW EXECUTE FUNCTION apply_reserved_sale_number();
CREATE TRIGGER trg_log_sales AFTER INSERT ON public.sales FOR EACH ROW EXECUTE FUNCTION log_activity();
CREATE TRIGGER sales_discount_permission BEFORE INSERT ON public.sales FOR EACH ROW EXECUTE FUNCTION enforce_discount_permission();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.sales FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER z_store_reference_guard BEFORE INSERT OR UPDATE ON public.sales FOR EACH ROW EXECUTE FUNCTION check_store_references();
CREATE TRIGGER require_confirmed_rand_sale BEFORE INSERT ON public.sales FOR EACH ROW EXECUTE FUNCTION require_confirmed_rand_checkout();
CREATE TRIGGER trg_enforce_subscription BEFORE INSERT ON public.sales FOR EACH ROW EXECUTE FUNCTION enforce_subscription();
CREATE TRIGGER guard_sale_customer_store BEFORE INSERT OR UPDATE OF customer_id ON public.sales FOR EACH ROW EXECUTE FUNCTION guard_sale_customer_store();
CREATE TRIGGER zz_zimra_sale AFTER INSERT ON public.sales FOR EACH ROW EXECUTE FUNCTION zimra_on_sale();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.sales_documents FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER document_reference_guard BEFORE INSERT OR UPDATE ON public.sales_documents FOR EACH ROW EXECUTE FUNCTION document_reference_guard();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.settings FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER guard_debtor_rule_fields BEFORE UPDATE ON public.settings FOR EACH ROW EXECUTE FUNCTION guard_debtor_rule_fields();
CREATE TRIGGER settings_rate_history AFTER UPDATE ON public.settings FOR EACH ROW EXECUTE FUNCTION log_rate_change();
CREATE TRIGGER protect_vendor_store_billing BEFORE UPDATE ON public.settings FOR EACH ROW EXECUTE FUNCTION protect_vendor_store_billing();
CREATE TRIGGER trg_guard_billing BEFORE UPDATE ON public.settings FOR EACH ROW EXECUTE FUNCTION guard_billing_fields();
CREATE TRIGGER clear_changed_rand_confirmation AFTER UPDATE OF rand_rate ON public.settings FOR EACH ROW EXECUTE FUNCTION clear_changed_rand_confirmation();
CREATE TRIGGER trg_log_cash AFTER INSERT ON public.shift_cash_movements FOR EACH ROW EXECUTE FUNCTION log_activity();
CREATE TRIGGER z_store_reference_guard BEFORE INSERT OR UPDATE ON public.shift_cash_movements FOR EACH ROW EXECUTE FUNCTION check_store_references();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.shift_cash_movements FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER sync_staff_allowance_items BEFORE INSERT OR UPDATE OF allowance_items ON public.staff_pay_profiles FOR EACH ROW EXECUTE FUNCTION sync_staff_allowance_items();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.staff_pins FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER z_store_reference_guard BEFORE INSERT OR UPDATE ON public.staff_pins FOR EACH ROW EXECUTE FUNCTION check_store_references();
CREATE TRIGGER z_store_reference_guard BEFORE INSERT OR UPDATE ON public.stock_movements FOR EACH ROW EXECUTE FUNCTION check_store_references();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.stock_movements FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER trg_log_stock AFTER INSERT ON public.stock_movements FOR EACH ROW EXECUTE FUNCTION log_activity();
CREATE TRIGGER t_stock_cost_snapshot BEFORE INSERT OR UPDATE ON public.stock_movements FOR EACH ROW EXECUTE FUNCTION snapshot_stock_movement_cost();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.stock_transfers FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER z_store_reference_guard BEFORE INSERT OR UPDATE ON public.stock_transfers FOR EACH ROW EXECUTE FUNCTION check_store_references();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.stocktake_items FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER z_store_reference_guard BEFORE INSERT OR UPDATE ON public.stocktake_items FOR EACH ROW EXECUTE FUNCTION check_store_references();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.stocktakes FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER z_store_reference_guard BEFORE INSERT OR UPDATE ON public.stocktakes FOR EACH ROW EXECUTE FUNCTION check_store_references();
CREATE TRIGGER seed_store_accounts AFTER INSERT ON public.stores FOR EACH ROW EXECUTE FUNCTION seed_store_accounts();
CREATE TRIGGER protect_vendor_store_identity BEFORE UPDATE ON public.stores FOR EACH ROW EXECUTE FUNCTION protect_vendor_store_identity();
CREATE TRIGGER stores_staff_takings_account AFTER INSERT ON public.stores FOR EACH ROW EXECUTE FUNCTION add_staff_takings_defaults();
CREATE TRIGGER seed_payroll_allowance_types AFTER INSERT ON public.stores FOR EACH ROW EXECUTE FUNCTION seed_payroll_allowance_types();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.subscription_payments FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.supplier_payments FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER z_store_reference_guard BEFORE INSERT OR UPDATE ON public.supplier_payments FOR EACH ROW EXECUTE FUNCTION check_store_references();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.supplier_returns FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER z_store_reference_guard BEFORE INSERT OR UPDATE ON public.supplier_returns FOR EACH ROW EXECUTE FUNCTION check_store_references();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.suppliers FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.time_clock FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER trg_log_perms AFTER INSERT OR UPDATE ON public.user_permissions FOR EACH ROW EXECUTE FUNCTION log_activity();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.user_permissions FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
CREATE TRIGGER z_store_reference_guard BEFORE INSERT OR UPDATE ON public.user_permissions FOR EACH ROW EXECUTE FUNCTION check_store_references();
CREATE TRIGGER z_store_reference_guard BEFORE INSERT OR UPDATE ON public.user_roles FOR EACH ROW EXECUTE FUNCTION check_store_references();
CREATE TRIGGER trg_log_roles AFTER INSERT OR UPDATE ON public.user_roles FOR EACH ROW EXECUTE FUNCTION log_activity();
CREATE TRIGGER store_ownership_guard BEFORE INSERT OR UPDATE ON public.user_roles FOR EACH ROW EXECUTE FUNCTION assign_store_ownership();
-- ROW LEVEL SECURITY
ALTER TABLE public.activity_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.asset_depreciation ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.asset_register ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.branch_stock ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.branches ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cashbook_reconciliations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cashier_audit_trails ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cashier_shifts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.currency_confirmations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.customer_adjustments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.customer_payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.customers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.daily_settlements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.document_counters ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.expenses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.gl_accounts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.grn_drafts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.grn_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.grns ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.invoice_payment_allocations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.journal_entries ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.journal_lines ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.owner_drawings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_types ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payroll_allowance_types ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payroll_lines ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payroll_runs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.price_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.product_bin_locations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.rate_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.refunds ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.register_device_claims ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.register_heartbeats ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sale_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sale_number_reservations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sale_payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sales ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sales_documents ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.shift_cash_movements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.staff_pay_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.staff_pins ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.stock_movements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.stock_transfers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.stocktake_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.stocktakes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.store_memberships ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.stores ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.subscription_payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.supplier_payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.supplier_returns ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.suppliers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.system_errors ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.time_clock ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_permissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.zimra_config ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.zimra_fiscal_days ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.zimra_receipts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.zimra_secrets ENABLE ROW LEVEL SECURITY;
CREATE POLICY "managers read activity" ON public.activity_log AS PERMISSIVE FOR SELECT TO authenticated USING (can_manage_staff(auth.uid()));
CREATE POLICY operations_store_access ON public.activity_log AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY store_boundary ON public.activity_log AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "accounts staff read depreciation" ON public.asset_depreciation AS PERMISSIVE FOR SELECT TO authenticated USING (((store_id = current_store_id()) AND can_view_accounts(auth.uid())));
CREATE POLICY "Accounting staff read their asset register" ON public.asset_register AS PERMISSIVE FOR SELECT TO authenticated USING (((store_id = current_store_id()) AND can_view_accounts(auth.uid())));
CREATE POLICY operations_store_access ON public.branch_stock AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "staff read branch stock" ON public.branch_stock AS PERMISSIVE FOR SELECT TO authenticated USING (is_staff(auth.uid()));
CREATE POLICY store_boundary ON public.branch_stock AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY operations_store_access ON public.branches AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "staff read branches" ON public.branches AS PERMISSIVE FOR SELECT TO authenticated USING (is_staff(auth.uid()));
CREATE POLICY store_boundary ON public.branches AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY accountants_insert ON public.cashbook_reconciliations AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((can_view_accounts(auth.uid()) AND (reconciled_by = auth.uid())));
CREATE POLICY accountants_read ON public.cashbook_reconciliations AS PERMISSIVE FOR SELECT TO authenticated USING (can_view_accounts(auth.uid()));
CREATE POLICY accountants_update ON public.cashbook_reconciliations AS PERMISSIVE FOR UPDATE TO authenticated USING (can_view_accounts(auth.uid())) WITH CHECK ((can_view_accounts(auth.uid()) AND (reconciled_by = auth.uid())));
CREATE POLICY store_boundary ON public.cashbook_reconciliations AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY audit_read ON public.cashier_audit_trails AS PERMISSIVE FOR SELECT TO authenticated USING (((store_id = current_store_id()) AND is_staff(auth.uid()) AND ((cashier_id = auth.uid()) OR can_manage_staff(auth.uid()))));
CREATE POLICY operations_store_access ON public.cashier_shifts AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "read own or supervised shifts" ON public.cashier_shifts AS PERMISSIVE FOR SELECT TO authenticated USING (((cashier_id = auth.uid()) OR can_refund(auth.uid()) OR can_post_expense(auth.uid())));
CREATE POLICY store_boundary ON public.cashier_shifts AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "managers write categories" ON public.categories AS PERMISSIVE FOR ALL TO authenticated USING (can_manage_stock(auth.uid())) WITH CHECK (can_manage_stock(auth.uid()));
CREATE POLICY operations_store_access ON public.categories AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "staff read categories" ON public.categories AS PERMISSIVE FOR SELECT TO authenticated USING (is_staff(auth.uid()));
CREATE POLICY store_boundary ON public.categories AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "staff read own currency confirmation" ON public.currency_confirmations AS PERMISSIVE FOR SELECT TO authenticated USING (((store_id = current_store_id()) AND is_staff(auth.uid())));
CREATE POLICY "Staff can read adjustments" ON public.customer_adjustments AS PERMISSIVE FOR SELECT TO authenticated USING (is_staff(auth.uid()));
CREATE POLICY operations_store_access ON public.customer_adjustments AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY store_boundary ON public.customer_adjustments AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY operations_store_access ON public.customer_payments AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "staff read customer payments" ON public.customer_payments AS PERMISSIVE FOR SELECT TO authenticated USING (is_staff(auth.uid()));
CREATE POLICY store_boundary ON public.customer_payments AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "managers edit customers" ON public.customers AS PERMISSIVE FOR UPDATE TO authenticated USING (can_manage_payment_types(auth.uid())) WITH CHECK (can_manage_payment_types(auth.uid()));
CREATE POLICY operations_store_access ON public.customers AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "staff add customers" ON public.customers AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (is_staff(auth.uid()));
CREATE POLICY "staff read customers" ON public.customers AS PERMISSIVE FOR SELECT TO authenticated USING (is_staff(auth.uid()));
CREATE POLICY store_boundary ON public.customers AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY managers_insert ON public.daily_settlements AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((has_permission(auth.uid(), 'module_shifts'::text) AND (settled_by = auth.uid())));
CREATE POLICY managers_read ON public.daily_settlements AS PERMISSIVE FOR SELECT TO authenticated USING (has_permission(auth.uid(), 'module_shifts'::text));
CREATE POLICY managers_update ON public.daily_settlements AS PERMISSIVE FOR UPDATE TO authenticated USING (has_permission(auth.uid(), 'module_shifts'::text)) WITH CHECK ((has_permission(auth.uid(), 'module_shifts'::text) AND (settled_by = auth.uid())));
CREATE POLICY store_boundary ON public.daily_settlements AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "expense posters read expenses" ON public.expenses AS PERMISSIVE FOR SELECT TO authenticated USING (can_post_expense(auth.uid()));
CREATE POLICY operations_store_access ON public.expenses AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "owners delete expenses" ON public.expenses AS PERMISSIVE FOR DELETE TO authenticated USING (is_owner_admin(auth.uid()));
CREATE POLICY store_boundary ON public.expenses AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY operations_store_access ON public.gl_accounts AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "staff read accounts" ON public.gl_accounts AS PERMISSIVE FOR SELECT TO authenticated USING (is_staff(auth.uid()));
CREATE POLICY store_boundary ON public.gl_accounts AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "stock staff read own GRN drafts" ON public.grn_drafts AS PERMISSIVE FOR SELECT TO authenticated USING (((store_id = current_store_id()) AND can_manage_stock(auth.uid())));
CREATE POLICY operations_store_access ON public.grn_items AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "staff read grn items" ON public.grn_items AS PERMISSIVE FOR SELECT TO authenticated USING (is_staff(auth.uid()));
CREATE POLICY store_boundary ON public.grn_items AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY operations_store_access ON public.grns AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "staff read grns" ON public.grns AS PERMISSIVE FOR SELECT TO authenticated USING (is_staff(auth.uid()));
CREATE POLICY store_boundary ON public.grns AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY allocations_read ON public.invoice_payment_allocations AS PERMISSIVE FOR SELECT TO authenticated USING (((store_id = current_store_id()) AND is_staff(auth.uid())));
CREATE POLICY "accountants read journals" ON public.journal_entries AS PERMISSIVE FOR SELECT TO authenticated USING (can_view_accounts(auth.uid()));
CREATE POLICY operations_store_access ON public.journal_entries AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY store_boundary ON public.journal_entries AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "accountants read journal lines" ON public.journal_lines AS PERMISSIVE FOR SELECT TO authenticated USING (can_view_accounts(auth.uid()));
CREATE POLICY operations_store_access ON public.journal_lines AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY store_boundary ON public.journal_lines AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "Owners view own shop drawings" ON public.owner_drawings AS PERMISSIVE FOR SELECT TO authenticated USING (((store_id = current_store_id()) AND is_owner_admin(auth.uid())));
CREATE POLICY "managers add payment types" ON public.payment_types AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (can_manage_payment_types(auth.uid()));
CREATE POLICY "managers delete payment types" ON public.payment_types AS PERMISSIVE FOR DELETE TO authenticated USING (can_manage_payment_types(auth.uid()));
CREATE POLICY "managers edit payment types" ON public.payment_types AS PERMISSIVE FOR UPDATE TO authenticated USING (can_manage_payment_types(auth.uid())) WITH CHECK (can_manage_payment_types(auth.uid()));
CREATE POLICY operations_store_access ON public.payment_types AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "staff read payment types" ON public.payment_types AS PERMISSIVE FOR SELECT TO authenticated USING (is_staff(auth.uid()));
CREATE POLICY store_boundary ON public.payment_types AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "payroll allowance list by shop" ON public.payroll_allowance_types AS PERMISSIVE FOR ALL TO authenticated USING (((store_id = current_store_id()) AND can_manage_staff(auth.uid()))) WITH CHECK (((store_id = current_store_id()) AND can_manage_staff(auth.uid())));
CREATE POLICY "payroll managers read lines" ON public.payroll_lines AS PERMISSIVE FOR SELECT TO authenticated USING (((store_id = current_store_id()) AND can_manage_staff(auth.uid())));
CREATE POLICY "payroll managers write draft lines" ON public.payroll_lines AS PERMISSIVE FOR ALL TO authenticated USING (((store_id = current_store_id()) AND can_manage_staff(auth.uid()) AND (EXISTS ( SELECT 1
   FROM payroll_runs r
  WHERE ((r.id = payroll_lines.run_id) AND (r.status = 'draft'::text) AND (r.store_id = payroll_lines.store_id)))))) WITH CHECK (((store_id = current_store_id()) AND can_set_pay_for(user_id) AND (EXISTS ( SELECT 1
   FROM payroll_runs r
  WHERE ((r.id = payroll_lines.run_id) AND (r.status = 'draft'::text) AND (r.store_id = payroll_lines.store_id))))));
CREATE POLICY "payroll managers create draft runs" ON public.payroll_runs AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((store_id = current_store_id()) AND can_manage_staff(auth.uid()) AND (status = 'draft'::text) AND (journal_number IS NULL)));
CREATE POLICY "payroll managers delete draft runs" ON public.payroll_runs AS PERMISSIVE FOR DELETE TO authenticated USING (((store_id = current_store_id()) AND can_manage_staff(auth.uid()) AND (status = 'draft'::text)));
CREATE POLICY "payroll managers read runs" ON public.payroll_runs AS PERMISSIVE FOR SELECT TO authenticated USING (((store_id = current_store_id()) AND can_manage_staff(auth.uid())));
CREATE POLICY operations_store_access ON public.price_history AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "staff read price history" ON public.price_history AS PERMISSIVE FOR SELECT TO authenticated USING (is_staff(auth.uid()));
CREATE POLICY store_boundary ON public.price_history AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "Own shop stock locations" ON public.product_bin_locations AS PERMISSIVE FOR SELECT TO authenticated USING (((store_id = current_store_id()) AND has_permission(auth.uid(), 'module_stock'::text)));
CREATE POLICY "managers insert products" ON public.products AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (can_manage_stock(auth.uid()));
CREATE POLICY "managers update products" ON public.products AS PERMISSIVE FOR UPDATE TO authenticated USING (can_manage_stock(auth.uid()));
CREATE POLICY operations_store_access ON public.products AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "staff read products" ON public.products AS PERMISSIVE FOR SELECT TO authenticated USING (is_staff(auth.uid()));
CREATE POLICY store_boundary ON public.products AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY operations_store_access ON public.profiles AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "staff read profiles" ON public.profiles AS PERMISSIVE FOR SELECT TO authenticated USING ((is_staff(auth.uid()) OR (id = auth.uid())));
CREATE POLICY store_boundary ON public.profiles AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY operations_store_access ON public.rate_history AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "staff read rate history" ON public.rate_history AS PERMISSIVE FOR SELECT TO authenticated USING (is_staff(auth.uid()));
CREATE POLICY store_boundary ON public.rate_history AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY operations_store_access ON public.refunds AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "staff read refunds" ON public.refunds AS PERMISSIVE FOR SELECT TO authenticated USING (is_staff(auth.uid()));
CREATE POLICY store_boundary ON public.refunds AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY register_read ON public.register_heartbeats AS PERMISSIVE FOR SELECT TO authenticated USING (((store_id = current_store_id()) AND is_staff(auth.uid())));
CREATE POLICY operations_store_access ON public.sale_items AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "staff read sale items" ON public.sale_items AS PERMISSIVE FOR SELECT TO authenticated USING (is_staff(auth.uid()));
CREATE POLICY store_boundary ON public.sale_items AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY operations_store_access ON public.sale_payments AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "staff read payments" ON public.sale_payments AS PERMISSIVE FOR SELECT TO authenticated USING (is_staff(auth.uid()));
CREATE POLICY store_boundary ON public.sale_payments AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY operations_store_access ON public.sales AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "staff read sales" ON public.sales AS PERMISSIVE FOR SELECT TO authenticated USING (is_staff(auth.uid()));
CREATE POLICY store_boundary ON public.sales AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY documents_read ON public.sales_documents AS PERMISSIVE FOR SELECT TO authenticated USING (((store_id = current_store_id()) AND is_staff(auth.uid())));
CREATE POLICY "managers update settings" ON public.settings AS PERMISSIVE FOR UPDATE TO authenticated USING (can_manage_stock(auth.uid()));
CREATE POLICY operations_store_access ON public.settings AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "staff read settings" ON public.settings AS PERMISSIVE FOR SELECT TO authenticated USING (is_staff(auth.uid()));
CREATE POLICY store_boundary ON public.settings AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY operations_store_access ON public.shift_cash_movements AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "read shift movements" ON public.shift_cash_movements AS PERMISSIVE FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM cashier_shifts s
  WHERE ((s.id = shift_cash_movements.shift_id) AND ((s.cashier_id = auth.uid()) OR can_refund(auth.uid()) OR can_post_expense(auth.uid()))))));
CREATE POLICY store_boundary ON public.shift_cash_movements AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "payroll managers manage pay profiles" ON public.staff_pay_profiles AS PERMISSIVE FOR ALL TO authenticated USING (((store_id = current_store_id()) AND can_manage_staff(auth.uid()))) WITH CHECK (((store_id = current_store_id()) AND can_set_pay_for(user_id)));
CREATE POLICY operations_store_access ON public.staff_pins AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY store_boundary ON public.staff_pins AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY operations_store_access ON public.stock_movements AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "staff read movements" ON public.stock_movements AS PERMISSIVE FOR SELECT TO authenticated USING (is_staff(auth.uid()));
CREATE POLICY store_boundary ON public.stock_movements AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY operations_store_access ON public.stock_transfers AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "staff read transfers" ON public.stock_transfers AS PERMISSIVE FOR SELECT TO authenticated USING (is_staff(auth.uid()));
CREATE POLICY store_boundary ON public.stock_transfers AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY operations_store_access ON public.stocktake_items AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "staff read stocktake items" ON public.stocktake_items AS PERMISSIVE FOR SELECT TO authenticated USING (is_staff(auth.uid()));
CREATE POLICY store_boundary ON public.stocktake_items AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY operations_store_access ON public.stocktakes AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "staff read stocktakes" ON public.stocktakes AS PERMISSIVE FOR SELECT TO authenticated USING (is_staff(auth.uid()));
CREATE POLICY store_boundary ON public.stocktakes AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY read_own_membership ON public.store_memberships AS PERMISSIVE FOR SELECT TO authenticated USING ((user_id = auth.uid()));
CREATE POLICY read_own_store ON public.stores AS PERMISSIVE FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM store_memberships m
  WHERE ((m.user_id = auth.uid()) AND (m.store_id = stores.id)))));
CREATE POLICY "Staff view subscription payments" ON public.subscription_payments AS PERMISSIVE FOR SELECT TO authenticated USING (is_staff(auth.uid()));
CREATE POLICY operations_store_access ON public.subscription_payments AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY store_boundary ON public.subscription_payments AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY operations_store_access ON public.supplier_payments AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "staff read supplier payments" ON public.supplier_payments AS PERMISSIVE FOR SELECT TO authenticated USING (is_staff(auth.uid()));
CREATE POLICY store_boundary ON public.supplier_payments AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY operations_store_access ON public.supplier_returns AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "staff read supplier returns" ON public.supplier_returns AS PERMISSIVE FOR SELECT TO authenticated USING (is_staff(auth.uid()));
CREATE POLICY store_boundary ON public.supplier_returns AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "managers insert suppliers" ON public.suppliers AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (can_manage_stock(auth.uid()));
CREATE POLICY "managers update suppliers" ON public.suppliers AS PERMISSIVE FOR UPDATE TO authenticated USING (can_manage_stock(auth.uid()));
CREATE POLICY operations_store_access ON public.suppliers AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "staff read suppliers" ON public.suppliers AS PERMISSIVE FOR SELECT TO authenticated USING (is_staff(auth.uid()));
CREATE POLICY store_boundary ON public.suppliers AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY error_read ON public.system_errors AS PERMISSIVE FOR SELECT TO authenticated USING (((store_id = current_store_id()) AND is_staff(auth.uid()) AND ((cashier_id = auth.uid()) OR can_manage_staff(auth.uid()))));
CREATE POLICY operations_store_access ON public.time_clock AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "own or managers read clock" ON public.time_clock AS PERMISSIVE FOR SELECT TO authenticated USING (((user_id = auth.uid()) OR can_manage_staff(auth.uid())));
CREATE POLICY store_boundary ON public.time_clock AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY operations_store_access ON public.user_permissions AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "staff read permissions" ON public.user_permissions AS PERMISSIVE FOR SELECT TO authenticated USING (((user_id = auth.uid()) OR is_staff(auth.uid())));
CREATE POLICY store_boundary ON public.user_permissions AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY operations_store_access ON public.user_roles AS PERMISSIVE FOR ALL TO tilla_store_operations USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY "read own roles or admin" ON public.user_roles AS PERMISSIVE FOR SELECT TO authenticated USING (((user_id = auth.uid()) OR has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'owner'::app_role)));
CREATE POLICY store_boundary ON public.user_roles AS RESTRICTIVE FOR ALL TO authenticated USING ((store_id = current_store_id())) WITH CHECK ((store_id = current_store_id()));
CREATE POLICY zimra_config_read ON public.zimra_config AS PERMISSIVE FOR SELECT TO authenticated USING (((store_id = current_store_id()) AND is_staff(auth.uid())));
CREATE POLICY zimra_days_read ON public.zimra_fiscal_days AS PERMISSIVE FOR SELECT TO authenticated USING (((store_id = current_store_id()) AND is_staff(auth.uid())));
CREATE POLICY zimra_receipts_read ON public.zimra_receipts AS PERMISSIVE FOR SELECT TO authenticated USING (((store_id = current_store_id()) AND is_staff(auth.uid())));
