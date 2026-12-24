"""Build only the empty database target. No connections."""
from pathlib import Path
import json
db=Path(__file__).resolve().parents[1]
docs=db/'docs'
(docs/'erd').mkdir(parents=True,exist_ok=True)
(db/'reports').mkdir(exist_ok=True)
types=dict(cost='numeric(32,14)',t='timestamptz',b='boolean DEFAULT false',j="jsonb DEFAULT '{}'::jsonb",u='uuid',d='date',m='numeric(18,2)',q='numeric(20,6)',n='numeric(20,6) DEFAULT 0',z='numeric(20,6)',s="text DEFAULT 'draft'",c="text DEFAULT 'THB'",i='bigint',text='text')
tables={}
out=["-- Proposed empty local target only. Never apply as an upgrade.","BEGIN;","CREATE SCHEMA pharma;","SET LOCAL search_path=pharma,pg_catalog;"]
refs=[]
indexes=[]
for line in (db/'scripts/model.txt').read_text().splitlines():
    if len(line)==1:
        module=line
        continue
    fields,*rules=line.split(' | ')
    name,purpose,*cols=fields.split()
    tables[name]=(module,purpose)
    keys=['id']
    parts=['id uuid PRIMARY KEY DEFAULT gen_random_uuid()', 'created_at timestamptz NOT NULL DEFAULT now()']
    scope='org_id,'
    if name=='organizations':
        scope=''
    else:
        parts+=['org_id uuid NOT NULL REFERENCES organizations(id) ON DELETE RESTRICT','UNIQUE(org_id,id)']
        keys+=['org_id,id']
    links=[]
    for col in cols:
        key,_,typ=col.rstrip('!?').partition(':')
        typ=typ or 'text'
        if typ not in types:
            key+='_id'
            links.append((key,typ,'id'))
            typ='u'
        nullable=col.endswith('?')
        part=key+' '+types[typ]+('' if nullable else ' NOT NULL')
        cond={'cost':f"{key}>=0 AND {key}<>'NaN'",'text':f"btrim({key})<>''",'m':f"{key}>=0 AND {key}<>'NaN'",'q':f"{key}>0 AND {key}<>'NaN'",'n':f"{key}>=0 AND {key}<>'NaN'",'z':f"{key}<>'NaN'",'s':f"{key} IN ('draft','suspended','posted','cancelled','pending','done','failed')",'c':f"{key}='THB'"}.get(typ)
        parts.append(part+(f' CHECK ({cond})' if cond else ''))
        if col.endswith('!'): rules.append('+'+key)
    for rule in rules:
        if rule.startswith('+'):
            keys.append(scope+rule[1:])
            parts.append('UNIQUE ('+keys[-1]+')')
        elif rule.startswith('@'):
            local,target=rule[1:].split('>')
            parent,remote=target.split(':')
            links.append((local,parent,remote))
        else: parts.append('CHECK ('+rule+')')
    for local,parent,remote in sorted(links,key=lambda x:-len(x[0].split(','))):
        if remote=='id' and any(a.startswith(local+',') and b==parent for a,b,c in links): continue
        refs.append(f'ALTER TABLE {name} ADD FOREIGN KEY (org_id,{local}) REFERENCES {parent}(org_id,{remote}) ON DELETE RESTRICT;')
        if not any((k+',').startswith('org_id,'+local+',') for k in keys):
            keys.append('org_id,'+local)
            indexes.append(f'CREATE INDEX ON {name}(org_id,{local});')
    out.append('CREATE TABLE '+name+' (\n  '+',\n  '.join(parts)+'\n);')
out+=refs+indexes
for path in ('functions/post.sql','triggers/guards.sql','functions/checkout.sql','views/reporting.sql'):
    out.append((db/path).read_text(encoding='utf8'))
for name in tables:
    key='id' if name=='organizations' else 'org_id'
    cond=f"{key}=nullif(current_setting('app.org',true),'')::uuid"
    if name in ['operating_entries','sales','branches','warehouses','payments','wholesale_orders','cash_registers','branch_settings']:
        k='id' if name=='branches' else 'branch_id'
        cond+=f" AND (current_setting('app.all_branches',true)='on' OR {k}=nullif(current_setting('app.branch',true),'')::uuid)"
    if name in ['stock_requests','purchase_requests','inventory_balances','inventory_movements','stock_reservations','reorder_rules','stock_counts','stock_adjustments','warehouse_locations','purchase_orders','goods_receipts','goods_receipt_items','supplier_returns']:
        cond+=" AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id=warehouse_id)"
    if name in ['sale_items','sales_returns','payment_allocations','invoices']:
        cond+=" AND EXISTS(SELECT FROM pharma.sales s WHERE s.id=sale_id)"
    child={
     'transfer_losses':('stock_transfer_batch_allocations','allocation'),'supplier_credits':('supplier_invoices','invoice'),
     'deliveries':('sale_items','item'),'stock_decisions':('stock_requests','request'),'purchase_decisions':('purchase_requests','request'),
     'transfer_receipts':('stock_transfer_batch_allocations','allocation'),'transfer_cancellations':('stock_transfers','transfer'),
     'supplier_invoices':('purchase_orders','purchase'),'supplier_payments':('supplier_invoices','invoice'),
     'sale_item_batch_allocations':('sale_items','item'),'discounts':('sale_items','item'),
     'prescription_references':('sale_items','item'),'pharmacist_approvals':('sale_items','item'),
     'quarantine_items':('sales_return_items','returned'),'quarantine_disposals':('quarantine_items','item'),'sales_return_items':('sales_returns','return'),'cash_sessions':('cash_registers','register'),
     'cash_movements':('cash_sessions','session'),'receipts':('payments','payment'),'refunds':('payments','payment'),
     'invoice_items':('invoices','invoice'),'credit_notes':('invoices','invoice'),'tax_documents':('invoices','invoice'),
     'purchase_order_items':('purchase_orders','purchase'),'supplier_return_items':('supplier_returns','claim'),
     'stock_count_items':('stock_counts','count'),'stock_adjustment_items':('stock_adjustments','adjustment'),
     'wholesale_order_items':('wholesale_orders','order'),'wholesale_order_allocations':('wholesale_order_items','item'),
     'stock_transfer_items':('stock_transfers','transfer'),'stock_transfer_batch_allocations':('stock_transfer_items','item')}
    if name in child:
        parent,col=child[name]
        cond+=f" AND EXISTS(SELECT FROM pharma.{parent} x WHERE x.id={name}.{col}_id)"
    if name=='stock_transfers':
        cond+=" AND EXISTS(SELECT FROM pharma.warehouses w WHERE w.id IN (source_id,destination_id))"
    out+=['ALTER TABLE '+name+' ENABLE ROW LEVEL SECURITY;',f'CREATE POLICY tenant ON {name} USING ({cond}) WITH CHECK ({cond});']
out+=['REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA pharma FROM PUBLIC;','COMMIT;']
(db/'schema.sql').write_text('\n\n'.join(out)+'\n',encoding='utf8',newline='\n')
(db/'scripts/tables.json').write_text(json.dumps(tables,indent=2))
stages=[('tables',2,out.index(refs[0]),"to_regclass('pharma.sales') IS NOT NULL"),
        ('relationships',out.index(refs[0]),out.index(indexes[0])+len(indexes),"EXISTS(SELECT FROM pg_constraint WHERE connamespace='pharma'::regnamespace AND contype='f')"),
        ('posting_and_policies',out.index(indexes[0])+len(indexes),len(out)-1,"to_regclass('pharma.stock_value') IS NOT NULL")]
for i,(label,start,end,check) in enumerate(stages,1):
    guard="""DO $$ BEGIN IF current_database()<>'pharmaos_rehearsal' OR inet_server_addr() IS DISTINCT FROM '127.0.0.1'::inet THEN RAISE EXCEPTION 'local rehearsal only'; END IF; END $$;"""
    body=['-- Local rehearsal '+label+' only. Transaction, locks, recovery and dependencies in README.md.',guard,'SET LOCAL search_path=pharma,pg_catalog;']+out[start:end]+[f"DO $$ BEGIN IF NOT ({check}) THEN RAISE EXCEPTION 'stage validation failed'; END IF; END $$;"]
    (db/f'migrations/local/{i:03}_{label}.sql').write_text('\n'.join(body)+'\n',newline='\n')
print(len(tables))
