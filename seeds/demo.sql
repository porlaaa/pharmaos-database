BEGIN;
SET LOCAL search_path=pharma,pg_catalog;
DO $$
BEGIN
 IF current_database()<>'pharmaos_dev' OR inet_server_addr() IS DISTINCT FROM '127.0.0.1'::inet
 THEN RAISE EXCEPTION 'local pharmaos_dev only'; END IF;
END $$;
CREATE OR REPLACE FUNCTION pg_temp.demo(k text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$ SELECT md5('fictional:v1:'||k)::uuid $$;
CREATE OR REPLACE FUNCTION pg_temp.move(k text,ref text,w text,b text,q numeric) RETURNS void LANGUAGE plpgsql AS $$
DECLARE o uuid:=pg_temp.demo('org'); e uuid:=pg_temp.demo(k||ref);
BEGIN
 INSERT INTO inventory_transactions(id,org_id,request_key,kind) VALUES(e,o,k||ref,k);
 EXECUTE format('INSERT INTO inventory_movements(org_id,event_id,warehouse_id,batch_id,quantity,%I) VALUES($1,$2,$3,$4,$5,$6)',
 CASE k WHEN 'receive' THEN 'received_id' WHEN 'sale' THEN 'allocation_id' WHEN 'return' THEN 'returned_id'
 WHEN 'adjust' THEN 'adjustment_id' WHEN 'vendor_return' THEN 'vendor_id' WHEN 'reserve' THEN 'reservation_id' WHEN 'release' THEN 'reservation_id' ELSE 'transfer_id' END)
 USING o,e,pg_temp.demo(w),pg_temp.demo(b),q,pg_temp.demo(ref);
END $$;
DO $$
DECLARE o uuid:=pg_temp.demo('org'); p uuid; b uuid; u uuid; x uuid; s uuid; w uuid; price numeric;
BEGIN
 IF EXISTS(SELECT FROM organizations WHERE id=o) THEN
   IF EXISTS(SELECT FROM system_settings WHERE org_id=o AND setting_key='fixture-v1') THEN RETURN; END IF;
   RAISE EXCEPTION 'fixture collision';
 END IF;
 INSERT INTO organizations(id,code,name) VALUES(o,'DEMO','ร้านยาสมมติ');
 INSERT INTO branches(id,org_id,code,name) SELECT pg_temp.demo('br'||i),o,'B'||i,'สาขาจำลอง '||i FROM generate_series(1,3)i;
 INSERT INTO warehouses(id,org_id,branch_id,code,central) SELECT pg_temp.demo('w'||i),o,CASE WHEN i>0 THEN pg_temp.demo('br'||i) END,'W'||i,i=0 FROM generate_series(0,3)i;
 INSERT INTO roles(id,org_id,code) SELECT pg_temp.demo('role'||i),o,r FROM unnest(ARRAY['administrator','manager','pharmacist','cashier','warehouse','purchasing']) WITH ORDINALITY a(r,i);
 FOR i IN 1..15 LOOP
   x:=pg_temp.demo('staff'||i);
   INSERT INTO users(id,org_id,subject) VALUES(x,o,'demo-'||i);
   INSERT INTO employees(id,org_id,user_id,staff_no,name,pharmacist,license_ref) VALUES(x,o,x,'E'||i,'พนักงานจำลอง '||i,i%6=3,CASE WHEN i%6=3 THEN 'FAKE-'||i END);
   INSERT INTO user_roles(org_id,user_id,role_id) VALUES(o,x,pg_temp.demo('role'||(1+(i-1)%6)));
   INSERT INTO employee_branch_assignments(org_id,employee_id,branch_id) VALUES(o,x,pg_temp.demo('br'||(1+i%3)));
 END LOOP;
 INSERT INTO suppliers(id,org_id,code,name) SELECT pg_temp.demo('v'||i),o,'V'||i,'ผู้ขายจำลอง '||i FROM generate_series(1,10)i;
 INSERT INTO customers(id,org_id,code,name) SELECT pg_temp.demo('c'||i),o,'C'||i,'ลูกค้าจำลอง '||i FROM generate_series(1,30)i;
 INSERT INTO product_categories(id,org_id,name) VALUES(pg_temp.demo('med'),o,'ยาสมมติ'),(pg_temp.demo('other'),o,'ของใช้');
 INSERT INTO medicine_regulatory_classes(id,org_id,code,controlled) VALUES(pg_temp.demo('normal'),o,'DEMO',false),(pg_temp.demo('restricted'),o,'DEMO-R',true);
 INSERT INTO dosage_forms(id,org_id,name) VALUES(pg_temp.demo('form'),o,'ตัวอย่าง');
 INSERT INTO price_lists(id,org_id,code) VALUES(pg_temp.demo('retail'),o,'Retail'),(pg_temp.demo('bulk'),o,'Wholesale');
 INSERT INTO purchase_orders(id,org_id,number,warehouse_id,supplier_id,status,total) VALUES(pg_temp.demo('po'),o,'PO1',pg_temp.demo('w0'),pg_temp.demo('v1'),'posted',100000);
 INSERT INTO goods_receipts(id,org_id,number,purchase_id,warehouse_id) VALUES(pg_temp.demo('gr'),o,'GR1',pg_temp.demo('po'),pg_temp.demo('w0'));
 FOR i IN 1..100 LOOP
   p:=pg_temp.demo('p'||i); u:=pg_temp.demo('u'||i);
   INSERT INTO products(id,org_id,sku,name,category_id,base_unit,medicine) VALUES(p,o,'SKU'||i,'สินค้าสมมติ '||i,pg_temp.demo(CASE WHEN i<=60 THEN 'med' ELSE 'other' END),'each',i<=60);
   IF i<=60 THEN INSERT INTO medicine_details(org_id,product_id,class_id,form_id) VALUES(o,p,pg_temp.demo(CASE WHEN i=3 THEN 'restricted' ELSE 'normal' END),pg_temp.demo('form')); END IF;
   INSERT INTO product_units(id,org_id,product_id,unit,factor) VALUES(u,o,p,'each',1),(pg_temp.demo('box'||i),o,p,'box',10);
   INSERT INTO product_barcodes(org_id,unit_id,barcode) VALUES(o,u,'DEMO-'||i),(o,pg_temp.demo('box'||i),'BOX-'||i);
   INSERT INTO price_list_items(org_id,list_id,unit_id,price,starts_at) VALUES(o,pg_temp.demo('retail'),u,10,'2025-01-01 UTC'),(o,pg_temp.demo('bulk'),u,8,'2025-01-01 UTC');
   INSERT INTO purchase_order_items(id,org_id,purchase_id,unit_id,product_id,quantity,unit_price,factor) VALUES(p,o,pg_temp.demo('po'),u,p,200,5,1);
   FOR j IN 1..2 LOOP
     b:=pg_temp.demo('b'||i||'-'||j);
     INSERT INTO inventory_batches(id,org_id,product_id,lot,expires_on,cost) VALUES(b,o,p,'L'||j,CASE WHEN i=4 AND j=1 THEN date '2001-01-01' ELSE date '2090-01-01'+j END,5);
     INSERT INTO goods_receipt_items(id,org_id,receipt_id,purchase_id,line_id,warehouse_id,product_id,batch_id,quantity,cost)
      VALUES(b,o,pg_temp.demo('gr'),pg_temp.demo('po'),p,pg_temp.demo('w0'),p,b,100,5);
     PERFORM pg_temp.move('receive','b'||i||'-'||j,'w0','b'||i||'-'||j,100);
   END LOOP;
 END LOOP;
 INSERT INTO product_recalls(id,org_id,product_id,reference,reason) VALUES(pg_temp.demo('recall'),o,pg_temp.demo('p5'),'DEMO','test');
 INSERT INTO product_recall_batches(org_id,recall_id,batch_id,product_id) VALUES(o,pg_temp.demo('recall'),pg_temp.demo('b5-1'),pg_temp.demo('p5'));
 INSERT INTO payment_methods(id,org_id,code) VALUES(o,o,'DEMO');
 FOR i IN 1..3 LOOP
   w:=pg_temp.demo('w'||i);p:=pg_temp.demo('p'||i);s:=pg_temp.demo('sale'||i); x:=pg_temp.demo('tx'||i);
   INSERT INTO stock_transfers(id,org_id,number,source_id,destination_id) VALUES(x,o,'T'||i,pg_temp.demo('w0'),w);
   INSERT INTO stock_transfer_items(id,org_id,transfer_id,product_id,quantity) VALUES(x,o,x,p,10);
   INSERT INTO stock_transfer_batch_allocations(id,org_id,item_id,product_id,batch_id,quantity) VALUES(x,o,x,p,pg_temp.demo('b'||i||'-1'),10);
   PERFORM pg_temp.move('dispatch','tx'||i,'w0','b'||i||'-1',10);
   PERFORM pg_temp.move('arrival','tx'||i,'w'||i,'b'||i||'-1',10);
   IF i=3 THEN EXIT; END IF;
   price:=CASE i WHEN 1 THEN 10 ELSE 8 END;
   IF i=2 THEN
    INSERT INTO wholesale_orders(id,org_id,customer_id,branch_id,number,status,total) VALUES(s,o,pg_temp.demo('c2'),pg_temp.demo('br2'),'WS','posted',16);
    INSERT INTO wholesale_order_items(org_id,order_id,unit_id,quantity,unit_price) VALUES(o,s,pg_temp.demo('u2'),2,8);
   END IF;
   INSERT INTO sales(id,org_id,number,branch_id,warehouse_id,customer_id,wholesale_id,status,total) VALUES(s,o,'S'||i,pg_temp.demo('br'||i),w,pg_temp.demo('c'||i),CASE WHEN i=2 THEN s END,'posted',2*price);
   INSERT INTO sale_items(id,org_id,sale_id,unit_id,product_id,quantity,factor,unit_price,discount) VALUES(s,o,s,pg_temp.demo('u'||i),p,2,1,price,0);
   INSERT INTO sale_item_batch_allocations(id,org_id,item_id,product_id,batch_id,quantity) VALUES(s,o,s,p,pg_temp.demo('b'||i||'-1'),2);
   PERFORM pg_temp.move('sale','sale'||i,'w'||i,'b'||i||'-1',2);
   INSERT INTO payments(id,org_id,request_key,branch_id,method_id,amount) VALUES(s,o,'PAY'||i,pg_temp.demo('br'||i),o,price*2);
   INSERT INTO payment_allocations(org_id,payment_id,sale_id,amount) VALUES(o,s,s,price*2);
 END LOOP;
 s:=pg_temp.demo('sale1');
 INSERT INTO sales_returns(id,org_id,sale_id,number,total) VALUES(s,o,s,'R1',10);
 INSERT INTO sales_return_items(id,org_id,return_id,allocation_id,quantity,amount) VALUES(s,o,s,s,1,10);
 PERFORM pg_temp.move('return','sale1','w1','b1-1',1);
 INSERT INTO refunds(org_id,request_key,payment_id,return_id,amount) VALUES(o,'REF1',s,s,10);
 INSERT INTO system_settings(org_id,setting_key) VALUES(o,'fixture-v1');
END $$;
COMMIT;
