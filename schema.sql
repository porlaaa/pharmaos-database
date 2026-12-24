-- Proposed empty local target only. Never apply as an upgrade.

BEGIN;

CREATE SCHEMA pharma;

SET LOCAL search_path=pharma,pg_catalog;

CREATE TABLE organizations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  code text NOT NULL CHECK (btrim(code)<>''),
  name text NOT NULL CHECK (btrim(name)<>''),
  UNIQUE (code)
);

CREATE TABLE branches (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  code text NOT NULL CHECK (btrim(code)<>''),
  name text NOT NULL CHECK (btrim(name)<>''),
  UNIQUE (org_id,code)
);

CREATE TABLE warehouses (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  branch_id uuid,
  code text NOT NULL CHECK (btrim(code)<>''),
  central boolean DEFAULT false NOT NULL,
  CHECK ((central = (branch_id IS NULL))),
  UNIQUE (org_id,id,branch_id),
  UNIQUE (org_id,code)
);

CREATE TABLE warehouse_locations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  warehouse_id uuid NOT NULL,
  code text NOT NULL CHECK (btrim(code)<>''),
  UNIQUE (org_id,warehouse_id,code)
);

CREATE TABLE branch_settings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  branch_id uuid NOT NULL,
  settings jsonb DEFAULT '{}'::jsonb NOT NULL,
  UNIQUE (org_id,branch_id)
);

CREATE TABLE users (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  subject text NOT NULL CHECK (btrim(subject)<>''),
  archived_at timestamptz,
  UNIQUE (org_id,subject)
);

CREATE TABLE employees (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  user_id uuid NOT NULL,
  staff_no text NOT NULL CHECK (btrim(staff_no)<>''),
  name text NOT NULL CHECK (btrim(name)<>''),
  pharmacist boolean DEFAULT false NOT NULL,
  license_ref text CHECK (btrim(license_ref)<>''),
  archived_at timestamptz,
  UNIQUE (org_id,user_id),
  UNIQUE (org_id,staff_no)
);

CREATE TABLE roles (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  code text NOT NULL CHECK (btrim(code)<>''),
  UNIQUE (org_id,code)
);

CREATE TABLE permissions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  code text NOT NULL CHECK (btrim(code)<>''),
  UNIQUE (org_id,code)
);

CREATE TABLE user_roles (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  user_id uuid NOT NULL,
  role_id uuid NOT NULL,
  UNIQUE (org_id,user_id,role_id)
);

CREATE TABLE role_permissions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  role_id uuid NOT NULL,
  permission_id uuid NOT NULL,
  UNIQUE (org_id,role_id,permission_id)
);

CREATE TABLE employee_branch_assignments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  employee_id uuid NOT NULL,
  branch_id uuid NOT NULL,
  UNIQUE (org_id,employee_id,branch_id)
);

CREATE TABLE user_sessions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  user_id uuid NOT NULL,
  token_digest text NOT NULL CHECK (btrim(token_digest)<>''),
  expires_at timestamptz NOT NULL,
  revoked_at timestamptz,
  UNIQUE (org_id,token_digest)
);

CREATE TABLE audit_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  actor_id uuid,
  action text NOT NULL CHECK (btrim(action)<>''),
  entity text NOT NULL CHECK (btrim(entity)<>''),
  entity_id uuid NOT NULL,
  details jsonb DEFAULT '{}'::jsonb NOT NULL
);

CREATE TABLE product_categories (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  name text NOT NULL CHECK (btrim(name)<>''),
  UNIQUE (org_id,name)
);

CREATE TABLE products (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  tax_rate numeric(18,2) CHECK (tax_rate>=0 AND tax_rate<>'NaN'),
  sku text NOT NULL CHECK (btrim(sku)<>''),
  name text NOT NULL CHECK (btrim(name)<>''),
  category_id uuid NOT NULL,
  base_unit text NOT NULL CHECK (btrim(base_unit)<>''),
  medicine boolean DEFAULT false NOT NULL,
  archived_at timestamptz,
  CHECK (tax_rate<=100),
  UNIQUE (org_id,sku)
);

CREATE TABLE product_units (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  product_id uuid NOT NULL,
  unit text NOT NULL CHECK (btrim(unit)<>''),
  factor numeric(20,6) NOT NULL CHECK (factor>0 AND factor<>'NaN'),
  UNIQUE (org_id,product_id,unit),
  UNIQUE (org_id,id,product_id)
);

CREATE TABLE product_barcodes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  unit_id uuid NOT NULL,
  barcode text NOT NULL CHECK (btrim(barcode)<>''),
  UNIQUE (org_id,barcode)
);

CREATE TABLE product_images (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  product_id uuid NOT NULL,
  uri text NOT NULL CHECK (btrim(uri)<>'')
);

CREATE TABLE price_lists (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  code text NOT NULL CHECK (btrim(code)<>''),
  currency text DEFAULT 'THB' NOT NULL CHECK (currency='THB'),
  UNIQUE (org_id,code)
);

CREATE TABLE price_list_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  list_id uuid NOT NULL,
  unit_id uuid NOT NULL,
  price numeric(18,2) NOT NULL CHECK (price>=0 AND price<>'NaN'),
  starts_at timestamptz NOT NULL,
  ends_at timestamptz,
  UNIQUE (org_id,list_id,unit_id,starts_at),
  CHECK (ends_at>starts_at)
);

CREATE TABLE product_attributes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  product_id uuid NOT NULL,
  attribute text NOT NULL CHECK (btrim(attribute)<>''),
  value text NOT NULL CHECK (btrim(value)<>''),
  UNIQUE (org_id,product_id,attribute)
);

CREATE TABLE medicine_regulatory_classes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  code text NOT NULL CHECK (btrim(code)<>''),
  controlled boolean DEFAULT false NOT NULL,
  UNIQUE (org_id,code)
);

CREATE TABLE dosage_forms (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  name text NOT NULL CHECK (btrim(name)<>''),
  UNIQUE (org_id,name)
);

CREATE TABLE medicine_manufacturers (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  name text NOT NULL CHECK (btrim(name)<>''),
  UNIQUE (org_id,name)
);

CREATE TABLE medicine_details (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  product_id uuid NOT NULL,
  class_id uuid NOT NULL,
  form_id uuid NOT NULL,
  manufacturer_id uuid,
  UNIQUE (org_id,product_id)
);

CREATE TABLE active_ingredients (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  name text NOT NULL CHECK (btrim(name)<>''),
  UNIQUE (org_id,name)
);

CREATE TABLE product_active_ingredients (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  medicine_id uuid NOT NULL,
  ingredient_id uuid NOT NULL,
  strength numeric(20,6) NOT NULL CHECK (strength>0 AND strength<>'NaN'),
  unit text NOT NULL CHECK (btrim(unit)<>''),
  UNIQUE (org_id,medicine_id,ingredient_id)
);

CREATE TABLE medicine_registration_details (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  medicine_id uuid NOT NULL,
  number text NOT NULL CHECK (btrim(number)<>''),
  valid_until date,
  UNIQUE (org_id,number)
);

CREATE TABLE medicine_storage_conditions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  medicine_id uuid NOT NULL,
  instructions text NOT NULL CHECK (btrim(instructions)<>''),
  UNIQUE (org_id,medicine_id)
);

CREATE TABLE restricted_sale_rules (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  class_id uuid NOT NULL,
  approval boolean DEFAULT false NOT NULL,
  prescription boolean DEFAULT false NOT NULL,
  UNIQUE (org_id,class_id)
);

CREATE TABLE suppliers (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  code text NOT NULL CHECK (btrim(code)<>''),
  name text NOT NULL CHECK (btrim(name)<>''),
  UNIQUE (org_id,code)
);

CREATE TABLE supplier_contacts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  supplier_id uuid NOT NULL,
  channel text NOT NULL CHECK (btrim(channel)<>''),
  contact_value text NOT NULL CHECK (btrim(contact_value)<>'')
);

CREATE TABLE supplier_products (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  supplier_id uuid NOT NULL,
  unit_id uuid NOT NULL,
  cost numeric(18,2) NOT NULL CHECK (cost>=0 AND cost<>'NaN'),
  UNIQUE (org_id,supplier_id,unit_id)
);

CREATE TABLE purchase_orders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  number text NOT NULL CHECK (btrim(number)<>''),
  warehouse_id uuid NOT NULL,
  supplier_id uuid NOT NULL,
  status text DEFAULT 'draft' NOT NULL CHECK (status IN ('draft','suspended','posted','cancelled','pending','done','failed')),
  currency text DEFAULT 'THB' NOT NULL CHECK (currency='THB'),
  total numeric(18,2) NOT NULL CHECK (total>=0 AND total<>'NaN'),
  UNIQUE (org_id,id,warehouse_id),
  UNIQUE (org_id,number)
);

CREATE TABLE purchase_order_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  purchase_id uuid NOT NULL,
  unit_id uuid NOT NULL,
  product_id uuid NOT NULL,
  quantity numeric(20,6) NOT NULL CHECK (quantity>0 AND quantity<>'NaN'),
  unit_price numeric(18,2) NOT NULL CHECK (unit_price>=0 AND unit_price<>'NaN'),
  factor numeric(20,6) NOT NULL CHECK (factor>0 AND factor<>'NaN'),
  UNIQUE (org_id,id,purchase_id,product_id)
);

CREATE TABLE goods_receipts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  number text NOT NULL CHECK (btrim(number)<>''),
  purchase_id uuid NOT NULL,
  warehouse_id uuid NOT NULL,
  UNIQUE (org_id,id,purchase_id,warehouse_id),
  UNIQUE (org_id,number)
);

CREATE TABLE goods_receipt_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  receipt_id uuid NOT NULL,
  purchase_id uuid NOT NULL,
  line_id uuid NOT NULL,
  warehouse_id uuid NOT NULL,
  product_id uuid NOT NULL,
  batch_id uuid NOT NULL,
  quantity numeric(20,6) NOT NULL CHECK (quantity>0 AND quantity<>'NaN'),
  cost numeric(32,14) NOT NULL CHECK (cost>=0 AND cost<>'NaN')
);

CREATE TABLE purchase_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  warehouse_id uuid NOT NULL,
  unit_id uuid NOT NULL,
  quantity numeric(20,6) NOT NULL CHECK (quantity>0 AND quantity<>'NaN'),
  employee_id uuid NOT NULL,
  reason text NOT NULL CHECK (btrim(reason)<>'')
);

CREATE TABLE purchase_decisions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  request_id uuid NOT NULL,
  employee_id uuid NOT NULL,
  purchase_id uuid,
  reason text NOT NULL CHECK (btrim(reason)<>''),
  UNIQUE (org_id,request_id)
);

CREATE TABLE supplier_credits (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  invoice_id uuid NOT NULL,
  returned_id uuid NOT NULL,
  amount numeric(18,2) NOT NULL CHECK (amount>=0 AND amount<>'NaN'),
  reference text NOT NULL CHECK (btrim(reference)<>''),
  employee_id uuid NOT NULL,
  CHECK (amount>0),
  UNIQUE (org_id,invoice_id,reference),
  UNIQUE (org_id,returned_id)
);

CREATE TABLE supplier_payments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  invoice_id uuid NOT NULL,
  employee_id uuid NOT NULL,
  amount numeric(18,2) NOT NULL CHECK (amount>=0 AND amount<>'NaN'),
  reference text NOT NULL CHECK (btrim(reference)<>''),
  CHECK (amount>0),
  UNIQUE (org_id,invoice_id,reference)
);

CREATE TABLE supplier_invoices (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  due_on date,
  tax numeric(18,2) CHECK (tax>=0 AND tax<>'NaN'),
  supplier_id uuid NOT NULL,
  number text NOT NULL CHECK (btrim(number)<>''),
  purchase_id uuid NOT NULL,
  total numeric(18,2) NOT NULL CHECK (total>=0 AND total<>'NaN'),
  currency text DEFAULT 'THB' NOT NULL CHECK (currency='THB'),
  UNIQUE (org_id,supplier_id,number),
  CHECK (tax<=total)
);

CREATE TABLE supplier_returns (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  supplier_id uuid NOT NULL,
  warehouse_id uuid NOT NULL,
  number text NOT NULL CHECK (btrim(number)<>''),
  status text DEFAULT 'draft' NOT NULL CHECK (status IN ('draft','suspended','posted','cancelled','pending','done','failed')),
  UNIQUE (org_id,number)
);

CREATE TABLE supplier_return_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  claim_id uuid NOT NULL,
  received_id uuid NOT NULL,
  quantity numeric(20,6) NOT NULL CHECK (quantity>0 AND quantity<>'NaN')
);

CREATE TABLE inventory_batches (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  product_id uuid NOT NULL,
  lot text NOT NULL CHECK (btrim(lot)<>''),
  expires_on date,
  cost numeric(32,14) NOT NULL CHECK (cost>=0 AND cost<>'NaN'),
  recalled boolean DEFAULT false NOT NULL,
  UNIQUE (org_id,product_id,lot),
  UNIQUE (org_id,id,product_id)
);

CREATE TABLE inventory_balances (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  warehouse_id uuid NOT NULL,
  batch_id uuid NOT NULL,
  on_hand numeric(20,6) DEFAULT 0 NOT NULL CHECK (on_hand>=0 AND on_hand<>'NaN'),
  reserved numeric(20,6) DEFAULT 0 NOT NULL CHECK (reserved>=0 AND reserved<>'NaN'),
  UNIQUE (org_id,warehouse_id,batch_id),
  CHECK (on_hand>=reserved)
);

CREATE TABLE inventory_transactions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  request_key text NOT NULL CHECK (btrim(request_key)<>''),
  kind text NOT NULL CHECK (btrim(kind)<>''),
  actor_id uuid,
  CHECK (kind IN ('receive','reserve','release','sale','dispatch','arrival','adjust','vendor_return','return')),
  UNIQUE (org_id,request_key)
);

CREATE TABLE stock_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  warehouse_id uuid NOT NULL,
  product_id uuid NOT NULL,
  quantity numeric(20,6) NOT NULL CHECK (quantity>0 AND quantity<>'NaN'),
  employee_id uuid NOT NULL,
  reason text NOT NULL CHECK (btrim(reason)<>'')
);

CREATE TABLE stock_decisions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  request_id uuid NOT NULL,
  employee_id uuid NOT NULL,
  transfer_id uuid,
  reason text NOT NULL CHECK (btrim(reason)<>''),
  UNIQUE (org_id,request_id)
);

CREATE TABLE transfer_losses (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  allocation_id uuid NOT NULL,
  quantity numeric(20,6) NOT NULL CHECK (quantity>0 AND quantity<>'NaN'),
  employee_id uuid NOT NULL,
  reason text NOT NULL CHECK (btrim(reason)<>'')
);

CREATE TABLE transfer_receipts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  allocation_id uuid NOT NULL,
  quantity numeric(20,6) NOT NULL CHECK (quantity>0 AND quantity<>'NaN'),
  employee_id uuid NOT NULL
);

CREATE TABLE transfer_cancellations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  transfer_id uuid NOT NULL,
  reason text NOT NULL CHECK (btrim(reason)<>''),
  employee_id uuid NOT NULL,
  UNIQUE (org_id,transfer_id)
);

CREATE TABLE inventory_movements (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  arrival_id uuid,
  event_id uuid NOT NULL,
  warehouse_id uuid NOT NULL,
  batch_id uuid NOT NULL,
  quantity numeric(20,6) NOT NULL CHECK (quantity>0 AND quantity<>'NaN'),
  received_id uuid,
  allocation_id uuid,
  transfer_id uuid,
  adjustment_id uuid,
  vendor_id uuid,
  returned_id uuid,
  reservation_id uuid,
  delta numeric(20,6) NOT NULL CHECK (delta<>'NaN'),
  held numeric(20,6) NOT NULL CHECK (held<>'NaN'),
  UNIQUE (org_id,event_id)
);

CREATE TABLE stock_reservations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  warehouse_id uuid NOT NULL,
  batch_id uuid NOT NULL,
  quantity numeric(20,6) NOT NULL CHECK (quantity>0 AND quantity<>'NaN'),
  expires_at timestamptz NOT NULL
);

CREATE TABLE stock_transfers (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  number text NOT NULL CHECK (btrim(number)<>''),
  source_id uuid NOT NULL,
  destination_id uuid NOT NULL,
  CHECK (source_id<>destination_id),
  UNIQUE (org_id,number)
);

CREATE TABLE stock_transfer_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  transfer_id uuid NOT NULL,
  product_id uuid NOT NULL,
  quantity numeric(20,6) NOT NULL CHECK (quantity>0 AND quantity<>'NaN'),
  UNIQUE (org_id,id,product_id)
);

CREATE TABLE stock_transfer_batch_allocations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  item_id uuid NOT NULL,
  product_id uuid NOT NULL,
  batch_id uuid NOT NULL,
  quantity numeric(20,6) NOT NULL CHECK (quantity>0 AND quantity<>'NaN')
);

CREATE TABLE stock_counts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  warehouse_id uuid NOT NULL,
  number text NOT NULL CHECK (btrim(number)<>''),
  status text DEFAULT 'draft' NOT NULL CHECK (status IN ('draft','suspended','posted','cancelled','pending','done','failed')),
  UNIQUE (org_id,number)
);

CREATE TABLE stock_count_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  count_id uuid NOT NULL,
  batch_id uuid NOT NULL,
  counted numeric(20,6) DEFAULT 0 NOT NULL CHECK (counted>=0 AND counted<>'NaN'),
  expected numeric(20,6) DEFAULT 0 NOT NULL CHECK (expected>=0 AND expected<>'NaN'),
  UNIQUE (org_id,count_id,batch_id)
);

CREATE TABLE stock_adjustments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  approved_by_id uuid,
  warehouse_id uuid NOT NULL,
  number text NOT NULL CHECK (btrim(number)<>''),
  reason text NOT NULL CHECK (btrim(reason)<>''),
  count_id uuid,
  UNIQUE (org_id,count_id),
  UNIQUE (org_id,number)
);

CREATE TABLE stock_adjustment_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  adjustment_id uuid NOT NULL,
  batch_id uuid NOT NULL,
  difference numeric(20,6) NOT NULL CHECK (difference<>'NaN'),
  CHECK (difference<>0)
);

CREATE TABLE reorder_rules (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  warehouse_id uuid NOT NULL,
  product_id uuid NOT NULL,
  minimum numeric(20,6) DEFAULT 0 NOT NULL CHECK (minimum>=0 AND minimum<>'NaN'),
  target numeric(20,6) NOT NULL CHECK (target>0 AND target<>'NaN'),
  UNIQUE (org_id,warehouse_id,product_id),
  CHECK (target>=minimum)
);

CREATE TABLE sales (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  posted_at timestamptz,
  number text NOT NULL CHECK (btrim(number)<>''),
  branch_id uuid NOT NULL,
  warehouse_id uuid NOT NULL,
  customer_id uuid,
  wholesale_id uuid,
  status text DEFAULT 'draft' NOT NULL CHECK (status IN ('draft','suspended','posted','cancelled','pending','done','failed')),
  currency text DEFAULT 'THB' NOT NULL CHECK (currency='THB'),
  total numeric(18,2) NOT NULL CHECK (total>=0 AND total<>'NaN'),
  UNIQUE (org_id,id,branch_id),
  UNIQUE (org_id,number)
);

CREATE TABLE sale_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  sale_id uuid NOT NULL,
  unit_id uuid NOT NULL,
  product_id uuid NOT NULL,
  quantity numeric(20,6) NOT NULL CHECK (quantity>0 AND quantity<>'NaN'),
  factor numeric(20,6) NOT NULL CHECK (factor>0 AND factor<>'NaN'),
  unit_price numeric(18,2) NOT NULL CHECK (unit_price>=0 AND unit_price<>'NaN'),
  discount numeric(18,2) NOT NULL CHECK (discount>=0 AND discount<>'NaN'),
  UNIQUE (org_id,id,product_id),
  CHECK (discount<=round(quantity*unit_price,2))
);

CREATE TABLE sale_item_batch_allocations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  item_id uuid NOT NULL,
  product_id uuid NOT NULL,
  batch_id uuid NOT NULL,
  quantity numeric(20,6) NOT NULL CHECK (quantity>0 AND quantity<>'NaN'),
  UNIQUE (org_id,item_id,batch_id)
);

CREATE TABLE quarantine_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  returned_id uuid NOT NULL,
  adjustment_id uuid NOT NULL,
  cost numeric(18,2) NOT NULL CHECK (cost>=0 AND cost<>'NaN'),
  UNIQUE (org_id,returned_id),
  UNIQUE (org_id,adjustment_id)
);

CREATE TABLE quarantine_disposals (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  item_id uuid NOT NULL,
  employee_id uuid NOT NULL,
  reason text NOT NULL CHECK (btrim(reason)<>''),
  UNIQUE (org_id,item_id)
);

CREATE TABLE sales_returns (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  reason text CHECK (btrim(reason)<>''),
  sale_id uuid NOT NULL,
  number text NOT NULL CHECK (btrim(number)<>''),
  total numeric(18,2) NOT NULL CHECK (total>=0 AND total<>'NaN'),
  UNIQUE (org_id,number)
);

CREATE TABLE sales_return_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  return_id uuid NOT NULL,
  allocation_id uuid NOT NULL,
  quantity numeric(20,6) NOT NULL CHECK (quantity>0 AND quantity<>'NaN'),
  amount numeric(18,2) NOT NULL CHECK (amount>=0 AND amount<>'NaN')
);

CREATE TABLE discounts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  item_id uuid NOT NULL,
  promotion_id uuid,
  reason text NOT NULL CHECK (btrim(reason)<>''),
  amount numeric(18,2) NOT NULL CHECK (amount>=0 AND amount<>'NaN')
);

CREATE TABLE promotions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  code text NOT NULL CHECK (btrim(code)<>''),
  starts_at timestamptz NOT NULL,
  ends_at timestamptz NOT NULL,
  CHECK (ends_at>starts_at),
  UNIQUE (org_id,code)
);

CREATE TABLE deliveries (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  item_id uuid NOT NULL,
  quantity numeric(20,6) NOT NULL CHECK (quantity>0 AND quantity<>'NaN'),
  employee_id uuid NOT NULL,
  reference text NOT NULL CHECK (btrim(reference)<>''),
  UNIQUE (org_id,item_id,reference)
);

CREATE TABLE wholesale_orders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  customer_id uuid NOT NULL,
  branch_id uuid NOT NULL,
  number text NOT NULL CHECK (btrim(number)<>''),
  status text DEFAULT 'draft' NOT NULL CHECK (status IN ('draft','suspended','posted','cancelled','pending','done','failed')),
  total numeric(18,2) NOT NULL CHECK (total>=0 AND total<>'NaN'),
  currency text DEFAULT 'THB' NOT NULL CHECK (currency='THB'),
  UNIQUE (org_id,number)
);

CREATE TABLE wholesale_order_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  order_id uuid NOT NULL,
  unit_id uuid NOT NULL,
  quantity numeric(20,6) NOT NULL CHECK (quantity>0 AND quantity<>'NaN'),
  unit_price numeric(18,2) NOT NULL CHECK (unit_price>=0 AND unit_price<>'NaN')
);

CREATE TABLE wholesale_order_allocations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  item_id uuid NOT NULL,
  reservation_id uuid NOT NULL,
  UNIQUE (org_id,reservation_id)
);

CREATE TABLE customer_groups (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  name text NOT NULL CHECK (btrim(name)<>''),
  UNIQUE (org_id,name)
);

CREATE TABLE customer_price_lists (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  customer_id uuid NOT NULL,
  list_id uuid NOT NULL,
  UNIQUE (org_id,customer_id,list_id)
);

CREATE TABLE customer_credit_limits (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  customer_id uuid NOT NULL,
  amount numeric(18,2) NOT NULL CHECK (amount>=0 AND amount<>'NaN'),
  currency text DEFAULT 'THB' NOT NULL CHECK (currency='THB'),
  UNIQUE (org_id,customer_id)
);

CREATE TABLE customers (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  credit_days bigint,
  code text NOT NULL CHECK (btrim(code)<>''),
  name text NOT NULL CHECK (btrim(name)<>''),
  group_id uuid,
  archived_at timestamptz,
  UNIQUE (org_id,code)
);

CREATE TABLE customer_addresses (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  customer_id uuid NOT NULL,
  address text NOT NULL CHECK (btrim(address)<>'')
);

CREATE TABLE customer_contacts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  customer_id uuid NOT NULL,
  channel text NOT NULL CHECK (btrim(channel)<>''),
  contact_value text NOT NULL CHECK (btrim(contact_value)<>'')
);

CREATE TABLE customer_memberships (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  customer_id uuid NOT NULL,
  number text NOT NULL CHECK (btrim(number)<>''),
  UNIQUE (org_id,customer_id),
  UNIQUE (org_id,number)
);

CREATE TABLE payment_methods (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  code text NOT NULL CHECK (btrim(code)<>''),
  UNIQUE (org_id,code)
);

CREATE TABLE payments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  request_key text NOT NULL CHECK (btrim(request_key)<>''),
  branch_id uuid NOT NULL,
  method_id uuid NOT NULL,
  amount numeric(18,2) NOT NULL CHECK (amount>=0 AND amount<>'NaN'),
  currency text DEFAULT 'THB' NOT NULL CHECK (currency='THB'),
  CHECK (amount>0),
  UNIQUE (org_id,request_key)
);

CREATE TABLE payment_allocations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  payment_id uuid NOT NULL,
  sale_id uuid NOT NULL,
  amount numeric(18,2) NOT NULL CHECK (amount>=0 AND amount<>'NaN'),
  UNIQUE (org_id,payment_id,sale_id),
  CHECK (amount>0)
);

CREATE TABLE refunds (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  request_key text NOT NULL CHECK (btrim(request_key)<>''),
  payment_id uuid NOT NULL,
  return_id uuid NOT NULL,
  amount numeric(18,2) NOT NULL CHECK (amount>=0 AND amount<>'NaN'),
  CHECK (amount>0),
  UNIQUE (org_id,request_key)
);

CREATE TABLE operating_entries (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  branch_id uuid NOT NULL,
  employee_id uuid NOT NULL,
  kind text NOT NULL CHECK (btrim(kind)<>''),
  category text NOT NULL CHECK (btrim(category)<>''),
  amount numeric(18,2) NOT NULL CHECK (amount>=0 AND amount<>'NaN'),
  reason text NOT NULL CHECK (btrim(reason)<>''),
  CHECK (kind IN ('income','expense')),
  CHECK (amount>0)
);

CREATE TABLE cash_registers (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  branch_id uuid NOT NULL,
  code text NOT NULL CHECK (btrim(code)<>''),
  UNIQUE (org_id,branch_id,code)
);

CREATE TABLE cash_sessions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  register_id uuid NOT NULL,
  employee_id uuid NOT NULL,
  opening numeric(18,2) NOT NULL CHECK (opening>=0 AND opening<>'NaN'),
  closed_at timestamptz,
  expected numeric(18,2) CHECK (expected>=0 AND expected<>'NaN'),
  counted numeric(18,2) CHECK (counted>=0 AND counted<>'NaN'),
  difference numeric(20,6) CHECK (difference<>'NaN'),
  reason text CHECK (btrim(reason)<>''),
  CHECK ((closed_at IS NULL AND expected IS NULL AND counted IS NULL AND difference IS NULL) OR (closed_at IS NOT NULL AND expected IS NOT NULL AND counted IS NOT NULL AND difference IS NOT NULL AND difference=counted-expected AND (difference=0 OR reason IS NOT NULL)))
);

CREATE TABLE cash_movements (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  session_id uuid NOT NULL,
  amount numeric(20,6) NOT NULL CHECK (amount<>'NaN'),
  payment_id uuid,
  reason text NOT NULL CHECK (btrim(reason)<>''),
  CHECK (amount<>0)
);

CREATE TABLE invoices (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  number text NOT NULL CHECK (btrim(number)<>''),
  sale_id uuid NOT NULL,
  total numeric(18,2) NOT NULL CHECK (total>=0 AND total<>'NaN'),
  currency text DEFAULT 'THB' NOT NULL CHECK (currency='THB'),
  due_on date,
  UNIQUE (org_id,number)
);

CREATE TABLE invoice_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  invoice_id uuid NOT NULL,
  item_id uuid,
  description text NOT NULL CHECK (btrim(description)<>''),
  unit text CHECK (btrim(unit)<>''),
  quantity numeric(20,6) NOT NULL CHECK (quantity>0 AND quantity<>'NaN'),
  unit_price numeric(18,2) NOT NULL CHECK (unit_price>=0 AND unit_price<>'NaN'),
  discount numeric(18,2) CHECK (discount>=0 AND discount<>'NaN'),
  tax_rate numeric(18,2) CHECK (tax_rate>=0 AND tax_rate<>'NaN'),
  tax numeric(18,2) NOT NULL CHECK (tax>=0 AND tax<>'NaN'),
  UNIQUE (org_id,item_id),
  CHECK (tax_rate<=100)
);

CREATE TABLE receipts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  number text NOT NULL CHECK (btrim(number)<>''),
  payment_id uuid NOT NULL,
  UNIQUE (org_id,number),
  UNIQUE (org_id,payment_id)
);

CREATE TABLE tax_documents (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  number text NOT NULL CHECK (btrim(number)<>''),
  invoice_id uuid NOT NULL,
  tax numeric(18,2) NOT NULL CHECK (tax>=0 AND tax<>'NaN'),
  UNIQUE (org_id,number)
);

CREATE TABLE credit_notes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  number text NOT NULL CHECK (btrim(number)<>''),
  invoice_id uuid NOT NULL,
  return_id uuid NOT NULL,
  amount numeric(18,2) NOT NULL CHECK (amount>=0 AND amount<>'NaN'),
  tax numeric(18,2) CHECK (tax>=0 AND tax<>'NaN'),
  UNIQUE (org_id,number)
);

CREATE TABLE document_sequences (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  branch_id uuid NOT NULL,
  series text NOT NULL CHECK (btrim(series)<>''),
  next_number bigint NOT NULL,
  UNIQUE (org_id,branch_id,series),
  CHECK (next_number>0)
);

CREATE TABLE product_recalls (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  product_id uuid NOT NULL,
  reference text NOT NULL CHECK (btrim(reference)<>''),
  reason text NOT NULL CHECK (btrim(reason)<>''),
  UNIQUE (org_id,id,product_id),
  UNIQUE (org_id,reference)
);

CREATE TABLE product_recall_batches (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  recall_id uuid NOT NULL,
  batch_id uuid NOT NULL,
  product_id uuid NOT NULL,
  UNIQUE (org_id,recall_id,batch_id)
);

CREATE TABLE pharmacist_approvals (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  item_id uuid NOT NULL,
  employee_id uuid NOT NULL,
  UNIQUE (org_id,item_id)
);

CREATE TABLE prescription_references (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  item_id uuid NOT NULL,
  external_ref text NOT NULL CHECK (btrim(external_ref)<>''),
  UNIQUE (org_id,item_id)
);

CREATE TABLE notifications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  user_id uuid NOT NULL,
  body text NOT NULL CHECK (btrim(body)<>''),
  read_at timestamptz
);

CREATE TABLE notification_preferences (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  user_id uuid NOT NULL,
  channel text NOT NULL CHECK (btrim(channel)<>''),
  enabled boolean DEFAULT false NOT NULL,
  UNIQUE (org_id,user_id,channel)
);

CREATE TABLE system_settings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  setting_key text NOT NULL CHECK (btrim(setting_key)<>''),
  settings jsonb DEFAULT '{}'::jsonb NOT NULL,
  UNIQUE (org_id,setting_key)
);

CREATE TABLE background_jobs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  kind text NOT NULL CHECK (btrim(kind)<>''),
  status text DEFAULT 'draft' NOT NULL CHECK (status IN ('draft','suspended','posted','cancelled','pending','done','failed')),
  request_key text NOT NULL CHECK (btrim(request_key)<>''),
  payload jsonb DEFAULT '{}'::jsonb NOT NULL,
  CHECK (kind IN ('import','export','other')),
  UNIQUE (org_id,request_key)
);

CREATE TABLE schema_migrations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT,
  UNIQUE(org_id,id),
  version text NOT NULL CHECK (btrim(version)<>''),
  checksum text NOT NULL CHECK (btrim(checksum)<>''),
  UNIQUE (org_id,version)
);

ALTER TABLE warehouses ADD FOREIGN KEY (org_id,branch_id) REFERENCES branches(org_id,id) ON DELETE RESTRICT;

ALTER TABLE warehouse_locations ADD FOREIGN KEY (org_id,warehouse_id) REFERENCES warehouses(org_id,id) ON DELETE RESTRICT;

ALTER TABLE branch_settings ADD FOREIGN KEY (org_id,branch_id) REFERENCES branches(org_id,id) ON DELETE RESTRICT;

ALTER TABLE employees ADD FOREIGN KEY (org_id,user_id) REFERENCES users(org_id,id) ON DELETE RESTRICT;

ALTER TABLE user_roles ADD FOREIGN KEY (org_id,user_id) REFERENCES users(org_id,id) ON DELETE RESTRICT;

ALTER TABLE user_roles ADD FOREIGN KEY (org_id,role_id) REFERENCES roles(org_id,id) ON DELETE RESTRICT;

ALTER TABLE role_permissions ADD FOREIGN KEY (org_id,role_id) REFERENCES roles(org_id,id) ON DELETE RESTRICT;

ALTER TABLE role_permissions ADD FOREIGN KEY (org_id,permission_id) REFERENCES permissions(org_id,id) ON DELETE RESTRICT;

ALTER TABLE employee_branch_assignments ADD FOREIGN KEY (org_id,employee_id) REFERENCES employees(org_id,id) ON DELETE RESTRICT;

ALTER TABLE employee_branch_assignments ADD FOREIGN KEY (org_id,branch_id) REFERENCES branches(org_id,id) ON DELETE RESTRICT;

ALTER TABLE user_sessions ADD FOREIGN KEY (org_id,user_id) REFERENCES users(org_id,id) ON DELETE RESTRICT;

ALTER TABLE audit_logs ADD FOREIGN KEY (org_id,actor_id) REFERENCES users(org_id,id) ON DELETE RESTRICT;

ALTER TABLE products ADD FOREIGN KEY (org_id,category_id) REFERENCES product_categories(org_id,id) ON DELETE RESTRICT;

ALTER TABLE product_units ADD FOREIGN KEY (org_id,product_id) REFERENCES products(org_id,id) ON DELETE RESTRICT;

ALTER TABLE product_barcodes ADD FOREIGN KEY (org_id,unit_id) REFERENCES product_units(org_id,id) ON DELETE RESTRICT;

ALTER TABLE product_images ADD FOREIGN KEY (org_id,product_id) REFERENCES products(org_id,id) ON DELETE RESTRICT;

ALTER TABLE price_list_items ADD FOREIGN KEY (org_id,list_id) REFERENCES price_lists(org_id,id) ON DELETE RESTRICT;

ALTER TABLE price_list_items ADD FOREIGN KEY (org_id,unit_id) REFERENCES product_units(org_id,id) ON DELETE RESTRICT;

ALTER TABLE product_attributes ADD FOREIGN KEY (org_id,product_id) REFERENCES products(org_id,id) ON DELETE RESTRICT;

ALTER TABLE medicine_details ADD FOREIGN KEY (org_id,product_id) REFERENCES products(org_id,id) ON DELETE RESTRICT;

ALTER TABLE medicine_details ADD FOREIGN KEY (org_id,class_id) REFERENCES medicine_regulatory_classes(org_id,id) ON DELETE RESTRICT;

ALTER TABLE medicine_details ADD FOREIGN KEY (org_id,form_id) REFERENCES dosage_forms(org_id,id) ON DELETE RESTRICT;

ALTER TABLE medicine_details ADD FOREIGN KEY (org_id,manufacturer_id) REFERENCES medicine_manufacturers(org_id,id) ON DELETE RESTRICT;

ALTER TABLE product_active_ingredients ADD FOREIGN KEY (org_id,medicine_id) REFERENCES medicine_details(org_id,id) ON DELETE RESTRICT;

ALTER TABLE product_active_ingredients ADD FOREIGN KEY (org_id,ingredient_id) REFERENCES active_ingredients(org_id,id) ON DELETE RESTRICT;

ALTER TABLE medicine_registration_details ADD FOREIGN KEY (org_id,medicine_id) REFERENCES medicine_details(org_id,id) ON DELETE RESTRICT;

ALTER TABLE medicine_storage_conditions ADD FOREIGN KEY (org_id,medicine_id) REFERENCES medicine_details(org_id,id) ON DELETE RESTRICT;

ALTER TABLE restricted_sale_rules ADD FOREIGN KEY (org_id,class_id) REFERENCES medicine_regulatory_classes(org_id,id) ON DELETE RESTRICT;

ALTER TABLE supplier_contacts ADD FOREIGN KEY (org_id,supplier_id) REFERENCES suppliers(org_id,id) ON DELETE RESTRICT;

ALTER TABLE supplier_products ADD FOREIGN KEY (org_id,supplier_id) REFERENCES suppliers(org_id,id) ON DELETE RESTRICT;

ALTER TABLE supplier_products ADD FOREIGN KEY (org_id,unit_id) REFERENCES product_units(org_id,id) ON DELETE RESTRICT;

ALTER TABLE purchase_orders ADD FOREIGN KEY (org_id,warehouse_id) REFERENCES warehouses(org_id,id) ON DELETE RESTRICT;

ALTER TABLE purchase_orders ADD FOREIGN KEY (org_id,supplier_id) REFERENCES suppliers(org_id,id) ON DELETE RESTRICT;

ALTER TABLE purchase_order_items ADD FOREIGN KEY (org_id,unit_id,product_id) REFERENCES product_units(org_id,id,product_id) ON DELETE RESTRICT;

ALTER TABLE purchase_order_items ADD FOREIGN KEY (org_id,purchase_id) REFERENCES purchase_orders(org_id,id) ON DELETE RESTRICT;

ALTER TABLE purchase_order_items ADD FOREIGN KEY (org_id,product_id) REFERENCES products(org_id,id) ON DELETE RESTRICT;

ALTER TABLE goods_receipts ADD FOREIGN KEY (org_id,purchase_id,warehouse_id) REFERENCES purchase_orders(org_id,id,warehouse_id) ON DELETE RESTRICT;

ALTER TABLE goods_receipts ADD FOREIGN KEY (org_id,warehouse_id) REFERENCES warehouses(org_id,id) ON DELETE RESTRICT;

ALTER TABLE goods_receipt_items ADD FOREIGN KEY (org_id,receipt_id,purchase_id,warehouse_id) REFERENCES goods_receipts(org_id,id,purchase_id,warehouse_id) ON DELETE RESTRICT;

ALTER TABLE goods_receipt_items ADD FOREIGN KEY (org_id,line_id,purchase_id,product_id) REFERENCES purchase_order_items(org_id,id,purchase_id,product_id) ON DELETE RESTRICT;

ALTER TABLE goods_receipt_items ADD FOREIGN KEY (org_id,batch_id,product_id) REFERENCES inventory_batches(org_id,id,product_id) ON DELETE RESTRICT;

ALTER TABLE goods_receipt_items ADD FOREIGN KEY (org_id,purchase_id) REFERENCES purchase_orders(org_id,id) ON DELETE RESTRICT;

ALTER TABLE goods_receipt_items ADD FOREIGN KEY (org_id,warehouse_id) REFERENCES warehouses(org_id,id) ON DELETE RESTRICT;

ALTER TABLE goods_receipt_items ADD FOREIGN KEY (org_id,product_id) REFERENCES products(org_id,id) ON DELETE RESTRICT;

ALTER TABLE purchase_requests ADD FOREIGN KEY (org_id,warehouse_id) REFERENCES warehouses(org_id,id) ON DELETE RESTRICT;

ALTER TABLE purchase_requests ADD FOREIGN KEY (org_id,unit_id) REFERENCES product_units(org_id,id) ON DELETE RESTRICT;

ALTER TABLE purchase_requests ADD FOREIGN KEY (org_id,employee_id) REFERENCES employees(org_id,id) ON DELETE RESTRICT;

ALTER TABLE purchase_decisions ADD FOREIGN KEY (org_id,request_id) REFERENCES purchase_requests(org_id,id) ON DELETE RESTRICT;

ALTER TABLE purchase_decisions ADD FOREIGN KEY (org_id,employee_id) REFERENCES employees(org_id,id) ON DELETE RESTRICT;

ALTER TABLE purchase_decisions ADD FOREIGN KEY (org_id,purchase_id) REFERENCES purchase_orders(org_id,id) ON DELETE RESTRICT;

ALTER TABLE supplier_credits ADD FOREIGN KEY (org_id,invoice_id) REFERENCES supplier_invoices(org_id,id) ON DELETE RESTRICT;

ALTER TABLE supplier_credits ADD FOREIGN KEY (org_id,returned_id) REFERENCES supplier_return_items(org_id,id) ON DELETE RESTRICT;

ALTER TABLE supplier_credits ADD FOREIGN KEY (org_id,employee_id) REFERENCES employees(org_id,id) ON DELETE RESTRICT;

ALTER TABLE supplier_payments ADD FOREIGN KEY (org_id,invoice_id) REFERENCES supplier_invoices(org_id,id) ON DELETE RESTRICT;

ALTER TABLE supplier_payments ADD FOREIGN KEY (org_id,employee_id) REFERENCES employees(org_id,id) ON DELETE RESTRICT;

ALTER TABLE supplier_invoices ADD FOREIGN KEY (org_id,supplier_id) REFERENCES suppliers(org_id,id) ON DELETE RESTRICT;

ALTER TABLE supplier_invoices ADD FOREIGN KEY (org_id,purchase_id) REFERENCES purchase_orders(org_id,id) ON DELETE RESTRICT;

ALTER TABLE supplier_returns ADD FOREIGN KEY (org_id,supplier_id) REFERENCES suppliers(org_id,id) ON DELETE RESTRICT;

ALTER TABLE supplier_returns ADD FOREIGN KEY (org_id,warehouse_id) REFERENCES warehouses(org_id,id) ON DELETE RESTRICT;

ALTER TABLE supplier_return_items ADD FOREIGN KEY (org_id,claim_id) REFERENCES supplier_returns(org_id,id) ON DELETE RESTRICT;

ALTER TABLE supplier_return_items ADD FOREIGN KEY (org_id,received_id) REFERENCES goods_receipt_items(org_id,id) ON DELETE RESTRICT;

ALTER TABLE inventory_batches ADD FOREIGN KEY (org_id,product_id) REFERENCES products(org_id,id) ON DELETE RESTRICT;

ALTER TABLE inventory_balances ADD FOREIGN KEY (org_id,warehouse_id) REFERENCES warehouses(org_id,id) ON DELETE RESTRICT;

ALTER TABLE inventory_balances ADD FOREIGN KEY (org_id,batch_id) REFERENCES inventory_batches(org_id,id) ON DELETE RESTRICT;

ALTER TABLE inventory_transactions ADD FOREIGN KEY (org_id,actor_id) REFERENCES users(org_id,id) ON DELETE RESTRICT;

ALTER TABLE stock_requests ADD FOREIGN KEY (org_id,warehouse_id) REFERENCES warehouses(org_id,id) ON DELETE RESTRICT;

ALTER TABLE stock_requests ADD FOREIGN KEY (org_id,product_id) REFERENCES products(org_id,id) ON DELETE RESTRICT;

ALTER TABLE stock_requests ADD FOREIGN KEY (org_id,employee_id) REFERENCES employees(org_id,id) ON DELETE RESTRICT;

ALTER TABLE stock_decisions ADD FOREIGN KEY (org_id,request_id) REFERENCES stock_requests(org_id,id) ON DELETE RESTRICT;

ALTER TABLE stock_decisions ADD FOREIGN KEY (org_id,employee_id) REFERENCES employees(org_id,id) ON DELETE RESTRICT;

ALTER TABLE stock_decisions ADD FOREIGN KEY (org_id,transfer_id) REFERENCES stock_transfers(org_id,id) ON DELETE RESTRICT;

ALTER TABLE transfer_losses ADD FOREIGN KEY (org_id,allocation_id) REFERENCES stock_transfer_batch_allocations(org_id,id) ON DELETE RESTRICT;

ALTER TABLE transfer_losses ADD FOREIGN KEY (org_id,employee_id) REFERENCES employees(org_id,id) ON DELETE RESTRICT;

ALTER TABLE transfer_receipts ADD FOREIGN KEY (org_id,allocation_id) REFERENCES stock_transfer_batch_allocations(org_id,id) ON DELETE RESTRICT;

ALTER TABLE transfer_receipts ADD FOREIGN KEY (org_id,employee_id) REFERENCES employees(org_id,id) ON DELETE RESTRICT;

ALTER TABLE transfer_cancellations ADD FOREIGN KEY (org_id,transfer_id) REFERENCES stock_transfers(org_id,id) ON DELETE RESTRICT;

ALTER TABLE transfer_cancellations ADD FOREIGN KEY (org_id,employee_id) REFERENCES employees(org_id,id) ON DELETE RESTRICT;

ALTER TABLE inventory_movements ADD FOREIGN KEY (org_id,arrival_id) REFERENCES transfer_receipts(org_id,id) ON DELETE RESTRICT;

ALTER TABLE inventory_movements ADD FOREIGN KEY (org_id,event_id) REFERENCES inventory_transactions(org_id,id) ON DELETE RESTRICT;

ALTER TABLE inventory_movements ADD FOREIGN KEY (org_id,warehouse_id) REFERENCES warehouses(org_id,id) ON DELETE RESTRICT;

ALTER TABLE inventory_movements ADD FOREIGN KEY (org_id,batch_id) REFERENCES inventory_batches(org_id,id) ON DELETE RESTRICT;

ALTER TABLE inventory_movements ADD FOREIGN KEY (org_id,received_id) REFERENCES goods_receipt_items(org_id,id) ON DELETE RESTRICT;

ALTER TABLE inventory_movements ADD FOREIGN KEY (org_id,allocation_id) REFERENCES sale_item_batch_allocations(org_id,id) ON DELETE RESTRICT;

ALTER TABLE inventory_movements ADD FOREIGN KEY (org_id,transfer_id) REFERENCES stock_transfer_batch_allocations(org_id,id) ON DELETE RESTRICT;

ALTER TABLE inventory_movements ADD FOREIGN KEY (org_id,adjustment_id) REFERENCES stock_adjustment_items(org_id,id) ON DELETE RESTRICT;

ALTER TABLE inventory_movements ADD FOREIGN KEY (org_id,vendor_id) REFERENCES supplier_return_items(org_id,id) ON DELETE RESTRICT;

ALTER TABLE inventory_movements ADD FOREIGN KEY (org_id,returned_id) REFERENCES sales_return_items(org_id,id) ON DELETE RESTRICT;

ALTER TABLE inventory_movements ADD FOREIGN KEY (org_id,reservation_id) REFERENCES stock_reservations(org_id,id) ON DELETE RESTRICT;

ALTER TABLE stock_reservations ADD FOREIGN KEY (org_id,warehouse_id) REFERENCES warehouses(org_id,id) ON DELETE RESTRICT;

ALTER TABLE stock_reservations ADD FOREIGN KEY (org_id,batch_id) REFERENCES inventory_batches(org_id,id) ON DELETE RESTRICT;

ALTER TABLE stock_transfers ADD FOREIGN KEY (org_id,source_id) REFERENCES warehouses(org_id,id) ON DELETE RESTRICT;

ALTER TABLE stock_transfers ADD FOREIGN KEY (org_id,destination_id) REFERENCES warehouses(org_id,id) ON DELETE RESTRICT;

ALTER TABLE stock_transfer_items ADD FOREIGN KEY (org_id,transfer_id) REFERENCES stock_transfers(org_id,id) ON DELETE RESTRICT;

ALTER TABLE stock_transfer_items ADD FOREIGN KEY (org_id,product_id) REFERENCES products(org_id,id) ON DELETE RESTRICT;

ALTER TABLE stock_transfer_batch_allocations ADD FOREIGN KEY (org_id,item_id,product_id) REFERENCES stock_transfer_items(org_id,id,product_id) ON DELETE RESTRICT;

ALTER TABLE stock_transfer_batch_allocations ADD FOREIGN KEY (org_id,batch_id,product_id) REFERENCES inventory_batches(org_id,id,product_id) ON DELETE RESTRICT;

ALTER TABLE stock_transfer_batch_allocations ADD FOREIGN KEY (org_id,product_id) REFERENCES products(org_id,id) ON DELETE RESTRICT;

ALTER TABLE stock_counts ADD FOREIGN KEY (org_id,warehouse_id) REFERENCES warehouses(org_id,id) ON DELETE RESTRICT;

ALTER TABLE stock_count_items ADD FOREIGN KEY (org_id,count_id) REFERENCES stock_counts(org_id,id) ON DELETE RESTRICT;

ALTER TABLE stock_count_items ADD FOREIGN KEY (org_id,batch_id) REFERENCES inventory_batches(org_id,id) ON DELETE RESTRICT;

ALTER TABLE stock_adjustments ADD FOREIGN KEY (org_id,approved_by_id) REFERENCES employees(org_id,id) ON DELETE RESTRICT;

ALTER TABLE stock_adjustments ADD FOREIGN KEY (org_id,warehouse_id) REFERENCES warehouses(org_id,id) ON DELETE RESTRICT;

ALTER TABLE stock_adjustments ADD FOREIGN KEY (org_id,count_id) REFERENCES stock_counts(org_id,id) ON DELETE RESTRICT;

ALTER TABLE stock_adjustment_items ADD FOREIGN KEY (org_id,adjustment_id) REFERENCES stock_adjustments(org_id,id) ON DELETE RESTRICT;

ALTER TABLE stock_adjustment_items ADD FOREIGN KEY (org_id,batch_id) REFERENCES inventory_batches(org_id,id) ON DELETE RESTRICT;

ALTER TABLE reorder_rules ADD FOREIGN KEY (org_id,warehouse_id) REFERENCES warehouses(org_id,id) ON DELETE RESTRICT;

ALTER TABLE reorder_rules ADD FOREIGN KEY (org_id,product_id) REFERENCES products(org_id,id) ON DELETE RESTRICT;

ALTER TABLE sales ADD FOREIGN KEY (org_id,warehouse_id,branch_id) REFERENCES warehouses(org_id,id,branch_id) ON DELETE RESTRICT;

ALTER TABLE sales ADD FOREIGN KEY (org_id,branch_id) REFERENCES branches(org_id,id) ON DELETE RESTRICT;

ALTER TABLE sales ADD FOREIGN KEY (org_id,customer_id) REFERENCES customers(org_id,id) ON DELETE RESTRICT;

ALTER TABLE sales ADD FOREIGN KEY (org_id,wholesale_id) REFERENCES wholesale_orders(org_id,id) ON DELETE RESTRICT;

ALTER TABLE sale_items ADD FOREIGN KEY (org_id,unit_id,product_id) REFERENCES product_units(org_id,id,product_id) ON DELETE RESTRICT;

ALTER TABLE sale_items ADD FOREIGN KEY (org_id,sale_id) REFERENCES sales(org_id,id) ON DELETE RESTRICT;

ALTER TABLE sale_items ADD FOREIGN KEY (org_id,product_id) REFERENCES products(org_id,id) ON DELETE RESTRICT;

ALTER TABLE sale_item_batch_allocations ADD FOREIGN KEY (org_id,item_id,product_id) REFERENCES sale_items(org_id,id,product_id) ON DELETE RESTRICT;

ALTER TABLE sale_item_batch_allocations ADD FOREIGN KEY (org_id,batch_id,product_id) REFERENCES inventory_batches(org_id,id,product_id) ON DELETE RESTRICT;

ALTER TABLE sale_item_batch_allocations ADD FOREIGN KEY (org_id,product_id) REFERENCES products(org_id,id) ON DELETE RESTRICT;

ALTER TABLE quarantine_items ADD FOREIGN KEY (org_id,returned_id) REFERENCES sales_return_items(org_id,id) ON DELETE RESTRICT;

ALTER TABLE quarantine_items ADD FOREIGN KEY (org_id,adjustment_id) REFERENCES stock_adjustment_items(org_id,id) ON DELETE RESTRICT;

ALTER TABLE quarantine_disposals ADD FOREIGN KEY (org_id,item_id) REFERENCES quarantine_items(org_id,id) ON DELETE RESTRICT;

ALTER TABLE quarantine_disposals ADD FOREIGN KEY (org_id,employee_id) REFERENCES employees(org_id,id) ON DELETE RESTRICT;

ALTER TABLE sales_returns ADD FOREIGN KEY (org_id,sale_id) REFERENCES sales(org_id,id) ON DELETE RESTRICT;

ALTER TABLE sales_return_items ADD FOREIGN KEY (org_id,return_id) REFERENCES sales_returns(org_id,id) ON DELETE RESTRICT;

ALTER TABLE sales_return_items ADD FOREIGN KEY (org_id,allocation_id) REFERENCES sale_item_batch_allocations(org_id,id) ON DELETE RESTRICT;

ALTER TABLE discounts ADD FOREIGN KEY (org_id,item_id) REFERENCES sale_items(org_id,id) ON DELETE RESTRICT;

ALTER TABLE discounts ADD FOREIGN KEY (org_id,promotion_id) REFERENCES promotions(org_id,id) ON DELETE RESTRICT;

ALTER TABLE deliveries ADD FOREIGN KEY (org_id,item_id) REFERENCES sale_items(org_id,id) ON DELETE RESTRICT;

ALTER TABLE deliveries ADD FOREIGN KEY (org_id,employee_id) REFERENCES employees(org_id,id) ON DELETE RESTRICT;

ALTER TABLE wholesale_orders ADD FOREIGN KEY (org_id,customer_id) REFERENCES customers(org_id,id) ON DELETE RESTRICT;

ALTER TABLE wholesale_orders ADD FOREIGN KEY (org_id,branch_id) REFERENCES branches(org_id,id) ON DELETE RESTRICT;

ALTER TABLE wholesale_order_items ADD FOREIGN KEY (org_id,order_id) REFERENCES wholesale_orders(org_id,id) ON DELETE RESTRICT;

ALTER TABLE wholesale_order_items ADD FOREIGN KEY (org_id,unit_id) REFERENCES product_units(org_id,id) ON DELETE RESTRICT;

ALTER TABLE wholesale_order_allocations ADD FOREIGN KEY (org_id,item_id) REFERENCES wholesale_order_items(org_id,id) ON DELETE RESTRICT;

ALTER TABLE wholesale_order_allocations ADD FOREIGN KEY (org_id,reservation_id) REFERENCES stock_reservations(org_id,id) ON DELETE RESTRICT;

ALTER TABLE customer_price_lists ADD FOREIGN KEY (org_id,customer_id) REFERENCES customers(org_id,id) ON DELETE RESTRICT;

ALTER TABLE customer_price_lists ADD FOREIGN KEY (org_id,list_id) REFERENCES price_lists(org_id,id) ON DELETE RESTRICT;

ALTER TABLE customer_credit_limits ADD FOREIGN KEY (org_id,customer_id) REFERENCES customers(org_id,id) ON DELETE RESTRICT;

ALTER TABLE customers ADD FOREIGN KEY (org_id,group_id) REFERENCES customer_groups(org_id,id) ON DELETE RESTRICT;

ALTER TABLE customer_addresses ADD FOREIGN KEY (org_id,customer_id) REFERENCES customers(org_id,id) ON DELETE RESTRICT;

ALTER TABLE customer_contacts ADD FOREIGN KEY (org_id,customer_id) REFERENCES customers(org_id,id) ON DELETE RESTRICT;

ALTER TABLE customer_memberships ADD FOREIGN KEY (org_id,customer_id) REFERENCES customers(org_id,id) ON DELETE RESTRICT;

ALTER TABLE payments ADD FOREIGN KEY (org_id,branch_id) REFERENCES branches(org_id,id) ON DELETE RESTRICT;

ALTER TABLE payments ADD FOREIGN KEY (org_id,method_id) REFERENCES payment_methods(org_id,id) ON DELETE RESTRICT;

ALTER TABLE payment_allocations ADD FOREIGN KEY (org_id,payment_id) REFERENCES payments(org_id,id) ON DELETE RESTRICT;

ALTER TABLE payment_allocations ADD FOREIGN KEY (org_id,sale_id) REFERENCES sales(org_id,id) ON DELETE RESTRICT;

ALTER TABLE refunds ADD FOREIGN KEY (org_id,payment_id) REFERENCES payments(org_id,id) ON DELETE RESTRICT;

ALTER TABLE refunds ADD FOREIGN KEY (org_id,return_id) REFERENCES sales_returns(org_id,id) ON DELETE RESTRICT;

ALTER TABLE operating_entries ADD FOREIGN KEY (org_id,branch_id) REFERENCES branches(org_id,id) ON DELETE RESTRICT;

ALTER TABLE operating_entries ADD FOREIGN KEY (org_id,employee_id) REFERENCES employees(org_id,id) ON DELETE RESTRICT;

ALTER TABLE cash_registers ADD FOREIGN KEY (org_id,branch_id) REFERENCES branches(org_id,id) ON DELETE RESTRICT;

ALTER TABLE cash_sessions ADD FOREIGN KEY (org_id,register_id) REFERENCES cash_registers(org_id,id) ON DELETE RESTRICT;

ALTER TABLE cash_sessions ADD FOREIGN KEY (org_id,employee_id) REFERENCES employees(org_id,id) ON DELETE RESTRICT;

ALTER TABLE cash_movements ADD FOREIGN KEY (org_id,session_id) REFERENCES cash_sessions(org_id,id) ON DELETE RESTRICT;

ALTER TABLE cash_movements ADD FOREIGN KEY (org_id,payment_id) REFERENCES payments(org_id,id) ON DELETE RESTRICT;

ALTER TABLE invoices ADD FOREIGN KEY (org_id,sale_id) REFERENCES sales(org_id,id) ON DELETE RESTRICT;

ALTER TABLE invoice_items ADD FOREIGN KEY (org_id,invoice_id) REFERENCES invoices(org_id,id) ON DELETE RESTRICT;

ALTER TABLE invoice_items ADD FOREIGN KEY (org_id,item_id) REFERENCES sale_items(org_id,id) ON DELETE RESTRICT;

ALTER TABLE receipts ADD FOREIGN KEY (org_id,payment_id) REFERENCES payments(org_id,id) ON DELETE RESTRICT;

ALTER TABLE tax_documents ADD FOREIGN KEY (org_id,invoice_id) REFERENCES invoices(org_id,id) ON DELETE RESTRICT;

ALTER TABLE credit_notes ADD FOREIGN KEY (org_id,invoice_id) REFERENCES invoices(org_id,id) ON DELETE RESTRICT;

ALTER TABLE credit_notes ADD FOREIGN KEY (org_id,return_id) REFERENCES sales_returns(org_id,id) ON DELETE RESTRICT;

ALTER TABLE document_sequences ADD FOREIGN KEY (org_id,branch_id) REFERENCES branches(org_id,id) ON DELETE RESTRICT;

ALTER TABLE product_recalls ADD FOREIGN KEY (org_id,product_id) REFERENCES products(org_id,id) ON DELETE RESTRICT;

ALTER TABLE product_recall_batches ADD FOREIGN KEY (org_id,recall_id,product_id) REFERENCES product_recalls(org_id,id,product_id) ON DELETE RESTRICT;

ALTER TABLE product_recall_batches ADD FOREIGN KEY (org_id,batch_id,product_id) REFERENCES inventory_batches(org_id,id,product_id) ON DELETE RESTRICT;

ALTER TABLE product_recall_batches ADD FOREIGN KEY (org_id,product_id) REFERENCES products(org_id,id) ON DELETE RESTRICT;

ALTER TABLE pharmacist_approvals ADD FOREIGN KEY (org_id,item_id) REFERENCES sale_items(org_id,id) ON DELETE RESTRICT;

ALTER TABLE pharmacist_approvals ADD FOREIGN KEY (org_id,employee_id) REFERENCES employees(org_id,id) ON DELETE RESTRICT;

ALTER TABLE prescription_references ADD FOREIGN KEY (org_id,item_id) REFERENCES sale_items(org_id,id) ON DELETE RESTRICT;

ALTER TABLE notifications ADD FOREIGN KEY (org_id,user_id) REFERENCES users(org_id,id) ON DELETE RESTRICT;

ALTER TABLE notification_preferences ADD FOREIGN KEY (org_id,user_id) REFERENCES users(org_id,id) ON DELETE RESTRICT;

CREATE INDEX ON warehouses(org_id,branch_id);

CREATE INDEX ON user_roles(org_id,role_id);

CREATE INDEX ON role_permissions(org_id,permission_id);

CREATE INDEX ON employee_branch_assignments(org_id,branch_id);

CREATE INDEX ON user_sessions(org_id,user_id);

CREATE INDEX ON audit_logs(org_id,actor_id);

CREATE INDEX ON products(org_id,category_id);

CREATE INDEX ON product_barcodes(org_id,unit_id);

CREATE INDEX ON product_images(org_id,product_id);

CREATE INDEX ON price_list_items(org_id,unit_id);

CREATE INDEX ON medicine_details(org_id,class_id);

CREATE INDEX ON medicine_details(org_id,form_id);

CREATE INDEX ON medicine_details(org_id,manufacturer_id);

CREATE INDEX ON product_active_ingredients(org_id,ingredient_id);

CREATE INDEX ON medicine_registration_details(org_id,medicine_id);

CREATE INDEX ON supplier_contacts(org_id,supplier_id);

CREATE INDEX ON supplier_products(org_id,unit_id);

CREATE INDEX ON purchase_orders(org_id,warehouse_id);

CREATE INDEX ON purchase_orders(org_id,supplier_id);

CREATE INDEX ON purchase_order_items(org_id,unit_id,product_id);

CREATE INDEX ON purchase_order_items(org_id,purchase_id);

CREATE INDEX ON purchase_order_items(org_id,product_id);

CREATE INDEX ON goods_receipts(org_id,purchase_id,warehouse_id);

CREATE INDEX ON goods_receipts(org_id,warehouse_id);

CREATE INDEX ON goods_receipt_items(org_id,receipt_id,purchase_id,warehouse_id);

CREATE INDEX ON goods_receipt_items(org_id,line_id,purchase_id,product_id);

CREATE INDEX ON goods_receipt_items(org_id,batch_id,product_id);

CREATE INDEX ON goods_receipt_items(org_id,purchase_id);

CREATE INDEX ON goods_receipt_items(org_id,warehouse_id);

CREATE INDEX ON goods_receipt_items(org_id,product_id);

CREATE INDEX ON purchase_requests(org_id,warehouse_id);

CREATE INDEX ON purchase_requests(org_id,unit_id);

CREATE INDEX ON purchase_requests(org_id,employee_id);

CREATE INDEX ON purchase_decisions(org_id,employee_id);

CREATE INDEX ON purchase_decisions(org_id,purchase_id);

CREATE INDEX ON supplier_credits(org_id,employee_id);

CREATE INDEX ON supplier_payments(org_id,employee_id);

CREATE INDEX ON supplier_invoices(org_id,purchase_id);

CREATE INDEX ON supplier_returns(org_id,supplier_id);

CREATE INDEX ON supplier_returns(org_id,warehouse_id);

CREATE INDEX ON supplier_return_items(org_id,claim_id);

CREATE INDEX ON supplier_return_items(org_id,received_id);

CREATE INDEX ON inventory_balances(org_id,batch_id);

CREATE INDEX ON inventory_transactions(org_id,actor_id);

CREATE INDEX ON stock_requests(org_id,warehouse_id);

CREATE INDEX ON stock_requests(org_id,product_id);

CREATE INDEX ON stock_requests(org_id,employee_id);

CREATE INDEX ON stock_decisions(org_id,employee_id);

CREATE INDEX ON stock_decisions(org_id,transfer_id);

CREATE INDEX ON transfer_losses(org_id,allocation_id);

CREATE INDEX ON transfer_losses(org_id,employee_id);

CREATE INDEX ON transfer_receipts(org_id,allocation_id);

CREATE INDEX ON transfer_receipts(org_id,employee_id);

CREATE INDEX ON transfer_cancellations(org_id,employee_id);

CREATE INDEX ON inventory_movements(org_id,arrival_id);

CREATE INDEX ON inventory_movements(org_id,warehouse_id);

CREATE INDEX ON inventory_movements(org_id,batch_id);

CREATE INDEX ON inventory_movements(org_id,received_id);

CREATE INDEX ON inventory_movements(org_id,allocation_id);

CREATE INDEX ON inventory_movements(org_id,transfer_id);

CREATE INDEX ON inventory_movements(org_id,adjustment_id);

CREATE INDEX ON inventory_movements(org_id,vendor_id);

CREATE INDEX ON inventory_movements(org_id,returned_id);

CREATE INDEX ON inventory_movements(org_id,reservation_id);

CREATE INDEX ON stock_reservations(org_id,warehouse_id);

CREATE INDEX ON stock_reservations(org_id,batch_id);

CREATE INDEX ON stock_transfers(org_id,source_id);

CREATE INDEX ON stock_transfers(org_id,destination_id);

CREATE INDEX ON stock_transfer_items(org_id,transfer_id);

CREATE INDEX ON stock_transfer_items(org_id,product_id);

CREATE INDEX ON stock_transfer_batch_allocations(org_id,item_id,product_id);

CREATE INDEX ON stock_transfer_batch_allocations(org_id,batch_id,product_id);

CREATE INDEX ON stock_transfer_batch_allocations(org_id,product_id);

CREATE INDEX ON stock_counts(org_id,warehouse_id);

CREATE INDEX ON stock_count_items(org_id,batch_id);

CREATE INDEX ON stock_adjustments(org_id,approved_by_id);

CREATE INDEX ON stock_adjustments(org_id,warehouse_id);

CREATE INDEX ON stock_adjustment_items(org_id,adjustment_id);

CREATE INDEX ON stock_adjustment_items(org_id,batch_id);

CREATE INDEX ON reorder_rules(org_id,product_id);

CREATE INDEX ON sales(org_id,warehouse_id,branch_id);

CREATE INDEX ON sales(org_id,branch_id);

CREATE INDEX ON sales(org_id,customer_id);

CREATE INDEX ON sales(org_id,wholesale_id);

CREATE INDEX ON sale_items(org_id,unit_id,product_id);

CREATE INDEX ON sale_items(org_id,sale_id);

CREATE INDEX ON sale_items(org_id,product_id);

CREATE INDEX ON sale_item_batch_allocations(org_id,item_id,product_id);

CREATE INDEX ON sale_item_batch_allocations(org_id,batch_id,product_id);

CREATE INDEX ON sale_item_batch_allocations(org_id,product_id);

CREATE INDEX ON quarantine_disposals(org_id,employee_id);

CREATE INDEX ON sales_returns(org_id,sale_id);

CREATE INDEX ON sales_return_items(org_id,return_id);

CREATE INDEX ON sales_return_items(org_id,allocation_id);

CREATE INDEX ON discounts(org_id,item_id);

CREATE INDEX ON discounts(org_id,promotion_id);

CREATE INDEX ON deliveries(org_id,employee_id);

CREATE INDEX ON wholesale_orders(org_id,customer_id);

CREATE INDEX ON wholesale_orders(org_id,branch_id);

CREATE INDEX ON wholesale_order_items(org_id,order_id);

CREATE INDEX ON wholesale_order_items(org_id,unit_id);

CREATE INDEX ON wholesale_order_allocations(org_id,item_id);

CREATE INDEX ON customer_price_lists(org_id,list_id);

CREATE INDEX ON customers(org_id,group_id);

CREATE INDEX ON customer_addresses(org_id,customer_id);

CREATE INDEX ON customer_contacts(org_id,customer_id);

CREATE INDEX ON payments(org_id,branch_id);

CREATE INDEX ON payments(org_id,method_id);

CREATE INDEX ON payment_allocations(org_id,sale_id);

CREATE INDEX ON refunds(org_id,payment_id);

CREATE INDEX ON refunds(org_id,return_id);

CREATE INDEX ON operating_entries(org_id,branch_id);

CREATE INDEX ON operating_entries(org_id,employee_id);

CREATE INDEX ON cash_sessions(org_id,register_id);

CREATE INDEX ON cash_sessions(org_id,employee_id);

CREATE INDEX ON cash_movements(org_id,session_id);

CREATE INDEX ON cash_movements(org_id,payment_id);

CREATE INDEX ON invoices(org_id,sale_id);

CREATE INDEX ON invoice_items(org_id,invoice_id);

CREATE INDEX ON tax_documents(org_id,invoice_id);

CREATE INDEX ON credit_notes(org_id,invoice_id);

CREATE INDEX ON credit_notes(org_id,return_id);

CREATE INDEX ON product_recalls(org_id,product_id);

CREATE INDEX ON product_recall_batches(org_id,recall_id,product_id);

CREATE INDEX ON product_recall_batches(org_id,batch_id,product_id);

CREATE INDEX ON product_recall_batches(org_id,product_id);

CREATE INDEX ON pharmacist_approvals(org_id,employee_id);

CREATE INDEX ON notifications(org_id,user_id);

-- One event per source line and action. Quantities are in base units.
ALTER TABLE inventory_movements ADD COLUMN action text NOT NULL;
ALTER TABLE inventory_movements ADD CONSTRAINT one_source CHECK (
 num_nonnulls(received_id,allocation_id,transfer_id,adjustment_id,vendor_id,returned_id,reservation_id)=1);
CREATE UNIQUE INDEX movement_once ON inventory_movements
 (org_id,action,coalesce(arrival_id,received_id,allocation_id,transfer_id,adjustment_id,vendor_id,returned_id,reservation_id));
CREATE INDEX lot_fefo ON inventory_batches(org_id,product_id,expires_on,id) WHERE NOT recalled;
CREATE INDEX available_lots ON inventory_balances(org_id,warehouse_id,batch_id) WHERE on_hand>reserved;
CREATE INDEX sale_history ON sales(org_id,branch_id,created_at DESC);
CREATE INDEX ledger_history ON inventory_movements(org_id,warehouse_id,batch_id,created_at);
CREATE INDEX product_prefix ON products(org_id,lower(name) text_pattern_ops);
CREATE UNIQUE INDEX active_shift ON cash_sessions(org_id,register_id) WHERE closed_at IS NULL;
CREATE UNIQUE INDEX central_depot ON warehouses(org_id) WHERE central;

CREATE FUNCTION apply_movement() RETURNS trigger LANGUAGE plpgsql SET search_path=pharma,pg_catalog AS $$
DECLARE
 k text; o uuid:=new.org_id; w uuid:=new.warehouse_id; b uuid:=new.batch_id;
 q numeric:=new.quantity; lot inventory_batches; src record; need boolean; rx boolean;
BEGIN
 SELECT kind INTO STRICT k FROM inventory_transactions WHERE org_id=o AND id=new.event_id;
 new.action:=k;
 IF new.arrival_id IS NOT NULL AND k<>'arrival' THEN RAISE EXCEPTION 'unexpected receipt'; END IF;
 SELECT * INTO STRICT lot FROM inventory_batches WHERE org_id=o AND id=b FOR UPDATE;
 PERFORM 1 FROM warehouses WHERE org_id=o AND id=w;
 IF NOT FOUND THEN RAISE EXCEPTION 'warehouse not visible'; END IF;
 IF k IN ('sale','reserve','dispatch') AND (lot.recalled OR lot.expires_on<=(clock_timestamp() AT TIME ZONE 'Asia/Bangkok')::date)
 THEN RAISE EXCEPTION 'blocked lot'; END IF;
 IF k='receive' THEN
   PERFORM 1 FROM goods_receipt_items WHERE org_id=o AND id=new.received_id AND warehouse_id=w AND batch_id=b AND quantity=q;
 ELSIF k IN ('reserve','release') THEN
   PERFORM 1 FROM stock_reservations WHERE org_id=o AND id=new.reservation_id AND warehouse_id=w AND batch_id=b AND quantity=q
    AND ((k='reserve' AND expires_at>now()) OR (k='release' AND EXISTS(SELECT FROM inventory_movements WHERE reservation_id=new.reservation_id AND action='reserve')));
 ELSIF k IN ('dispatch','arrival') THEN
   PERFORM 1 FROM stock_transfer_batch_allocations a JOIN stock_transfer_items i ON i.id=a.item_id JOIN stock_transfers t ON t.id=i.transfer_id
    WHERE a.org_id=o AND a.id=new.transfer_id AND a.batch_id=b AND
    ((k='dispatch' AND a.quantity=q AND w=t.source_id) OR
     (k='arrival' AND w=t.destination_id AND EXISTS(SELECT FROM inventory_movements WHERE transfer_id=a.id AND action='dispatch')
     AND ((new.arrival_id IS NULL AND q=a.quantity) OR EXISTS(SELECT FROM transfer_receipts r WHERE r.id=new.arrival_id AND r.allocation_id=a.id AND r.quantity=q))
     AND q+(SELECT coalesce(sum(quantity),0) FROM transfer_losses WHERE allocation_id=a.id)+(SELECT coalesce(sum(quantity),0) FROM inventory_movements WHERE transfer_id=a.id AND action='arrival')<=a.quantity));

 ELSIF k='adjust' THEN
   SELECT i.difference INTO STRICT new.delta FROM stock_adjustment_items i JOIN stock_adjustments h ON h.id=i.adjustment_id
    WHERE i.org_id=o AND i.id=new.adjustment_id AND i.batch_id=b AND h.warehouse_id=w AND abs(i.difference)=q;
 ELSIF k='vendor_return' THEN
   PERFORM 1 FROM supplier_return_items i JOIN supplier_returns h ON h.id=i.claim_id JOIN goods_receipt_items r ON r.id=i.received_id
    JOIN purchase_orders p ON p.id=r.purchase_id
    WHERE i.org_id=o AND i.id=new.vendor_id AND r.batch_id=b AND h.warehouse_id=w AND i.quantity=q AND p.supplier_id=h.supplier_id;
 ELSIF k='return' THEN
   PERFORM 1 FROM sales_return_items i JOIN sales_returns h ON h.id=i.return_id
    JOIN inventory_movements m ON m.allocation_id=i.allocation_id JOIN sale_item_batch_allocations a ON a.id=i.allocation_id
    JOIN sale_items l ON l.id=a.item_id
    WHERE i.org_id=o AND i.id=new.returned_id AND m.batch_id=b AND m.warehouse_id=w AND l.sale_id=h.sale_id AND i.quantity=q
    AND (SELECT coalesce(sum(x.quantity),0) FROM inventory_movements x JOIN sales_return_items y ON x.returned_id=y.id WHERE y.allocation_id=a.id)+q<=a.quantity;
 ELSIF k='sale' THEN
   SELECT i.id,i.quantity*i.factor AS required,s.branch_id,p.medicine INTO STRICT src
    FROM sale_item_batch_allocations a JOIN sale_items i ON i.id=a.item_id JOIN sales s ON s.id=i.sale_id
    JOIN products p ON p.id=i.product_id
    WHERE a.org_id=o AND a.id=new.allocation_id AND a.batch_id=b AND a.quantity=q AND s.warehouse_id=w AND s.status='posted' AND p.archived_at IS NULL
    FOR UPDATE OF i;
   IF (SELECT sum(quantity) FROM sale_item_batch_allocations WHERE item_id=src.id)<>src.required THEN RAISE EXCEPTION 'allocation mismatch'; END IF;
   IF src.medicine THEN
     SELECT c.controlled OR coalesce(r.approval,false),coalesce(r.prescription,false) INTO STRICT need,rx
     FROM medicine_details d JOIN medicine_regulatory_classes c ON c.id=d.class_id LEFT JOIN restricted_sale_rules r ON r.class_id=c.id
     WHERE d.product_id=lot.product_id;
     IF lot.expires_on IS NULL OR (need AND NOT EXISTS(
       SELECT FROM pharmacist_approvals a JOIN employees e ON e.id=a.employee_id
       JOIN employee_branch_assignments x ON x.employee_id=e.id
       WHERE a.item_id=src.id AND e.pharmacist AND e.license_ref IS NOT NULL AND e.archived_at IS NULL AND x.branch_id=src.branch_id))
       OR (rx AND NOT EXISTS(SELECT FROM prescription_references WHERE item_id=src.id))
     THEN RAISE EXCEPTION 'medicine clearance missing'; END IF;
   END IF;
   PERFORM 1;
 ELSE RAISE EXCEPTION 'invalid event'; END IF;
 IF NOT FOUND THEN RAISE EXCEPTION 'source mismatch or sequence violation'; END IF;
 new.held:=CASE k WHEN 'reserve' THEN q WHEN 'release' THEN -q ELSE 0 END;
 new.delta:=CASE WHEN k='adjust' THEN new.delta WHEN k IN ('reserve','release') THEN 0
   WHEN k IN ('sale','dispatch','vendor_return') THEN -q ELSE q END;
 RETURN new;
END $$;
CREATE FUNCTION project_balance() RETURNS trigger LANGUAGE plpgsql SET search_path=pharma,pg_catalog AS $$
DECLARE o uuid:=new.org_id; w uuid:=new.warehouse_id; b uuid:=new.batch_id;
BEGIN
 INSERT INTO inventory_balances(org_id,warehouse_id,batch_id) VALUES(o,w,b) ON CONFLICT DO NOTHING;
 UPDATE inventory_balances SET on_hand=on_hand+new.delta,reserved=reserved+new.held
 WHERE org_id=o AND warehouse_id=w AND batch_id=b AND on_hand+new.delta>=reserved+new.held AND reserved+new.held>=0;
 IF NOT FOUND THEN RAISE EXCEPTION 'insufficient stock'; END IF;
 RETURN new;
END $$;
CREATE TRIGGER post BEFORE INSERT ON inventory_movements FOR EACH ROW EXECUTE FUNCTION apply_movement();
CREATE TRIGGER project AFTER INSERT ON inventory_movements FOR EACH ROW EXECUTE FUNCTION project_balance();

CREATE FUNCTION fefo(o uuid,w uuid,p uuid) RETURNS TABLE(batch uuid,available numeric)
LANGUAGE sql SET search_path=pharma,pg_catalog AS $$
 SELECT b.id,h.on_hand-h.reserved FROM inventory_batches b JOIN inventory_balances h ON h.batch_id=b.id
 JOIN warehouses wh ON wh.id=h.warehouse_id
 WHERE b.org_id=o AND h.warehouse_id=w AND b.product_id=p AND NOT b.recalled AND h.on_hand>h.reserved
 AND (b.expires_on IS NULL OR b.expires_on>(clock_timestamp() AT TIME ZONE 'Asia/Bangkok')::date)
 ORDER BY b.expires_on NULLS LAST,b.id FOR UPDATE OF b,h
$$;


CREATE FUNCTION immutable_row() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN RAISE EXCEPTION 'append-only record'; END $$;
DO $$
DECLARE t text;
BEGIN
 FOREACH t IN ARRAY ARRAY['supplier_credits','transfer_losses','operating_entries','stock_requests','stock_decisions','purchase_requests','purchase_decisions','transfer_receipts','transfer_cancellations','supplier_payments','supplier_invoices','deliveries','quarantine_items','quarantine_disposals','inventory_movements','inventory_transactions','audit_logs','payments','payment_allocations','refunds','cash_movements','pharmacist_approvals','product_recall_batches','sale_item_batch_allocations','sales_return_items','goods_receipt_items','stock_transfer_batch_allocations','stock_reservations','stock_adjustment_items','supplier_return_items','invoice_items','receipts','credit_notes','tax_documents']
 LOOP
 EXECUTE format('CREATE TRIGGER immutable BEFORE UPDATE OR DELETE ON %I FOR EACH ROW EXECUTE FUNCTION immutable_row()',t);
 END LOOP;
END $$;

CREATE FUNCTION recall_lot() RETURNS trigger LANGUAGE plpgsql SET search_path=pharma,pg_catalog AS $$
BEGIN
 UPDATE inventory_batches SET recalled=true WHERE id=new.batch_id;
 IF NOT FOUND THEN RAISE EXCEPTION 'unknown lot'; END IF;
 RETURN new;
END $$;
CREATE TRIGGER quarantine AFTER INSERT ON product_recall_batches FOR EACH ROW EXECUTE FUNCTION recall_lot();

CREATE FUNCTION guard_lot() RETURNS trigger LANGUAGE plpgsql SET search_path=pharma,pg_catalog AS $$
BEGIN
 IF tg_op='UPDATE' AND (old.recalled AND NOT new.recalled OR (old.product_id,old.lot,old.cost) IS DISTINCT FROM (new.product_id,new.lot,new.cost))
 THEN RAISE EXCEPTION 'immutable lot identity, valuation or recall'; END IF;
 IF new.expires_on IS NULL AND EXISTS(SELECT FROM products WHERE id=new.product_id AND medicine) THEN RAISE EXCEPTION 'medicine requires expiry'; END IF;
 RETURN new;
END $$;
CREATE TRIGGER lot_guard BEFORE INSERT OR UPDATE ON inventory_batches FOR EACH ROW EXECUTE FUNCTION guard_lot();

CREATE FUNCTION check_factor() RETURNS trigger LANGUAGE plpgsql SET search_path=pharma,pg_catalog AS $$
BEGIN
 IF NOT EXISTS(SELECT FROM product_units WHERE id=new.unit_id AND product_id=new.product_id AND factor=new.factor)
 THEN RAISE EXCEPTION 'invalid conversion'; END IF;
 RETURN new;
END $$;
CREATE TRIGGER conversion BEFORE INSERT OR UPDATE OF unit_id,factor,product_id ON sale_items FOR EACH ROW EXECUTE FUNCTION check_factor();
CREATE TRIGGER conversion BEFORE INSERT OR UPDATE OF unit_id,factor,product_id ON purchase_order_items FOR EACH ROW EXECUTE FUNCTION check_factor();

CREATE FUNCTION settle() RETURNS trigger LANGUAGE plpgsql SET search_path=pharma,pg_catalog AS $$
DECLARE p payments; s sales; r sales_returns;
BEGIN
 SELECT * INTO STRICT p FROM payments WHERE id=new.payment_id FOR UPDATE;
 IF tg_table_name='payment_allocations' THEN
   SELECT * INTO STRICT s FROM sales WHERE id=new.sale_id AND status='posted' FOR UPDATE;
   IF s.branch_id<>p.branch_id OR s.currency<>p.currency
    OR (SELECT coalesce(sum(amount),0) FROM payment_allocations WHERE payment_id=p.id)+new.amount>p.amount
    OR (SELECT coalesce(sum(amount),0) FROM payment_allocations WHERE sale_id=s.id)+new.amount>s.total
   THEN RAISE EXCEPTION 'invalid payment allocation'; END IF;
 ELSE
   SELECT * INTO STRICT r FROM sales_returns WHERE id=new.return_id FOR UPDATE;
   IF (SELECT coalesce(sum(amount),0) FROM refunds WHERE return_id=r.id)+new.amount>r.total
     OR (SELECT coalesce(sum(f.amount),0) FROM refunds f JOIN sales_returns x ON x.id=f.return_id WHERE f.payment_id=p.id AND x.sale_id=r.sale_id)+new.amount>
       coalesce((SELECT amount FROM payment_allocations WHERE payment_id=p.id AND sale_id=r.sale_id),0)
   THEN RAISE EXCEPTION 'refund exceeds settlement'; END IF;
 END IF;
 RETURN new;
END $$;
CREATE TRIGGER allocate BEFORE INSERT ON payment_allocations FOR EACH ROW EXECUTE FUNCTION settle();
CREATE TRIGGER repay BEFORE INSERT ON refunds FOR EACH ROW EXECUTE FUNCTION settle();

CREATE FUNCTION log_change() RETURNS trigger LANGUAGE plpgsql SET search_path=pharma,pg_catalog AS $$
BEGIN
 INSERT INTO audit_logs(org_id,actor_id,action,entity,entity_id) VALUES(new.org_id,nullif(current_setting('app.actor',true),'')::uuid,tg_op,tg_table_name,new.id);
 RETURN new;
END $$;
DO $$
DECLARE t text;
BEGIN
 FOREACH t IN ARRAY ARRAY['inventory_movements','payments','refunds','sales','pharmacist_approvals','product_recall_batches','user_roles']
 LOOP EXECUTE format('CREATE TRIGGER audit AFTER INSERT OR UPDATE ON %I FOR EACH ROW EXECUTE FUNCTION log_change()',t); END LOOP;
END $$;


-- Issue the ticket in one transaction. A posted ticket without stock evidence cannot commit.
CREATE FUNCTION check_ticket() RETURNS trigger LANGUAGE plpgsql SET search_path=pharma,pg_catalog AS $$
DECLARE ticket uuid; t sales;
BEGIN
 IF tg_table_name='sales' THEN ticket:=new.id;
 ELSIF tg_table_name='sale_items' THEN ticket:=new.sale_id;
 ELSE SELECT sale_id INTO STRICT ticket FROM sale_items WHERE id=new.item_id; END IF;
 SELECT * INTO STRICT t FROM sales WHERE id=ticket FOR UPDATE;
 IF t.status='posted' THEN
   IF t.total IS DISTINCT FROM (SELECT sum(round(quantity*unit_price,2)-discount) FROM sale_items WHERE sale_id=ticket)
    OR EXISTS(SELECT FROM sale_items i WHERE sale_id=ticket AND i.quantity*i.factor IS DISTINCT FROM
     (SELECT sum(m.quantity) FROM sale_item_batch_allocations a JOIN inventory_movements m ON m.allocation_id=a.id WHERE a.item_id=i.id AND m.warehouse_id=t.warehouse_id))
    OR EXISTS(SELECT FROM sale_item_batch_allocations a JOIN sale_items i ON i.id=a.item_id WHERE i.sale_id=ticket AND NOT EXISTS(SELECT FROM inventory_movements WHERE allocation_id=a.id))
   THEN RAISE EXCEPTION 'incomplete posted sale'; END IF;
 END IF;
 RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER complete AFTER INSERT OR UPDATE ON sales DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION check_ticket();
CREATE CONSTRAINT TRIGGER complete AFTER INSERT OR UPDATE ON sale_items DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION check_ticket();
CREATE CONSTRAINT TRIGGER complete AFTER INSERT ON sale_item_batch_allocations DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION check_ticket();
CREATE TRIGGER posted BEFORE UPDATE OR DELETE ON sales FOR EACH ROW WHEN(old.status='posted') EXECUTE FUNCTION immutable_row();
CREATE TRIGGER frozen BEFORE UPDATE OR DELETE ON sale_items FOR EACH ROW EXECUTE FUNCTION immutable_row();
CREATE TRIGGER frozen BEFORE UPDATE OR DELETE ON sales_returns FOR EACH ROW EXECUTE FUNCTION immutable_row();
CREATE TRIGGER frozen BEFORE UPDATE OR DELETE ON invoices FOR EACH ROW EXECUTE FUNCTION immutable_row();

CREATE FUNCTION check_return() RETURNS trigger LANGUAGE plpgsql SET search_path=pharma,pg_catalog AS $$
DECLARE paid numeric;
BEGIN
 SELECT total INTO STRICT paid FROM sales WHERE id=new.sale_id AND status='posted' FOR UPDATE;
 IF (SELECT coalesce(sum(total),0) FROM sales_returns WHERE sale_id=new.sale_id)+new.total>paid THEN RAISE EXCEPTION 'return exceeds sale'; END IF;
 RETURN new;
END $$;
CREATE TRIGGER return_limit BEFORE INSERT ON sales_returns FOR EACH ROW EXECUTE FUNCTION check_return();

-- Explicit controlled actions use separate grants, never grant direct access to clients.
CREATE TRIGGER freeze_approver BEFORE UPDATE OR DELETE ON prescription_references FOR EACH ROW EXECUTE FUNCTION immutable_row();
CREATE TRIGGER freeze_delivery BEFORE UPDATE OR DELETE ON goods_receipts FOR EACH ROW EXECUTE FUNCTION immutable_row();
CREATE TRIGGER freeze_transfer BEFORE UPDATE OR DELETE ON stock_transfers FOR EACH ROW EXECUTE FUNCTION immutable_row();
CREATE TRIGGER freeze_transfer_item BEFORE UPDATE OR DELETE ON stock_transfer_items FOR EACH ROW EXECUTE FUNCTION immutable_row();

CREATE FUNCTION stamp_sale() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 NEW.posted_at := CASE WHEN NEW.status='posted' THEN statement_timestamp() END;
 RETURN NEW;
END $$;
CREATE TRIGGER stamp_sale BEFORE INSERT OR UPDATE ON sales FOR EACH ROW EXECUTE FUNCTION stamp_sale();
CREATE INDEX posted_sales ON sales(org_id,branch_id,posted_at DESC,id) WHERE status='posted';


-- PostgreSQL 15+ respects calling role and policies.
CREATE VIEW stock_value WITH (security_invoker=true) AS
 SELECT h.org_id,h.warehouse_id,b.product_id,h.batch_id,h.on_hand,h.reserved,b.expires_on,b.recalled,
 round(h.on_hand*b.cost,2) AS book_value,
 CASE WHEN b.recalled OR b.expires_on<=(now() AT TIME ZONE 'Asia/Bangkok')::date THEN 0 ELSE h.on_hand-h.reserved END available
 FROM inventory_balances h JOIN inventory_batches b ON b.id=h.batch_id;
CREATE VIEW reorder_alerts WITH (security_invoker=true) AS
 SELECT r.org_id,r.id,r.warehouse_id,r.product_id,r.target-coalesce(sum(v.available),0) suggested
 FROM reorder_rules r LEFT JOIN stock_value v USING(org_id,warehouse_id,product_id)
 GROUP BY r.id HAVING coalesce(sum(v.available),0)<=r.minimum;
CREATE VIEW in_transit WITH (security_invoker=true) AS
 SELECT org_id,transfer_id,sum(units) quantity FROM (
 SELECT org_id,transfer_id,-delta units FROM inventory_movements WHERE transfer_id IS NOT NULL
 UNION ALL SELECT org_id,allocation_id,-quantity FROM transfer_losses
 ) events GROUP BY 1,2 HAVING sum(units)>0;
CREATE VIEW accounts_receivable WITH (security_invoker=true) AS
 SELECT s.org_id,s.branch_id,s.id,s.customer_id,s.total
 -coalesce((SELECT sum(amount) FROM payment_allocations WHERE sale_id=s.id),0)
 -coalesce((SELECT sum(total) FROM sales_returns WHERE sale_id=s.id),0)
 +coalesce((SELECT sum(f.amount) FROM refunds f JOIN sales_returns r ON r.id=f.return_id WHERE r.sale_id=s.id),0) AS outstanding
 FROM sales s WHERE status='posted';
CREATE VIEW medicine_sale_records WITH (security_invoker=true) AS
 SELECT m.org_id,m.created_at,s.branch_id,s.id sale_id,i.product_id,m.batch_id,m.quantity,a.employee_id,c.controlled,r.approval,r.prescription
 FROM inventory_movements m JOIN sale_item_batch_allocations l ON l.id=m.allocation_id JOIN sale_items i ON i.id=l.item_id
 JOIN sales s ON s.id=i.sale_id JOIN medicine_details d ON d.product_id=i.product_id JOIN medicine_regulatory_classes c ON c.id=d.class_id
 LEFT JOIN restricted_sale_rules r ON r.class_id=c.id LEFT JOIN pharmacist_approvals a ON a.item_id=i.id;
CREATE VIEW restricted_medicine_sales WITH (security_invoker=true) AS SELECT * FROM medicine_sale_records WHERE controlled OR approval OR prescription;


ALTER TABLE organizations ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON organizations USING (id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE branches ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON branches USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND (current_setting('app.all_branches',true)='on' OR id=nullif(current_setting('app.branch',true),'')::uuid)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND (current_setting('app.all_branches',true)='on' OR id=nullif(current_setting('app.branch',true),'')::uuid));

ALTER TABLE warehouses ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON warehouses USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND (current_setting('app.all_branches',true)='on' OR branch_id=nullif(current_setting('app.branch',true),'')::uuid)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND (current_setting('app.all_branches',true)='on' OR branch_id=nullif(current_setting('app.branch',true),'')::uuid));

ALTER TABLE warehouse_locations ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON warehouse_locations USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id=warehouse_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id=warehouse_id));

ALTER TABLE branch_settings ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON branch_settings USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND (current_setting('app.all_branches',true)='on' OR branch_id=nullif(current_setting('app.branch',true),'')::uuid)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND (current_setting('app.all_branches',true)='on' OR branch_id=nullif(current_setting('app.branch',true),'')::uuid));

ALTER TABLE users ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON users USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE employees ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON employees USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE roles ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON roles USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE permissions ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON permissions USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE user_roles ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON user_roles USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE role_permissions ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON role_permissions USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE employee_branch_assignments ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON employee_branch_assignments USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE user_sessions ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON user_sessions USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE audit_logs ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON audit_logs USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE product_categories ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON product_categories USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE products ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON products USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE product_units ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON product_units USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE product_barcodes ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON product_barcodes USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE product_images ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON product_images USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE price_lists ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON price_lists USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE price_list_items ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON price_list_items USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE product_attributes ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON product_attributes USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE medicine_regulatory_classes ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON medicine_regulatory_classes USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE dosage_forms ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON dosage_forms USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE medicine_manufacturers ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON medicine_manufacturers USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE medicine_details ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON medicine_details USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE active_ingredients ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON active_ingredients USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE product_active_ingredients ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON product_active_ingredients USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE medicine_registration_details ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON medicine_registration_details USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE medicine_storage_conditions ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON medicine_storage_conditions USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE restricted_sale_rules ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON restricted_sale_rules USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE suppliers ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON suppliers USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE supplier_contacts ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON supplier_contacts USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE supplier_products ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON supplier_products USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE purchase_orders ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON purchase_orders USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id=warehouse_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id=warehouse_id));

ALTER TABLE purchase_order_items ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON purchase_order_items USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.purchase_orders x WHERE x.id=purchase_order_items.purchase_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.purchase_orders x WHERE x.id=purchase_order_items.purchase_id));

ALTER TABLE goods_receipts ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON goods_receipts USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id=warehouse_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id=warehouse_id));

ALTER TABLE goods_receipt_items ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON goods_receipt_items USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id=warehouse_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id=warehouse_id));

ALTER TABLE purchase_requests ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON purchase_requests USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id=warehouse_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id=warehouse_id));

ALTER TABLE purchase_decisions ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON purchase_decisions USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.purchase_requests x WHERE x.id=purchase_decisions.request_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.purchase_requests x WHERE x.id=purchase_decisions.request_id));

ALTER TABLE supplier_credits ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON supplier_credits USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.supplier_invoices x WHERE x.id=supplier_credits.invoice_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.supplier_invoices x WHERE x.id=supplier_credits.invoice_id));

ALTER TABLE supplier_payments ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON supplier_payments USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.supplier_invoices x WHERE x.id=supplier_payments.invoice_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.supplier_invoices x WHERE x.id=supplier_payments.invoice_id));

ALTER TABLE supplier_invoices ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON supplier_invoices USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.purchase_orders x WHERE x.id=supplier_invoices.purchase_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.purchase_orders x WHERE x.id=supplier_invoices.purchase_id));

ALTER TABLE supplier_returns ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON supplier_returns USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id=warehouse_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id=warehouse_id));

ALTER TABLE supplier_return_items ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON supplier_return_items USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.supplier_returns x WHERE x.id=supplier_return_items.claim_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.supplier_returns x WHERE x.id=supplier_return_items.claim_id));

ALTER TABLE inventory_batches ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON inventory_batches USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE inventory_balances ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON inventory_balances USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id=warehouse_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id=warehouse_id));

ALTER TABLE inventory_transactions ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON inventory_transactions USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE stock_requests ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON stock_requests USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id=warehouse_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id=warehouse_id));

ALTER TABLE stock_decisions ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON stock_decisions USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.stock_requests x WHERE x.id=stock_decisions.request_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.stock_requests x WHERE x.id=stock_decisions.request_id));

ALTER TABLE transfer_losses ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON transfer_losses USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.stock_transfer_batch_allocations x WHERE x.id=transfer_losses.allocation_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.stock_transfer_batch_allocations x WHERE x.id=transfer_losses.allocation_id));

ALTER TABLE transfer_receipts ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON transfer_receipts USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.stock_transfer_batch_allocations x WHERE x.id=transfer_receipts.allocation_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.stock_transfer_batch_allocations x WHERE x.id=transfer_receipts.allocation_id));

ALTER TABLE transfer_cancellations ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON transfer_cancellations USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.stock_transfers x WHERE x.id=transfer_cancellations.transfer_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.stock_transfers x WHERE x.id=transfer_cancellations.transfer_id));

ALTER TABLE inventory_movements ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON inventory_movements USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id=warehouse_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id=warehouse_id));

ALTER TABLE stock_reservations ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON stock_reservations USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id=warehouse_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id=warehouse_id));

ALTER TABLE stock_transfers ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON stock_transfers USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id IN (source_id,destination_id))) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id IN (source_id,destination_id)));

ALTER TABLE stock_transfer_items ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON stock_transfer_items USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.stock_transfers x WHERE x.id=stock_transfer_items.transfer_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.stock_transfers x WHERE x.id=stock_transfer_items.transfer_id));

ALTER TABLE stock_transfer_batch_allocations ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON stock_transfer_batch_allocations USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.stock_transfer_items x WHERE x.id=stock_transfer_batch_allocations.item_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.stock_transfer_items x WHERE x.id=stock_transfer_batch_allocations.item_id));

ALTER TABLE stock_counts ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON stock_counts USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id=warehouse_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id=warehouse_id));

ALTER TABLE stock_count_items ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON stock_count_items USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.stock_counts x WHERE x.id=stock_count_items.count_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.stock_counts x WHERE x.id=stock_count_items.count_id));

ALTER TABLE stock_adjustments ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON stock_adjustments USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id=warehouse_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id=warehouse_id));

ALTER TABLE stock_adjustment_items ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON stock_adjustment_items USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.stock_adjustments x WHERE x.id=stock_adjustment_items.adjustment_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.stock_adjustments x WHERE x.id=stock_adjustment_items.adjustment_id));

ALTER TABLE reorder_rules ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON reorder_rules USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id=warehouse_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id=warehouse_id));

ALTER TABLE sales ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON sales USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND (current_setting('app.all_branches',true)='on' OR branch_id=nullif(current_setting('app.branch',true),'')::uuid)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND (current_setting('app.all_branches',true)='on' OR branch_id=nullif(current_setting('app.branch',true),'')::uuid));

ALTER TABLE sale_items ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON sale_items USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.sales s WHERE s.id=sale_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.sales s WHERE s.id=sale_id));

ALTER TABLE sale_item_batch_allocations ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON sale_item_batch_allocations USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.sale_items x WHERE x.id=sale_item_batch_allocations.item_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.sale_items x WHERE x.id=sale_item_batch_allocations.item_id));

ALTER TABLE quarantine_items ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON quarantine_items USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.sales_return_items x WHERE x.id=quarantine_items.returned_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.sales_return_items x WHERE x.id=quarantine_items.returned_id));

ALTER TABLE quarantine_disposals ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON quarantine_disposals USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.quarantine_items x WHERE x.id=quarantine_disposals.item_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.quarantine_items x WHERE x.id=quarantine_disposals.item_id));

ALTER TABLE sales_returns ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON sales_returns USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.sales s WHERE s.id=sale_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.sales s WHERE s.id=sale_id));

ALTER TABLE sales_return_items ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON sales_return_items USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.sales_returns x WHERE x.id=sales_return_items.return_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.sales_returns x WHERE x.id=sales_return_items.return_id));

ALTER TABLE discounts ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON discounts USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.sale_items x WHERE x.id=discounts.item_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.sale_items x WHERE x.id=discounts.item_id));

ALTER TABLE promotions ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON promotions USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE deliveries ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON deliveries USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.sale_items x WHERE x.id=deliveries.item_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.sale_items x WHERE x.id=deliveries.item_id));

ALTER TABLE wholesale_orders ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON wholesale_orders USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND (current_setting('app.all_branches',true)='on' OR branch_id=nullif(current_setting('app.branch',true),'')::uuid)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND (current_setting('app.all_branches',true)='on' OR branch_id=nullif(current_setting('app.branch',true),'')::uuid));

ALTER TABLE wholesale_order_items ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON wholesale_order_items USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.wholesale_orders x WHERE x.id=wholesale_order_items.order_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.wholesale_orders x WHERE x.id=wholesale_order_items.order_id));

ALTER TABLE wholesale_order_allocations ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON wholesale_order_allocations USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.wholesale_order_items x WHERE x.id=wholesale_order_allocations.item_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.wholesale_order_items x WHERE x.id=wholesale_order_allocations.item_id));

ALTER TABLE customer_groups ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON customer_groups USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE customer_price_lists ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON customer_price_lists USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE customer_credit_limits ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON customer_credit_limits USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE customers ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON customers USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE customer_addresses ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON customer_addresses USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE customer_contacts ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON customer_contacts USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE customer_memberships ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON customer_memberships USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE payment_methods ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON payment_methods USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE payments ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON payments USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND (current_setting('app.all_branches',true)='on' OR branch_id=nullif(current_setting('app.branch',true),'')::uuid)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND (current_setting('app.all_branches',true)='on' OR branch_id=nullif(current_setting('app.branch',true),'')::uuid));

ALTER TABLE payment_allocations ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON payment_allocations USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.sales s WHERE s.id=sale_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.sales s WHERE s.id=sale_id));

ALTER TABLE refunds ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON refunds USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.payments x WHERE x.id=refunds.payment_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.payments x WHERE x.id=refunds.payment_id));

ALTER TABLE operating_entries ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON operating_entries USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND (current_setting('app.all_branches',true)='on' OR branch_id=nullif(current_setting('app.branch',true),'')::uuid)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND (current_setting('app.all_branches',true)='on' OR branch_id=nullif(current_setting('app.branch',true),'')::uuid));

ALTER TABLE cash_registers ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON cash_registers USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND (current_setting('app.all_branches',true)='on' OR branch_id=nullif(current_setting('app.branch',true),'')::uuid)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND (current_setting('app.all_branches',true)='on' OR branch_id=nullif(current_setting('app.branch',true),'')::uuid));

ALTER TABLE cash_sessions ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON cash_sessions USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.cash_registers x WHERE x.id=cash_sessions.register_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.cash_registers x WHERE x.id=cash_sessions.register_id));

ALTER TABLE cash_movements ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON cash_movements USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.cash_sessions x WHERE x.id=cash_movements.session_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.cash_sessions x WHERE x.id=cash_movements.session_id));

ALTER TABLE invoices ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON invoices USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.sales s WHERE s.id=sale_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.sales s WHERE s.id=sale_id));

ALTER TABLE invoice_items ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON invoice_items USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.invoices x WHERE x.id=invoice_items.invoice_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.invoices x WHERE x.id=invoice_items.invoice_id));

ALTER TABLE receipts ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON receipts USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.payments x WHERE x.id=receipts.payment_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.payments x WHERE x.id=receipts.payment_id));

ALTER TABLE tax_documents ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON tax_documents USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.invoices x WHERE x.id=tax_documents.invoice_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.invoices x WHERE x.id=tax_documents.invoice_id));

ALTER TABLE credit_notes ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON credit_notes USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.invoices x WHERE x.id=credit_notes.invoice_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.invoices x WHERE x.id=credit_notes.invoice_id));

ALTER TABLE document_sequences ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON document_sequences USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE product_recalls ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON product_recalls USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE product_recall_batches ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON product_recall_batches USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE pharmacist_approvals ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON pharmacist_approvals USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.sale_items x WHERE x.id=pharmacist_approvals.item_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.sale_items x WHERE x.id=pharmacist_approvals.item_id));

ALTER TABLE prescription_references ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON prescription_references USING (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.sale_items x WHERE x.id=prescription_references.item_id)) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid AND EXISTS(SELECT FROM pharma.sale_items x WHERE x.id=prescription_references.item_id));

ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON notifications USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE notification_preferences ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON notification_preferences USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE system_settings ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON system_settings USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE background_jobs ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON background_jobs USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

ALTER TABLE schema_migrations ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant ON schema_migrations USING (org_id=nullif(current_setting('app.org',true),'')::uuid) WITH CHECK (org_id=nullif(current_setting('app.org',true),'')::uuid);

REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA pharma FROM PUBLIC;

COMMIT;
