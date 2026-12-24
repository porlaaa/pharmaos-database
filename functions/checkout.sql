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
