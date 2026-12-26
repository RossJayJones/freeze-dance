import {connect,sleep} from './tv.mjs';
const t=await connect();const ev=t.ev;const ms=+(process.env.MS||4000);
const exps=JSON.parse(process.argv[2]);   // [[label, js], ...]
for(const [lab,js] of exps){if(js)await ev(js);await sleep(800);
 const r=(await t.traceRun(ms)).o,s=ms/1000,g=k=>r[k]?r[k][0]/s:0,gd=k=>r[k]?r[k][1]/s:0;
 const f=await t.frames(3000);
 console.log(lab.padEnd(28),'fps(draw)',g('DirectRenderer::DrawFrame').toFixed(1),'BMF/s',g('ProxyMain::BeginMainFrame').toFixed(1),'BMFms/s',gd('ProxyMain::BeginMainFrame').toFixed(0),'GPUms/s',gd('GPUTask').toFixed(0),'raster/s',g('RasterTask').toFixed(0),'paint/s',g('Paint').toFixed(1),'| rAF fps',f.fps,'p95',f.p95,'long',f.longN)}
t.close();process.exit(0)
