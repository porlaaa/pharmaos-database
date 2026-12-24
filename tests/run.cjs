// Windows local PostgreSQL only. No user connection strings or inherited PG settings.
const fs=require('fs'), path=require('path'),os=require('os'), crypto=require('crypto')
const {execFileSync}=require('child_process')
for(const key of Object.keys(process.env)) if(key.startsWith('PG')) delete process.env[key]
const {Client}=require('pg')
const root=path.resolve(__dirname,'..')
const bin=path.join(path.dirname(require.resolve('@embedded-postgres/windows-x64')),'..','native','bin')
const dir=fs.mkdtempSync(path.join(os.tmpdir(),'pharma-test-'))
const port=crypto.randomInt(50000,61000), password=crypto.randomBytes(32).toString('hex')
const config={host:'127.0.0.1',port,password,user:'local_owner',database:'postgres',connectionTimeoutMillis:5000}
function run(name,...args){execFileSync(path.join(bin,name+'.exe'),args,{windowsHide:true,stdio:'ignore'})}
const read=file=>fs.readFileSync(path.join(root,file),'utf8')
async function connect(database){const c=new Client({...config,database}); await c.connect();return c}
let current=''
async function main(){
 const pw=dir+'.auth'
 fs.writeFileSync(pw,password,{flag:'wx',mode:0o600})
 try{run('initdb','-D',dir,'-U',config.user,'-A','scram-sha-256','--pwfile='+pw,'-E','UTF8','--locale=C')}finally{fs.unlinkSync(pw)}
 run('pg_ctl','-D',dir,'-l',path.join(dir,'test.log'),'-o','-h 127.0.0.1 -p '+port,'-w','start')
 try{
 const owner=await connect('postgres')
 await owner.query('CREATE DATABASE pharmaos_dev')
 await owner.query('CREATE DATABASE pharmaos_rehearsal')
 await owner.end()
 const rehearsal=await connect('pharmaos_rehearsal')
 const stages=fs.readdirSync(path.join(root,'migrations/local')).filter(x=>x.endsWith('.sql')).sort()
 for(const file of stages){
   current=read('migrations/local/'+file)
   if(file===stages.at(-1)){
     await rehearsal.query('BEGIN;'+current+'ROLLBACK;')
     if((await rehearsal.query("select to_regclass('pharma.stock_value') t")).rows[0].t)throw Error('failed rollback')
   }
   await rehearsal.query('BEGIN;'+current+'COMMIT;')
   console.log('PASS rehearsal',file)
 }
 await rehearsal.end()
 const c=await connect('pharmaos_dev')
 const test=async file=>{current=read(file);await c.query(current);console.log('PASS',file)}
 console.log((await c.query('show server_version')).rows)
 await test('schema.sql')
 await c.query("set search_path=pharma,pg_catalog; set timezone='Asia/Bangkok'")
 if(fs.existsSync(path.join(__dirname,'document.cjs')))await require('./document.cjs')(c,root)
 await test('seeds/demo.sql')
 await test('seeds/demo.sql')
 for(const file of ['security/discover.sql','queries/catalog.sql','queries/snapshot.sql']){
   current=read(file).replace(/^\\.*$/gm,'')
   await c.query(current)
   console.log('PASS SQL body',file)
 }
 await test('tests/check.sql')
 await c.query('analyze')
 const plans=await c.query(read('queries/performance.sql'))
 fs.writeFileSync(path.join(root,'reports/local-plans.txt'),plans.map(p=>p.rows.map(x=>x['QUERY PLAN']).join('\n')).join('\n\n'))
 console.log('PASS',plans.length,'EXPLAIN ANALYZE')
 await test('tests/validate.sql')
 await require('./race.cjs')(c,await connect('pharmaos_dev'))
 await test('tests/validate.sql')
 await c.query('create role testviewer login; set session authorization testviewer')
 const verify=read('security/verify_permissions.sql').replace(/^\\.*$/gm,'')
 const conditions=verify.split(' IF ')[1].split(' THEN RAISE')[0].split('\n OR ')
 for(const part of conditions)if((await c.query('SELECT ('+part+') unsafe')).rows[0].unsafe)console.log('flag',part)
 await c.query(verify)
 await c.query('reset session authorization; grant usage on schema pharma to testviewer; grant update on pharma.sales to testviewer; set session authorization testviewer')
 const err=await c.query(read('security/verify_permissions.sql').replace(/^\\.*$/gm,'')).then(()=>'',e=>e.message)
 if(!err.startsWith('Unsafe privileges'))throw Error('failed negative permissions test '+err)
 await c.query('rollback; reset session authorization')
 await c.query('revoke update on pharma.sales from testviewer; create role testwriter; grant update on pharma.sales to testwriter; grant testwriter to testviewer; set session authorization testviewer')
 const inherited=await c.query(verify).then(()=>'',e=>e.message)
 if(!inherited.startsWith('Unsafe privileges'))throw Error('missed inherited grant')
 await c.query('rollback; reset session authorization')
 console.log('PASS role checks')
 await c.end()
 }finally{run('pg_ctl','-D',dir,'-m','fast','-w','stop')}
}
main().catch(e=>{console.error(e.message,e.detail,e.where,e.position&&current.slice(e.position-65,e.position*1+65));process.exit(1)})
