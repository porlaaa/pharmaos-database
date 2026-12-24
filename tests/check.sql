-- Requires the demo fixture and its temporary helpers. Test changes roll back.
BEGIN;
SET LOCAL search_path=pharma,pg_catalog;
DO $$
DECLARE o uuid:=pg_temp.demo('org'); w uuid:=pg_temp.demo('w0'); x uuid:=pg_temp.demo('test'); p uuid:=pg_temp.demo('p3');
BEGIN
 IF (SELECT count(*) FROM products)<>100 OR (SELECT count(*) FROM employees)<>15 OR (SELECT count(*) FROM inventory_movements)<>209 OR (SELECT count(*) FROM audit_logs WHERE entity='inventory_movements')<>209 OR (SELECT count(*) FROM medicine_sale_records)<>2 OR (SELECT sum(on_hand) FROM inventory_balances)<>19997 OR EXISTS(SELECT FROM accounts_receivable WHERE outstanding<>0) OR round(1.005::numeric,2)<>1.01 THEN RAISE EXCEPTION 'fixture mismatch'; END IF;
 IF (SELECT batch FROM fefo(o,w,pg_temp.demo('p1')) LIMIT 1) IS DISTINCT FROM pg_temp.demo('b1-1') THEN RAISE EXCEPTION 'FEFO'; END IF;
 BEGIN INSERT INTO product_barcodes(org_id,unit_id,barcode) SELECT org_id,unit_id,barcode FROM product_barcodes LIMIT 1; RAISE EXCEPTION 'barcode'; EXCEPTION WHEN unique_violation THEN NULL; END;
 BEGIN UPDATE products SET sku='SKU2' WHERE sku='SKU1'; RAISE EXCEPTION 'sku'; EXCEPTION WHEN unique_violation THEN NULL; END;
 BEGIN UPDATE product_units SET factor=0; RAISE EXCEPTION 'units'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN INSERT INTO product_units(org_id,product_id,unit,factor) VALUES(o,x,'bad',1); RAISE EXCEPTION 'fk'; EXCEPTION WHEN foreign_key_violation THEN NULL; END;
 BEGIN INSERT INTO refunds(org_id,request_key,payment_id,return_id,amount) VALUES(o,'bad',pg_temp.demo('sale1'),pg_temp.demo('sale1'),1); RAISE EXCEPTION 'refund accepted'; EXCEPTION WHEN raise_exception THEN IF SQLERRM<>'refund exceeds settlement' THEN RAISE; END IF; END;
 BEGIN PERFORM pg_temp.move('sale','sale1','w1','b1-1',2); RAISE EXCEPTION 'duplicate'; EXCEPTION WHEN unique_violation THEN NULL; END;
 BEGIN UPDATE inventory_movements SET delta=0; RAISE EXCEPTION 'ledger mutable'; EXCEPTION WHEN raise_exception THEN IF SQLERRM<>'append-only record' THEN RAISE; END IF; END;
 FOR i IN 1..5 LOOP
   INSERT INTO stock_reservations(id,org_id,warehouse_id,batch_id,quantity,expires_at) VALUES(pg_temp.demo('hold'||i),o,w,pg_temp.demo('b'||i||'-1'),CASE i WHEN 2 THEN 1000 ELSE 1 END,now()+interval '1 hour');
   IF i=1 THEN
     PERFORM pg_temp.move('reserve','hold1','w0','b1-1',1);
     IF (SELECT reserved FROM inventory_balances WHERE warehouse_id=w AND batch_id=pg_temp.demo('b1-1'))<>1 THEN RAISE EXCEPTION 'reserve'; END IF;
     PERFORM pg_temp.move('release','hold1','w0','b1-1',1);
   ELSIF i<>3 THEN
     BEGIN
       PERFORM pg_temp.move('reserve','hold'||i,'w0','b'||i||'-1',CASE i WHEN 2 THEN 1000 ELSE 1 END);
       RAISE EXCEPTION 'bad hold accepted';
     EXCEPTION WHEN raise_exception THEN IF SQLERRM<>(CASE WHEN i=2 THEN 'insufficient stock' ELSE 'blocked lot' END) THEN RAISE; END IF; END;
   END IF;
 END LOOP;
 INSERT INTO sales(id,org_id,number,branch_id,warehouse_id,status,total) VALUES(x,o,'test',pg_temp.demo('br3'),pg_temp.demo('w3'),'posted',10);
 INSERT INTO sale_items(id,org_id,sale_id,unit_id,product_id,quantity,factor,unit_price,discount) VALUES(x,o,x,pg_temp.demo('u3'),p,1,1,10,0);
 INSERT INTO sale_item_batch_allocations(id,org_id,item_id,product_id,batch_id,quantity) VALUES(x,o,x,p,pg_temp.demo('b3-1'),1);
 BEGIN PERFORM pg_temp.move('sale','test','w3','b3-1',1); RAISE EXCEPTION 'unauthorized'; EXCEPTION WHEN raise_exception THEN IF SQLERRM<>'medicine clearance missing' THEN RAISE; END IF; END;
 INSERT INTO employee_branch_assignments(org_id,employee_id,branch_id) VALUES(o,pg_temp.demo('staff3'),pg_temp.demo('br3'));
 INSERT INTO pharmacist_approvals(org_id,item_id,employee_id) VALUES(o,x,pg_temp.demo('staff3'));
 BEGIN
   UPDATE inventory_batches SET expires_on=date '2000-01-01' WHERE id=pg_temp.demo('b3-1');
   PERFORM pg_temp.move('sale','test','w3','b3-1',1);
   RAISE EXCEPTION 'expired sold';
 EXCEPTION WHEN raise_exception THEN IF SQLERRM<>'blocked lot' THEN RAISE; END IF; END;
 BEGIN
   UPDATE inventory_batches SET recalled=true WHERE id=pg_temp.demo('b3-1');
   PERFORM pg_temp.move('sale','test','w3','b3-1',1);
   RAISE EXCEPTION 'recalled sold';
 EXCEPTION WHEN raise_exception THEN IF SQLERRM<>'blocked lot' THEN RAISE; END IF; END;
 PERFORM pg_temp.move('sale','test','w3','b3-1',1);
 INSERT INTO supplier_returns(id,org_id,supplier_id,warehouse_id,number,status) VALUES(x,o,pg_temp.demo('v1'),w,'VR','posted');
 INSERT INTO supplier_return_items(id,org_id,claim_id,received_id,quantity) VALUES(x,o,x,pg_temp.demo('b5-1'),5);
 PERFORM pg_temp.move('vendor_return','test','w0','b5-1',5);
 IF (SELECT on_hand FROM inventory_balances WHERE warehouse_id=w AND batch_id=pg_temp.demo('b5-1'))<>95 THEN RAISE EXCEPTION 'supplier return'; END IF;
END $$;
SET CONSTRAINTS ALL IMMEDIATE;
CREATE ROLE fixture_reader;
GRANT USAGE ON SCHEMA pharma TO fixture_reader;
GRANT SELECT ON warehouses,inventory_balances,sales,sale_items TO fixture_reader;
SELECT set_config('app.org',pg_temp.demo('org')::text,true),set_config('app.branch',pg_temp.demo('br1')::text,true);
SET LOCAL ROLE fixture_reader;
DO $$
BEGIN
 IF (SELECT count(*) FROM sales)<>1 OR (SELECT count(*) FROM inventory_balances)<>1 OR (SELECT count(*) FROM sale_items)<>1 OR has_table_privilege('sales','UPDATE') THEN RAISE EXCEPTION 'isolation'; END IF;
 PERFORM set_config('app.org',gen_random_uuid()::text,true);
 IF EXISTS(SELECT FROM sales) THEN RAISE EXCEPTION 'tenant'; END IF;
END $$;
ROLLBACK;
