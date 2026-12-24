const fs=require('fs'),path=require('path')
const {JSDOM}=require('jsdom')
global.window=new JSDOM('').window
global.document=window.document
const dir=path.resolve(__dirname,'../docs/erd')
async function check(){
const {default:mermaid}=await import(require('url').pathToFileURL(require.resolve('mermaid')).href)
for(const f of fs.readdirSync(dir).filter(f=>f.endsWith('.mmd'))){
await mermaid.parse(fs.readFileSync(path.join(dir,f),'utf8'))
console.log('PASS',f)
}}
check().catch(e=>{console.error(e.message);process.exitCode=1})
