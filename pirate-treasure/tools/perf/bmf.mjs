import {connect,sleep} from './tv.mjs';
const t=await connect();const exps=JSON.parse(process.argv[2]);
for(const [lab,js] of exps){if(js)await t.ev(js);await sleep(1000);await t.traceRun(2500);
 const th={};for(const e of t.trace)if(e.ph=='M'&&e.name=='thread_name')th[e.pid+':'+e.tid]=e.args.name;
 const bm=t.trace.filter(e=>e.ph=='X'&&e.name=='ProxyMain::BeginMainFrame'&&th[e.pid+':'+e.tid]=='CrRendererMain');
 const df=t.trace.filter(e=>e.ph=='X'&&e.name=='DirectRenderer::DrawFrame').length;
 console.log(t.trace.length,lab.padEnd(30),'mainframes/s',(bm.length/2.5).toFixed(1),'avg ms',(bm.reduce((a,e)=>a+e.dur,0)/1000/Math.max(1,bm.length)).toFixed(1),'draw/s',(df/2.5).toFixed(1),'anims running',await t.ev("document.getAnimations().filter(a=>a.playState=='running').length"))}
t.close();process.exit(0)
