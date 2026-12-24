-- Local rehearsal tables only. Transaction, locks, recovery and dependencies in README.md.
DO $$ BEGIN IF current_database()<>'pharmaos_rehearsal' OR inet_server_addr() IS DISTINCT FROM '127.0.0.1'::inet THEN RAISE EXCEPTION 'local rehearsal only'; END IF; END $$;
SET LOCAL search_path=pharma,pg_catalog;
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
DO $$ BEGIN IF NOT (to_regclass('pharma.sales') IS NOT NULL) THEN RAISE EXCEPTION 'stage validation failed'; END IF; END $$;
