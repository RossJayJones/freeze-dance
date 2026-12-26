import {execSync} from 'child_process';
export const sleep=ms=>new Promise(r=>setTimeout(r,ms));
if(!process.env.TV)throw Error('set TV=<tv-ip>:5555');
const ADB=process.env.HOME+'/Android/Sdk/platform-tools/adb -s '+process.env.TV;
export const adb=c=>execSync(ADB+' '+c,{encoding:'utf8'});
export async function connect(){
 const pid=adb('shell pidof com.piratetreasure.tv').trim();if(!pid)throw Error('not running');
 adb('forward tcp:9333 localabstract:webview_devtools_remote_'+pid);
 let j;for(let i=0;i<30;i++){try{j=await (await fetch('http://localhost:9333/json')).json();if(j.find(x=>x.type=='page'))break}catch{}await sleep(300)}
 const t=j.find(x=>x.type=='page');const ws=new WebSocket(t.webSocketDebuggerUrl);await new Promise(r=>ws.onopen=r);
 let id=0;const pend={},trace=[],layerEv=[];let traceDone=null;const logs=[];
 ws.onmessage=m=>{const d=JSON.parse(m.data);
  if(d.method?.startsWith('LayerTree.'))layerEv.push(d.params);
  if(d.method=='Tracing.dataCollected')trace.push(...d.params.value);
  if(d.method=='Tracing.tracingComplete')traceDone?.();
  if(d.method=='Runtime.exceptionThrown')logs.push('EXC '+(d.params.exceptionDetails.exception?.description||d.params.exceptionDetails.text).slice(0,300));
  if(pend[d.id]){pend[d.id](d.result||d.error);delete pend[d.id]}};
 const C=(method,params={})=>new Promise(r=>{pend[++id]=r;ws.send(JSON.stringify({id,method,params}))});
 await C('Runtime.enable');
 const ev=async e=>{const r=await C('Runtime.evaluate',{expression:e,returnByValue:true,awaitPromise:true});if(r.exceptionDetails)throw Error(JSON.stringify(r.exceptionDetails).slice(0,400));return r.result?.value};
 /* rAF + long tasks for ms */
 const frames=async(ms)=>ev(`new Promise(res=>{const iv=[],lt=[];let last=0,on=1;const po=new PerformanceObserver(l=>l.getEntries().forEach(e=>lt.push(Math.round(e.duration))));po.observe({type:'longtask'});
  const f=t=>{if(last)iv.push(t-last);last=t;if(on)requestAnimationFrame(f)};requestAnimationFrame(f);
  setTimeout(()=>{on=0;po.disconnect();const s=[...iv].sort((a,b)=>a-b),sum=iv.reduce((a,b)=>a+b,0);
   res({fps:+(iv.length/(sum/1000)).toFixed(1),p50:+s[Math.floor(s.length*.5)]?.toFixed(1),p95:+s[Math.floor(s.length*.95)]?.toFixed(1),max:+s[s.length-1]?.toFixed(1),over50:iv.filter(x=>x>50).length,longN:lt.length,longMax:Math.max(0,...lt),longSum:lt.reduce((a,b)=>a+b,0)})},${ms})})`);
 const cats='viz,cc,benchmark,devtools.timeline,disabled-by-default-devtools.timeline,blink.animations';
 const traceRun=async(ms,cb)=>{trace.length=0;await C('Tracing.start',{categories:cats,transferMode:'ReportEvents'});const t0=Date.now();if(cb)await cb();await sleep(Math.max(0,ms-(Date.now()-t0)));
  const done=new Promise(r=>traceDone=r);await C('Tracing.end');await done;return summarize(trace,ms)};
 return{layerEv,C,ev,frames,traceRun,logs,close:()=>ws.close(),trace};
}
export function summarize(tr,ms){const by={};for(const e of tr){if(e.ph=='M')continue;const k=e.name;by[k]??={n:0,dur:0};by[k].n++;by[k].dur+=(e.dur||0)/1000}
 const pick=['DirectRenderer::DrawFrame','DrawFrame','Graphics.Pipeline.DrawAndSwap','BeginMainThreadFrame','BeginMainFrame','Paint','PaintImage','RasterTask','UpdateLayerTree','Layout','PrePaint','Layerize','Commit','ProxyMain::BeginMainFrame','FunctionCall','TimerFire','FireAnimationFrame','ParseHTML','RecalculateStyles','UpdateLayer','CompositeLayers','EventDispatch','Animation','GPUTask','ScheduledAction::Execute','RunTask'];
 const o={sec:ms/1000};for(const k of pick)if(by[k])o[k]=[by[k].n,+by[k].dur.toFixed(0)];return{o,by}}
