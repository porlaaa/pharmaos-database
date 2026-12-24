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
