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
