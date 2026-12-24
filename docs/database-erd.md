# Target relationships · local only

Arrows show physical FK cardinality. Each detail diagram includes inbound parents for its child tables. Cross-module parents have their attributes in their own module.

## 00-overview

```mermaid
erDiagram
  purchase_orders ||--o{ goods_receipts : "org_id, purchase_id, warehouse_id"
  warehouses ||--o{ goods_receipts : "org_id, warehouse_id"
  inventory_batches ||--o{ inventory_balances : "org_id, batch_id"
  warehouses ||--o{ inventory_balances : "org_id, warehouse_id"
  products ||--o{ inventory_batches : "org_id, product_id"
  sale_item_batch_allocations |o--o{ inventory_movements : "org_id, allocation_id"
  inventory_batches ||--o{ inventory_movements : "org_id, batch_id"
  inventory_transactions ||--o| inventory_movements : "org_id, event_id"
  warehouses ||--o{ inventory_movements : "org_id, warehouse_id"
  sales ||--o{ invoices : "org_id, sale_id"
  products ||--o| medicine_details : "org_id, product_id"
  payments ||--o{ payment_allocations : "org_id, payment_id"
  sales ||--o{ payment_allocations : "org_id, sale_id"
  branches ||--o{ payments : "org_id, branch_id"
  inventory_batches ||--o{ product_recall_batches : "org_id, batch_id, product_id"
  products ||--o{ product_recall_batches : "org_id, product_id"
  product_recalls ||--o{ product_recall_batches : "org_id, recall_id, product_id"
  products ||--o{ product_recalls : "org_id, product_id"
  products ||--o{ product_units : "org_id, product_id"
  warehouses ||--o{ purchase_orders : "org_id, warehouse_id"
  inventory_batches ||--o{ sale_item_batch_allocations : "org_id, batch_id, product_id"
  sale_items ||--o{ sale_item_batch_allocations : "org_id, item_id, product_id"
  products ||--o{ sale_item_batch_allocations : "org_id, product_id"
  products ||--o{ sale_items : "org_id, product_id"
  sales ||--o{ sale_items : "org_id, sale_id"
  product_units ||--o{ sale_items : "org_id, unit_id, product_id"
  branches ||--o{ sales : "org_id, branch_id"
  customers |o--o{ sales : "org_id, customer_id"
  warehouses ||--o{ sales : "org_id, warehouse_id, branch_id"
  wholesale_orders |o--o{ sales : "org_id, wholesale_id"
  branches |o--o{ warehouses : "org_id, branch_id"
  branches ||--o{ wholesale_orders : "org_id, branch_id"
  customers ||--o{ wholesale_orders : "org_id, customer_id"
```

## 01-organization

```mermaid
erDiagram
  organizations {
    uuid id PK
    timestamp created_at
    text code
    text name
  }
  branches {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    text code
    text name
  }
  warehouses {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid branch_id FK
    text code
    boolean central
  }
  warehouse_locations {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid warehouse_id FK
    text code
  }
  branch_settings {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid branch_id FK
    jsonb settings
  }
  branches ||--o| branch_settings : "org_id, branch_id"
  organizations ||--o{ branch_settings : "org_id"
  organizations ||--o{ branches : "org_id"
  organizations ||--o{ warehouse_locations : "org_id"
  warehouses ||--o{ warehouse_locations : "org_id, warehouse_id"
  branches |o--o{ warehouses : "org_id, branch_id"
  organizations ||--o{ warehouses : "org_id"
```

## 02-access

```mermaid
erDiagram
  users {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    text subject
    timestamp archived_at
  }
  employees {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid user_id FK
    text staff_no
    text name
    boolean pharmacist
    text license_ref
    timestamp archived_at
  }
  roles {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    text code
  }
  permissions {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    text code
  }
  user_roles {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid user_id FK
    uuid role_id FK
  }
  role_permissions {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid role_id FK
    uuid permission_id FK
  }
  employee_branch_assignments {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid employee_id FK
    uuid branch_id FK
  }
  user_sessions {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid user_id FK
    text token_digest
    timestamp expires_at
    timestamp revoked_at
  }
  audit_logs {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid actor_id FK
    text action
    text entity
    uuid entity_id
    jsonb details
  }
  users |o--o{ audit_logs : "org_id, actor_id"
  organizations ||--o{ audit_logs : "org_id"
  branches ||--o{ employee_branch_assignments : "org_id, branch_id"
  employees ||--o{ employee_branch_assignments : "org_id, employee_id"
  organizations ||--o{ employee_branch_assignments : "org_id"
  organizations ||--o{ employees : "org_id"
  users ||--o| employees : "org_id, user_id"
  organizations ||--o{ permissions : "org_id"
  organizations ||--o{ role_permissions : "org_id"
  permissions ||--o{ role_permissions : "org_id, permission_id"
  roles ||--o{ role_permissions : "org_id, role_id"
  organizations ||--o{ roles : "org_id"
  organizations ||--o{ user_roles : "org_id"
  roles ||--o{ user_roles : "org_id, role_id"
  users ||--o{ user_roles : "org_id, user_id"
  organizations ||--o{ user_sessions : "org_id"
  users ||--o{ user_sessions : "org_id, user_id"
  organizations ||--o{ users : "org_id"
```

## 03-products-medicine

```mermaid
erDiagram
  product_categories {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    text name
  }
  products {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    numeric tax_rate
    text sku
    text name
    uuid category_id FK
    text base_unit
    boolean medicine
    timestamp archived_at
  }
  product_units {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid product_id FK
    text unit
    numeric factor
  }
  product_barcodes {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid unit_id FK
    text barcode
  }
  product_images {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid product_id FK
    text uri
  }
  price_lists {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    text code
    text currency
  }
  price_list_items {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid list_id FK
    uuid unit_id FK
    numeric price
    timestamp starts_at
    timestamp ends_at
  }
  product_attributes {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid product_id FK
    text attribute
    text value
  }
  medicine_regulatory_classes {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    text code
    boolean controlled
  }
  dosage_forms {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    text name
  }
  medicine_manufacturers {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    text name
  }
  medicine_details {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid product_id FK
    uuid class_id FK
    uuid form_id FK
    uuid manufacturer_id FK
  }
  active_ingredients {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    text name
  }
  product_active_ingredients {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid medicine_id FK
    uuid ingredient_id FK
    numeric strength
    text unit
  }
  medicine_registration_details {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid medicine_id FK
    text number
    date valid_until
  }
  medicine_storage_conditions {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid medicine_id FK
    text instructions
  }
  restricted_sale_rules {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid class_id FK
    boolean approval
    boolean prescription
  }
  organizations ||--o{ active_ingredients : "org_id"
  organizations ||--o{ dosage_forms : "org_id"
  medicine_regulatory_classes ||--o{ medicine_details : "org_id, class_id"
  organizations ||--o{ medicine_details : "org_id"
  dosage_forms ||--o{ medicine_details : "org_id, form_id"
  medicine_manufacturers |o--o{ medicine_details : "org_id, manufacturer_id"
  products ||--o| medicine_details : "org_id, product_id"
  organizations ||--o{ medicine_manufacturers : "org_id"
  organizations ||--o{ medicine_registration_details : "org_id"
  medicine_details ||--o{ medicine_registration_details : "org_id, medicine_id"
  organizations ||--o{ medicine_regulatory_classes : "org_id"
  organizations ||--o{ medicine_storage_conditions : "org_id"
  medicine_details ||--o| medicine_storage_conditions : "org_id, medicine_id"
  organizations ||--o{ price_list_items : "org_id"
  price_lists ||--o{ price_list_items : "org_id, list_id"
  product_units ||--o{ price_list_items : "org_id, unit_id"
  organizations ||--o{ price_lists : "org_id"
  organizations ||--o{ product_active_ingredients : "org_id"
  active_ingredients ||--o{ product_active_ingredients : "org_id, ingredient_id"
  medicine_details ||--o{ product_active_ingredients : "org_id, medicine_id"
  organizations ||--o{ product_attributes : "org_id"
  products ||--o{ product_attributes : "org_id, product_id"
  organizations ||--o{ product_barcodes : "org_id"
  product_units ||--o{ product_barcodes : "org_id, unit_id"
  organizations ||--o{ product_categories : "org_id"
  organizations ||--o{ product_images : "org_id"
  products ||--o{ product_images : "org_id, product_id"
  organizations ||--o{ product_units : "org_id"
  products ||--o{ product_units : "org_id, product_id"
  product_categories ||--o{ products : "org_id, category_id"
  organizations ||--o{ products : "org_id"
  medicine_regulatory_classes ||--o| restricted_sale_rules : "org_id, class_id"
  organizations ||--o{ restricted_sale_rules : "org_id"
```

## 04-purchasing

```mermaid
erDiagram
  suppliers {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    text code
    text name
  }
  supplier_contacts {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid supplier_id FK
    text channel
    text contact_value
  }
  supplier_products {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid supplier_id FK
    uuid unit_id FK
    numeric cost
  }
  purchase_orders {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    text number
    uuid warehouse_id FK
    uuid supplier_id FK
    text status
    text currency
    numeric total
  }
  purchase_order_items {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid purchase_id FK
    uuid unit_id FK
    uuid product_id FK
    numeric quantity
    numeric unit_price
    numeric factor
  }
  goods_receipts {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    text number
    uuid purchase_id FK
    uuid warehouse_id FK
  }
  goods_receipt_items {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid receipt_id FK
    uuid purchase_id FK
    uuid line_id FK
    uuid warehouse_id FK
    uuid product_id FK
    uuid batch_id FK
    numeric quantity
    numeric cost
  }
  purchase_requests {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid warehouse_id FK
    uuid unit_id FK
    numeric quantity
    uuid employee_id FK
    text reason
  }
  purchase_decisions {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid request_id FK
    uuid employee_id FK
    uuid purchase_id FK
    text reason
  }
  supplier_credits {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid invoice_id FK
    uuid returned_id FK
    numeric amount
    text reference
    uuid employee_id FK
  }
  supplier_payments {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid invoice_id FK
    uuid employee_id FK
    numeric amount
    text reference
  }
  supplier_invoices {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    date due_on
    numeric tax
    uuid supplier_id FK
    text number
    uuid purchase_id FK
    numeric total
    text currency
  }
  supplier_returns {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid supplier_id FK
    uuid warehouse_id FK
    text number
    text status
  }
  supplier_return_items {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid claim_id FK
    uuid received_id FK
    numeric quantity
  }
  inventory_batches ||--o{ goods_receipt_items : "org_id, batch_id, product_id"
  organizations ||--o{ goods_receipt_items : "org_id"
  purchase_order_items ||--o{ goods_receipt_items : "org_id, line_id, purchase_id, product_id"
  products ||--o{ goods_receipt_items : "org_id, product_id"
  purchase_orders ||--o{ goods_receipt_items : "org_id, purchase_id"
  goods_receipts ||--o{ goods_receipt_items : "org_id, receipt_id, purchase_id, warehouse_id"
  warehouses ||--o{ goods_receipt_items : "org_id, warehouse_id"
  organizations ||--o{ goods_receipts : "org_id"
  purchase_orders ||--o{ goods_receipts : "org_id, purchase_id, warehouse_id"
  warehouses ||--o{ goods_receipts : "org_id, warehouse_id"
  employees ||--o{ purchase_decisions : "org_id, employee_id"
  organizations ||--o{ purchase_decisions : "org_id"
  purchase_orders |o--o{ purchase_decisions : "org_id, purchase_id"
  purchase_requests ||--o| purchase_decisions : "org_id, request_id"
  organizations ||--o{ purchase_order_items : "org_id"
  products ||--o{ purchase_order_items : "org_id, product_id"
  purchase_orders ||--o{ purchase_order_items : "org_id, purchase_id"
  product_units ||--o{ purchase_order_items : "org_id, unit_id, product_id"
  organizations ||--o{ purchase_orders : "org_id"
  suppliers ||--o{ purchase_orders : "org_id, supplier_id"
  warehouses ||--o{ purchase_orders : "org_id, warehouse_id"
  employees ||--o{ purchase_requests : "org_id, employee_id"
  organizations ||--o{ purchase_requests : "org_id"
  product_units ||--o{ purchase_requests : "org_id, unit_id"
  warehouses ||--o{ purchase_requests : "org_id, warehouse_id"
  organizations ||--o{ supplier_contacts : "org_id"
  suppliers ||--o{ supplier_contacts : "org_id, supplier_id"
  employees ||--o{ supplier_credits : "org_id, employee_id"
  organizations ||--o{ supplier_credits : "org_id"
  supplier_invoices ||--o{ supplier_credits : "org_id, invoice_id"
  supplier_return_items ||--o| supplier_credits : "org_id, returned_id"
  organizations ||--o{ supplier_invoices : "org_id"
  purchase_orders ||--o{ supplier_invoices : "org_id, purchase_id"
  suppliers ||--o{ supplier_invoices : "org_id, supplier_id"
  employees ||--o{ supplier_payments : "org_id, employee_id"
  organizations ||--o{ supplier_payments : "org_id"
  supplier_invoices ||--o{ supplier_payments : "org_id, invoice_id"
  organizations ||--o{ supplier_products : "org_id"
  suppliers ||--o{ supplier_products : "org_id, supplier_id"
  product_units ||--o{ supplier_products : "org_id, unit_id"
  supplier_returns ||--o{ supplier_return_items : "org_id, claim_id"
  organizations ||--o{ supplier_return_items : "org_id"
  goods_receipt_items ||--o{ supplier_return_items : "org_id, received_id"
  organizations ||--o{ supplier_returns : "org_id"
  suppliers ||--o{ supplier_returns : "org_id, supplier_id"
  warehouses ||--o{ supplier_returns : "org_id, warehouse_id"
  organizations ||--o{ suppliers : "org_id"
```

## 05-inventory

```mermaid
erDiagram
  inventory_batches {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid product_id FK
    text lot
    date expires_on
    numeric cost
    boolean recalled
  }
  inventory_balances {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid warehouse_id FK
    uuid batch_id FK
    numeric on_hand
    numeric reserved
  }
  inventory_transactions {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    text request_key
    text kind
    uuid actor_id FK
  }
  stock_requests {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid warehouse_id FK
    uuid product_id FK
    numeric quantity
    uuid employee_id FK
    text reason
  }
  stock_decisions {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid request_id FK
    uuid employee_id FK
    uuid transfer_id FK
    text reason
  }
  transfer_losses {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid allocation_id FK
    numeric quantity
    uuid employee_id FK
    text reason
  }
  transfer_receipts {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid allocation_id FK
    numeric quantity
    uuid employee_id FK
  }
  transfer_cancellations {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid transfer_id FK
    text reason
    uuid employee_id FK
  }
  inventory_movements {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid arrival_id FK
    uuid event_id FK
    uuid warehouse_id FK
    uuid batch_id FK
    numeric quantity
    uuid received_id FK
    uuid allocation_id FK
    uuid transfer_id FK
    uuid adjustment_id FK
    uuid vendor_id FK
    uuid returned_id FK
    uuid reservation_id FK
    numeric delta
    numeric held
    text action
  }
  stock_reservations {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid warehouse_id FK
    uuid batch_id FK
    numeric quantity
    timestamp expires_at
  }
  stock_transfers {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    text number
    uuid source_id FK
    uuid destination_id FK
  }
  stock_transfer_items {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid transfer_id FK
    uuid product_id FK
    numeric quantity
  }
  stock_transfer_batch_allocations {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid item_id FK
    uuid product_id FK
    uuid batch_id FK
    numeric quantity
  }
  stock_counts {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid warehouse_id FK
    text number
    text status
  }
  stock_count_items {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid count_id FK
    uuid batch_id FK
    numeric counted
    numeric expected
  }
  stock_adjustments {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid approved_by_id FK
    uuid warehouse_id FK
    text number
    text reason
    uuid count_id FK
  }
  stock_adjustment_items {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid adjustment_id FK
    uuid batch_id FK
    numeric difference
  }
  reorder_rules {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid warehouse_id FK
    uuid product_id FK
    numeric minimum
    numeric target
  }
  inventory_batches ||--o{ inventory_balances : "org_id, batch_id"
  organizations ||--o{ inventory_balances : "org_id"
  warehouses ||--o{ inventory_balances : "org_id, warehouse_id"
  organizations ||--o{ inventory_batches : "org_id"
  products ||--o{ inventory_batches : "org_id, product_id"
  stock_adjustment_items |o--o{ inventory_movements : "org_id, adjustment_id"
  sale_item_batch_allocations |o--o{ inventory_movements : "org_id, allocation_id"
  transfer_receipts |o--o{ inventory_movements : "org_id, arrival_id"
  inventory_batches ||--o{ inventory_movements : "org_id, batch_id"
  inventory_transactions ||--o| inventory_movements : "org_id, event_id"
  organizations ||--o{ inventory_movements : "org_id"
  goods_receipt_items |o--o{ inventory_movements : "org_id, received_id"
  stock_reservations |o--o{ inventory_movements : "org_id, reservation_id"
  sales_return_items |o--o{ inventory_movements : "org_id, returned_id"
  stock_transfer_batch_allocations |o--o{ inventory_movements : "org_id, transfer_id"
  supplier_return_items |o--o{ inventory_movements : "org_id, vendor_id"
  warehouses ||--o{ inventory_movements : "org_id, warehouse_id"
  users |o--o{ inventory_transactions : "org_id, actor_id"
  organizations ||--o{ inventory_transactions : "org_id"
  organizations ||--o{ reorder_rules : "org_id"
  products ||--o{ reorder_rules : "org_id, product_id"
  warehouses ||--o{ reorder_rules : "org_id, warehouse_id"
  stock_adjustments ||--o{ stock_adjustment_items : "org_id, adjustment_id"
  inventory_batches ||--o{ stock_adjustment_items : "org_id, batch_id"
  organizations ||--o{ stock_adjustment_items : "org_id"
  employees |o--o{ stock_adjustments : "org_id, approved_by_id"
  stock_counts |o--o| stock_adjustments : "org_id, count_id"
  organizations ||--o{ stock_adjustments : "org_id"
  warehouses ||--o{ stock_adjustments : "org_id, warehouse_id"
  inventory_batches ||--o{ stock_count_items : "org_id, batch_id"
  stock_counts ||--o{ stock_count_items : "org_id, count_id"
  organizations ||--o{ stock_count_items : "org_id"
  organizations ||--o{ stock_counts : "org_id"
  warehouses ||--o{ stock_counts : "org_id, warehouse_id"
  employees ||--o{ stock_decisions : "org_id, employee_id"
  organizations ||--o{ stock_decisions : "org_id"
  stock_requests ||--o| stock_decisions : "org_id, request_id"
  stock_transfers |o--o{ stock_decisions : "org_id, transfer_id"
  employees ||--o{ stock_requests : "org_id, employee_id"
  organizations ||--o{ stock_requests : "org_id"
  products ||--o{ stock_requests : "org_id, product_id"
  warehouses ||--o{ stock_requests : "org_id, warehouse_id"
  inventory_batches ||--o{ stock_reservations : "org_id, batch_id"
  organizations ||--o{ stock_reservations : "org_id"
  warehouses ||--o{ stock_reservations : "org_id, warehouse_id"
  inventory_batches ||--o{ stock_transfer_batch_allocations : "org_id, batch_id, product_id"
  organizations ||--o{ stock_transfer_batch_allocations : "org_id"
  stock_transfer_items ||--o{ stock_transfer_batch_allocations : "org_id, item_id, product_id"
  products ||--o{ stock_transfer_batch_allocations : "org_id, product_id"
  organizations ||--o{ stock_transfer_items : "org_id"
  products ||--o{ stock_transfer_items : "org_id, product_id"
  stock_transfers ||--o{ stock_transfer_items : "org_id, transfer_id"
  warehouses ||--o{ stock_transfers : "org_id, destination_id"
  organizations ||--o{ stock_transfers : "org_id"
  warehouses ||--o{ stock_transfers : "org_id, source_id"
  employees ||--o{ transfer_cancellations : "org_id, employee_id"
  organizations ||--o{ transfer_cancellations : "org_id"
  stock_transfers ||--o| transfer_cancellations : "org_id, transfer_id"
  stock_transfer_batch_allocations ||--o{ transfer_losses : "org_id, allocation_id"
  employees ||--o{ transfer_losses : "org_id, employee_id"
  organizations ||--o{ transfer_losses : "org_id"
  stock_transfer_batch_allocations ||--o{ transfer_receipts : "org_id, allocation_id"
  employees ||--o{ transfer_receipts : "org_id, employee_id"
  organizations ||--o{ transfer_receipts : "org_id"
```

## 06-sales

```mermaid
erDiagram
  sales {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    timestamp posted_at
    text number
    uuid branch_id FK
    uuid warehouse_id FK
    uuid customer_id FK
    uuid wholesale_id FK
    text status
    text currency
    numeric total
  }
  sale_items {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid sale_id FK
    uuid unit_id FK
    uuid product_id FK
    numeric quantity
    numeric factor
    numeric unit_price
    numeric discount
  }
  sale_item_batch_allocations {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid item_id FK
    uuid product_id FK
    uuid batch_id FK
    numeric quantity
  }
  quarantine_items {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid returned_id FK
    uuid adjustment_id FK
    numeric cost
  }
  quarantine_disposals {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid item_id FK
    uuid employee_id FK
    text reason
  }
  sales_returns {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    text reason
    uuid sale_id FK
    text number
    numeric total
  }
  sales_return_items {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid return_id FK
    uuid allocation_id FK
    numeric quantity
    numeric amount
  }
  discounts {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid item_id FK
    uuid promotion_id FK
    text reason
    numeric amount
  }
  promotions {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    text code
    timestamp starts_at
    timestamp ends_at
  }
  deliveries {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid item_id FK
    numeric quantity
    uuid employee_id FK
    text reference
  }
  wholesale_orders {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid customer_id FK
    uuid branch_id FK
    text number
    text status
    numeric total
    text currency
  }
  wholesale_order_items {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid order_id FK
    uuid unit_id FK
    numeric quantity
    numeric unit_price
  }
  wholesale_order_allocations {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid item_id FK
    uuid reservation_id FK
  }
  customer_groups {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    text name
  }
  customer_price_lists {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid customer_id FK
    uuid list_id FK
  }
  customer_credit_limits {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid customer_id FK
    numeric amount
    text currency
  }
  customers {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    bigint credit_days
    text code
    text name
    uuid group_id FK
    timestamp archived_at
  }
  customer_addresses {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid customer_id FK
    text address
  }
  customer_contacts {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid customer_id FK
    text channel
    text contact_value
  }
  customer_memberships {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid customer_id FK
    text number
  }
  customers ||--o{ customer_addresses : "org_id, customer_id"
  organizations ||--o{ customer_addresses : "org_id"
  customers ||--o{ customer_contacts : "org_id, customer_id"
  organizations ||--o{ customer_contacts : "org_id"
  customers ||--o| customer_credit_limits : "org_id, customer_id"
  organizations ||--o{ customer_credit_limits : "org_id"
  organizations ||--o{ customer_groups : "org_id"
  customers ||--o| customer_memberships : "org_id, customer_id"
  organizations ||--o{ customer_memberships : "org_id"
  customers ||--o{ customer_price_lists : "org_id, customer_id"
  organizations ||--o{ customer_price_lists : "org_id"
  price_lists ||--o{ customer_price_lists : "org_id, list_id"
  organizations ||--o{ customers : "org_id"
  customer_groups |o--o{ customers : "org_id, group_id"
  employees ||--o{ deliveries : "org_id, employee_id"
  organizations ||--o{ deliveries : "org_id"
  sale_items ||--o{ deliveries : "org_id, item_id"
  organizations ||--o{ discounts : "org_id"
  sale_items ||--o{ discounts : "org_id, item_id"
  promotions |o--o{ discounts : "org_id, promotion_id"
  organizations ||--o{ promotions : "org_id"
  employees ||--o{ quarantine_disposals : "org_id, employee_id"
  organizations ||--o{ quarantine_disposals : "org_id"
  quarantine_items ||--o| quarantine_disposals : "org_id, item_id"
  stock_adjustment_items ||--o| quarantine_items : "org_id, adjustment_id"
  organizations ||--o{ quarantine_items : "org_id"
  sales_return_items ||--o| quarantine_items : "org_id, returned_id"
  inventory_batches ||--o{ sale_item_batch_allocations : "org_id, batch_id, product_id"
  organizations ||--o{ sale_item_batch_allocations : "org_id"
  sale_items ||--o{ sale_item_batch_allocations : "org_id, item_id, product_id"
  products ||--o{ sale_item_batch_allocations : "org_id, product_id"
  organizations ||--o{ sale_items : "org_id"
  products ||--o{ sale_items : "org_id, product_id"
  sales ||--o{ sale_items : "org_id, sale_id"
  product_units ||--o{ sale_items : "org_id, unit_id, product_id"
  branches ||--o{ sales : "org_id, branch_id"
  customers |o--o{ sales : "org_id, customer_id"
  organizations ||--o{ sales : "org_id"
  warehouses ||--o{ sales : "org_id, warehouse_id, branch_id"
  wholesale_orders |o--o{ sales : "org_id, wholesale_id"
  sale_item_batch_allocations ||--o{ sales_return_items : "org_id, allocation_id"
  organizations ||--o{ sales_return_items : "org_id"
  sales_returns ||--o{ sales_return_items : "org_id, return_id"
  organizations ||--o{ sales_returns : "org_id"
  sales ||--o{ sales_returns : "org_id, sale_id"
  organizations ||--o{ wholesale_order_allocations : "org_id"
  wholesale_order_items ||--o{ wholesale_order_allocations : "org_id, item_id"
  stock_reservations ||--o| wholesale_order_allocations : "org_id, reservation_id"
  organizations ||--o{ wholesale_order_items : "org_id"
  wholesale_orders ||--o{ wholesale_order_items : "org_id, order_id"
  product_units ||--o{ wholesale_order_items : "org_id, unit_id"
  branches ||--o{ wholesale_orders : "org_id, branch_id"
  customers ||--o{ wholesale_orders : "org_id, customer_id"
  organizations ||--o{ wholesale_orders : "org_id"
```

## 07-finance

```mermaid
erDiagram
  payment_methods {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    text code
  }
  payments {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    text request_key
    uuid branch_id FK
    uuid method_id FK
    numeric amount
    text currency
  }
  payment_allocations {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid payment_id FK
    uuid sale_id FK
    numeric amount
  }
  refunds {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    text request_key
    uuid payment_id FK
    uuid return_id FK
    numeric amount
  }
  operating_entries {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid branch_id FK
    uuid employee_id FK
    text kind
    text category
    numeric amount
    text reason
  }
  cash_registers {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid branch_id FK
    text code
  }
  cash_sessions {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid register_id FK
    uuid employee_id FK
    numeric opening
    timestamp closed_at
    numeric expected
    numeric counted
    numeric difference
    text reason
  }
  cash_movements {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid session_id FK
    numeric amount
    uuid payment_id FK
    text reason
  }
  invoices {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    text number
    uuid sale_id FK
    numeric total
    text currency
    date due_on
  }
  invoice_items {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid invoice_id FK
    uuid item_id FK
    text description
    text unit
    numeric quantity
    numeric unit_price
    numeric discount
    numeric tax_rate
    numeric tax
  }
  receipts {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    text number
    uuid payment_id FK
  }
  tax_documents {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    text number
    uuid invoice_id FK
    numeric tax
  }
  credit_notes {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    text number
    uuid invoice_id FK
    uuid return_id FK
    numeric amount
    numeric tax
  }
  document_sequences {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid branch_id FK
    text series
    bigint next_number
  }
  organizations ||--o{ cash_movements : "org_id"
  payments |o--o{ cash_movements : "org_id, payment_id"
  cash_sessions ||--o{ cash_movements : "org_id, session_id"
  branches ||--o{ cash_registers : "org_id, branch_id"
  organizations ||--o{ cash_registers : "org_id"
  employees ||--o{ cash_sessions : "org_id, employee_id"
  organizations ||--o{ cash_sessions : "org_id"
  cash_registers ||--o{ cash_sessions : "org_id, register_id"
  organizations ||--o{ credit_notes : "org_id"
  invoices ||--o{ credit_notes : "org_id, invoice_id"
  sales_returns ||--o{ credit_notes : "org_id, return_id"
  branches ||--o{ document_sequences : "org_id, branch_id"
  organizations ||--o{ document_sequences : "org_id"
  organizations ||--o{ invoice_items : "org_id"
  invoices ||--o{ invoice_items : "org_id, invoice_id"
  sale_items |o--o| invoice_items : "org_id, item_id"
  organizations ||--o{ invoices : "org_id"
  sales ||--o{ invoices : "org_id, sale_id"
  branches ||--o{ operating_entries : "org_id, branch_id"
  employees ||--o{ operating_entries : "org_id, employee_id"
  organizations ||--o{ operating_entries : "org_id"
  organizations ||--o{ payment_allocations : "org_id"
  payments ||--o{ payment_allocations : "org_id, payment_id"
  sales ||--o{ payment_allocations : "org_id, sale_id"
  organizations ||--o{ payment_methods : "org_id"
  branches ||--o{ payments : "org_id, branch_id"
  organizations ||--o{ payments : "org_id"
  payment_methods ||--o{ payments : "org_id, method_id"
  organizations ||--o{ receipts : "org_id"
  payments ||--o| receipts : "org_id, payment_id"
  organizations ||--o{ refunds : "org_id"
  payments ||--o{ refunds : "org_id, payment_id"
  sales_returns ||--o{ refunds : "org_id, return_id"
  organizations ||--o{ tax_documents : "org_id"
  invoices ||--o{ tax_documents : "org_id, invoice_id"
```

## 08-safety

```mermaid
erDiagram
  product_recalls {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid product_id FK
    text reference
    text reason
  }
  product_recall_batches {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid recall_id FK
    uuid batch_id FK
    uuid product_id FK
  }
  pharmacist_approvals {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid item_id FK
    uuid employee_id FK
  }
  prescription_references {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid item_id FK
    text external_ref
  }
  employees ||--o{ pharmacist_approvals : "org_id, employee_id"
  organizations ||--o{ pharmacist_approvals : "org_id"
  sale_items ||--o| pharmacist_approvals : "org_id, item_id"
  organizations ||--o{ prescription_references : "org_id"
  sale_items ||--o| prescription_references : "org_id, item_id"
  inventory_batches ||--o{ product_recall_batches : "org_id, batch_id, product_id"
  organizations ||--o{ product_recall_batches : "org_id"
  products ||--o{ product_recall_batches : "org_id, product_id"
  product_recalls ||--o{ product_recall_batches : "org_id, recall_id, product_id"
  organizations ||--o{ product_recalls : "org_id"
  products ||--o{ product_recalls : "org_id, product_id"
```

## 09-operations

```mermaid
erDiagram
  notifications {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid user_id FK
    text body
    timestamp read_at
  }
  notification_preferences {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    uuid user_id FK
    text channel
    boolean enabled
  }
  system_settings {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    text setting_key
    jsonb settings
  }
  background_jobs {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    text kind
    text status
    text request_key
    jsonb payload
  }
  schema_migrations {
    uuid id PK
    timestamp created_at
    uuid org_id FK
    text version
    text checksum
  }
  organizations ||--o{ background_jobs : "org_id"
  organizations ||--o{ notification_preferences : "org_id"
  users ||--o{ notification_preferences : "org_id, user_id"
  organizations ||--o{ notifications : "org_id"
  users ||--o{ notifications : "org_id, user_id"
  organizations ||--o{ schema_migrations : "org_id"
  organizations ||--o{ system_settings : "org_id"
```

