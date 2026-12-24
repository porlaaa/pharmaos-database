# Target dictionary · local PostgreSQL

All IDs identify records. org_id scopes every tenant FK. Money is THB. Quantities are base units in the ledger and selling units on order lines. All timestamps are instants. Constraints, indexes and triggers below are the enforced rules.

## organizations

Organization · Tenant — organizations

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| code | text | no | — |
| name | text | no | — |

```sql
organizations_code_check  CHECK ((btrim(code) <> ''::text))
organizations_code_key  UNIQUE (code)
organizations_name_check  CHECK ((btrim(name) <> ''::text))
organizations_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX organizations_code_key ON pharma.organizations USING btree (code)
CREATE UNIQUE INDEX organizations_pkey ON pharma.organizations USING btree (id)
```

## branches

Organization · Store — branches

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| code | text | no | — |
| name | text | no | — |

```sql
branches_code_check  CHECK ((btrim(code) <> ''::text))
branches_name_check  CHECK ((btrim(name) <> ''::text))
branches_org_id_code_key  UNIQUE (org_id, code)
branches_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
branches_org_id_id_key  UNIQUE (org_id, id)
branches_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX branches_org_id_code_key ON pharma.branches USING btree (org_id, code)
CREATE UNIQUE INDEX branches_org_id_id_key ON pharma.branches USING btree (org_id, id)
CREATE UNIQUE INDEX branches_pkey ON pharma.branches USING btree (id)
```

## warehouses

Organization · Depot — warehouses

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| branch_id | uuid | yes | — |
| code | text | no | — |
| central | boolean | no | false |

```sql
warehouses_check  CHECK ((central = (branch_id IS NULL)))
warehouses_code_check  CHECK ((btrim(code) <> ''::text))
warehouses_org_id_branch_id_fkey  FOREIGN KEY (org_id, branch_id) REFERENCES branches(org_id, id) ON DELETE RESTRICT
warehouses_org_id_code_key  UNIQUE (org_id, code)
warehouses_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
warehouses_org_id_id_branch_id_key  UNIQUE (org_id, id, branch_id)
warehouses_org_id_id_key  UNIQUE (org_id, id)
warehouses_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX central_depot ON pharma.warehouses USING btree (org_id) WHERE central
CREATE INDEX warehouses_org_id_branch_id_idx ON pharma.warehouses USING btree (org_id, branch_id)
CREATE UNIQUE INDEX warehouses_org_id_code_key ON pharma.warehouses USING btree (org_id, code)
CREATE UNIQUE INDEX warehouses_org_id_id_branch_id_key ON pharma.warehouses USING btree (org_id, id, branch_id)
CREATE UNIQUE INDEX warehouses_org_id_id_key ON pharma.warehouses USING btree (org_id, id)
CREATE UNIQUE INDEX warehouses_pkey ON pharma.warehouses USING btree (id)
```

## warehouse_locations

Organization · Bin — warehouse locations

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| warehouse_id | uuid | no | — |
| code | text | no | — |

```sql
warehouse_locations_code_check  CHECK ((btrim(code) <> ''::text))
warehouse_locations_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
warehouse_locations_org_id_id_key  UNIQUE (org_id, id)
warehouse_locations_org_id_warehouse_id_code_key  UNIQUE (org_id, warehouse_id, code)
warehouse_locations_org_id_warehouse_id_fkey  FOREIGN KEY (org_id, warehouse_id) REFERENCES warehouses(org_id, id) ON DELETE RESTRICT
warehouse_locations_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX warehouse_locations_org_id_id_key ON pharma.warehouse_locations USING btree (org_id, id)
CREATE UNIQUE INDEX warehouse_locations_org_id_warehouse_id_code_key ON pharma.warehouse_locations USING btree (org_id, warehouse_id, code)
CREATE UNIQUE INDEX warehouse_locations_pkey ON pharma.warehouse_locations USING btree (id)
```

## branch_settings

Organization · Configuration — branch settings

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| branch_id | uuid | no | — |
| settings | jsonb | no | '{}'::jsonb |

```sql
branch_settings_org_id_branch_id_fkey  FOREIGN KEY (org_id, branch_id) REFERENCES branches(org_id, id) ON DELETE RESTRICT
branch_settings_org_id_branch_id_key  UNIQUE (org_id, branch_id)
branch_settings_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
branch_settings_org_id_id_key  UNIQUE (org_id, id)
branch_settings_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX branch_settings_org_id_branch_id_key ON pharma.branch_settings USING btree (org_id, branch_id)
CREATE UNIQUE INDEX branch_settings_org_id_id_key ON pharma.branch_settings USING btree (org_id, id)
CREATE UNIQUE INDEX branch_settings_pkey ON pharma.branch_settings USING btree (id)
```

## users

Access · Login — users

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| subject | text | no | — |
| archived_at | timestamp with time zone | yes | — |

```sql
users_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
users_org_id_id_key  UNIQUE (org_id, id)
users_org_id_subject_key  UNIQUE (org_id, subject)
users_pkey  PRIMARY KEY (id)
users_subject_check  CHECK ((btrim(subject) <> ''::text))
CREATE UNIQUE INDEX users_org_id_id_key ON pharma.users USING btree (org_id, id)
CREATE UNIQUE INDEX users_org_id_subject_key ON pharma.users USING btree (org_id, subject)
CREATE UNIQUE INDEX users_pkey ON pharma.users USING btree (id)
```

## employees

Access · Staff — employees

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| user_id | uuid | no | — |
| staff_no | text | no | — |
| name | text | no | — |
| pharmacist | boolean | no | false |
| license_ref | text | yes | — |
| archived_at | timestamp with time zone | yes | — |

```sql
employees_license_ref_check  CHECK ((btrim(license_ref) <> ''::text))
employees_name_check  CHECK ((btrim(name) <> ''::text))
employees_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
employees_org_id_id_key  UNIQUE (org_id, id)
employees_org_id_staff_no_key  UNIQUE (org_id, staff_no)
employees_org_id_user_id_fkey  FOREIGN KEY (org_id, user_id) REFERENCES users(org_id, id) ON DELETE RESTRICT
employees_org_id_user_id_key  UNIQUE (org_id, user_id)
employees_pkey  PRIMARY KEY (id)
employees_staff_no_check  CHECK ((btrim(staff_no) <> ''::text))
CREATE UNIQUE INDEX employees_org_id_id_key ON pharma.employees USING btree (org_id, id)
CREATE UNIQUE INDEX employees_org_id_staff_no_key ON pharma.employees USING btree (org_id, staff_no)
CREATE UNIQUE INDEX employees_org_id_user_id_key ON pharma.employees USING btree (org_id, user_id)
CREATE UNIQUE INDEX employees_pkey ON pharma.employees USING btree (id)
```

## roles

Access · Role — roles

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| code | text | no | — |

```sql
roles_code_check  CHECK ((btrim(code) <> ''::text))
roles_org_id_code_key  UNIQUE (org_id, code)
roles_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
roles_org_id_id_key  UNIQUE (org_id, id)
roles_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX roles_org_id_code_key ON pharma.roles USING btree (org_id, code)
CREATE UNIQUE INDEX roles_org_id_id_key ON pharma.roles USING btree (org_id, id)
CREATE UNIQUE INDEX roles_pkey ON pharma.roles USING btree (id)
```

## permissions

Access · Capability — permissions

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| code | text | no | — |

```sql
permissions_code_check  CHECK ((btrim(code) <> ''::text))
permissions_org_id_code_key  UNIQUE (org_id, code)
permissions_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
permissions_org_id_id_key  UNIQUE (org_id, id)
permissions_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX permissions_org_id_code_key ON pharma.permissions USING btree (org_id, code)
CREATE UNIQUE INDEX permissions_org_id_id_key ON pharma.permissions USING btree (org_id, id)
CREATE UNIQUE INDEX permissions_pkey ON pharma.permissions USING btree (id)
```

## user_roles

Access · Membership — user roles

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| user_id | uuid | no | — |
| role_id | uuid | no | — |

```sql
user_roles_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
user_roles_org_id_id_key  UNIQUE (org_id, id)
user_roles_org_id_role_id_fkey  FOREIGN KEY (org_id, role_id) REFERENCES roles(org_id, id) ON DELETE RESTRICT
user_roles_org_id_user_id_fkey  FOREIGN KEY (org_id, user_id) REFERENCES users(org_id, id) ON DELETE RESTRICT
user_roles_org_id_user_id_role_id_key  UNIQUE (org_id, user_id, role_id)
user_roles_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX user_roles_org_id_id_key ON pharma.user_roles USING btree (org_id, id)
CREATE INDEX user_roles_org_id_role_id_idx ON pharma.user_roles USING btree (org_id, role_id)
CREATE UNIQUE INDEX user_roles_org_id_user_id_role_id_key ON pharma.user_roles USING btree (org_id, user_id, role_id)
CREATE UNIQUE INDEX user_roles_pkey ON pharma.user_roles USING btree (id)
CREATE TRIGGER audit AFTER INSERT OR UPDATE ON pharma.user_roles FOR EACH ROW EXECUTE FUNCTION log_change()
```

## role_permissions

Access · Entitlement — role permissions

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| role_id | uuid | no | — |
| permission_id | uuid | no | — |

```sql
role_permissions_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
role_permissions_org_id_id_key  UNIQUE (org_id, id)
role_permissions_org_id_permission_id_fkey  FOREIGN KEY (org_id, permission_id) REFERENCES permissions(org_id, id) ON DELETE RESTRICT
role_permissions_org_id_role_id_fkey  FOREIGN KEY (org_id, role_id) REFERENCES roles(org_id, id) ON DELETE RESTRICT
role_permissions_org_id_role_id_permission_id_key  UNIQUE (org_id, role_id, permission_id)
role_permissions_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX role_permissions_org_id_id_key ON pharma.role_permissions USING btree (org_id, id)
CREATE INDEX role_permissions_org_id_permission_id_idx ON pharma.role_permissions USING btree (org_id, permission_id)
CREATE UNIQUE INDEX role_permissions_org_id_role_id_permission_id_key ON pharma.role_permissions USING btree (org_id, role_id, permission_id)
CREATE UNIQUE INDEX role_permissions_pkey ON pharma.role_permissions USING btree (id)
```

## employee_branch_assignments

Access · Posting — employee branch assignments

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| employee_id | uuid | no | — |
| branch_id | uuid | no | — |

```sql
employee_branch_assignments_org_id_branch_id_fkey  FOREIGN KEY (org_id, branch_id) REFERENCES branches(org_id, id) ON DELETE RESTRICT
employee_branch_assignments_org_id_employee_id_branch_id_key  UNIQUE (org_id, employee_id, branch_id)
employee_branch_assignments_org_id_employee_id_fkey  FOREIGN KEY (org_id, employee_id) REFERENCES employees(org_id, id) ON DELETE RESTRICT
employee_branch_assignments_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
employee_branch_assignments_org_id_id_key  UNIQUE (org_id, id)
employee_branch_assignments_pkey  PRIMARY KEY (id)
CREATE INDEX employee_branch_assignments_org_id_branch_id_idx ON pharma.employee_branch_assignments USING btree (org_id, branch_id)
CREATE UNIQUE INDEX employee_branch_assignments_org_id_employee_id_branch_id_key ON pharma.employee_branch_assignments USING btree (org_id, employee_id, branch_id)
CREATE UNIQUE INDEX employee_branch_assignments_org_id_id_key ON pharma.employee_branch_assignments USING btree (org_id, id)
CREATE UNIQUE INDEX employee_branch_assignments_pkey ON pharma.employee_branch_assignments USING btree (id)
```

## user_sessions

Access · Session — user sessions

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| user_id | uuid | no | — |
| token_digest | text | no | — |
| expires_at | timestamp with time zone | no | — |
| revoked_at | timestamp with time zone | yes | — |

```sql
user_sessions_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
user_sessions_org_id_id_key  UNIQUE (org_id, id)
user_sessions_org_id_token_digest_key  UNIQUE (org_id, token_digest)
user_sessions_org_id_user_id_fkey  FOREIGN KEY (org_id, user_id) REFERENCES users(org_id, id) ON DELETE RESTRICT
user_sessions_pkey  PRIMARY KEY (id)
user_sessions_token_digest_check  CHECK ((btrim(token_digest) <> ''::text))
CREATE UNIQUE INDEX user_sessions_org_id_id_key ON pharma.user_sessions USING btree (org_id, id)
CREATE UNIQUE INDEX user_sessions_org_id_token_digest_key ON pharma.user_sessions USING btree (org_id, token_digest)
CREATE INDEX user_sessions_org_id_user_id_idx ON pharma.user_sessions USING btree (org_id, user_id)
CREATE UNIQUE INDEX user_sessions_pkey ON pharma.user_sessions USING btree (id)
```

## audit_logs

Access · History — audit logs

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| actor_id | uuid | yes | — |
| action | text | no | — |
| entity | text | no | — |
| entity_id | uuid | no | — |
| details | jsonb | no | '{}'::jsonb |

```sql
audit_logs_action_check  CHECK ((btrim(action) <> ''::text))
audit_logs_entity_check  CHECK ((btrim(entity) <> ''::text))
audit_logs_org_id_actor_id_fkey  FOREIGN KEY (org_id, actor_id) REFERENCES users(org_id, id) ON DELETE RESTRICT
audit_logs_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
audit_logs_org_id_id_key  UNIQUE (org_id, id)
audit_logs_pkey  PRIMARY KEY (id)
CREATE INDEX audit_logs_org_id_actor_id_idx ON pharma.audit_logs USING btree (org_id, actor_id)
CREATE UNIQUE INDEX audit_logs_org_id_id_key ON pharma.audit_logs USING btree (org_id, id)
CREATE UNIQUE INDEX audit_logs_pkey ON pharma.audit_logs USING btree (id)
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.audit_logs FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## product_categories

Products · Category — product categories

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| name | text | no | — |

```sql
product_categories_name_check  CHECK ((btrim(name) <> ''::text))
product_categories_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
product_categories_org_id_id_key  UNIQUE (org_id, id)
product_categories_org_id_name_key  UNIQUE (org_id, name)
product_categories_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX product_categories_org_id_id_key ON pharma.product_categories USING btree (org_id, id)
CREATE UNIQUE INDEX product_categories_org_id_name_key ON pharma.product_categories USING btree (org_id, name)
CREATE UNIQUE INDEX product_categories_pkey ON pharma.product_categories USING btree (id)
```

## products

Products · Item — products

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| tax_rate | numeric(18,2) | yes | — |
| sku | text | no | — |
| name | text | no | — |
| category_id | uuid | no | — |
| base_unit | text | no | — |
| medicine | boolean | no | false |
| archived_at | timestamp with time zone | yes | — |

```sql
products_base_unit_check  CHECK ((btrim(base_unit) <> ''::text))
products_name_check  CHECK ((btrim(name) <> ''::text))
products_org_id_category_id_fkey  FOREIGN KEY (org_id, category_id) REFERENCES product_categories(org_id, id) ON DELETE RESTRICT
products_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
products_org_id_id_key  UNIQUE (org_id, id)
products_org_id_sku_key  UNIQUE (org_id, sku)
products_pkey  PRIMARY KEY (id)
products_sku_check  CHECK ((btrim(sku) <> ''::text))
products_tax_rate_check  CHECK (((tax_rate >= (0)::numeric) AND (tax_rate <> 'NaN'::numeric)))
products_tax_rate_check1  CHECK ((tax_rate <= (100)::numeric))
CREATE INDEX product_prefix ON pharma.products USING btree (org_id, lower(name) text_pattern_ops)
CREATE INDEX products_org_id_category_id_idx ON pharma.products USING btree (org_id, category_id)
CREATE UNIQUE INDEX products_org_id_id_key ON pharma.products USING btree (org_id, id)
CREATE UNIQUE INDEX products_org_id_sku_key ON pharma.products USING btree (org_id, sku)
CREATE UNIQUE INDEX products_pkey ON pharma.products USING btree (id)
```

## product_units

Products · Packaging — product units

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| product_id | uuid | no | — |
| unit | text | no | — |
| factor | numeric(20,6) | no | — |

```sql
product_units_factor_check  CHECK (((factor > (0)::numeric) AND (factor <> 'NaN'::numeric)))
product_units_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
product_units_org_id_id_key  UNIQUE (org_id, id)
product_units_org_id_id_product_id_key  UNIQUE (org_id, id, product_id)
product_units_org_id_product_id_fkey  FOREIGN KEY (org_id, product_id) REFERENCES products(org_id, id) ON DELETE RESTRICT
product_units_org_id_product_id_unit_key  UNIQUE (org_id, product_id, unit)
product_units_pkey  PRIMARY KEY (id)
product_units_unit_check  CHECK ((btrim(unit) <> ''::text))
CREATE UNIQUE INDEX product_units_org_id_id_key ON pharma.product_units USING btree (org_id, id)
CREATE UNIQUE INDEX product_units_org_id_id_product_id_key ON pharma.product_units USING btree (org_id, id, product_id)
CREATE UNIQUE INDEX product_units_org_id_product_id_unit_key ON pharma.product_units USING btree (org_id, product_id, unit)
CREATE UNIQUE INDEX product_units_pkey ON pharma.product_units USING btree (id)
```

## product_barcodes

Products · Scan — product barcodes

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| unit_id | uuid | no | — |
| barcode | text | no | — |

```sql
product_barcodes_barcode_check  CHECK ((btrim(barcode) <> ''::text))
product_barcodes_org_id_barcode_key  UNIQUE (org_id, barcode)
product_barcodes_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
product_barcodes_org_id_id_key  UNIQUE (org_id, id)
product_barcodes_org_id_unit_id_fkey  FOREIGN KEY (org_id, unit_id) REFERENCES product_units(org_id, id) ON DELETE RESTRICT
product_barcodes_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX product_barcodes_org_id_barcode_key ON pharma.product_barcodes USING btree (org_id, barcode)
CREATE UNIQUE INDEX product_barcodes_org_id_id_key ON pharma.product_barcodes USING btree (org_id, id)
CREATE INDEX product_barcodes_org_id_unit_id_idx ON pharma.product_barcodes USING btree (org_id, unit_id)
CREATE UNIQUE INDEX product_barcodes_pkey ON pharma.product_barcodes USING btree (id)
```

## product_images

Products · Photo — product images

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| product_id | uuid | no | — |
| uri | text | no | — |

```sql
product_images_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
product_images_org_id_id_key  UNIQUE (org_id, id)
product_images_org_id_product_id_fkey  FOREIGN KEY (org_id, product_id) REFERENCES products(org_id, id) ON DELETE RESTRICT
product_images_pkey  PRIMARY KEY (id)
product_images_uri_check  CHECK ((btrim(uri) <> ''::text))
CREATE UNIQUE INDEX product_images_org_id_id_key ON pharma.product_images USING btree (org_id, id)
CREATE INDEX product_images_org_id_product_id_idx ON pharma.product_images USING btree (org_id, product_id)
CREATE UNIQUE INDEX product_images_pkey ON pharma.product_images USING btree (id)
```

## price_lists

Products · Tariff — price lists

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| code | text | no | — |
| currency | text | no | 'THB'::text |

```sql
price_lists_code_check  CHECK ((btrim(code) <> ''::text))
price_lists_currency_check  CHECK ((currency = 'THB'::text))
price_lists_org_id_code_key  UNIQUE (org_id, code)
price_lists_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
price_lists_org_id_id_key  UNIQUE (org_id, id)
price_lists_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX price_lists_org_id_code_key ON pharma.price_lists USING btree (org_id, code)
CREATE UNIQUE INDEX price_lists_org_id_id_key ON pharma.price_lists USING btree (org_id, id)
CREATE UNIQUE INDEX price_lists_pkey ON pharma.price_lists USING btree (id)
```

## price_list_items

Products · Quote — price list items

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| list_id | uuid | no | — |
| unit_id | uuid | no | — |
| price | numeric(18,2) | no | — |
| starts_at | timestamp with time zone | no | — |
| ends_at | timestamp with time zone | yes | — |

```sql
price_list_items_check  CHECK ((ends_at > starts_at))
price_list_items_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
price_list_items_org_id_id_key  UNIQUE (org_id, id)
price_list_items_org_id_list_id_fkey  FOREIGN KEY (org_id, list_id) REFERENCES price_lists(org_id, id) ON DELETE RESTRICT
price_list_items_org_id_list_id_unit_id_starts_at_key  UNIQUE (org_id, list_id, unit_id, starts_at)
price_list_items_org_id_unit_id_fkey  FOREIGN KEY (org_id, unit_id) REFERENCES product_units(org_id, id) ON DELETE RESTRICT
price_list_items_pkey  PRIMARY KEY (id)
price_list_items_price_check  CHECK (((price >= (0)::numeric) AND (price <> 'NaN'::numeric)))
CREATE UNIQUE INDEX price_list_items_org_id_id_key ON pharma.price_list_items USING btree (org_id, id)
CREATE UNIQUE INDEX price_list_items_org_id_list_id_unit_id_starts_at_key ON pharma.price_list_items USING btree (org_id, list_id, unit_id, starts_at)
CREATE INDEX price_list_items_org_id_unit_id_idx ON pharma.price_list_items USING btree (org_id, unit_id)
CREATE UNIQUE INDEX price_list_items_pkey ON pharma.price_list_items USING btree (id)
```

## product_attributes

Products · Specification — product attributes

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| product_id | uuid | no | — |
| attribute | text | no | — |
| value | text | no | — |

```sql
product_attributes_attribute_check  CHECK ((btrim(attribute) <> ''::text))
product_attributes_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
product_attributes_org_id_id_key  UNIQUE (org_id, id)
product_attributes_org_id_product_id_attribute_key  UNIQUE (org_id, product_id, attribute)
product_attributes_org_id_product_id_fkey  FOREIGN KEY (org_id, product_id) REFERENCES products(org_id, id) ON DELETE RESTRICT
product_attributes_pkey  PRIMARY KEY (id)
product_attributes_value_check  CHECK ((btrim(value) <> ''::text))
CREATE UNIQUE INDEX product_attributes_org_id_id_key ON pharma.product_attributes USING btree (org_id, id)
CREATE UNIQUE INDEX product_attributes_org_id_product_id_attribute_key ON pharma.product_attributes USING btree (org_id, product_id, attribute)
CREATE UNIQUE INDEX product_attributes_pkey ON pharma.product_attributes USING btree (id)
```

## medicine_regulatory_classes

Medicine · Classification — medicine regulatory classes

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| code | text | no | — |
| controlled | boolean | no | false |

```sql
medicine_regulatory_classes_code_check  CHECK ((btrim(code) <> ''::text))
medicine_regulatory_classes_org_id_code_key  UNIQUE (org_id, code)
medicine_regulatory_classes_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
medicine_regulatory_classes_org_id_id_key  UNIQUE (org_id, id)
medicine_regulatory_classes_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX medicine_regulatory_classes_org_id_code_key ON pharma.medicine_regulatory_classes USING btree (org_id, code)
CREATE UNIQUE INDEX medicine_regulatory_classes_org_id_id_key ON pharma.medicine_regulatory_classes USING btree (org_id, id)
CREATE UNIQUE INDEX medicine_regulatory_classes_pkey ON pharma.medicine_regulatory_classes USING btree (id)
```

## dosage_forms

Medicine · Form — dosage forms

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| name | text | no | — |

```sql
dosage_forms_name_check  CHECK ((btrim(name) <> ''::text))
dosage_forms_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
dosage_forms_org_id_id_key  UNIQUE (org_id, id)
dosage_forms_org_id_name_key  UNIQUE (org_id, name)
dosage_forms_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX dosage_forms_org_id_id_key ON pharma.dosage_forms USING btree (org_id, id)
CREATE UNIQUE INDEX dosage_forms_org_id_name_key ON pharma.dosage_forms USING btree (org_id, name)
CREATE UNIQUE INDEX dosage_forms_pkey ON pharma.dosage_forms USING btree (id)
```

## medicine_manufacturers

Medicine · Maker — medicine manufacturers

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| name | text | no | — |

```sql
medicine_manufacturers_name_check  CHECK ((btrim(name) <> ''::text))
medicine_manufacturers_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
medicine_manufacturers_org_id_id_key  UNIQUE (org_id, id)
medicine_manufacturers_org_id_name_key  UNIQUE (org_id, name)
medicine_manufacturers_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX medicine_manufacturers_org_id_id_key ON pharma.medicine_manufacturers USING btree (org_id, id)
CREATE UNIQUE INDEX medicine_manufacturers_org_id_name_key ON pharma.medicine_manufacturers USING btree (org_id, name)
CREATE UNIQUE INDEX medicine_manufacturers_pkey ON pharma.medicine_manufacturers USING btree (id)
```

## medicine_details

Medicine · Formulation — medicine details

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| product_id | uuid | no | — |
| class_id | uuid | no | — |
| form_id | uuid | no | — |
| manufacturer_id | uuid | yes | — |

```sql
medicine_details_org_id_class_id_fkey  FOREIGN KEY (org_id, class_id) REFERENCES medicine_regulatory_classes(org_id, id) ON DELETE RESTRICT
medicine_details_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
medicine_details_org_id_form_id_fkey  FOREIGN KEY (org_id, form_id) REFERENCES dosage_forms(org_id, id) ON DELETE RESTRICT
medicine_details_org_id_id_key  UNIQUE (org_id, id)
medicine_details_org_id_manufacturer_id_fkey  FOREIGN KEY (org_id, manufacturer_id) REFERENCES medicine_manufacturers(org_id, id) ON DELETE RESTRICT
medicine_details_org_id_product_id_fkey  FOREIGN KEY (org_id, product_id) REFERENCES products(org_id, id) ON DELETE RESTRICT
medicine_details_org_id_product_id_key  UNIQUE (org_id, product_id)
medicine_details_pkey  PRIMARY KEY (id)
CREATE INDEX medicine_details_org_id_class_id_idx ON pharma.medicine_details USING btree (org_id, class_id)
CREATE INDEX medicine_details_org_id_form_id_idx ON pharma.medicine_details USING btree (org_id, form_id)
CREATE UNIQUE INDEX medicine_details_org_id_id_key ON pharma.medicine_details USING btree (org_id, id)
CREATE INDEX medicine_details_org_id_manufacturer_id_idx ON pharma.medicine_details USING btree (org_id, manufacturer_id)
CREATE UNIQUE INDEX medicine_details_org_id_product_id_key ON pharma.medicine_details USING btree (org_id, product_id)
CREATE UNIQUE INDEX medicine_details_pkey ON pharma.medicine_details USING btree (id)
```

## active_ingredients

Medicine · Substance — active ingredients

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| name | text | no | — |

```sql
active_ingredients_name_check  CHECK ((btrim(name) <> ''::text))
active_ingredients_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
active_ingredients_org_id_id_key  UNIQUE (org_id, id)
active_ingredients_org_id_name_key  UNIQUE (org_id, name)
active_ingredients_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX active_ingredients_org_id_id_key ON pharma.active_ingredients USING btree (org_id, id)
CREATE UNIQUE INDEX active_ingredients_org_id_name_key ON pharma.active_ingredients USING btree (org_id, name)
CREATE UNIQUE INDEX active_ingredients_pkey ON pharma.active_ingredients USING btree (id)
```

## product_active_ingredients

Medicine · Composition — product active ingredients

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| medicine_id | uuid | no | — |
| ingredient_id | uuid | no | — |
| strength | numeric(20,6) | no | — |
| unit | text | no | — |

```sql
product_active_ingredients_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
product_active_ingredients_org_id_id_key  UNIQUE (org_id, id)
product_active_ingredients_org_id_ingredient_id_fkey  FOREIGN KEY (org_id, ingredient_id) REFERENCES active_ingredients(org_id, id) ON DELETE RESTRICT
product_active_ingredients_org_id_medicine_id_fkey  FOREIGN KEY (org_id, medicine_id) REFERENCES medicine_details(org_id, id) ON DELETE RESTRICT
product_active_ingredients_org_id_medicine_id_ingredient_id_key  UNIQUE (org_id, medicine_id, ingredient_id)
product_active_ingredients_pkey  PRIMARY KEY (id)
product_active_ingredients_strength_check  CHECK (((strength > (0)::numeric) AND (strength <> 'NaN'::numeric)))
product_active_ingredients_unit_check  CHECK ((btrim(unit) <> ''::text))
CREATE UNIQUE INDEX product_active_ingredients_org_id_id_key ON pharma.product_active_ingredients USING btree (org_id, id)
CREATE INDEX product_active_ingredients_org_id_ingredient_id_idx ON pharma.product_active_ingredients USING btree (org_id, ingredient_id)
CREATE UNIQUE INDEX product_active_ingredients_org_id_medicine_id_ingredient_id_key ON pharma.product_active_ingredients USING btree (org_id, medicine_id, ingredient_id)
CREATE UNIQUE INDEX product_active_ingredients_pkey ON pharma.product_active_ingredients USING btree (id)
```

## medicine_registration_details

Medicine · Registration — medicine registration details

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| medicine_id | uuid | no | — |
| number | text | no | — |
| valid_until | date | yes | — |

```sql
medicine_registration_details_number_check  CHECK ((btrim(number) <> ''::text))
medicine_registration_details_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
medicine_registration_details_org_id_id_key  UNIQUE (org_id, id)
medicine_registration_details_org_id_medicine_id_fkey  FOREIGN KEY (org_id, medicine_id) REFERENCES medicine_details(org_id, id) ON DELETE RESTRICT
medicine_registration_details_org_id_number_key  UNIQUE (org_id, number)
medicine_registration_details_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX medicine_registration_details_org_id_id_key ON pharma.medicine_registration_details USING btree (org_id, id)
CREATE INDEX medicine_registration_details_org_id_medicine_id_idx ON pharma.medicine_registration_details USING btree (org_id, medicine_id)
CREATE UNIQUE INDEX medicine_registration_details_org_id_number_key ON pharma.medicine_registration_details USING btree (org_id, number)
CREATE UNIQUE INDEX medicine_registration_details_pkey ON pharma.medicine_registration_details USING btree (id)
```

## medicine_storage_conditions

Medicine · Storage — medicine storage conditions

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| medicine_id | uuid | no | — |
| instructions | text | no | — |

```sql
medicine_storage_conditions_instructions_check  CHECK ((btrim(instructions) <> ''::text))
medicine_storage_conditions_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
medicine_storage_conditions_org_id_id_key  UNIQUE (org_id, id)
medicine_storage_conditions_org_id_medicine_id_fkey  FOREIGN KEY (org_id, medicine_id) REFERENCES medicine_details(org_id, id) ON DELETE RESTRICT
medicine_storage_conditions_org_id_medicine_id_key  UNIQUE (org_id, medicine_id)
medicine_storage_conditions_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX medicine_storage_conditions_org_id_id_key ON pharma.medicine_storage_conditions USING btree (org_id, id)
CREATE UNIQUE INDEX medicine_storage_conditions_org_id_medicine_id_key ON pharma.medicine_storage_conditions USING btree (org_id, medicine_id)
CREATE UNIQUE INDEX medicine_storage_conditions_pkey ON pharma.medicine_storage_conditions USING btree (id)
```

## restricted_sale_rules

Medicine · Restriction — restricted sale rules

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| class_id | uuid | no | — |
| approval | boolean | no | false |
| prescription | boolean | no | false |

```sql
restricted_sale_rules_org_id_class_id_fkey  FOREIGN KEY (org_id, class_id) REFERENCES medicine_regulatory_classes(org_id, id) ON DELETE RESTRICT
restricted_sale_rules_org_id_class_id_key  UNIQUE (org_id, class_id)
restricted_sale_rules_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
restricted_sale_rules_org_id_id_key  UNIQUE (org_id, id)
restricted_sale_rules_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX restricted_sale_rules_org_id_class_id_key ON pharma.restricted_sale_rules USING btree (org_id, class_id)
CREATE UNIQUE INDEX restricted_sale_rules_org_id_id_key ON pharma.restricted_sale_rules USING btree (org_id, id)
CREATE UNIQUE INDEX restricted_sale_rules_pkey ON pharma.restricted_sale_rules USING btree (id)
```

## suppliers

Purchasing · Vendor — suppliers

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| code | text | no | — |
| name | text | no | — |

```sql
suppliers_code_check  CHECK ((btrim(code) <> ''::text))
suppliers_name_check  CHECK ((btrim(name) <> ''::text))
suppliers_org_id_code_key  UNIQUE (org_id, code)
suppliers_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
suppliers_org_id_id_key  UNIQUE (org_id, id)
suppliers_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX suppliers_org_id_code_key ON pharma.suppliers USING btree (org_id, code)
CREATE UNIQUE INDEX suppliers_org_id_id_key ON pharma.suppliers USING btree (org_id, id)
CREATE UNIQUE INDEX suppliers_pkey ON pharma.suppliers USING btree (id)
```

## supplier_contacts

Purchasing · Contact — supplier contacts

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| supplier_id | uuid | no | — |
| channel | text | no | — |
| contact_value | text | no | — |

```sql
supplier_contacts_channel_check  CHECK ((btrim(channel) <> ''::text))
supplier_contacts_contact_value_check  CHECK ((btrim(contact_value) <> ''::text))
supplier_contacts_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
supplier_contacts_org_id_id_key  UNIQUE (org_id, id)
supplier_contacts_org_id_supplier_id_fkey  FOREIGN KEY (org_id, supplier_id) REFERENCES suppliers(org_id, id) ON DELETE RESTRICT
supplier_contacts_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX supplier_contacts_org_id_id_key ON pharma.supplier_contacts USING btree (org_id, id)
CREATE INDEX supplier_contacts_org_id_supplier_id_idx ON pharma.supplier_contacts USING btree (org_id, supplier_id)
CREATE UNIQUE INDEX supplier_contacts_pkey ON pharma.supplier_contacts USING btree (id)
```

## supplier_products

Purchasing · Offering — supplier products

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| supplier_id | uuid | no | — |
| unit_id | uuid | no | — |
| cost | numeric(18,2) | no | — |

```sql
supplier_products_cost_check  CHECK (((cost >= (0)::numeric) AND (cost <> 'NaN'::numeric)))
supplier_products_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
supplier_products_org_id_id_key  UNIQUE (org_id, id)
supplier_products_org_id_supplier_id_fkey  FOREIGN KEY (org_id, supplier_id) REFERENCES suppliers(org_id, id) ON DELETE RESTRICT
supplier_products_org_id_supplier_id_unit_id_key  UNIQUE (org_id, supplier_id, unit_id)
supplier_products_org_id_unit_id_fkey  FOREIGN KEY (org_id, unit_id) REFERENCES product_units(org_id, id) ON DELETE RESTRICT
supplier_products_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX supplier_products_org_id_id_key ON pharma.supplier_products USING btree (org_id, id)
CREATE UNIQUE INDEX supplier_products_org_id_supplier_id_unit_id_key ON pharma.supplier_products USING btree (org_id, supplier_id, unit_id)
CREATE INDEX supplier_products_org_id_unit_id_idx ON pharma.supplier_products USING btree (org_id, unit_id)
CREATE UNIQUE INDEX supplier_products_pkey ON pharma.supplier_products USING btree (id)
```

## purchase_orders

Purchasing · Commitment — purchase orders

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| number | text | no | — |
| warehouse_id | uuid | no | — |
| supplier_id | uuid | no | — |
| status | text | no | 'draft'::text |
| currency | text | no | 'THB'::text |
| total | numeric(18,2) | no | — |

```sql
purchase_orders_currency_check  CHECK ((currency = 'THB'::text))
purchase_orders_number_check  CHECK ((btrim(number) <> ''::text))
purchase_orders_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
purchase_orders_org_id_id_key  UNIQUE (org_id, id)
purchase_orders_org_id_id_warehouse_id_key  UNIQUE (org_id, id, warehouse_id)
purchase_orders_org_id_number_key  UNIQUE (org_id, number)
purchase_orders_org_id_supplier_id_fkey  FOREIGN KEY (org_id, supplier_id) REFERENCES suppliers(org_id, id) ON DELETE RESTRICT
purchase_orders_org_id_warehouse_id_fkey  FOREIGN KEY (org_id, warehouse_id) REFERENCES warehouses(org_id, id) ON DELETE RESTRICT
purchase_orders_pkey  PRIMARY KEY (id)
purchase_orders_status_check  CHECK ((status = ANY (ARRAY['draft'::text, 'suspended'::text, 'posted'::text, 'cancelled'::text, 'pending'::text, 'done'::text, 'failed'::text])))
purchase_orders_total_check  CHECK (((total >= (0)::numeric) AND (total <> 'NaN'::numeric)))
CREATE UNIQUE INDEX purchase_orders_org_id_id_key ON pharma.purchase_orders USING btree (org_id, id)
CREATE UNIQUE INDEX purchase_orders_org_id_id_warehouse_id_key ON pharma.purchase_orders USING btree (org_id, id, warehouse_id)
CREATE UNIQUE INDEX purchase_orders_org_id_number_key ON pharma.purchase_orders USING btree (org_id, number)
CREATE INDEX purchase_orders_org_id_supplier_id_idx ON pharma.purchase_orders USING btree (org_id, supplier_id)
CREATE INDEX purchase_orders_org_id_warehouse_id_idx ON pharma.purchase_orders USING btree (org_id, warehouse_id)
CREATE UNIQUE INDEX purchase_orders_pkey ON pharma.purchase_orders USING btree (id)
```

## purchase_order_items

Purchasing · Ordered — purchase order items

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| purchase_id | uuid | no | — |
| unit_id | uuid | no | — |
| product_id | uuid | no | — |
| quantity | numeric(20,6) | no | — |
| unit_price | numeric(18,2) | no | — |
| factor | numeric(20,6) | no | — |

```sql
purchase_order_items_factor_check  CHECK (((factor > (0)::numeric) AND (factor <> 'NaN'::numeric)))
purchase_order_items_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
purchase_order_items_org_id_id_key  UNIQUE (org_id, id)
purchase_order_items_org_id_id_purchase_id_product_id_key  UNIQUE (org_id, id, purchase_id, product_id)
purchase_order_items_org_id_product_id_fkey  FOREIGN KEY (org_id, product_id) REFERENCES products(org_id, id) ON DELETE RESTRICT
purchase_order_items_org_id_purchase_id_fkey  FOREIGN KEY (org_id, purchase_id) REFERENCES purchase_orders(org_id, id) ON DELETE RESTRICT
purchase_order_items_org_id_unit_id_product_id_fkey  FOREIGN KEY (org_id, unit_id, product_id) REFERENCES product_units(org_id, id, product_id) ON DELETE RESTRICT
purchase_order_items_pkey  PRIMARY KEY (id)
purchase_order_items_quantity_check  CHECK (((quantity > (0)::numeric) AND (quantity <> 'NaN'::numeric)))
purchase_order_items_unit_price_check  CHECK (((unit_price >= (0)::numeric) AND (unit_price <> 'NaN'::numeric)))
CREATE UNIQUE INDEX purchase_order_items_org_id_id_key ON pharma.purchase_order_items USING btree (org_id, id)
CREATE UNIQUE INDEX purchase_order_items_org_id_id_purchase_id_product_id_key ON pharma.purchase_order_items USING btree (org_id, id, purchase_id, product_id)
CREATE INDEX purchase_order_items_org_id_product_id_idx ON pharma.purchase_order_items USING btree (org_id, product_id)
CREATE INDEX purchase_order_items_org_id_purchase_id_idx ON pharma.purchase_order_items USING btree (org_id, purchase_id)
CREATE INDEX purchase_order_items_org_id_unit_id_product_id_idx ON pharma.purchase_order_items USING btree (org_id, unit_id, product_id)
CREATE UNIQUE INDEX purchase_order_items_pkey ON pharma.purchase_order_items USING btree (id)
CREATE TRIGGER conversion BEFORE INSERT OR UPDATE OF unit_id, factor, product_id ON pharma.purchase_order_items FOR EACH ROW EXECUTE FUNCTION check_factor()
```

## goods_receipts

Purchasing · Delivery — goods receipts

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| number | text | no | — |
| purchase_id | uuid | no | — |
| warehouse_id | uuid | no | — |

```sql
goods_receipts_number_check  CHECK ((btrim(number) <> ''::text))
goods_receipts_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
goods_receipts_org_id_id_key  UNIQUE (org_id, id)
goods_receipts_org_id_id_purchase_id_warehouse_id_key  UNIQUE (org_id, id, purchase_id, warehouse_id)
goods_receipts_org_id_number_key  UNIQUE (org_id, number)
goods_receipts_org_id_purchase_id_warehouse_id_fkey  FOREIGN KEY (org_id, purchase_id, warehouse_id) REFERENCES purchase_orders(org_id, id, warehouse_id) ON DELETE RESTRICT
goods_receipts_org_id_warehouse_id_fkey  FOREIGN KEY (org_id, warehouse_id) REFERENCES warehouses(org_id, id) ON DELETE RESTRICT
goods_receipts_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX goods_receipts_org_id_id_key ON pharma.goods_receipts USING btree (org_id, id)
CREATE UNIQUE INDEX goods_receipts_org_id_id_purchase_id_warehouse_id_key ON pharma.goods_receipts USING btree (org_id, id, purchase_id, warehouse_id)
CREATE UNIQUE INDEX goods_receipts_org_id_number_key ON pharma.goods_receipts USING btree (org_id, number)
CREATE INDEX goods_receipts_org_id_purchase_id_warehouse_id_idx ON pharma.goods_receipts USING btree (org_id, purchase_id, warehouse_id)
CREATE INDEX goods_receipts_org_id_warehouse_id_idx ON pharma.goods_receipts USING btree (org_id, warehouse_id)
CREATE UNIQUE INDEX goods_receipts_pkey ON pharma.goods_receipts USING btree (id)
CREATE TRIGGER freeze_delivery BEFORE DELETE OR UPDATE ON pharma.goods_receipts FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## goods_receipt_items

Purchasing · Received — goods receipt items

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| receipt_id | uuid | no | — |
| purchase_id | uuid | no | — |
| line_id | uuid | no | — |
| warehouse_id | uuid | no | — |
| product_id | uuid | no | — |
| batch_id | uuid | no | — |
| quantity | numeric(20,6) | no | — |
| cost | numeric(32,14) | no | — |

```sql
goods_receipt_items_cost_check  CHECK (((cost >= (0)::numeric) AND (cost <> 'NaN'::numeric)))
goods_receipt_items_org_id_batch_id_product_id_fkey  FOREIGN KEY (org_id, batch_id, product_id) REFERENCES inventory_batches(org_id, id, product_id) ON DELETE RESTRICT
goods_receipt_items_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
goods_receipt_items_org_id_id_key  UNIQUE (org_id, id)
goods_receipt_items_org_id_line_id_purchase_id_product_id_fkey  FOREIGN KEY (org_id, line_id, purchase_id, product_id) REFERENCES purchase_order_items(org_id, id, purchase_id, product_id) ON DELETE RESTRICT
goods_receipt_items_org_id_product_id_fkey  FOREIGN KEY (org_id, product_id) REFERENCES products(org_id, id) ON DELETE RESTRICT
goods_receipt_items_org_id_purchase_id_fkey  FOREIGN KEY (org_id, purchase_id) REFERENCES purchase_orders(org_id, id) ON DELETE RESTRICT
goods_receipt_items_org_id_receipt_id_purchase_id_warehous_fkey  FOREIGN KEY (org_id, receipt_id, purchase_id, warehouse_id) REFERENCES goods_receipts(org_id, id, purchase_id, warehouse_id) ON DELETE RESTRICT
goods_receipt_items_org_id_warehouse_id_fkey  FOREIGN KEY (org_id, warehouse_id) REFERENCES warehouses(org_id, id) ON DELETE RESTRICT
goods_receipt_items_pkey  PRIMARY KEY (id)
goods_receipt_items_quantity_check  CHECK (((quantity > (0)::numeric) AND (quantity <> 'NaN'::numeric)))
CREATE INDEX goods_receipt_items_org_id_batch_id_product_id_idx ON pharma.goods_receipt_items USING btree (org_id, batch_id, product_id)
CREATE UNIQUE INDEX goods_receipt_items_org_id_id_key ON pharma.goods_receipt_items USING btree (org_id, id)
CREATE INDEX goods_receipt_items_org_id_line_id_purchase_id_product_id_idx ON pharma.goods_receipt_items USING btree (org_id, line_id, purchase_id, product_id)
CREATE INDEX goods_receipt_items_org_id_product_id_idx ON pharma.goods_receipt_items USING btree (org_id, product_id)
CREATE INDEX goods_receipt_items_org_id_purchase_id_idx ON pharma.goods_receipt_items USING btree (org_id, purchase_id)
CREATE INDEX goods_receipt_items_org_id_receipt_id_purchase_id_warehouse_idx ON pharma.goods_receipt_items USING btree (org_id, receipt_id, purchase_id, warehouse_id)
CREATE INDEX goods_receipt_items_org_id_warehouse_id_idx ON pharma.goods_receipt_items USING btree (org_id, warehouse_id)
CREATE UNIQUE INDEX goods_receipt_items_pkey ON pharma.goods_receipt_items USING btree (id)
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.goods_receipt_items FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## purchase_requests

Purchasing · Request — purchase requests

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| warehouse_id | uuid | no | — |
| unit_id | uuid | no | — |
| quantity | numeric(20,6) | no | — |
| employee_id | uuid | no | — |
| reason | text | no | — |

```sql
purchase_requests_org_id_employee_id_fkey  FOREIGN KEY (org_id, employee_id) REFERENCES employees(org_id, id) ON DELETE RESTRICT
purchase_requests_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
purchase_requests_org_id_id_key  UNIQUE (org_id, id)
purchase_requests_org_id_unit_id_fkey  FOREIGN KEY (org_id, unit_id) REFERENCES product_units(org_id, id) ON DELETE RESTRICT
purchase_requests_org_id_warehouse_id_fkey  FOREIGN KEY (org_id, warehouse_id) REFERENCES warehouses(org_id, id) ON DELETE RESTRICT
purchase_requests_pkey  PRIMARY KEY (id)
purchase_requests_quantity_check  CHECK (((quantity > (0)::numeric) AND (quantity <> 'NaN'::numeric)))
purchase_requests_reason_check  CHECK ((btrim(reason) <> ''::text))
CREATE INDEX purchase_requests_org_id_employee_id_idx ON pharma.purchase_requests USING btree (org_id, employee_id)
CREATE UNIQUE INDEX purchase_requests_org_id_id_key ON pharma.purchase_requests USING btree (org_id, id)
CREATE INDEX purchase_requests_org_id_unit_id_idx ON pharma.purchase_requests USING btree (org_id, unit_id)
CREATE INDEX purchase_requests_org_id_warehouse_id_idx ON pharma.purchase_requests USING btree (org_id, warehouse_id)
CREATE UNIQUE INDEX purchase_requests_pkey ON pharma.purchase_requests USING btree (id)
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.purchase_requests FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## purchase_decisions

Purchasing · Decision — purchase decisions

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| request_id | uuid | no | — |
| employee_id | uuid | no | — |
| purchase_id | uuid | yes | — |
| reason | text | no | — |

```sql
purchase_decisions_org_id_employee_id_fkey  FOREIGN KEY (org_id, employee_id) REFERENCES employees(org_id, id) ON DELETE RESTRICT
purchase_decisions_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
purchase_decisions_org_id_id_key  UNIQUE (org_id, id)
purchase_decisions_org_id_purchase_id_fkey  FOREIGN KEY (org_id, purchase_id) REFERENCES purchase_orders(org_id, id) ON DELETE RESTRICT
purchase_decisions_org_id_request_id_fkey  FOREIGN KEY (org_id, request_id) REFERENCES purchase_requests(org_id, id) ON DELETE RESTRICT
purchase_decisions_org_id_request_id_key  UNIQUE (org_id, request_id)
purchase_decisions_pkey  PRIMARY KEY (id)
purchase_decisions_reason_check  CHECK ((btrim(reason) <> ''::text))
CREATE INDEX purchase_decisions_org_id_employee_id_idx ON pharma.purchase_decisions USING btree (org_id, employee_id)
CREATE UNIQUE INDEX purchase_decisions_org_id_id_key ON pharma.purchase_decisions USING btree (org_id, id)
CREATE INDEX purchase_decisions_org_id_purchase_id_idx ON pharma.purchase_decisions USING btree (org_id, purchase_id)
CREATE UNIQUE INDEX purchase_decisions_org_id_request_id_key ON pharma.purchase_decisions USING btree (org_id, request_id)
CREATE UNIQUE INDEX purchase_decisions_pkey ON pharma.purchase_decisions USING btree (id)
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.purchase_decisions FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## supplier_credits

Purchasing · Credit — supplier credits

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| invoice_id | uuid | no | — |
| returned_id | uuid | no | — |
| amount | numeric(18,2) | no | — |
| reference | text | no | — |
| employee_id | uuid | no | — |

```sql
supplier_credits_amount_check  CHECK (((amount >= (0)::numeric) AND (amount <> 'NaN'::numeric)))
supplier_credits_amount_check1  CHECK ((amount > (0)::numeric))
supplier_credits_org_id_employee_id_fkey  FOREIGN KEY (org_id, employee_id) REFERENCES employees(org_id, id) ON DELETE RESTRICT
supplier_credits_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
supplier_credits_org_id_id_key  UNIQUE (org_id, id)
supplier_credits_org_id_invoice_id_fkey  FOREIGN KEY (org_id, invoice_id) REFERENCES supplier_invoices(org_id, id) ON DELETE RESTRICT
supplier_credits_org_id_invoice_id_reference_key  UNIQUE (org_id, invoice_id, reference)
supplier_credits_org_id_returned_id_fkey  FOREIGN KEY (org_id, returned_id) REFERENCES supplier_return_items(org_id, id) ON DELETE RESTRICT
supplier_credits_org_id_returned_id_key  UNIQUE (org_id, returned_id)
supplier_credits_pkey  PRIMARY KEY (id)
supplier_credits_reference_check  CHECK ((btrim(reference) <> ''::text))
CREATE INDEX supplier_credits_org_id_employee_id_idx ON pharma.supplier_credits USING btree (org_id, employee_id)
CREATE UNIQUE INDEX supplier_credits_org_id_id_key ON pharma.supplier_credits USING btree (org_id, id)
CREATE UNIQUE INDEX supplier_credits_org_id_invoice_id_reference_key ON pharma.supplier_credits USING btree (org_id, invoice_id, reference)
CREATE UNIQUE INDEX supplier_credits_org_id_returned_id_key ON pharma.supplier_credits USING btree (org_id, returned_id)
CREATE UNIQUE INDEX supplier_credits_pkey ON pharma.supplier_credits USING btree (id)
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.supplier_credits FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## supplier_payments

Purchasing · Settlement — supplier payments

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| invoice_id | uuid | no | — |
| employee_id | uuid | no | — |
| amount | numeric(18,2) | no | — |
| reference | text | no | — |

```sql
supplier_payments_amount_check  CHECK (((amount >= (0)::numeric) AND (amount <> 'NaN'::numeric)))
supplier_payments_amount_check1  CHECK ((amount > (0)::numeric))
supplier_payments_org_id_employee_id_fkey  FOREIGN KEY (org_id, employee_id) REFERENCES employees(org_id, id) ON DELETE RESTRICT
supplier_payments_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
supplier_payments_org_id_id_key  UNIQUE (org_id, id)
supplier_payments_org_id_invoice_id_fkey  FOREIGN KEY (org_id, invoice_id) REFERENCES supplier_invoices(org_id, id) ON DELETE RESTRICT
supplier_payments_org_id_invoice_id_reference_key  UNIQUE (org_id, invoice_id, reference)
supplier_payments_pkey  PRIMARY KEY (id)
supplier_payments_reference_check  CHECK ((btrim(reference) <> ''::text))
CREATE INDEX supplier_payments_org_id_employee_id_idx ON pharma.supplier_payments USING btree (org_id, employee_id)
CREATE UNIQUE INDEX supplier_payments_org_id_id_key ON pharma.supplier_payments USING btree (org_id, id)
CREATE UNIQUE INDEX supplier_payments_org_id_invoice_id_reference_key ON pharma.supplier_payments USING btree (org_id, invoice_id, reference)
CREATE UNIQUE INDEX supplier_payments_pkey ON pharma.supplier_payments USING btree (id)
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.supplier_payments FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## supplier_invoices

Purchasing · Payable — supplier invoices

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| due_on | date | yes | — |
| tax | numeric(18,2) | yes | — |
| supplier_id | uuid | no | — |
| number | text | no | — |
| purchase_id | uuid | no | — |
| total | numeric(18,2) | no | — |
| currency | text | no | 'THB'::text |

```sql
supplier_invoices_check  CHECK ((tax <= total))
supplier_invoices_currency_check  CHECK ((currency = 'THB'::text))
supplier_invoices_number_check  CHECK ((btrim(number) <> ''::text))
supplier_invoices_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
supplier_invoices_org_id_id_key  UNIQUE (org_id, id)
supplier_invoices_org_id_purchase_id_fkey  FOREIGN KEY (org_id, purchase_id) REFERENCES purchase_orders(org_id, id) ON DELETE RESTRICT
supplier_invoices_org_id_supplier_id_fkey  FOREIGN KEY (org_id, supplier_id) REFERENCES suppliers(org_id, id) ON DELETE RESTRICT
supplier_invoices_org_id_supplier_id_number_key  UNIQUE (org_id, supplier_id, number)
supplier_invoices_pkey  PRIMARY KEY (id)
supplier_invoices_tax_check  CHECK (((tax >= (0)::numeric) AND (tax <> 'NaN'::numeric)))
supplier_invoices_total_check  CHECK (((total >= (0)::numeric) AND (total <> 'NaN'::numeric)))
CREATE UNIQUE INDEX supplier_invoices_org_id_id_key ON pharma.supplier_invoices USING btree (org_id, id)
CREATE INDEX supplier_invoices_org_id_purchase_id_idx ON pharma.supplier_invoices USING btree (org_id, purchase_id)
CREATE UNIQUE INDEX supplier_invoices_org_id_supplier_id_number_key ON pharma.supplier_invoices USING btree (org_id, supplier_id, number)
CREATE UNIQUE INDEX supplier_invoices_pkey ON pharma.supplier_invoices USING btree (id)
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.supplier_invoices FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## supplier_returns

Purchasing · Claim — supplier returns

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| supplier_id | uuid | no | — |
| warehouse_id | uuid | no | — |
| number | text | no | — |
| status | text | no | 'draft'::text |

```sql
supplier_returns_number_check  CHECK ((btrim(number) <> ''::text))
supplier_returns_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
supplier_returns_org_id_id_key  UNIQUE (org_id, id)
supplier_returns_org_id_number_key  UNIQUE (org_id, number)
supplier_returns_org_id_supplier_id_fkey  FOREIGN KEY (org_id, supplier_id) REFERENCES suppliers(org_id, id) ON DELETE RESTRICT
supplier_returns_org_id_warehouse_id_fkey  FOREIGN KEY (org_id, warehouse_id) REFERENCES warehouses(org_id, id) ON DELETE RESTRICT
supplier_returns_pkey  PRIMARY KEY (id)
supplier_returns_status_check  CHECK ((status = ANY (ARRAY['draft'::text, 'suspended'::text, 'posted'::text, 'cancelled'::text, 'pending'::text, 'done'::text, 'failed'::text])))
CREATE UNIQUE INDEX supplier_returns_org_id_id_key ON pharma.supplier_returns USING btree (org_id, id)
CREATE UNIQUE INDEX supplier_returns_org_id_number_key ON pharma.supplier_returns USING btree (org_id, number)
CREATE INDEX supplier_returns_org_id_supplier_id_idx ON pharma.supplier_returns USING btree (org_id, supplier_id)
CREATE INDEX supplier_returns_org_id_warehouse_id_idx ON pharma.supplier_returns USING btree (org_id, warehouse_id)
CREATE UNIQUE INDEX supplier_returns_pkey ON pharma.supplier_returns USING btree (id)
```

## supplier_return_items

Purchasing · Returned — supplier return items

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| claim_id | uuid | no | — |
| received_id | uuid | no | — |
| quantity | numeric(20,6) | no | — |

```sql
supplier_return_items_org_id_claim_id_fkey  FOREIGN KEY (org_id, claim_id) REFERENCES supplier_returns(org_id, id) ON DELETE RESTRICT
supplier_return_items_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
supplier_return_items_org_id_id_key  UNIQUE (org_id, id)
supplier_return_items_org_id_received_id_fkey  FOREIGN KEY (org_id, received_id) REFERENCES goods_receipt_items(org_id, id) ON DELETE RESTRICT
supplier_return_items_pkey  PRIMARY KEY (id)
supplier_return_items_quantity_check  CHECK (((quantity > (0)::numeric) AND (quantity <> 'NaN'::numeric)))
CREATE INDEX supplier_return_items_org_id_claim_id_idx ON pharma.supplier_return_items USING btree (org_id, claim_id)
CREATE UNIQUE INDEX supplier_return_items_org_id_id_key ON pharma.supplier_return_items USING btree (org_id, id)
CREATE INDEX supplier_return_items_org_id_received_id_idx ON pharma.supplier_return_items USING btree (org_id, received_id)
CREATE UNIQUE INDEX supplier_return_items_pkey ON pharma.supplier_return_items USING btree (id)
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.supplier_return_items FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## inventory_batches

Inventory · Lot — inventory batches

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| product_id | uuid | no | — |
| lot | text | no | — |
| expires_on | date | yes | — |
| cost | numeric(32,14) | no | — |
| recalled | boolean | no | false |

```sql
inventory_batches_cost_check  CHECK (((cost >= (0)::numeric) AND (cost <> 'NaN'::numeric)))
inventory_batches_lot_check  CHECK ((btrim(lot) <> ''::text))
inventory_batches_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
inventory_batches_org_id_id_key  UNIQUE (org_id, id)
inventory_batches_org_id_id_product_id_key  UNIQUE (org_id, id, product_id)
inventory_batches_org_id_product_id_fkey  FOREIGN KEY (org_id, product_id) REFERENCES products(org_id, id) ON DELETE RESTRICT
inventory_batches_org_id_product_id_lot_key  UNIQUE (org_id, product_id, lot)
inventory_batches_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX inventory_batches_org_id_id_key ON pharma.inventory_batches USING btree (org_id, id)
CREATE UNIQUE INDEX inventory_batches_org_id_id_product_id_key ON pharma.inventory_batches USING btree (org_id, id, product_id)
CREATE UNIQUE INDEX inventory_batches_org_id_product_id_lot_key ON pharma.inventory_batches USING btree (org_id, product_id, lot)
CREATE UNIQUE INDEX inventory_batches_pkey ON pharma.inventory_batches USING btree (id)
CREATE INDEX lot_fefo ON pharma.inventory_batches USING btree (org_id, product_id, expires_on, id) WHERE (NOT recalled)
CREATE TRIGGER lot_guard BEFORE INSERT OR UPDATE ON pharma.inventory_batches FOR EACH ROW EXECUTE FUNCTION guard_lot()
```

## inventory_balances

Inventory · Projection — inventory balances

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| warehouse_id | uuid | no | — |
| batch_id | uuid | no | — |
| on_hand | numeric(20,6) | no | 0 |
| reserved | numeric(20,6) | no | 0 |

```sql
inventory_balances_check  CHECK ((on_hand >= reserved))
inventory_balances_on_hand_check  CHECK (((on_hand >= (0)::numeric) AND (on_hand <> 'NaN'::numeric)))
inventory_balances_org_id_batch_id_fkey  FOREIGN KEY (org_id, batch_id) REFERENCES inventory_batches(org_id, id) ON DELETE RESTRICT
inventory_balances_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
inventory_balances_org_id_id_key  UNIQUE (org_id, id)
inventory_balances_org_id_warehouse_id_batch_id_key  UNIQUE (org_id, warehouse_id, batch_id)
inventory_balances_org_id_warehouse_id_fkey  FOREIGN KEY (org_id, warehouse_id) REFERENCES warehouses(org_id, id) ON DELETE RESTRICT
inventory_balances_pkey  PRIMARY KEY (id)
inventory_balances_reserved_check  CHECK (((reserved >= (0)::numeric) AND (reserved <> 'NaN'::numeric)))
CREATE INDEX available_lots ON pharma.inventory_balances USING btree (org_id, warehouse_id, batch_id) WHERE (on_hand > reserved)
CREATE INDEX inventory_balances_org_id_batch_id_idx ON pharma.inventory_balances USING btree (org_id, batch_id)
CREATE UNIQUE INDEX inventory_balances_org_id_id_key ON pharma.inventory_balances USING btree (org_id, id)
CREATE UNIQUE INDEX inventory_balances_org_id_warehouse_id_batch_id_key ON pharma.inventory_balances USING btree (org_id, warehouse_id, batch_id)
CREATE UNIQUE INDEX inventory_balances_pkey ON pharma.inventory_balances USING btree (id)
```

## inventory_transactions

Inventory · Event — inventory transactions

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| request_key | text | no | — |
| kind | text | no | — |
| actor_id | uuid | yes | — |

```sql
inventory_transactions_kind_check  CHECK ((btrim(kind) <> ''::text))
inventory_transactions_kind_check1  CHECK ((kind = ANY (ARRAY['receive'::text, 'reserve'::text, 'release'::text, 'sale'::text, 'dispatch'::text, 'arrival'::text, 'adjust'::text, 'vendor_return'::text, 'return'::text])))
inventory_transactions_org_id_actor_id_fkey  FOREIGN KEY (org_id, actor_id) REFERENCES users(org_id, id) ON DELETE RESTRICT
inventory_transactions_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
inventory_transactions_org_id_id_key  UNIQUE (org_id, id)
inventory_transactions_org_id_request_key_key  UNIQUE (org_id, request_key)
inventory_transactions_pkey  PRIMARY KEY (id)
inventory_transactions_request_key_check  CHECK ((btrim(request_key) <> ''::text))
CREATE INDEX inventory_transactions_org_id_actor_id_idx ON pharma.inventory_transactions USING btree (org_id, actor_id)
CREATE UNIQUE INDEX inventory_transactions_org_id_id_key ON pharma.inventory_transactions USING btree (org_id, id)
CREATE UNIQUE INDEX inventory_transactions_org_id_request_key_key ON pharma.inventory_transactions USING btree (org_id, request_key)
CREATE UNIQUE INDEX inventory_transactions_pkey ON pharma.inventory_transactions USING btree (id)
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.inventory_transactions FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## stock_requests

Inventory · Request — stock requests

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| warehouse_id | uuid | no | — |
| product_id | uuid | no | — |
| quantity | numeric(20,6) | no | — |
| employee_id | uuid | no | — |
| reason | text | no | — |

```sql
stock_requests_org_id_employee_id_fkey  FOREIGN KEY (org_id, employee_id) REFERENCES employees(org_id, id) ON DELETE RESTRICT
stock_requests_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
stock_requests_org_id_id_key  UNIQUE (org_id, id)
stock_requests_org_id_product_id_fkey  FOREIGN KEY (org_id, product_id) REFERENCES products(org_id, id) ON DELETE RESTRICT
stock_requests_org_id_warehouse_id_fkey  FOREIGN KEY (org_id, warehouse_id) REFERENCES warehouses(org_id, id) ON DELETE RESTRICT
stock_requests_pkey  PRIMARY KEY (id)
stock_requests_quantity_check  CHECK (((quantity > (0)::numeric) AND (quantity <> 'NaN'::numeric)))
stock_requests_reason_check  CHECK ((btrim(reason) <> ''::text))
CREATE INDEX stock_requests_org_id_employee_id_idx ON pharma.stock_requests USING btree (org_id, employee_id)
CREATE UNIQUE INDEX stock_requests_org_id_id_key ON pharma.stock_requests USING btree (org_id, id)
CREATE INDEX stock_requests_org_id_product_id_idx ON pharma.stock_requests USING btree (org_id, product_id)
CREATE INDEX stock_requests_org_id_warehouse_id_idx ON pharma.stock_requests USING btree (org_id, warehouse_id)
CREATE UNIQUE INDEX stock_requests_pkey ON pharma.stock_requests USING btree (id)
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.stock_requests FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## stock_decisions

Inventory · Decision — stock decisions

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| request_id | uuid | no | — |
| employee_id | uuid | no | — |
| transfer_id | uuid | yes | — |
| reason | text | no | — |

```sql
stock_decisions_org_id_employee_id_fkey  FOREIGN KEY (org_id, employee_id) REFERENCES employees(org_id, id) ON DELETE RESTRICT
stock_decisions_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
stock_decisions_org_id_id_key  UNIQUE (org_id, id)
stock_decisions_org_id_request_id_fkey  FOREIGN KEY (org_id, request_id) REFERENCES stock_requests(org_id, id) ON DELETE RESTRICT
stock_decisions_org_id_request_id_key  UNIQUE (org_id, request_id)
stock_decisions_org_id_transfer_id_fkey  FOREIGN KEY (org_id, transfer_id) REFERENCES stock_transfers(org_id, id) ON DELETE RESTRICT
stock_decisions_pkey  PRIMARY KEY (id)
stock_decisions_reason_check  CHECK ((btrim(reason) <> ''::text))
CREATE INDEX stock_decisions_org_id_employee_id_idx ON pharma.stock_decisions USING btree (org_id, employee_id)
CREATE UNIQUE INDEX stock_decisions_org_id_id_key ON pharma.stock_decisions USING btree (org_id, id)
CREATE UNIQUE INDEX stock_decisions_org_id_request_id_key ON pharma.stock_decisions USING btree (org_id, request_id)
CREATE INDEX stock_decisions_org_id_transfer_id_idx ON pharma.stock_decisions USING btree (org_id, transfer_id)
CREATE UNIQUE INDEX stock_decisions_pkey ON pharma.stock_decisions USING btree (id)
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.stock_decisions FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## transfer_losses

Inventory · Loss — transfer losses

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| allocation_id | uuid | no | — |
| quantity | numeric(20,6) | no | — |
| employee_id | uuid | no | — |
| reason | text | no | — |

```sql
transfer_losses_org_id_allocation_id_fkey  FOREIGN KEY (org_id, allocation_id) REFERENCES stock_transfer_batch_allocations(org_id, id) ON DELETE RESTRICT
transfer_losses_org_id_employee_id_fkey  FOREIGN KEY (org_id, employee_id) REFERENCES employees(org_id, id) ON DELETE RESTRICT
transfer_losses_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
transfer_losses_org_id_id_key  UNIQUE (org_id, id)
transfer_losses_pkey  PRIMARY KEY (id)
transfer_losses_quantity_check  CHECK (((quantity > (0)::numeric) AND (quantity <> 'NaN'::numeric)))
transfer_losses_reason_check  CHECK ((btrim(reason) <> ''::text))
CREATE INDEX transfer_losses_org_id_allocation_id_idx ON pharma.transfer_losses USING btree (org_id, allocation_id)
CREATE INDEX transfer_losses_org_id_employee_id_idx ON pharma.transfer_losses USING btree (org_id, employee_id)
CREATE UNIQUE INDEX transfer_losses_org_id_id_key ON pharma.transfer_losses USING btree (org_id, id)
CREATE UNIQUE INDEX transfer_losses_pkey ON pharma.transfer_losses USING btree (id)
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.transfer_losses FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## transfer_receipts

Inventory · Partial — transfer receipts

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| allocation_id | uuid | no | — |
| quantity | numeric(20,6) | no | — |
| employee_id | uuid | no | — |

```sql
transfer_receipts_org_id_allocation_id_fkey  FOREIGN KEY (org_id, allocation_id) REFERENCES stock_transfer_batch_allocations(org_id, id) ON DELETE RESTRICT
transfer_receipts_org_id_employee_id_fkey  FOREIGN KEY (org_id, employee_id) REFERENCES employees(org_id, id) ON DELETE RESTRICT
transfer_receipts_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
transfer_receipts_org_id_id_key  UNIQUE (org_id, id)
transfer_receipts_pkey  PRIMARY KEY (id)
transfer_receipts_quantity_check  CHECK (((quantity > (0)::numeric) AND (quantity <> 'NaN'::numeric)))
CREATE INDEX transfer_receipts_org_id_allocation_id_idx ON pharma.transfer_receipts USING btree (org_id, allocation_id)
CREATE INDEX transfer_receipts_org_id_employee_id_idx ON pharma.transfer_receipts USING btree (org_id, employee_id)
CREATE UNIQUE INDEX transfer_receipts_org_id_id_key ON pharma.transfer_receipts USING btree (org_id, id)
CREATE UNIQUE INDEX transfer_receipts_pkey ON pharma.transfer_receipts USING btree (id)
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.transfer_receipts FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## transfer_cancellations

Inventory · Cancel — transfer cancellations

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| transfer_id | uuid | no | — |
| reason | text | no | — |
| employee_id | uuid | no | — |

```sql
transfer_cancellations_org_id_employee_id_fkey  FOREIGN KEY (org_id, employee_id) REFERENCES employees(org_id, id) ON DELETE RESTRICT
transfer_cancellations_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
transfer_cancellations_org_id_id_key  UNIQUE (org_id, id)
transfer_cancellations_org_id_transfer_id_fkey  FOREIGN KEY (org_id, transfer_id) REFERENCES stock_transfers(org_id, id) ON DELETE RESTRICT
transfer_cancellations_org_id_transfer_id_key  UNIQUE (org_id, transfer_id)
transfer_cancellations_pkey  PRIMARY KEY (id)
transfer_cancellations_reason_check  CHECK ((btrim(reason) <> ''::text))
CREATE INDEX transfer_cancellations_org_id_employee_id_idx ON pharma.transfer_cancellations USING btree (org_id, employee_id)
CREATE UNIQUE INDEX transfer_cancellations_org_id_id_key ON pharma.transfer_cancellations USING btree (org_id, id)
CREATE UNIQUE INDEX transfer_cancellations_org_id_transfer_id_key ON pharma.transfer_cancellations USING btree (org_id, transfer_id)
CREATE UNIQUE INDEX transfer_cancellations_pkey ON pharma.transfer_cancellations USING btree (id)
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.transfer_cancellations FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## inventory_movements

Inventory · Ledger — inventory movements

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| arrival_id | uuid | yes | — |
| event_id | uuid | no | — |
| warehouse_id | uuid | no | — |
| batch_id | uuid | no | — |
| quantity | numeric(20,6) | no | — |
| received_id | uuid | yes | — |
| allocation_id | uuid | yes | — |
| transfer_id | uuid | yes | — |
| adjustment_id | uuid | yes | — |
| vendor_id | uuid | yes | — |
| returned_id | uuid | yes | — |
| reservation_id | uuid | yes | — |
| delta | numeric(20,6) | no | — |
| held | numeric(20,6) | no | — |
| action | text | no | — |

```sql
inventory_movements_delta_check  CHECK ((delta <> 'NaN'::numeric))
inventory_movements_held_check  CHECK ((held <> 'NaN'::numeric))
inventory_movements_org_id_adjustment_id_fkey  FOREIGN KEY (org_id, adjustment_id) REFERENCES stock_adjustment_items(org_id, id) ON DELETE RESTRICT
inventory_movements_org_id_allocation_id_fkey  FOREIGN KEY (org_id, allocation_id) REFERENCES sale_item_batch_allocations(org_id, id) ON DELETE RESTRICT
inventory_movements_org_id_arrival_id_fkey  FOREIGN KEY (org_id, arrival_id) REFERENCES transfer_receipts(org_id, id) ON DELETE RESTRICT
inventory_movements_org_id_batch_id_fkey  FOREIGN KEY (org_id, batch_id) REFERENCES inventory_batches(org_id, id) ON DELETE RESTRICT
inventory_movements_org_id_event_id_fkey  FOREIGN KEY (org_id, event_id) REFERENCES inventory_transactions(org_id, id) ON DELETE RESTRICT
inventory_movements_org_id_event_id_key  UNIQUE (org_id, event_id)
inventory_movements_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
inventory_movements_org_id_id_key  UNIQUE (org_id, id)
inventory_movements_org_id_received_id_fkey  FOREIGN KEY (org_id, received_id) REFERENCES goods_receipt_items(org_id, id) ON DELETE RESTRICT
inventory_movements_org_id_reservation_id_fkey  FOREIGN KEY (org_id, reservation_id) REFERENCES stock_reservations(org_id, id) ON DELETE RESTRICT
inventory_movements_org_id_returned_id_fkey  FOREIGN KEY (org_id, returned_id) REFERENCES sales_return_items(org_id, id) ON DELETE RESTRICT
inventory_movements_org_id_transfer_id_fkey  FOREIGN KEY (org_id, transfer_id) REFERENCES stock_transfer_batch_allocations(org_id, id) ON DELETE RESTRICT
inventory_movements_org_id_vendor_id_fkey  FOREIGN KEY (org_id, vendor_id) REFERENCES supplier_return_items(org_id, id) ON DELETE RESTRICT
inventory_movements_org_id_warehouse_id_fkey  FOREIGN KEY (org_id, warehouse_id) REFERENCES warehouses(org_id, id) ON DELETE RESTRICT
inventory_movements_pkey  PRIMARY KEY (id)
inventory_movements_quantity_check  CHECK (((quantity > (0)::numeric) AND (quantity <> 'NaN'::numeric)))
one_source  CHECK ((num_nonnulls(received_id, allocation_id, transfer_id, adjustment_id, vendor_id, returned_id, reservation_id) = 1))
CREATE INDEX inventory_movements_org_id_adjustment_id_idx ON pharma.inventory_movements USING btree (org_id, adjustment_id)
CREATE INDEX inventory_movements_org_id_allocation_id_idx ON pharma.inventory_movements USING btree (org_id, allocation_id)
CREATE INDEX inventory_movements_org_id_arrival_id_idx ON pharma.inventory_movements USING btree (org_id, arrival_id)
CREATE INDEX inventory_movements_org_id_batch_id_idx ON pharma.inventory_movements USING btree (org_id, batch_id)
CREATE UNIQUE INDEX inventory_movements_org_id_event_id_key ON pharma.inventory_movements USING btree (org_id, event_id)
CREATE UNIQUE INDEX inventory_movements_org_id_id_key ON pharma.inventory_movements USING btree (org_id, id)
CREATE INDEX inventory_movements_org_id_received_id_idx ON pharma.inventory_movements USING btree (org_id, received_id)
CREATE INDEX inventory_movements_org_id_reservation_id_idx ON pharma.inventory_movements USING btree (org_id, reservation_id)
CREATE INDEX inventory_movements_org_id_returned_id_idx ON pharma.inventory_movements USING btree (org_id, returned_id)
CREATE INDEX inventory_movements_org_id_transfer_id_idx ON pharma.inventory_movements USING btree (org_id, transfer_id)
CREATE INDEX inventory_movements_org_id_vendor_id_idx ON pharma.inventory_movements USING btree (org_id, vendor_id)
CREATE INDEX inventory_movements_org_id_warehouse_id_idx ON pharma.inventory_movements USING btree (org_id, warehouse_id)
CREATE UNIQUE INDEX inventory_movements_pkey ON pharma.inventory_movements USING btree (id)
CREATE INDEX ledger_history ON pharma.inventory_movements USING btree (org_id, warehouse_id, batch_id, created_at)
CREATE UNIQUE INDEX movement_once ON pharma.inventory_movements USING btree (org_id, action, COALESCE(arrival_id, received_id, allocation_id, transfer_id, adjustment_id, vendor_id, returned_id, reservation_id))
CREATE TRIGGER audit AFTER INSERT OR UPDATE ON pharma.inventory_movements FOR EACH ROW EXECUTE FUNCTION log_change()
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.inventory_movements FOR EACH ROW EXECUTE FUNCTION immutable_row()
CREATE TRIGGER post BEFORE INSERT ON pharma.inventory_movements FOR EACH ROW EXECUTE FUNCTION apply_movement()
CREATE TRIGGER project AFTER INSERT ON pharma.inventory_movements FOR EACH ROW EXECUTE FUNCTION project_balance()
```

## stock_reservations

Inventory · Hold — stock reservations

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| warehouse_id | uuid | no | — |
| batch_id | uuid | no | — |
| quantity | numeric(20,6) | no | — |
| expires_at | timestamp with time zone | no | — |

```sql
stock_reservations_org_id_batch_id_fkey  FOREIGN KEY (org_id, batch_id) REFERENCES inventory_batches(org_id, id) ON DELETE RESTRICT
stock_reservations_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
stock_reservations_org_id_id_key  UNIQUE (org_id, id)
stock_reservations_org_id_warehouse_id_fkey  FOREIGN KEY (org_id, warehouse_id) REFERENCES warehouses(org_id, id) ON DELETE RESTRICT
stock_reservations_pkey  PRIMARY KEY (id)
stock_reservations_quantity_check  CHECK (((quantity > (0)::numeric) AND (quantity <> 'NaN'::numeric)))
CREATE INDEX stock_reservations_org_id_batch_id_idx ON pharma.stock_reservations USING btree (org_id, batch_id)
CREATE UNIQUE INDEX stock_reservations_org_id_id_key ON pharma.stock_reservations USING btree (org_id, id)
CREATE INDEX stock_reservations_org_id_warehouse_id_idx ON pharma.stock_reservations USING btree (org_id, warehouse_id)
CREATE UNIQUE INDEX stock_reservations_pkey ON pharma.stock_reservations USING btree (id)
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.stock_reservations FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## stock_transfers

Inventory · Shipment — stock transfers

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| number | text | no | — |
| source_id | uuid | no | — |
| destination_id | uuid | no | — |

```sql
stock_transfers_check  CHECK ((source_id <> destination_id))
stock_transfers_number_check  CHECK ((btrim(number) <> ''::text))
stock_transfers_org_id_destination_id_fkey  FOREIGN KEY (org_id, destination_id) REFERENCES warehouses(org_id, id) ON DELETE RESTRICT
stock_transfers_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
stock_transfers_org_id_id_key  UNIQUE (org_id, id)
stock_transfers_org_id_number_key  UNIQUE (org_id, number)
stock_transfers_org_id_source_id_fkey  FOREIGN KEY (org_id, source_id) REFERENCES warehouses(org_id, id) ON DELETE RESTRICT
stock_transfers_pkey  PRIMARY KEY (id)
CREATE INDEX stock_transfers_org_id_destination_id_idx ON pharma.stock_transfers USING btree (org_id, destination_id)
CREATE UNIQUE INDEX stock_transfers_org_id_id_key ON pharma.stock_transfers USING btree (org_id, id)
CREATE UNIQUE INDEX stock_transfers_org_id_number_key ON pharma.stock_transfers USING btree (org_id, number)
CREATE INDEX stock_transfers_org_id_source_id_idx ON pharma.stock_transfers USING btree (org_id, source_id)
CREATE UNIQUE INDEX stock_transfers_pkey ON pharma.stock_transfers USING btree (id)
CREATE TRIGGER freeze_transfer BEFORE DELETE OR UPDATE ON pharma.stock_transfers FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## stock_transfer_items

Inventory · Cargo — stock transfer items

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| transfer_id | uuid | no | — |
| product_id | uuid | no | — |
| quantity | numeric(20,6) | no | — |

```sql
stock_transfer_items_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
stock_transfer_items_org_id_id_key  UNIQUE (org_id, id)
stock_transfer_items_org_id_id_product_id_key  UNIQUE (org_id, id, product_id)
stock_transfer_items_org_id_product_id_fkey  FOREIGN KEY (org_id, product_id) REFERENCES products(org_id, id) ON DELETE RESTRICT
stock_transfer_items_org_id_transfer_id_fkey  FOREIGN KEY (org_id, transfer_id) REFERENCES stock_transfers(org_id, id) ON DELETE RESTRICT
stock_transfer_items_pkey  PRIMARY KEY (id)
stock_transfer_items_quantity_check  CHECK (((quantity > (0)::numeric) AND (quantity <> 'NaN'::numeric)))
CREATE UNIQUE INDEX stock_transfer_items_org_id_id_key ON pharma.stock_transfer_items USING btree (org_id, id)
CREATE UNIQUE INDEX stock_transfer_items_org_id_id_product_id_key ON pharma.stock_transfer_items USING btree (org_id, id, product_id)
CREATE INDEX stock_transfer_items_org_id_product_id_idx ON pharma.stock_transfer_items USING btree (org_id, product_id)
CREATE INDEX stock_transfer_items_org_id_transfer_id_idx ON pharma.stock_transfer_items USING btree (org_id, transfer_id)
CREATE UNIQUE INDEX stock_transfer_items_pkey ON pharma.stock_transfer_items USING btree (id)
CREATE TRIGGER freeze_transfer_item BEFORE DELETE OR UPDATE ON pharma.stock_transfer_items FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## stock_transfer_batch_allocations

Inventory · Parcel — stock transfer batch allocations

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| item_id | uuid | no | — |
| product_id | uuid | no | — |
| batch_id | uuid | no | — |
| quantity | numeric(20,6) | no | — |

```sql
stock_transfer_batch_allocation_org_id_batch_id_product_id_fkey  FOREIGN KEY (org_id, batch_id, product_id) REFERENCES inventory_batches(org_id, id, product_id) ON DELETE RESTRICT
stock_transfer_batch_allocations_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
stock_transfer_batch_allocations_org_id_id_key  UNIQUE (org_id, id)
stock_transfer_batch_allocations_org_id_item_id_product_id_fkey  FOREIGN KEY (org_id, item_id, product_id) REFERENCES stock_transfer_items(org_id, id, product_id) ON DELETE RESTRICT
stock_transfer_batch_allocations_org_id_product_id_fkey  FOREIGN KEY (org_id, product_id) REFERENCES products(org_id, id) ON DELETE RESTRICT
stock_transfer_batch_allocations_pkey  PRIMARY KEY (id)
stock_transfer_batch_allocations_quantity_check  CHECK (((quantity > (0)::numeric) AND (quantity <> 'NaN'::numeric)))
CREATE INDEX stock_transfer_batch_allocations_org_id_batch_id_product_id_idx ON pharma.stock_transfer_batch_allocations USING btree (org_id, batch_id, product_id)
CREATE UNIQUE INDEX stock_transfer_batch_allocations_org_id_id_key ON pharma.stock_transfer_batch_allocations USING btree (org_id, id)
CREATE INDEX stock_transfer_batch_allocations_org_id_item_id_product_id_idx ON pharma.stock_transfer_batch_allocations USING btree (org_id, item_id, product_id)
CREATE INDEX stock_transfer_batch_allocations_org_id_product_id_idx ON pharma.stock_transfer_batch_allocations USING btree (org_id, product_id)
CREATE UNIQUE INDEX stock_transfer_batch_allocations_pkey ON pharma.stock_transfer_batch_allocations USING btree (id)
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.stock_transfer_batch_allocations FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## stock_counts

Inventory · Census — stock counts

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| warehouse_id | uuid | no | — |
| number | text | no | — |
| status | text | no | 'draft'::text |

```sql
stock_counts_number_check  CHECK ((btrim(number) <> ''::text))
stock_counts_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
stock_counts_org_id_id_key  UNIQUE (org_id, id)
stock_counts_org_id_number_key  UNIQUE (org_id, number)
stock_counts_org_id_warehouse_id_fkey  FOREIGN KEY (org_id, warehouse_id) REFERENCES warehouses(org_id, id) ON DELETE RESTRICT
stock_counts_pkey  PRIMARY KEY (id)
stock_counts_status_check  CHECK ((status = ANY (ARRAY['draft'::text, 'suspended'::text, 'posted'::text, 'cancelled'::text, 'pending'::text, 'done'::text, 'failed'::text])))
CREATE UNIQUE INDEX stock_counts_org_id_id_key ON pharma.stock_counts USING btree (org_id, id)
CREATE UNIQUE INDEX stock_counts_org_id_number_key ON pharma.stock_counts USING btree (org_id, number)
CREATE INDEX stock_counts_org_id_warehouse_id_idx ON pharma.stock_counts USING btree (org_id, warehouse_id)
CREATE UNIQUE INDEX stock_counts_pkey ON pharma.stock_counts USING btree (id)
```

## stock_count_items

Inventory · Observation — stock count items

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| count_id | uuid | no | — |
| batch_id | uuid | no | — |
| counted | numeric(20,6) | no | 0 |
| expected | numeric(20,6) | no | 0 |

```sql
stock_count_items_counted_check  CHECK (((counted >= (0)::numeric) AND (counted <> 'NaN'::numeric)))
stock_count_items_expected_check  CHECK (((expected >= (0)::numeric) AND (expected <> 'NaN'::numeric)))
stock_count_items_org_id_batch_id_fkey  FOREIGN KEY (org_id, batch_id) REFERENCES inventory_batches(org_id, id) ON DELETE RESTRICT
stock_count_items_org_id_count_id_batch_id_key  UNIQUE (org_id, count_id, batch_id)
stock_count_items_org_id_count_id_fkey  FOREIGN KEY (org_id, count_id) REFERENCES stock_counts(org_id, id) ON DELETE RESTRICT
stock_count_items_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
stock_count_items_org_id_id_key  UNIQUE (org_id, id)
stock_count_items_pkey  PRIMARY KEY (id)
CREATE INDEX stock_count_items_org_id_batch_id_idx ON pharma.stock_count_items USING btree (org_id, batch_id)
CREATE UNIQUE INDEX stock_count_items_org_id_count_id_batch_id_key ON pharma.stock_count_items USING btree (org_id, count_id, batch_id)
CREATE UNIQUE INDEX stock_count_items_org_id_id_key ON pharma.stock_count_items USING btree (org_id, id)
CREATE UNIQUE INDEX stock_count_items_pkey ON pharma.stock_count_items USING btree (id)
```

## stock_adjustments

Inventory · Correction — stock adjustments

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| approved_by_id | uuid | yes | — |
| warehouse_id | uuid | no | — |
| number | text | no | — |
| reason | text | no | — |
| count_id | uuid | yes | — |

```sql
stock_adjustments_number_check  CHECK ((btrim(number) <> ''::text))
stock_adjustments_org_id_approved_by_id_fkey  FOREIGN KEY (org_id, approved_by_id) REFERENCES employees(org_id, id) ON DELETE RESTRICT
stock_adjustments_org_id_count_id_fkey  FOREIGN KEY (org_id, count_id) REFERENCES stock_counts(org_id, id) ON DELETE RESTRICT
stock_adjustments_org_id_count_id_key  UNIQUE (org_id, count_id)
stock_adjustments_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
stock_adjustments_org_id_id_key  UNIQUE (org_id, id)
stock_adjustments_org_id_number_key  UNIQUE (org_id, number)
stock_adjustments_org_id_warehouse_id_fkey  FOREIGN KEY (org_id, warehouse_id) REFERENCES warehouses(org_id, id) ON DELETE RESTRICT
stock_adjustments_pkey  PRIMARY KEY (id)
stock_adjustments_reason_check  CHECK ((btrim(reason) <> ''::text))
CREATE INDEX stock_adjustments_org_id_approved_by_id_idx ON pharma.stock_adjustments USING btree (org_id, approved_by_id)
CREATE UNIQUE INDEX stock_adjustments_org_id_count_id_key ON pharma.stock_adjustments USING btree (org_id, count_id)
CREATE UNIQUE INDEX stock_adjustments_org_id_id_key ON pharma.stock_adjustments USING btree (org_id, id)
CREATE UNIQUE INDEX stock_adjustments_org_id_number_key ON pharma.stock_adjustments USING btree (org_id, number)
CREATE INDEX stock_adjustments_org_id_warehouse_id_idx ON pharma.stock_adjustments USING btree (org_id, warehouse_id)
CREATE UNIQUE INDEX stock_adjustments_pkey ON pharma.stock_adjustments USING btree (id)
```

## stock_adjustment_items

Inventory · Variance — stock adjustment items

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| adjustment_id | uuid | no | — |
| batch_id | uuid | no | — |
| difference | numeric(20,6) | no | — |

```sql
stock_adjustment_items_difference_check  CHECK ((difference <> 'NaN'::numeric))
stock_adjustment_items_difference_check1  CHECK ((difference <> (0)::numeric))
stock_adjustment_items_org_id_adjustment_id_fkey  FOREIGN KEY (org_id, adjustment_id) REFERENCES stock_adjustments(org_id, id) ON DELETE RESTRICT
stock_adjustment_items_org_id_batch_id_fkey  FOREIGN KEY (org_id, batch_id) REFERENCES inventory_batches(org_id, id) ON DELETE RESTRICT
stock_adjustment_items_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
stock_adjustment_items_org_id_id_key  UNIQUE (org_id, id)
stock_adjustment_items_pkey  PRIMARY KEY (id)
CREATE INDEX stock_adjustment_items_org_id_adjustment_id_idx ON pharma.stock_adjustment_items USING btree (org_id, adjustment_id)
CREATE INDEX stock_adjustment_items_org_id_batch_id_idx ON pharma.stock_adjustment_items USING btree (org_id, batch_id)
CREATE UNIQUE INDEX stock_adjustment_items_org_id_id_key ON pharma.stock_adjustment_items USING btree (org_id, id)
CREATE UNIQUE INDEX stock_adjustment_items_pkey ON pharma.stock_adjustment_items USING btree (id)
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.stock_adjustment_items FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## reorder_rules

Inventory · Threshold — reorder rules

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| warehouse_id | uuid | no | — |
| product_id | uuid | no | — |
| minimum | numeric(20,6) | no | 0 |
| target | numeric(20,6) | no | — |

```sql
reorder_rules_check  CHECK ((target >= minimum))
reorder_rules_minimum_check  CHECK (((minimum >= (0)::numeric) AND (minimum <> 'NaN'::numeric)))
reorder_rules_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
reorder_rules_org_id_id_key  UNIQUE (org_id, id)
reorder_rules_org_id_product_id_fkey  FOREIGN KEY (org_id, product_id) REFERENCES products(org_id, id) ON DELETE RESTRICT
reorder_rules_org_id_warehouse_id_fkey  FOREIGN KEY (org_id, warehouse_id) REFERENCES warehouses(org_id, id) ON DELETE RESTRICT
reorder_rules_org_id_warehouse_id_product_id_key  UNIQUE (org_id, warehouse_id, product_id)
reorder_rules_pkey  PRIMARY KEY (id)
reorder_rules_target_check  CHECK (((target > (0)::numeric) AND (target <> 'NaN'::numeric)))
CREATE UNIQUE INDEX reorder_rules_org_id_id_key ON pharma.reorder_rules USING btree (org_id, id)
CREATE INDEX reorder_rules_org_id_product_id_idx ON pharma.reorder_rules USING btree (org_id, product_id)
CREATE UNIQUE INDEX reorder_rules_org_id_warehouse_id_product_id_key ON pharma.reorder_rules USING btree (org_id, warehouse_id, product_id)
CREATE UNIQUE INDEX reorder_rules_pkey ON pharma.reorder_rules USING btree (id)
```

## sales

POS · Ticket — sales

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| posted_at | timestamp with time zone | yes | — |
| number | text | no | — |
| branch_id | uuid | no | — |
| warehouse_id | uuid | no | — |
| customer_id | uuid | yes | — |
| wholesale_id | uuid | yes | — |
| status | text | no | 'draft'::text |
| currency | text | no | 'THB'::text |
| total | numeric(18,2) | no | — |

```sql
complete  TRIGGER DEFERRABLE INITIALLY DEFERRED
sales_currency_check  CHECK ((currency = 'THB'::text))
sales_number_check  CHECK ((btrim(number) <> ''::text))
sales_org_id_branch_id_fkey  FOREIGN KEY (org_id, branch_id) REFERENCES branches(org_id, id) ON DELETE RESTRICT
sales_org_id_customer_id_fkey  FOREIGN KEY (org_id, customer_id) REFERENCES customers(org_id, id) ON DELETE RESTRICT
sales_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
sales_org_id_id_branch_id_key  UNIQUE (org_id, id, branch_id)
sales_org_id_id_key  UNIQUE (org_id, id)
sales_org_id_number_key  UNIQUE (org_id, number)
sales_org_id_warehouse_id_branch_id_fkey  FOREIGN KEY (org_id, warehouse_id, branch_id) REFERENCES warehouses(org_id, id, branch_id) ON DELETE RESTRICT
sales_org_id_wholesale_id_fkey  FOREIGN KEY (org_id, wholesale_id) REFERENCES wholesale_orders(org_id, id) ON DELETE RESTRICT
sales_pkey  PRIMARY KEY (id)
sales_status_check  CHECK ((status = ANY (ARRAY['draft'::text, 'suspended'::text, 'posted'::text, 'cancelled'::text, 'pending'::text, 'done'::text, 'failed'::text])))
sales_total_check  CHECK (((total >= (0)::numeric) AND (total <> 'NaN'::numeric)))
CREATE INDEX posted_sales ON pharma.sales USING btree (org_id, branch_id, posted_at DESC, id) WHERE (status = 'posted'::text)
CREATE INDEX sale_history ON pharma.sales USING btree (org_id, branch_id, created_at DESC)
CREATE INDEX sales_org_id_branch_id_idx ON pharma.sales USING btree (org_id, branch_id)
CREATE INDEX sales_org_id_customer_id_idx ON pharma.sales USING btree (org_id, customer_id)
CREATE UNIQUE INDEX sales_org_id_id_branch_id_key ON pharma.sales USING btree (org_id, id, branch_id)
CREATE UNIQUE INDEX sales_org_id_id_key ON pharma.sales USING btree (org_id, id)
CREATE UNIQUE INDEX sales_org_id_number_key ON pharma.sales USING btree (org_id, number)
CREATE INDEX sales_org_id_warehouse_id_branch_id_idx ON pharma.sales USING btree (org_id, warehouse_id, branch_id)
CREATE INDEX sales_org_id_wholesale_id_idx ON pharma.sales USING btree (org_id, wholesale_id)
CREATE UNIQUE INDEX sales_pkey ON pharma.sales USING btree (id)
CREATE TRIGGER audit AFTER INSERT OR UPDATE ON pharma.sales FOR EACH ROW EXECUTE FUNCTION log_change()
CREATE CONSTRAINT TRIGGER complete AFTER INSERT OR UPDATE ON pharma.sales DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION check_ticket()
CREATE TRIGGER posted BEFORE DELETE OR UPDATE ON pharma.sales FOR EACH ROW WHEN ((old.status = 'posted'::text)) EXECUTE FUNCTION immutable_row()
CREATE TRIGGER stamp_sale BEFORE INSERT OR UPDATE ON pharma.sales FOR EACH ROW EXECUTE FUNCTION stamp_sale()
```

## sale_items

POS · Charge — sale items

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| sale_id | uuid | no | — |
| unit_id | uuid | no | — |
| product_id | uuid | no | — |
| quantity | numeric(20,6) | no | — |
| factor | numeric(20,6) | no | — |
| unit_price | numeric(18,2) | no | — |
| discount | numeric(18,2) | no | — |

```sql
complete  TRIGGER DEFERRABLE INITIALLY DEFERRED
sale_items_check  CHECK ((discount <= round((quantity * unit_price), 2)))
sale_items_discount_check  CHECK (((discount >= (0)::numeric) AND (discount <> 'NaN'::numeric)))
sale_items_factor_check  CHECK (((factor > (0)::numeric) AND (factor <> 'NaN'::numeric)))
sale_items_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
sale_items_org_id_id_key  UNIQUE (org_id, id)
sale_items_org_id_id_product_id_key  UNIQUE (org_id, id, product_id)
sale_items_org_id_product_id_fkey  FOREIGN KEY (org_id, product_id) REFERENCES products(org_id, id) ON DELETE RESTRICT
sale_items_org_id_sale_id_fkey  FOREIGN KEY (org_id, sale_id) REFERENCES sales(org_id, id) ON DELETE RESTRICT
sale_items_org_id_unit_id_product_id_fkey  FOREIGN KEY (org_id, unit_id, product_id) REFERENCES product_units(org_id, id, product_id) ON DELETE RESTRICT
sale_items_pkey  PRIMARY KEY (id)
sale_items_quantity_check  CHECK (((quantity > (0)::numeric) AND (quantity <> 'NaN'::numeric)))
sale_items_unit_price_check  CHECK (((unit_price >= (0)::numeric) AND (unit_price <> 'NaN'::numeric)))
CREATE UNIQUE INDEX sale_items_org_id_id_key ON pharma.sale_items USING btree (org_id, id)
CREATE UNIQUE INDEX sale_items_org_id_id_product_id_key ON pharma.sale_items USING btree (org_id, id, product_id)
CREATE INDEX sale_items_org_id_product_id_idx ON pharma.sale_items USING btree (org_id, product_id)
CREATE INDEX sale_items_org_id_sale_id_idx ON pharma.sale_items USING btree (org_id, sale_id)
CREATE INDEX sale_items_org_id_unit_id_product_id_idx ON pharma.sale_items USING btree (org_id, unit_id, product_id)
CREATE UNIQUE INDEX sale_items_pkey ON pharma.sale_items USING btree (id)
CREATE CONSTRAINT TRIGGER complete AFTER INSERT OR UPDATE ON pharma.sale_items DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION check_ticket()
CREATE TRIGGER conversion BEFORE INSERT OR UPDATE OF unit_id, factor, product_id ON pharma.sale_items FOR EACH ROW EXECUTE FUNCTION check_factor()
CREATE TRIGGER frozen BEFORE DELETE OR UPDATE ON pharma.sale_items FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## sale_item_batch_allocations

POS · Dispensing — sale item batch allocations

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| item_id | uuid | no | — |
| product_id | uuid | no | — |
| batch_id | uuid | no | — |
| quantity | numeric(20,6) | no | — |

```sql
complete  TRIGGER DEFERRABLE INITIALLY DEFERRED
sale_item_batch_allocations_org_id_batch_id_product_id_fkey  FOREIGN KEY (org_id, batch_id, product_id) REFERENCES inventory_batches(org_id, id, product_id) ON DELETE RESTRICT
sale_item_batch_allocations_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
sale_item_batch_allocations_org_id_id_key  UNIQUE (org_id, id)
sale_item_batch_allocations_org_id_item_id_batch_id_key  UNIQUE (org_id, item_id, batch_id)
sale_item_batch_allocations_org_id_item_id_product_id_fkey  FOREIGN KEY (org_id, item_id, product_id) REFERENCES sale_items(org_id, id, product_id) ON DELETE RESTRICT
sale_item_batch_allocations_org_id_product_id_fkey  FOREIGN KEY (org_id, product_id) REFERENCES products(org_id, id) ON DELETE RESTRICT
sale_item_batch_allocations_pkey  PRIMARY KEY (id)
sale_item_batch_allocations_quantity_check  CHECK (((quantity > (0)::numeric) AND (quantity <> 'NaN'::numeric)))
CREATE INDEX sale_item_batch_allocations_org_id_batch_id_product_id_idx ON pharma.sale_item_batch_allocations USING btree (org_id, batch_id, product_id)
CREATE UNIQUE INDEX sale_item_batch_allocations_org_id_id_key ON pharma.sale_item_batch_allocations USING btree (org_id, id)
CREATE UNIQUE INDEX sale_item_batch_allocations_org_id_item_id_batch_id_key ON pharma.sale_item_batch_allocations USING btree (org_id, item_id, batch_id)
CREATE INDEX sale_item_batch_allocations_org_id_item_id_product_id_idx ON pharma.sale_item_batch_allocations USING btree (org_id, item_id, product_id)
CREATE INDEX sale_item_batch_allocations_org_id_product_id_idx ON pharma.sale_item_batch_allocations USING btree (org_id, product_id)
CREATE UNIQUE INDEX sale_item_batch_allocations_pkey ON pharma.sale_item_batch_allocations USING btree (id)
CREATE CONSTRAINT TRIGGER complete AFTER INSERT ON pharma.sale_item_batch_allocations DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION check_ticket()
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.sale_item_batch_allocations FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## quarantine_items

POS · Isolation — quarantine items

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| returned_id | uuid | no | — |
| adjustment_id | uuid | no | — |
| cost | numeric(18,2) | no | — |

```sql
quarantine_items_cost_check  CHECK (((cost >= (0)::numeric) AND (cost <> 'NaN'::numeric)))
quarantine_items_org_id_adjustment_id_fkey  FOREIGN KEY (org_id, adjustment_id) REFERENCES stock_adjustment_items(org_id, id) ON DELETE RESTRICT
quarantine_items_org_id_adjustment_id_key  UNIQUE (org_id, adjustment_id)
quarantine_items_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
quarantine_items_org_id_id_key  UNIQUE (org_id, id)
quarantine_items_org_id_returned_id_fkey  FOREIGN KEY (org_id, returned_id) REFERENCES sales_return_items(org_id, id) ON DELETE RESTRICT
quarantine_items_org_id_returned_id_key  UNIQUE (org_id, returned_id)
quarantine_items_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX quarantine_items_org_id_adjustment_id_key ON pharma.quarantine_items USING btree (org_id, adjustment_id)
CREATE UNIQUE INDEX quarantine_items_org_id_id_key ON pharma.quarantine_items USING btree (org_id, id)
CREATE UNIQUE INDEX quarantine_items_org_id_returned_id_key ON pharma.quarantine_items USING btree (org_id, returned_id)
CREATE UNIQUE INDEX quarantine_items_pkey ON pharma.quarantine_items USING btree (id)
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.quarantine_items FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## quarantine_disposals

POS · Disposal — quarantine disposals

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| item_id | uuid | no | — |
| employee_id | uuid | no | — |
| reason | text | no | — |

```sql
quarantine_disposals_org_id_employee_id_fkey  FOREIGN KEY (org_id, employee_id) REFERENCES employees(org_id, id) ON DELETE RESTRICT
quarantine_disposals_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
quarantine_disposals_org_id_id_key  UNIQUE (org_id, id)
quarantine_disposals_org_id_item_id_fkey  FOREIGN KEY (org_id, item_id) REFERENCES quarantine_items(org_id, id) ON DELETE RESTRICT
quarantine_disposals_org_id_item_id_key  UNIQUE (org_id, item_id)
quarantine_disposals_pkey  PRIMARY KEY (id)
quarantine_disposals_reason_check  CHECK ((btrim(reason) <> ''::text))
CREATE INDEX quarantine_disposals_org_id_employee_id_idx ON pharma.quarantine_disposals USING btree (org_id, employee_id)
CREATE UNIQUE INDEX quarantine_disposals_org_id_id_key ON pharma.quarantine_disposals USING btree (org_id, id)
CREATE UNIQUE INDEX quarantine_disposals_org_id_item_id_key ON pharma.quarantine_disposals USING btree (org_id, item_id)
CREATE UNIQUE INDEX quarantine_disposals_pkey ON pharma.quarantine_disposals USING btree (id)
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.quarantine_disposals FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## sales_returns

POS · Reversal — sales returns

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| reason | text | yes | — |
| sale_id | uuid | no | — |
| number | text | no | — |
| total | numeric(18,2) | no | — |

```sql
sales_returns_number_check  CHECK ((btrim(number) <> ''::text))
sales_returns_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
sales_returns_org_id_id_key  UNIQUE (org_id, id)
sales_returns_org_id_number_key  UNIQUE (org_id, number)
sales_returns_org_id_sale_id_fkey  FOREIGN KEY (org_id, sale_id) REFERENCES sales(org_id, id) ON DELETE RESTRICT
sales_returns_pkey  PRIMARY KEY (id)
sales_returns_reason_check  CHECK ((btrim(reason) <> ''::text))
sales_returns_total_check  CHECK (((total >= (0)::numeric) AND (total <> 'NaN'::numeric)))
CREATE UNIQUE INDEX sales_returns_org_id_id_key ON pharma.sales_returns USING btree (org_id, id)
CREATE UNIQUE INDEX sales_returns_org_id_number_key ON pharma.sales_returns USING btree (org_id, number)
CREATE INDEX sales_returns_org_id_sale_id_idx ON pharma.sales_returns USING btree (org_id, sale_id)
CREATE UNIQUE INDEX sales_returns_pkey ON pharma.sales_returns USING btree (id)
CREATE TRIGGER frozen BEFORE DELETE OR UPDATE ON pharma.sales_returns FOR EACH ROW EXECUTE FUNCTION immutable_row()
CREATE TRIGGER return_limit BEFORE INSERT ON pharma.sales_returns FOR EACH ROW EXECUTE FUNCTION check_return()
```

## sales_return_items

POS · Restock — sales return items

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| return_id | uuid | no | — |
| allocation_id | uuid | no | — |
| quantity | numeric(20,6) | no | — |
| amount | numeric(18,2) | no | — |

```sql
sales_return_items_amount_check  CHECK (((amount >= (0)::numeric) AND (amount <> 'NaN'::numeric)))
sales_return_items_org_id_allocation_id_fkey  FOREIGN KEY (org_id, allocation_id) REFERENCES sale_item_batch_allocations(org_id, id) ON DELETE RESTRICT
sales_return_items_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
sales_return_items_org_id_id_key  UNIQUE (org_id, id)
sales_return_items_org_id_return_id_fkey  FOREIGN KEY (org_id, return_id) REFERENCES sales_returns(org_id, id) ON DELETE RESTRICT
sales_return_items_pkey  PRIMARY KEY (id)
sales_return_items_quantity_check  CHECK (((quantity > (0)::numeric) AND (quantity <> 'NaN'::numeric)))
CREATE INDEX sales_return_items_org_id_allocation_id_idx ON pharma.sales_return_items USING btree (org_id, allocation_id)
CREATE UNIQUE INDEX sales_return_items_org_id_id_key ON pharma.sales_return_items USING btree (org_id, id)
CREATE INDEX sales_return_items_org_id_return_id_idx ON pharma.sales_return_items USING btree (org_id, return_id)
CREATE UNIQUE INDEX sales_return_items_pkey ON pharma.sales_return_items USING btree (id)
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.sales_return_items FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## discounts

POS · Allowance — discounts

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| item_id | uuid | no | — |
| promotion_id | uuid | yes | — |
| reason | text | no | — |
| amount | numeric(18,2) | no | — |

```sql
discounts_amount_check  CHECK (((amount >= (0)::numeric) AND (amount <> 'NaN'::numeric)))
discounts_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
discounts_org_id_id_key  UNIQUE (org_id, id)
discounts_org_id_item_id_fkey  FOREIGN KEY (org_id, item_id) REFERENCES sale_items(org_id, id) ON DELETE RESTRICT
discounts_org_id_promotion_id_fkey  FOREIGN KEY (org_id, promotion_id) REFERENCES promotions(org_id, id) ON DELETE RESTRICT
discounts_pkey  PRIMARY KEY (id)
discounts_reason_check  CHECK ((btrim(reason) <> ''::text))
CREATE UNIQUE INDEX discounts_org_id_id_key ON pharma.discounts USING btree (org_id, id)
CREATE INDEX discounts_org_id_item_id_idx ON pharma.discounts USING btree (org_id, item_id)
CREATE INDEX discounts_org_id_promotion_id_idx ON pharma.discounts USING btree (org_id, promotion_id)
CREATE UNIQUE INDEX discounts_pkey ON pharma.discounts USING btree (id)
```

## promotions

POS · Campaign — promotions

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| code | text | no | — |
| starts_at | timestamp with time zone | no | — |
| ends_at | timestamp with time zone | no | — |

```sql
promotions_check  CHECK ((ends_at > starts_at))
promotions_code_check  CHECK ((btrim(code) <> ''::text))
promotions_org_id_code_key  UNIQUE (org_id, code)
promotions_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
promotions_org_id_id_key  UNIQUE (org_id, id)
promotions_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX promotions_org_id_code_key ON pharma.promotions USING btree (org_id, code)
CREATE UNIQUE INDEX promotions_org_id_id_key ON pharma.promotions USING btree (org_id, id)
CREATE UNIQUE INDEX promotions_pkey ON pharma.promotions USING btree (id)
```

## deliveries

Wholesale · Delivery — deliveries

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| item_id | uuid | no | — |
| quantity | numeric(20,6) | no | — |
| employee_id | uuid | no | — |
| reference | text | no | — |

```sql
deliveries_org_id_employee_id_fkey  FOREIGN KEY (org_id, employee_id) REFERENCES employees(org_id, id) ON DELETE RESTRICT
deliveries_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
deliveries_org_id_id_key  UNIQUE (org_id, id)
deliveries_org_id_item_id_fkey  FOREIGN KEY (org_id, item_id) REFERENCES sale_items(org_id, id) ON DELETE RESTRICT
deliveries_org_id_item_id_reference_key  UNIQUE (org_id, item_id, reference)
deliveries_pkey  PRIMARY KEY (id)
deliveries_quantity_check  CHECK (((quantity > (0)::numeric) AND (quantity <> 'NaN'::numeric)))
deliveries_reference_check  CHECK ((btrim(reference) <> ''::text))
CREATE INDEX deliveries_org_id_employee_id_idx ON pharma.deliveries USING btree (org_id, employee_id)
CREATE UNIQUE INDEX deliveries_org_id_id_key ON pharma.deliveries USING btree (org_id, id)
CREATE UNIQUE INDEX deliveries_org_id_item_id_reference_key ON pharma.deliveries USING btree (org_id, item_id, reference)
CREATE UNIQUE INDEX deliveries_pkey ON pharma.deliveries USING btree (id)
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.deliveries FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## wholesale_orders

Wholesale · Order — wholesale orders

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| customer_id | uuid | no | — |
| branch_id | uuid | no | — |
| number | text | no | — |
| status | text | no | 'draft'::text |
| total | numeric(18,2) | no | — |
| currency | text | no | 'THB'::text |

```sql
wholesale_orders_currency_check  CHECK ((currency = 'THB'::text))
wholesale_orders_number_check  CHECK ((btrim(number) <> ''::text))
wholesale_orders_org_id_branch_id_fkey  FOREIGN KEY (org_id, branch_id) REFERENCES branches(org_id, id) ON DELETE RESTRICT
wholesale_orders_org_id_customer_id_fkey  FOREIGN KEY (org_id, customer_id) REFERENCES customers(org_id, id) ON DELETE RESTRICT
wholesale_orders_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
wholesale_orders_org_id_id_key  UNIQUE (org_id, id)
wholesale_orders_org_id_number_key  UNIQUE (org_id, number)
wholesale_orders_pkey  PRIMARY KEY (id)
wholesale_orders_status_check  CHECK ((status = ANY (ARRAY['draft'::text, 'suspended'::text, 'posted'::text, 'cancelled'::text, 'pending'::text, 'done'::text, 'failed'::text])))
wholesale_orders_total_check  CHECK (((total >= (0)::numeric) AND (total <> 'NaN'::numeric)))
CREATE INDEX wholesale_orders_org_id_branch_id_idx ON pharma.wholesale_orders USING btree (org_id, branch_id)
CREATE INDEX wholesale_orders_org_id_customer_id_idx ON pharma.wholesale_orders USING btree (org_id, customer_id)
CREATE UNIQUE INDEX wholesale_orders_org_id_id_key ON pharma.wholesale_orders USING btree (org_id, id)
CREATE UNIQUE INDEX wholesale_orders_org_id_number_key ON pharma.wholesale_orders USING btree (org_id, number)
CREATE UNIQUE INDEX wholesale_orders_pkey ON pharma.wholesale_orders USING btree (id)
```

## wholesale_order_items

Wholesale · Demand — wholesale order items

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| order_id | uuid | no | — |
| unit_id | uuid | no | — |
| quantity | numeric(20,6) | no | — |
| unit_price | numeric(18,2) | no | — |

```sql
wholesale_order_items_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
wholesale_order_items_org_id_id_key  UNIQUE (org_id, id)
wholesale_order_items_org_id_order_id_fkey  FOREIGN KEY (org_id, order_id) REFERENCES wholesale_orders(org_id, id) ON DELETE RESTRICT
wholesale_order_items_org_id_unit_id_fkey  FOREIGN KEY (org_id, unit_id) REFERENCES product_units(org_id, id) ON DELETE RESTRICT
wholesale_order_items_pkey  PRIMARY KEY (id)
wholesale_order_items_quantity_check  CHECK (((quantity > (0)::numeric) AND (quantity <> 'NaN'::numeric)))
wholesale_order_items_unit_price_check  CHECK (((unit_price >= (0)::numeric) AND (unit_price <> 'NaN'::numeric)))
CREATE UNIQUE INDEX wholesale_order_items_org_id_id_key ON pharma.wholesale_order_items USING btree (org_id, id)
CREATE INDEX wholesale_order_items_org_id_order_id_idx ON pharma.wholesale_order_items USING btree (org_id, order_id)
CREATE INDEX wholesale_order_items_org_id_unit_id_idx ON pharma.wholesale_order_items USING btree (org_id, unit_id)
CREATE UNIQUE INDEX wholesale_order_items_pkey ON pharma.wholesale_order_items USING btree (id)
```

## wholesale_order_allocations

Wholesale · Earmark — wholesale order allocations

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| item_id | uuid | no | — |
| reservation_id | uuid | no | — |

```sql
wholesale_order_allocations_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
wholesale_order_allocations_org_id_id_key  UNIQUE (org_id, id)
wholesale_order_allocations_org_id_item_id_fkey  FOREIGN KEY (org_id, item_id) REFERENCES wholesale_order_items(org_id, id) ON DELETE RESTRICT
wholesale_order_allocations_org_id_reservation_id_fkey  FOREIGN KEY (org_id, reservation_id) REFERENCES stock_reservations(org_id, id) ON DELETE RESTRICT
wholesale_order_allocations_org_id_reservation_id_key  UNIQUE (org_id, reservation_id)
wholesale_order_allocations_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX wholesale_order_allocations_org_id_id_key ON pharma.wholesale_order_allocations USING btree (org_id, id)
CREATE INDEX wholesale_order_allocations_org_id_item_id_idx ON pharma.wholesale_order_allocations USING btree (org_id, item_id)
CREATE UNIQUE INDEX wholesale_order_allocations_org_id_reservation_id_key ON pharma.wholesale_order_allocations USING btree (org_id, reservation_id)
CREATE UNIQUE INDEX wholesale_order_allocations_pkey ON pharma.wholesale_order_allocations USING btree (id)
```

## customer_groups

Wholesale · Segment — customer groups

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| name | text | no | — |

```sql
customer_groups_name_check  CHECK ((btrim(name) <> ''::text))
customer_groups_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
customer_groups_org_id_id_key  UNIQUE (org_id, id)
customer_groups_org_id_name_key  UNIQUE (org_id, name)
customer_groups_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX customer_groups_org_id_id_key ON pharma.customer_groups USING btree (org_id, id)
CREATE UNIQUE INDEX customer_groups_org_id_name_key ON pharma.customer_groups USING btree (org_id, name)
CREATE UNIQUE INDEX customer_groups_pkey ON pharma.customer_groups USING btree (id)
```

## customer_price_lists

Wholesale · Pricing — customer price lists

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| customer_id | uuid | no | — |
| list_id | uuid | no | — |

```sql
customer_price_lists_org_id_customer_id_fkey  FOREIGN KEY (org_id, customer_id) REFERENCES customers(org_id, id) ON DELETE RESTRICT
customer_price_lists_org_id_customer_id_list_id_key  UNIQUE (org_id, customer_id, list_id)
customer_price_lists_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
customer_price_lists_org_id_id_key  UNIQUE (org_id, id)
customer_price_lists_org_id_list_id_fkey  FOREIGN KEY (org_id, list_id) REFERENCES price_lists(org_id, id) ON DELETE RESTRICT
customer_price_lists_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX customer_price_lists_org_id_customer_id_list_id_key ON pharma.customer_price_lists USING btree (org_id, customer_id, list_id)
CREATE UNIQUE INDEX customer_price_lists_org_id_id_key ON pharma.customer_price_lists USING btree (org_id, id)
CREATE INDEX customer_price_lists_org_id_list_id_idx ON pharma.customer_price_lists USING btree (org_id, list_id)
CREATE UNIQUE INDEX customer_price_lists_pkey ON pharma.customer_price_lists USING btree (id)
```

## customer_credit_limits

Wholesale · Ceiling — customer credit limits

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| customer_id | uuid | no | — |
| amount | numeric(18,2) | no | — |
| currency | text | no | 'THB'::text |

```sql
customer_credit_limits_amount_check  CHECK (((amount >= (0)::numeric) AND (amount <> 'NaN'::numeric)))
customer_credit_limits_currency_check  CHECK ((currency = 'THB'::text))
customer_credit_limits_org_id_customer_id_fkey  FOREIGN KEY (org_id, customer_id) REFERENCES customers(org_id, id) ON DELETE RESTRICT
customer_credit_limits_org_id_customer_id_key  UNIQUE (org_id, customer_id)
customer_credit_limits_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
customer_credit_limits_org_id_id_key  UNIQUE (org_id, id)
customer_credit_limits_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX customer_credit_limits_org_id_customer_id_key ON pharma.customer_credit_limits USING btree (org_id, customer_id)
CREATE UNIQUE INDEX customer_credit_limits_org_id_id_key ON pharma.customer_credit_limits USING btree (org_id, id)
CREATE UNIQUE INDEX customer_credit_limits_pkey ON pharma.customer_credit_limits USING btree (id)
```

## customers

Customers · Buyer — customers

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| credit_days | bigint | yes | — |
| code | text | no | — |
| name | text | no | — |
| group_id | uuid | yes | — |
| archived_at | timestamp with time zone | yes | — |

```sql
customers_code_check  CHECK ((btrim(code) <> ''::text))
customers_name_check  CHECK ((btrim(name) <> ''::text))
customers_org_id_code_key  UNIQUE (org_id, code)
customers_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
customers_org_id_group_id_fkey  FOREIGN KEY (org_id, group_id) REFERENCES customer_groups(org_id, id) ON DELETE RESTRICT
customers_org_id_id_key  UNIQUE (org_id, id)
customers_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX customers_org_id_code_key ON pharma.customers USING btree (org_id, code)
CREATE INDEX customers_org_id_group_id_idx ON pharma.customers USING btree (org_id, group_id)
CREATE UNIQUE INDEX customers_org_id_id_key ON pharma.customers USING btree (org_id, id)
CREATE UNIQUE INDEX customers_pkey ON pharma.customers USING btree (id)
```

## customer_addresses

Customers · Destination — customer addresses

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| customer_id | uuid | no | — |
| address | text | no | — |

```sql
customer_addresses_address_check  CHECK ((btrim(address) <> ''::text))
customer_addresses_org_id_customer_id_fkey  FOREIGN KEY (org_id, customer_id) REFERENCES customers(org_id, id) ON DELETE RESTRICT
customer_addresses_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
customer_addresses_org_id_id_key  UNIQUE (org_id, id)
customer_addresses_pkey  PRIMARY KEY (id)
CREATE INDEX customer_addresses_org_id_customer_id_idx ON pharma.customer_addresses USING btree (org_id, customer_id)
CREATE UNIQUE INDEX customer_addresses_org_id_id_key ON pharma.customer_addresses USING btree (org_id, id)
CREATE UNIQUE INDEX customer_addresses_pkey ON pharma.customer_addresses USING btree (id)
```

## customer_contacts

Customers · Channel — customer contacts

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| customer_id | uuid | no | — |
| channel | text | no | — |
| contact_value | text | no | — |

```sql
customer_contacts_channel_check  CHECK ((btrim(channel) <> ''::text))
customer_contacts_contact_value_check  CHECK ((btrim(contact_value) <> ''::text))
customer_contacts_org_id_customer_id_fkey  FOREIGN KEY (org_id, customer_id) REFERENCES customers(org_id, id) ON DELETE RESTRICT
customer_contacts_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
customer_contacts_org_id_id_key  UNIQUE (org_id, id)
customer_contacts_pkey  PRIMARY KEY (id)
CREATE INDEX customer_contacts_org_id_customer_id_idx ON pharma.customer_contacts USING btree (org_id, customer_id)
CREATE UNIQUE INDEX customer_contacts_org_id_id_key ON pharma.customer_contacts USING btree (org_id, id)
CREATE UNIQUE INDEX customer_contacts_pkey ON pharma.customer_contacts USING btree (id)
```

## customer_memberships

Customers · Loyalty — customer memberships

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| customer_id | uuid | no | — |
| number | text | no | — |

```sql
customer_memberships_number_check  CHECK ((btrim(number) <> ''::text))
customer_memberships_org_id_customer_id_fkey  FOREIGN KEY (org_id, customer_id) REFERENCES customers(org_id, id) ON DELETE RESTRICT
customer_memberships_org_id_customer_id_key  UNIQUE (org_id, customer_id)
customer_memberships_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
customer_memberships_org_id_id_key  UNIQUE (org_id, id)
customer_memberships_org_id_number_key  UNIQUE (org_id, number)
customer_memberships_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX customer_memberships_org_id_customer_id_key ON pharma.customer_memberships USING btree (org_id, customer_id)
CREATE UNIQUE INDEX customer_memberships_org_id_id_key ON pharma.customer_memberships USING btree (org_id, id)
CREATE UNIQUE INDEX customer_memberships_org_id_number_key ON pharma.customer_memberships USING btree (org_id, number)
CREATE UNIQUE INDEX customer_memberships_pkey ON pharma.customer_memberships USING btree (id)
```

## payment_methods

Payments · Tender — payment methods

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| code | text | no | — |

```sql
payment_methods_code_check  CHECK ((btrim(code) <> ''::text))
payment_methods_org_id_code_key  UNIQUE (org_id, code)
payment_methods_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
payment_methods_org_id_id_key  UNIQUE (org_id, id)
payment_methods_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX payment_methods_org_id_code_key ON pharma.payment_methods USING btree (org_id, code)
CREATE UNIQUE INDEX payment_methods_org_id_id_key ON pharma.payment_methods USING btree (org_id, id)
CREATE UNIQUE INDEX payment_methods_pkey ON pharma.payment_methods USING btree (id)
```

## payments

Payments · Collection — payments

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| request_key | text | no | — |
| branch_id | uuid | no | — |
| method_id | uuid | no | — |
| amount | numeric(18,2) | no | — |
| currency | text | no | 'THB'::text |

```sql
payments_amount_check  CHECK (((amount >= (0)::numeric) AND (amount <> 'NaN'::numeric)))
payments_amount_check1  CHECK ((amount > (0)::numeric))
payments_currency_check  CHECK ((currency = 'THB'::text))
payments_org_id_branch_id_fkey  FOREIGN KEY (org_id, branch_id) REFERENCES branches(org_id, id) ON DELETE RESTRICT
payments_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
payments_org_id_id_key  UNIQUE (org_id, id)
payments_org_id_method_id_fkey  FOREIGN KEY (org_id, method_id) REFERENCES payment_methods(org_id, id) ON DELETE RESTRICT
payments_org_id_request_key_key  UNIQUE (org_id, request_key)
payments_pkey  PRIMARY KEY (id)
payments_request_key_check  CHECK ((btrim(request_key) <> ''::text))
CREATE INDEX payments_org_id_branch_id_idx ON pharma.payments USING btree (org_id, branch_id)
CREATE UNIQUE INDEX payments_org_id_id_key ON pharma.payments USING btree (org_id, id)
CREATE INDEX payments_org_id_method_id_idx ON pharma.payments USING btree (org_id, method_id)
CREATE UNIQUE INDEX payments_org_id_request_key_key ON pharma.payments USING btree (org_id, request_key)
CREATE UNIQUE INDEX payments_pkey ON pharma.payments USING btree (id)
CREATE TRIGGER audit AFTER INSERT OR UPDATE ON pharma.payments FOR EACH ROW EXECUTE FUNCTION log_change()
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.payments FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## payment_allocations

Payments · Settlement — payment allocations

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| payment_id | uuid | no | — |
| sale_id | uuid | no | — |
| amount | numeric(18,2) | no | — |

```sql
payment_allocations_amount_check  CHECK (((amount >= (0)::numeric) AND (amount <> 'NaN'::numeric)))
payment_allocations_amount_check1  CHECK ((amount > (0)::numeric))
payment_allocations_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
payment_allocations_org_id_id_key  UNIQUE (org_id, id)
payment_allocations_org_id_payment_id_fkey  FOREIGN KEY (org_id, payment_id) REFERENCES payments(org_id, id) ON DELETE RESTRICT
payment_allocations_org_id_payment_id_sale_id_key  UNIQUE (org_id, payment_id, sale_id)
payment_allocations_org_id_sale_id_fkey  FOREIGN KEY (org_id, sale_id) REFERENCES sales(org_id, id) ON DELETE RESTRICT
payment_allocations_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX payment_allocations_org_id_id_key ON pharma.payment_allocations USING btree (org_id, id)
CREATE UNIQUE INDEX payment_allocations_org_id_payment_id_sale_id_key ON pharma.payment_allocations USING btree (org_id, payment_id, sale_id)
CREATE INDEX payment_allocations_org_id_sale_id_idx ON pharma.payment_allocations USING btree (org_id, sale_id)
CREATE UNIQUE INDEX payment_allocations_pkey ON pharma.payment_allocations USING btree (id)
CREATE TRIGGER allocate BEFORE INSERT ON pharma.payment_allocations FOR EACH ROW EXECUTE FUNCTION settle()
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.payment_allocations FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## refunds

Payments · Refund — refunds

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| request_key | text | no | — |
| payment_id | uuid | no | — |
| return_id | uuid | no | — |
| amount | numeric(18,2) | no | — |

```sql
refunds_amount_check  CHECK (((amount >= (0)::numeric) AND (amount <> 'NaN'::numeric)))
refunds_amount_check1  CHECK ((amount > (0)::numeric))
refunds_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
refunds_org_id_id_key  UNIQUE (org_id, id)
refunds_org_id_payment_id_fkey  FOREIGN KEY (org_id, payment_id) REFERENCES payments(org_id, id) ON DELETE RESTRICT
refunds_org_id_request_key_key  UNIQUE (org_id, request_key)
refunds_org_id_return_id_fkey  FOREIGN KEY (org_id, return_id) REFERENCES sales_returns(org_id, id) ON DELETE RESTRICT
refunds_pkey  PRIMARY KEY (id)
refunds_request_key_check  CHECK ((btrim(request_key) <> ''::text))
CREATE UNIQUE INDEX refunds_org_id_id_key ON pharma.refunds USING btree (org_id, id)
CREATE INDEX refunds_org_id_payment_id_idx ON pharma.refunds USING btree (org_id, payment_id)
CREATE UNIQUE INDEX refunds_org_id_request_key_key ON pharma.refunds USING btree (org_id, request_key)
CREATE INDEX refunds_org_id_return_id_idx ON pharma.refunds USING btree (org_id, return_id)
CREATE UNIQUE INDEX refunds_pkey ON pharma.refunds USING btree (id)
CREATE TRIGGER audit AFTER INSERT OR UPDATE ON pharma.refunds FOR EACH ROW EXECUTE FUNCTION log_change()
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.refunds FOR EACH ROW EXECUTE FUNCTION immutable_row()
CREATE TRIGGER repay BEFORE INSERT ON pharma.refunds FOR EACH ROW EXECUTE FUNCTION settle()
```

## operating_entries

Payments · Journal — operating entries

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| branch_id | uuid | no | — |
| employee_id | uuid | no | — |
| kind | text | no | — |
| category | text | no | — |
| amount | numeric(18,2) | no | — |
| reason | text | no | — |

```sql
operating_entries_amount_check  CHECK (((amount >= (0)::numeric) AND (amount <> 'NaN'::numeric)))
operating_entries_amount_check1  CHECK ((amount > (0)::numeric))
operating_entries_category_check  CHECK ((btrim(category) <> ''::text))
operating_entries_kind_check  CHECK ((btrim(kind) <> ''::text))
operating_entries_kind_check1  CHECK ((kind = ANY (ARRAY['income'::text, 'expense'::text])))
operating_entries_org_id_branch_id_fkey  FOREIGN KEY (org_id, branch_id) REFERENCES branches(org_id, id) ON DELETE RESTRICT
operating_entries_org_id_employee_id_fkey  FOREIGN KEY (org_id, employee_id) REFERENCES employees(org_id, id) ON DELETE RESTRICT
operating_entries_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
operating_entries_org_id_id_key  UNIQUE (org_id, id)
operating_entries_pkey  PRIMARY KEY (id)
operating_entries_reason_check  CHECK ((btrim(reason) <> ''::text))
CREATE INDEX operating_entries_org_id_branch_id_idx ON pharma.operating_entries USING btree (org_id, branch_id)
CREATE INDEX operating_entries_org_id_employee_id_idx ON pharma.operating_entries USING btree (org_id, employee_id)
CREATE UNIQUE INDEX operating_entries_org_id_id_key ON pharma.operating_entries USING btree (org_id, id)
CREATE UNIQUE INDEX operating_entries_pkey ON pharma.operating_entries USING btree (id)
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.operating_entries FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## cash_registers

Payments · Till — cash registers

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| branch_id | uuid | no | — |
| code | text | no | — |

```sql
cash_registers_code_check  CHECK ((btrim(code) <> ''::text))
cash_registers_org_id_branch_id_code_key  UNIQUE (org_id, branch_id, code)
cash_registers_org_id_branch_id_fkey  FOREIGN KEY (org_id, branch_id) REFERENCES branches(org_id, id) ON DELETE RESTRICT
cash_registers_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
cash_registers_org_id_id_key  UNIQUE (org_id, id)
cash_registers_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX cash_registers_org_id_branch_id_code_key ON pharma.cash_registers USING btree (org_id, branch_id, code)
CREATE UNIQUE INDEX cash_registers_org_id_id_key ON pharma.cash_registers USING btree (org_id, id)
CREATE UNIQUE INDEX cash_registers_pkey ON pharma.cash_registers USING btree (id)
```

## cash_sessions

Payments · Shift — cash sessions

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| register_id | uuid | no | — |
| employee_id | uuid | no | — |
| opening | numeric(18,2) | no | — |
| closed_at | timestamp with time zone | yes | — |
| expected | numeric(18,2) | yes | — |
| counted | numeric(18,2) | yes | — |
| difference | numeric(20,6) | yes | — |
| reason | text | yes | — |

```sql
cash_sessions_check  CHECK ((((closed_at IS NULL) AND (expected IS NULL) AND (counted IS NULL) AND (difference IS NULL)) OR ((closed_at IS NOT NULL) AND (expected IS NOT NULL) AND (counted IS NOT NULL) AND (difference IS NOT NULL) AND (difference = (counted - expected)) AND ((difference = (0)::numeric) OR (reason IS NOT NULL)))))
cash_sessions_counted_check  CHECK (((counted >= (0)::numeric) AND (counted <> 'NaN'::numeric)))
cash_sessions_difference_check  CHECK ((difference <> 'NaN'::numeric))
cash_sessions_expected_check  CHECK (((expected >= (0)::numeric) AND (expected <> 'NaN'::numeric)))
cash_sessions_opening_check  CHECK (((opening >= (0)::numeric) AND (opening <> 'NaN'::numeric)))
cash_sessions_org_id_employee_id_fkey  FOREIGN KEY (org_id, employee_id) REFERENCES employees(org_id, id) ON DELETE RESTRICT
cash_sessions_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
cash_sessions_org_id_id_key  UNIQUE (org_id, id)
cash_sessions_org_id_register_id_fkey  FOREIGN KEY (org_id, register_id) REFERENCES cash_registers(org_id, id) ON DELETE RESTRICT
cash_sessions_pkey  PRIMARY KEY (id)
cash_sessions_reason_check  CHECK ((btrim(reason) <> ''::text))
CREATE UNIQUE INDEX active_shift ON pharma.cash_sessions USING btree (org_id, register_id) WHERE (closed_at IS NULL)
CREATE INDEX cash_sessions_org_id_employee_id_idx ON pharma.cash_sessions USING btree (org_id, employee_id)
CREATE UNIQUE INDEX cash_sessions_org_id_id_key ON pharma.cash_sessions USING btree (org_id, id)
CREATE INDEX cash_sessions_org_id_register_id_idx ON pharma.cash_sessions USING btree (org_id, register_id)
CREATE UNIQUE INDEX cash_sessions_pkey ON pharma.cash_sessions USING btree (id)
```

## cash_movements

Payments · Cashflow — cash movements

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| session_id | uuid | no | — |
| amount | numeric(20,6) | no | — |
| payment_id | uuid | yes | — |
| reason | text | no | — |

```sql
cash_movements_amount_check  CHECK ((amount <> 'NaN'::numeric))
cash_movements_amount_check1  CHECK ((amount <> (0)::numeric))
cash_movements_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
cash_movements_org_id_id_key  UNIQUE (org_id, id)
cash_movements_org_id_payment_id_fkey  FOREIGN KEY (org_id, payment_id) REFERENCES payments(org_id, id) ON DELETE RESTRICT
cash_movements_org_id_session_id_fkey  FOREIGN KEY (org_id, session_id) REFERENCES cash_sessions(org_id, id) ON DELETE RESTRICT
cash_movements_pkey  PRIMARY KEY (id)
cash_movements_reason_check  CHECK ((btrim(reason) <> ''::text))
CREATE UNIQUE INDEX cash_movements_org_id_id_key ON pharma.cash_movements USING btree (org_id, id)
CREATE INDEX cash_movements_org_id_payment_id_idx ON pharma.cash_movements USING btree (org_id, payment_id)
CREATE INDEX cash_movements_org_id_session_id_idx ON pharma.cash_movements USING btree (org_id, session_id)
CREATE UNIQUE INDEX cash_movements_pkey ON pharma.cash_movements USING btree (id)
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.cash_movements FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## invoices

Documents · Billing — invoices

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| number | text | no | — |
| sale_id | uuid | no | — |
| total | numeric(18,2) | no | — |
| currency | text | no | 'THB'::text |
| due_on | date | yes | — |

```sql
invoices_currency_check  CHECK ((currency = 'THB'::text))
invoices_number_check  CHECK ((btrim(number) <> ''::text))
invoices_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
invoices_org_id_id_key  UNIQUE (org_id, id)
invoices_org_id_number_key  UNIQUE (org_id, number)
invoices_org_id_sale_id_fkey  FOREIGN KEY (org_id, sale_id) REFERENCES sales(org_id, id) ON DELETE RESTRICT
invoices_pkey  PRIMARY KEY (id)
invoices_total_check  CHECK (((total >= (0)::numeric) AND (total <> 'NaN'::numeric)))
CREATE UNIQUE INDEX invoices_org_id_id_key ON pharma.invoices USING btree (org_id, id)
CREATE UNIQUE INDEX invoices_org_id_number_key ON pharma.invoices USING btree (org_id, number)
CREATE INDEX invoices_org_id_sale_id_idx ON pharma.invoices USING btree (org_id, sale_id)
CREATE UNIQUE INDEX invoices_pkey ON pharma.invoices USING btree (id)
CREATE TRIGGER frozen BEFORE DELETE OR UPDATE ON pharma.invoices FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## invoice_items

Documents · Billed — invoice items

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| invoice_id | uuid | no | — |
| item_id | uuid | yes | — |
| description | text | no | — |
| unit | text | yes | — |
| quantity | numeric(20,6) | no | — |
| unit_price | numeric(18,2) | no | — |
| discount | numeric(18,2) | yes | — |
| tax_rate | numeric(18,2) | yes | — |
| tax | numeric(18,2) | no | — |

```sql
invoice_items_description_check  CHECK ((btrim(description) <> ''::text))
invoice_items_discount_check  CHECK (((discount >= (0)::numeric) AND (discount <> 'NaN'::numeric)))
invoice_items_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
invoice_items_org_id_id_key  UNIQUE (org_id, id)
invoice_items_org_id_invoice_id_fkey  FOREIGN KEY (org_id, invoice_id) REFERENCES invoices(org_id, id) ON DELETE RESTRICT
invoice_items_org_id_item_id_fkey  FOREIGN KEY (org_id, item_id) REFERENCES sale_items(org_id, id) ON DELETE RESTRICT
invoice_items_org_id_item_id_key  UNIQUE (org_id, item_id)
invoice_items_pkey  PRIMARY KEY (id)
invoice_items_quantity_check  CHECK (((quantity > (0)::numeric) AND (quantity <> 'NaN'::numeric)))
invoice_items_tax_check  CHECK (((tax >= (0)::numeric) AND (tax <> 'NaN'::numeric)))
invoice_items_tax_rate_check  CHECK (((tax_rate >= (0)::numeric) AND (tax_rate <> 'NaN'::numeric)))
invoice_items_tax_rate_check1  CHECK ((tax_rate <= (100)::numeric))
invoice_items_unit_check  CHECK ((btrim(unit) <> ''::text))
invoice_items_unit_price_check  CHECK (((unit_price >= (0)::numeric) AND (unit_price <> 'NaN'::numeric)))
CREATE UNIQUE INDEX invoice_items_org_id_id_key ON pharma.invoice_items USING btree (org_id, id)
CREATE INDEX invoice_items_org_id_invoice_id_idx ON pharma.invoice_items USING btree (org_id, invoice_id)
CREATE UNIQUE INDEX invoice_items_org_id_item_id_key ON pharma.invoice_items USING btree (org_id, item_id)
CREATE UNIQUE INDEX invoice_items_pkey ON pharma.invoice_items USING btree (id)
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.invoice_items FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## receipts

Documents · Proof — receipts

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| number | text | no | — |
| payment_id | uuid | no | — |

```sql
receipts_number_check  CHECK ((btrim(number) <> ''::text))
receipts_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
receipts_org_id_id_key  UNIQUE (org_id, id)
receipts_org_id_number_key  UNIQUE (org_id, number)
receipts_org_id_payment_id_fkey  FOREIGN KEY (org_id, payment_id) REFERENCES payments(org_id, id) ON DELETE RESTRICT
receipts_org_id_payment_id_key  UNIQUE (org_id, payment_id)
receipts_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX receipts_org_id_id_key ON pharma.receipts USING btree (org_id, id)
CREATE UNIQUE INDEX receipts_org_id_number_key ON pharma.receipts USING btree (org_id, number)
CREATE UNIQUE INDEX receipts_org_id_payment_id_key ON pharma.receipts USING btree (org_id, payment_id)
CREATE UNIQUE INDEX receipts_pkey ON pharma.receipts USING btree (id)
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.receipts FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## tax_documents

Documents · Tax — tax documents

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| number | text | no | — |
| invoice_id | uuid | no | — |
| tax | numeric(18,2) | no | — |

```sql
tax_documents_number_check  CHECK ((btrim(number) <> ''::text))
tax_documents_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
tax_documents_org_id_id_key  UNIQUE (org_id, id)
tax_documents_org_id_invoice_id_fkey  FOREIGN KEY (org_id, invoice_id) REFERENCES invoices(org_id, id) ON DELETE RESTRICT
tax_documents_org_id_number_key  UNIQUE (org_id, number)
tax_documents_pkey  PRIMARY KEY (id)
tax_documents_tax_check  CHECK (((tax >= (0)::numeric) AND (tax <> 'NaN'::numeric)))
CREATE UNIQUE INDEX tax_documents_org_id_id_key ON pharma.tax_documents USING btree (org_id, id)
CREATE INDEX tax_documents_org_id_invoice_id_idx ON pharma.tax_documents USING btree (org_id, invoice_id)
CREATE UNIQUE INDEX tax_documents_org_id_number_key ON pharma.tax_documents USING btree (org_id, number)
CREATE UNIQUE INDEX tax_documents_pkey ON pharma.tax_documents USING btree (id)
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.tax_documents FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## credit_notes

Documents · Credit — credit notes

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| number | text | no | — |
| invoice_id | uuid | no | — |
| return_id | uuid | no | — |
| amount | numeric(18,2) | no | — |
| tax | numeric(18,2) | yes | — |

```sql
credit_notes_amount_check  CHECK (((amount >= (0)::numeric) AND (amount <> 'NaN'::numeric)))
credit_notes_number_check  CHECK ((btrim(number) <> ''::text))
credit_notes_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
credit_notes_org_id_id_key  UNIQUE (org_id, id)
credit_notes_org_id_invoice_id_fkey  FOREIGN KEY (org_id, invoice_id) REFERENCES invoices(org_id, id) ON DELETE RESTRICT
credit_notes_org_id_number_key  UNIQUE (org_id, number)
credit_notes_org_id_return_id_fkey  FOREIGN KEY (org_id, return_id) REFERENCES sales_returns(org_id, id) ON DELETE RESTRICT
credit_notes_pkey  PRIMARY KEY (id)
credit_notes_tax_check  CHECK (((tax >= (0)::numeric) AND (tax <> 'NaN'::numeric)))
CREATE UNIQUE INDEX credit_notes_org_id_id_key ON pharma.credit_notes USING btree (org_id, id)
CREATE INDEX credit_notes_org_id_invoice_id_idx ON pharma.credit_notes USING btree (org_id, invoice_id)
CREATE UNIQUE INDEX credit_notes_org_id_number_key ON pharma.credit_notes USING btree (org_id, number)
CREATE INDEX credit_notes_org_id_return_id_idx ON pharma.credit_notes USING btree (org_id, return_id)
CREATE UNIQUE INDEX credit_notes_pkey ON pharma.credit_notes USING btree (id)
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.credit_notes FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## document_sequences

Documents · Numbering — document sequences

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| branch_id | uuid | no | — |
| series | text | no | — |
| next_number | bigint | no | — |

```sql
document_sequences_next_number_check  CHECK ((next_number > 0))
document_sequences_org_id_branch_id_fkey  FOREIGN KEY (org_id, branch_id) REFERENCES branches(org_id, id) ON DELETE RESTRICT
document_sequences_org_id_branch_id_series_key  UNIQUE (org_id, branch_id, series)
document_sequences_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
document_sequences_org_id_id_key  UNIQUE (org_id, id)
document_sequences_pkey  PRIMARY KEY (id)
document_sequences_series_check  CHECK ((btrim(series) <> ''::text))
CREATE UNIQUE INDEX document_sequences_org_id_branch_id_series_key ON pharma.document_sequences USING btree (org_id, branch_id, series)
CREATE UNIQUE INDEX document_sequences_org_id_id_key ON pharma.document_sequences USING btree (org_id, id)
CREATE UNIQUE INDEX document_sequences_pkey ON pharma.document_sequences USING btree (id)
```

## product_recalls

Pharmacy safety · Notice — product recalls

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| product_id | uuid | no | — |
| reference | text | no | — |
| reason | text | no | — |

```sql
product_recalls_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
product_recalls_org_id_id_key  UNIQUE (org_id, id)
product_recalls_org_id_id_product_id_key  UNIQUE (org_id, id, product_id)
product_recalls_org_id_product_id_fkey  FOREIGN KEY (org_id, product_id) REFERENCES products(org_id, id) ON DELETE RESTRICT
product_recalls_org_id_reference_key  UNIQUE (org_id, reference)
product_recalls_pkey  PRIMARY KEY (id)
product_recalls_reason_check  CHECK ((btrim(reason) <> ''::text))
product_recalls_reference_check  CHECK ((btrim(reference) <> ''::text))
CREATE UNIQUE INDEX product_recalls_org_id_id_key ON pharma.product_recalls USING btree (org_id, id)
CREATE UNIQUE INDEX product_recalls_org_id_id_product_id_key ON pharma.product_recalls USING btree (org_id, id, product_id)
CREATE INDEX product_recalls_org_id_product_id_idx ON pharma.product_recalls USING btree (org_id, product_id)
CREATE UNIQUE INDEX product_recalls_org_id_reference_key ON pharma.product_recalls USING btree (org_id, reference)
CREATE UNIQUE INDEX product_recalls_pkey ON pharma.product_recalls USING btree (id)
```

## product_recall_batches

Pharmacy safety · Withdrawal — product recall batches

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| recall_id | uuid | no | — |
| batch_id | uuid | no | — |
| product_id | uuid | no | — |

```sql
product_recall_batches_org_id_batch_id_product_id_fkey  FOREIGN KEY (org_id, batch_id, product_id) REFERENCES inventory_batches(org_id, id, product_id) ON DELETE RESTRICT
product_recall_batches_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
product_recall_batches_org_id_id_key  UNIQUE (org_id, id)
product_recall_batches_org_id_product_id_fkey  FOREIGN KEY (org_id, product_id) REFERENCES products(org_id, id) ON DELETE RESTRICT
product_recall_batches_org_id_recall_id_batch_id_key  UNIQUE (org_id, recall_id, batch_id)
product_recall_batches_org_id_recall_id_product_id_fkey  FOREIGN KEY (org_id, recall_id, product_id) REFERENCES product_recalls(org_id, id, product_id) ON DELETE RESTRICT
product_recall_batches_pkey  PRIMARY KEY (id)
CREATE INDEX product_recall_batches_org_id_batch_id_product_id_idx ON pharma.product_recall_batches USING btree (org_id, batch_id, product_id)
CREATE UNIQUE INDEX product_recall_batches_org_id_id_key ON pharma.product_recall_batches USING btree (org_id, id)
CREATE INDEX product_recall_batches_org_id_product_id_idx ON pharma.product_recall_batches USING btree (org_id, product_id)
CREATE UNIQUE INDEX product_recall_batches_org_id_recall_id_batch_id_key ON pharma.product_recall_batches USING btree (org_id, recall_id, batch_id)
CREATE INDEX product_recall_batches_org_id_recall_id_product_id_idx ON pharma.product_recall_batches USING btree (org_id, recall_id, product_id)
CREATE UNIQUE INDEX product_recall_batches_pkey ON pharma.product_recall_batches USING btree (id)
CREATE TRIGGER audit AFTER INSERT OR UPDATE ON pharma.product_recall_batches FOR EACH ROW EXECUTE FUNCTION log_change()
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.product_recall_batches FOR EACH ROW EXECUTE FUNCTION immutable_row()
CREATE TRIGGER quarantine AFTER INSERT ON pharma.product_recall_batches FOR EACH ROW EXECUTE FUNCTION recall_lot()
```

## pharmacist_approvals

Pharmacy safety · Authorization — pharmacist approvals

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| item_id | uuid | no | — |
| employee_id | uuid | no | — |

```sql
pharmacist_approvals_org_id_employee_id_fkey  FOREIGN KEY (org_id, employee_id) REFERENCES employees(org_id, id) ON DELETE RESTRICT
pharmacist_approvals_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
pharmacist_approvals_org_id_id_key  UNIQUE (org_id, id)
pharmacist_approvals_org_id_item_id_fkey  FOREIGN KEY (org_id, item_id) REFERENCES sale_items(org_id, id) ON DELETE RESTRICT
pharmacist_approvals_org_id_item_id_key  UNIQUE (org_id, item_id)
pharmacist_approvals_pkey  PRIMARY KEY (id)
CREATE INDEX pharmacist_approvals_org_id_employee_id_idx ON pharma.pharmacist_approvals USING btree (org_id, employee_id)
CREATE UNIQUE INDEX pharmacist_approvals_org_id_id_key ON pharma.pharmacist_approvals USING btree (org_id, id)
CREATE UNIQUE INDEX pharmacist_approvals_org_id_item_id_key ON pharma.pharmacist_approvals USING btree (org_id, item_id)
CREATE UNIQUE INDEX pharmacist_approvals_pkey ON pharma.pharmacist_approvals USING btree (id)
CREATE TRIGGER audit AFTER INSERT OR UPDATE ON pharma.pharmacist_approvals FOR EACH ROW EXECUTE FUNCTION log_change()
CREATE TRIGGER immutable BEFORE DELETE OR UPDATE ON pharma.pharmacist_approvals FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## prescription_references

Pharmacy safety · Prescription — prescription references

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| item_id | uuid | no | — |
| external_ref | text | no | — |

```sql
prescription_references_external_ref_check  CHECK ((btrim(external_ref) <> ''::text))
prescription_references_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
prescription_references_org_id_id_key  UNIQUE (org_id, id)
prescription_references_org_id_item_id_fkey  FOREIGN KEY (org_id, item_id) REFERENCES sale_items(org_id, id) ON DELETE RESTRICT
prescription_references_org_id_item_id_key  UNIQUE (org_id, item_id)
prescription_references_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX prescription_references_org_id_id_key ON pharma.prescription_references USING btree (org_id, id)
CREATE UNIQUE INDEX prescription_references_org_id_item_id_key ON pharma.prescription_references USING btree (org_id, item_id)
CREATE UNIQUE INDEX prescription_references_pkey ON pharma.prescription_references USING btree (id)
CREATE TRIGGER freeze_approver BEFORE DELETE OR UPDATE ON pharma.prescription_references FOR EACH ROW EXECUTE FUNCTION immutable_row()
```

## notifications

Operations · Message — notifications

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| user_id | uuid | no | — |
| body | text | no | — |
| read_at | timestamp with time zone | yes | — |

```sql
notifications_body_check  CHECK ((btrim(body) <> ''::text))
notifications_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
notifications_org_id_id_key  UNIQUE (org_id, id)
notifications_org_id_user_id_fkey  FOREIGN KEY (org_id, user_id) REFERENCES users(org_id, id) ON DELETE RESTRICT
notifications_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX notifications_org_id_id_key ON pharma.notifications USING btree (org_id, id)
CREATE INDEX notifications_org_id_user_id_idx ON pharma.notifications USING btree (org_id, user_id)
CREATE UNIQUE INDEX notifications_pkey ON pharma.notifications USING btree (id)
```

## notification_preferences

Operations · Subscription — notification preferences

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| user_id | uuid | no | — |
| channel | text | no | — |
| enabled | boolean | no | false |

```sql
notification_preferences_channel_check  CHECK ((btrim(channel) <> ''::text))
notification_preferences_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
notification_preferences_org_id_id_key  UNIQUE (org_id, id)
notification_preferences_org_id_user_id_channel_key  UNIQUE (org_id, user_id, channel)
notification_preferences_org_id_user_id_fkey  FOREIGN KEY (org_id, user_id) REFERENCES users(org_id, id) ON DELETE RESTRICT
notification_preferences_pkey  PRIMARY KEY (id)
CREATE UNIQUE INDEX notification_preferences_org_id_id_key ON pharma.notification_preferences USING btree (org_id, id)
CREATE UNIQUE INDEX notification_preferences_org_id_user_id_channel_key ON pharma.notification_preferences USING btree (org_id, user_id, channel)
CREATE UNIQUE INDEX notification_preferences_pkey ON pharma.notification_preferences USING btree (id)
```

## system_settings

Operations · Option — system settings

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| setting_key | text | no | — |
| settings | jsonb | no | '{}'::jsonb |

```sql
system_settings_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
system_settings_org_id_id_key  UNIQUE (org_id, id)
system_settings_org_id_setting_key_key  UNIQUE (org_id, setting_key)
system_settings_pkey  PRIMARY KEY (id)
system_settings_setting_key_check  CHECK ((btrim(setting_key) <> ''::text))
CREATE UNIQUE INDEX system_settings_org_id_id_key ON pharma.system_settings USING btree (org_id, id)
CREATE UNIQUE INDEX system_settings_org_id_setting_key_key ON pharma.system_settings USING btree (org_id, setting_key)
CREATE UNIQUE INDEX system_settings_pkey ON pharma.system_settings USING btree (id)
```

## background_jobs

Operations · Task — background jobs

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| kind | text | no | — |
| status | text | no | 'draft'::text |
| request_key | text | no | — |
| payload | jsonb | no | '{}'::jsonb |

```sql
background_jobs_kind_check  CHECK ((btrim(kind) <> ''::text))
background_jobs_kind_check1  CHECK ((kind = ANY (ARRAY['import'::text, 'export'::text, 'other'::text])))
background_jobs_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
background_jobs_org_id_id_key  UNIQUE (org_id, id)
background_jobs_org_id_request_key_key  UNIQUE (org_id, request_key)
background_jobs_pkey  PRIMARY KEY (id)
background_jobs_request_key_check  CHECK ((btrim(request_key) <> ''::text))
background_jobs_status_check  CHECK ((status = ANY (ARRAY['draft'::text, 'suspended'::text, 'posted'::text, 'cancelled'::text, 'pending'::text, 'done'::text, 'failed'::text])))
CREATE UNIQUE INDEX background_jobs_org_id_id_key ON pharma.background_jobs USING btree (org_id, id)
CREATE UNIQUE INDEX background_jobs_org_id_request_key_key ON pharma.background_jobs USING btree (org_id, request_key)
CREATE UNIQUE INDEX background_jobs_pkey ON pharma.background_jobs USING btree (id)
```

## schema_migrations

Operations · Revision — schema migrations

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| id | uuid | no | gen_random_uuid() |
| created_at | timestamp with time zone | no | now() |
| org_id | uuid | no | — |
| version | text | no | — |
| checksum | text | no | — |

```sql
schema_migrations_checksum_check  CHECK ((btrim(checksum) <> ''::text))
schema_migrations_org_id_fkey  FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE RESTRICT
schema_migrations_org_id_id_key  UNIQUE (org_id, id)
schema_migrations_org_id_version_key  UNIQUE (org_id, version)
schema_migrations_pkey  PRIMARY KEY (id)
schema_migrations_version_check  CHECK ((btrim(version) <> ''::text))
CREATE UNIQUE INDEX schema_migrations_org_id_id_key ON pharma.schema_migrations USING btree (org_id, id)
CREATE UNIQUE INDEX schema_migrations_org_id_version_key ON pharma.schema_migrations USING btree (org_id, version)
CREATE UNIQUE INDEX schema_migrations_pkey ON pharma.schema_migrations USING btree (id)
```

## accounts_receivable

Derived reporting view

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| org_id | uuid | derived | — |
| branch_id | uuid | derived | — |
| id | uuid | derived | — |
| customer_id | uuid | derived | — |
| outstanding | numeric | derived | — |

```sql
 SELECT org_id,
    branch_id,
    id,
    customer_id,
    (((total - COALESCE(( SELECT sum(payment_allocations.amount) AS sum
           FROM payment_allocations
          WHERE (payment_allocations.sale_id = s.id)), (0)::numeric)) - COALESCE(( SELECT sum(sales_returns.total) AS sum
           FROM sales_returns
          WHERE (sales_returns.sale_id = s.id)), (0)::numeric)) + COALESCE(( SELECT sum(f.amount) AS sum
           FROM (refunds f
             JOIN sales_returns r ON ((r.id = f.return_id)))
          WHERE (r.sale_id = s.id)), (0)::numeric)) AS outstanding
   FROM sales s
  WHERE (status = 'posted'::text);
```

## in_transit

Derived reporting view

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| org_id | uuid | derived | — |
| transfer_id | uuid | derived | — |
| quantity | numeric | derived | — |

```sql
 SELECT org_id,
    transfer_id,
    sum(units) AS quantity
   FROM ( SELECT inventory_movements.org_id,
            inventory_movements.transfer_id,
            (- inventory_movements.delta) AS units
           FROM inventory_movements
          WHERE (inventory_movements.transfer_id IS NOT NULL)
        UNION ALL
         SELECT transfer_losses.org_id,
            transfer_losses.allocation_id,
            (- transfer_losses.quantity)
           FROM transfer_losses) events
  GROUP BY org_id, transfer_id
 HAVING (sum(units) > (0)::numeric);
```

## medicine_sale_records

Derived reporting view

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| org_id | uuid | derived | — |
| created_at | timestamp with time zone | derived | — |
| branch_id | uuid | derived | — |
| sale_id | uuid | derived | — |
| product_id | uuid | derived | — |
| batch_id | uuid | derived | — |
| quantity | numeric(20,6) | derived | — |
| employee_id | uuid | derived | — |
| controlled | boolean | derived | — |
| approval | boolean | derived | — |
| prescription | boolean | derived | — |

```sql
 SELECT m.org_id,
    m.created_at,
    s.branch_id,
    s.id AS sale_id,
    i.product_id,
    m.batch_id,
    m.quantity,
    a.employee_id,
    c.controlled,
    r.approval,
    r.prescription
   FROM (((((((inventory_movements m
     JOIN sale_item_batch_allocations l ON ((l.id = m.allocation_id)))
     JOIN sale_items i ON ((i.id = l.item_id)))
     JOIN sales s ON ((s.id = i.sale_id)))
     JOIN medicine_details d ON ((d.product_id = i.product_id)))
     JOIN medicine_regulatory_classes c ON ((c.id = d.class_id)))
     LEFT JOIN restricted_sale_rules r ON ((r.class_id = c.id)))
     LEFT JOIN pharmacist_approvals a ON ((a.item_id = i.id)));
```

## reorder_alerts

Derived reporting view

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| org_id | uuid | derived | — |
| id | uuid | derived | — |
| warehouse_id | uuid | derived | — |
| product_id | uuid | derived | — |
| suggested | numeric | derived | — |

```sql
 SELECT r.org_id,
    r.id,
    r.warehouse_id,
    r.product_id,
    (r.target - COALESCE(sum(v.available), (0)::numeric)) AS suggested
   FROM (reorder_rules r
     LEFT JOIN stock_value v USING (org_id, warehouse_id, product_id))
  GROUP BY r.id
 HAVING (COALESCE(sum(v.available), (0)::numeric) <= r.minimum);
```

## restricted_medicine_sales

Derived reporting view

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| org_id | uuid | derived | — |
| created_at | timestamp with time zone | derived | — |
| branch_id | uuid | derived | — |
| sale_id | uuid | derived | — |
| product_id | uuid | derived | — |
| batch_id | uuid | derived | — |
| quantity | numeric(20,6) | derived | — |
| employee_id | uuid | derived | — |
| controlled | boolean | derived | — |
| approval | boolean | derived | — |
| prescription | boolean | derived | — |

```sql
 SELECT org_id,
    created_at,
    branch_id,
    sale_id,
    product_id,
    batch_id,
    quantity,
    employee_id,
    controlled,
    approval,
    prescription
   FROM medicine_sale_records
  WHERE (controlled OR approval OR prescription);
```

## stock_value

Derived reporting view

| Column | PostgreSQL | Nullable | Default |
|---|---|---|---|
| org_id | uuid | derived | — |
| warehouse_id | uuid | derived | — |
| product_id | uuid | derived | — |
| batch_id | uuid | derived | — |
| on_hand | numeric(20,6) | derived | — |
| reserved | numeric(20,6) | derived | — |
| expires_on | date | derived | — |
| recalled | boolean | derived | — |
| book_value | numeric | derived | — |
| available | numeric | derived | — |

```sql
 SELECT h.org_id,
    h.warehouse_id,
    b.product_id,
    h.batch_id,
    h.on_hand,
    h.reserved,
    b.expires_on,
    b.recalled,
    round((h.on_hand * b.cost), 2) AS book_value,
        CASE
            WHEN (b.recalled OR (b.expires_on <= ((now() AT TIME ZONE 'Asia/Bangkok'::text))::date)) THEN (0)::numeric
            ELSE (h.on_hand - h.reserved)
        END AS available
   FROM (inventory_balances h
     JOIN inventory_batches b ON ((b.id = h.batch_id)));
```

