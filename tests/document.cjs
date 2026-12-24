// Introspect only the fresh local target. Never infer RDS state here.
const fs=require('fs'),path=require('path')
module.exports=async(c,root)=>{
const tables=require('../scripts/tables.json')
const docs=path.resolve(root,'docs')
const save=(file,body)=>fs.writeFileSync(path.resolve(docs,file),body+'\n')
const rows=async sql=>(await c.query(sql)).rows
const cols=await rows("select c.relname t,a.attname n,format_type(a.atttypid,a.atttypmod) typ, a.attnotnull required,pg_get_expr(d.adbin,d.adrelid) def from pg_class c join pg_attribute a on a.attrelid=c.oid left join pg_attrdef d on d.adrelid=c.oid and d.adnum=a.attnum where c.relnamespace='pharma'::regnamespace and c.relkind in ('r','v') and a.attnum>0 and not a.attisdropped order by c.relname,a.attnum")
const keys=await rows("select c.relname t,p.relname parent,k.conname n,pg_get_constraintdef(k.oid) def,(select bool_and(a.attnotnull) from pg_attribute a where a.attrelid=k.conrelid and a.attnum=any(k.conkey)) required,exists(select from pg_constraint u where u.conrelid=k.conrelid and u.contype in ('p','u') and k.conkey @> u.conkey) singular from pg_constraint k join pg_class c on c.oid=k.conrelid left join pg_class p on p.oid=k.confrelid where k.connamespace='pharma'::regnamespace order by 1,3")
const indexes=await rows("select tablename t,indexdef def from pg_indexes where schemaname='pharma' order by 1,indexname")
const triggers=await rows("select tgrelid::regclass::text t,pg_get_triggerdef(oid) def from pg_trigger where not tgisinternal and tgrelid in(select oid from pg_class where relnamespace='pharma'::regnamespace) order by 1,tgname")
const views=await rows("select viewname t,definition def from pg_views where schemaname='pharma' order by 1")
const names=['Organization','Access','Products','Medicine','Purchasing','Inventory','POS','Wholesale','Customers','Payments','Documents','Pharmacy safety','Operations']
const merged={product_unit_conversions:'product_units.factor',product_prices:'price_list_items',medicine_strengths:'product_active_ingredients.strength',suspended_sales:'sales.status',accounts_receivable:'accounts_receivable view',restricted_medicine_sales:'restricted_medicine_sales view',medicine_sale_records:'medicine_sale_records view',import_jobs:'background_jobs.kind',export_jobs:'background_jobs.kind'}
const fk=keys.filter(k=>k.parent)
const edge=k=>'  '+k.parent+' '+(k.required?'||':'|o')+'--'+(k.singular?'o|':'o{')+' '+k.t+' : "'+k.def.split('(')[1].split(')')[0]+'"'
const diagram=lines=>'erDiagram\n'+lines.join('\n')
const groups={'01-organization':'A','02-access':'B','03-products-medicine':'CD','04-purchasing':'E','05-inventory':'F','06-sales':'GHI','07-finance':'JK','08-safety':'L','09-operations':'M'}
const high='branches warehouses employees products product_units medicine_details purchase_orders goods_receipts inventory_batches inventory_balances inventory_movements inventory_transactions sales sale_items sale_item_batch_allocations customers wholesale_orders payments payment_allocations invoices product_recalls product_recall_batches'.split(' ')
let erd='# Target relationships · local only\n\nArrows show physical FK cardinality. Each detail diagram includes inbound parents for its child tables. Cross-module parents have their attributes in their own module.\n'
function add(title,body){
 save('erd/'+title+'.mmd',body)
 erd+='\n## '+title+'\n\n```mermaid\n'+body+'\n```\n'
}
add('00-overview',diagram(fk.filter(k=>high.includes(k.t)&&high.includes(k.parent)).map(edge)))
let dict='# Target dictionary · local PostgreSQL\n\nAll IDs identify records. org_id scopes every tenant FK. Money is THB. Quantities are base units in the ledger and selling units on order lines. All timestamps are instants. Constraints, indexes and triggers below are the enforced rules.\n'
const list=Object.keys(tables)
for(const [title,mods] of Object.entries(groups)){
 const group=list.filter(t=>mods.includes(tables[t][0]))
 const boxes=group.map(t=>'  '+t+' {\n'+cols.filter(x=>x.t===t).map(x=>'    '+x.typ.split(/[ (]/)[0]+' '+x.n+(x.n==='id'?' PK':x.n.endsWith('_id')&&x.n!=='entity_id'?' FK':'')).join('\n')+'\n  }')
 add(title,diagram([...boxes,...fk.filter(k=>group.includes(k.t)).map(edge)]))
}
for(const t of [...list,...views.map(x=>x.t)]){
 const meta=tables[t]
 dict+='\n## '+t+'\n\n'+(meta?names[meta[0].charCodeAt(0)-65]+' · '+meta[1]+' — '+t.replaceAll('_',' '):'Derived reporting view')+'\n\n| Column | PostgreSQL | Nullable | Default |\n|---|---|---|---|\n'
 for(const x of cols.filter(x=>x.t===t))dict+='| '+x.n+' | '+x.typ+' | '+(meta?(x.required?'no':'yes'):'derived')+' | '+(x.def??'—')+' |\n'
 dict+='\n```sql\n'+[...keys,...indexes,...triggers,...views].filter(x=>x.t===t).map(x=>(x.n?x.n+'  ':'')+x.def).join('\n')+'\n```\n'
}
save('database-dictionary.md',dict)
save('database-erd.md',erd)
const gap=[...list,...Object.keys(merged)].map(entity=>({entity,target:merged[entity]||entity,existing:null,status:'Requires investigation'}))
if(fs.existsSync(path.join(root,'reports/pharmaos-inspection.txt')))return
save('../reports/gap-analysis.json',JSON.stringify({source:'unverified',entities:gap},null,2))
save('database-gap-analysis.md','# ช่องว่างระหว่าง RDS และเป้าหมาย\n\nยังไม่มี catalog จาก RDS สถานะทุกแถวรอตรวจสอบ ห้ามตีความเป็นตารางที่ขาด ต้องตรวจชื่ออื่นและความหมายก่อนเทียบ column, type, NULL, default, FK, unique, check, index, RLS และสิทธิ์ รวมทั้งรายการซ้ำ สต็อกตามล็อต ยอดรับชำระ และการแยกสาขา ตรวจปริมาณข้อมูลก่อน backfill และแยกข้อมูลทดสอบด้วยหลักฐานแหล่งที่มาเท่านั้น\n\n| Logical entity | Target | RDS |\n|---|---|---|\n'+gap.map(x=>'| '+x.entity+' | '+x.target+' | '+x.status+' |').join('\n'))
console.log(list.length,'tables',views.length,'views',fk.length,'FK',indexes.length,'indexes',gap.length,'requirements')
}
