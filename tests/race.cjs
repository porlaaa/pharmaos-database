const assert=require('node:assert/strict')
module.exports=async(a,b)=>{
 await b.query("set search_path=pharma,pg_catalog; set statement_timeout='6s'")
 const {rows:[r]}=await a.query("select org_id,warehouse_id,batch_id from inventory_balances where warehouse_id=pg_temp.demo('w0') and batch_id=pg_temp.demo('b6-1')")
 for(const mode of ['reserve','adjust']){
 const post=async(c,key)=>{
 const {rows:[e]}=await c.query("insert into inventory_transactions(org_id,kind,request_key) values($1,$2,$3) returning id",[r.org_id,mode,key+mode])
 if(mode==='adjust'){
 await c.query("with a as (insert into stock_adjustments(org_id,warehouse_id,number,reason) values($1,$2,$5,'race') returning id), i as (insert into stock_adjustment_items(org_id,adjustment_id,batch_id,difference) select $1,id,$3,-70 from a returning id) insert into inventory_movements(org_id,event_id,warehouse_id,batch_id,quantity,adjustment_id) select $1,$4,$2,$3,70,id from i",[r.org_id,r.warehouse_id,r.batch_id,e.id,key])
 return
 }
 await c.query("with h as (insert into stock_reservations(org_id,warehouse_id,batch_id,quantity,expires_at) values($1,$2,$3,70,now()+interval '1 hour') returning id) insert into inventory_movements(org_id,event_id,warehouse_id,batch_id,quantity,reservation_id) select $1,$4,$2,$3,70,id from h",[r.org_id,r.warehouse_id,r.batch_id,e.id])
 }
 await Promise.all([a.query('begin'),b.query('begin')])
 await post(a,'race-a')
 const result=post(b,'race-b').then(()=>false,e=>e.message)
 let blocked=false
 for(let i=0;i<50&&!blocked;i++){
 blocked=(await a.query('select pg_backend_pid()=any(pg_blocking_pids($1)) as waiting',[b.processID])).rows[0].waiting
 if(!blocked)await a.query('select pg_sleep(0.02)')
 }
 await a.query('commit')
 assert.equal(await result,'insufficient stock')
 assert.ok(blocked)
 await b.query('rollback')
 console.log('PASS concurrent',mode,'70+70 against 100')
 r.batch_id=(await a.query("select pg_temp.demo('b7-1') id")).rows[0].id
 }
 await b.end()
}
