-- Local rehearsal posting_and_policies only. Transaction, locks, recovery and dependencies in README.md.
DO $$ BEGIN IF current_database()<>'pharmaos_rehearsal' OR inet_server_addr() IS DISTINCT FROM '127.0.0.1'::inet THEN RAISE EXCEPTION 'local rehearsal only'; END IF; END $$;
SET LOCAL search_path=pharma,pg_catalog;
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
DO $$ BEGIN IF NOT (to_regclass('pharma.stock_value') IS NOT NULL) THEN RAISE EXCEPTION 'stage validation failed'; END IF; END $$;
