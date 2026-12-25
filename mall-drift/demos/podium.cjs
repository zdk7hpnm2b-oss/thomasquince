// node podium.cjs <scene> <fps> <secondes> [still t1,t2,...]
const {chromium}=require('playwright');const http=require('http'),fs=require('fs'),path=require('path');
const [scene='chrono',fps='24',duree='10.5',mode,liste]=process.argv.slice(2);
const dossier=path.join(__dirname,'images_'+scene);fs.rmSync(dossier,{recursive:true,force:true});fs.mkdirSync(dossier);
const srv=http.createServer((q,res)=>{const f=path.join(__dirname,q.url.split('?')[0]);res.setHeader('Content-Type',f.endsWith('.js')?'text/javascript':'text/html');res.end(fs.readFileSync(f));}).listen(8767,async()=>{
 const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
 const p=await b.newPage({viewport:{width:1280,height:720}});
 p.on('pageerror',e=>console.log('ERR',e.message));p.on('console',m=>{if(m.type()==='error')console.log('CONSOLE',m.text())});
 await p.goto('http://localhost:8767/podium.html?scene='+scene);await p.waitForFunction('window.pret===true',null,{timeout:60000});
 const temps=mode==='still'?liste.split(',').map(Number):Array.from({length:Math.round(+duree*+fps)},(_,i)=>i/+fps);
 let i=0;const t0=Date.now();
 for(const t of temps){await p.evaluate(t=>window.rendre(t),t);await p.screenshot({path:path.join(dossier,(mode==='still'?'still_':'f')+String(i).padStart(4,'0')+'.png')});i++;
  if(i%24===0)console.log(i,'/',temps.length,((Date.now()-t0)/i|0)+'ms/img');}
 await b.close();srv.close();console.log('fini',i);});
