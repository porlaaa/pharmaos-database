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
