-- Target only, run with full reporting visibility
BEGIN READ ONLY;
SET LOCAL search_path=pharma,pg_catalog;
DO $$
BEGIN
 IF EXISTS(SELECT FROM sales WHERE (status='posted') IS DISTINCT FROM (posted_at IS NOT NULL)) THEN RAISE EXCEPTION 'posting time mismatch'; END IF;
 IF EXISTS(SELECT FROM cash_sessions s WHERE closed_at IS NOT NULL AND expected<>opening+coalesce((SELECT sum(amount) FROM cash_movements WHERE session_id=s.id),0)) THEN RAISE EXCEPTION 'cash total mismatch'; END IF;
 IF EXISTS(WITH sums AS (SELECT org_id,warehouse_id,batch_id,sum(delta) qty,sum(held) held FROM inventory_movements GROUP BY 1,2,3)
 SELECT FROM sums FULL JOIN inventory_balances USING(org_id,warehouse_id,batch_id)
 WHERE qty IS DISTINCT FROM on_hand OR held IS DISTINCT FROM reserved OR reserved<0 OR reserved>on_hand) THEN RAISE EXCEPTION 'ledger mismatch'; END IF;
 IF EXISTS(SELECT FROM stock_value WHERE available>0 AND (recalled OR expires_on<=(now() AT TIME ZONE 'Asia/Bangkok')::date)) THEN RAISE EXCEPTION 'unsafe stock'; END IF;
 IF EXISTS(SELECT FROM product_barcodes GROUP BY org_id,barcode HAVING count(*)>1) OR EXISTS(SELECT FROM products GROUP BY org_id,sku HAVING count(*)>1) THEN RAISE EXCEPTION 'duplicate identifier'; END IF;
 IF EXISTS(SELECT FROM sales s WHERE status='posted' AND total IS DISTINCT FROM (SELECT sum(round(quantity*unit_price,2)-discount) FROM sale_items WHERE sale_id=s.id))
 OR EXISTS(SELECT FROM purchase_orders p WHERE status='posted' AND total IS DISTINCT FROM (SELECT sum(round(quantity*unit_price,2)) FROM purchase_order_items WHERE purchase_id=p.id)) THEN RAISE EXCEPTION 'header totals'; END IF;
 IF EXISTS(SELECT FROM sale_items i JOIN sales s ON s.id=i.sale_id WHERE s.status='posted' AND i.quantity*i.factor IS DISTINCT FROM
 (SELECT sum(m.quantity) FROM sale_item_batch_allocations a JOIN inventory_movements m ON m.allocation_id=a.id WHERE a.item_id=i.id AND m.warehouse_id=s.warehouse_id)) THEN RAISE EXCEPTION 'traceability'; END IF;
 IF EXISTS(SELECT FROM payments p WHERE p.amount<(SELECT sum(amount) FROM payment_allocations WHERE payment_id=p.id)) THEN RAISE EXCEPTION 'overpaid'; END IF;
 IF EXISTS(SELECT FROM pg_constraint c WHERE connamespace='pharma'::regnamespace AND contype='f' AND (NOT convalidated OR NOT EXISTS(
 SELECT FROM pg_index i WHERE i.indrelid=c.conrelid AND i.indisvalid AND i.indpred IS NULL AND (i.indkey::smallint[])[0:cardinality(c.conkey)-1]=c.conkey))) THEN RAISE EXCEPTION 'unvalidated or unindexed FK'; END IF;
END $$;
SELECT warehouse_id,batch_id,on_hand,recalled,expires_on FROM stock_value WHERE recalled OR expires_on<=(now() AT TIME ZONE 'Asia/Bangkok')::date;
ROLLBACK;
