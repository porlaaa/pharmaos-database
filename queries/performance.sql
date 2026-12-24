-- Fictional fixture. EXPLAIN only for SELECT, never use this search path for privileged writes.
EXPLAIN (ANALYZE, BUFFERS) SELECT unit_id FROM pharma.product_barcodes WHERE org_id=md5('fictional:v1:org')::uuid AND barcode='DEMO-45';
EXPLAIN (ANALYZE, BUFFERS) SELECT id FROM pharma.products WHERE org_id=md5('fictional:v1:org')::uuid AND lower(name) LIKE 'สินค้าสมมติ 1%';
EXPLAIN (ANALYZE, BUFFERS) SELECT b.id FROM pharma.inventory_batches b JOIN pharma.inventory_balances h ON h.batch_id=b.id AND h.org_id=b.org_id WHERE b.org_id=md5('fictional:v1:org')::uuid AND h.warehouse_id=md5('fictional:v1:w0')::uuid AND b.product_id=md5('fictional:v1:p1')::uuid AND NOT b.recalled AND h.on_hand>h.reserved AND b.expires_on>current_date ORDER BY expires_on,b.id;
EXPLAIN (ANALYZE, BUFFERS) SELECT total FROM pharma.sales WHERE org_id=md5('fictional:v1:org')::uuid AND branch_id=md5('fictional:v1:br1')::uuid ORDER BY created_at DESC LIMIT 20;
