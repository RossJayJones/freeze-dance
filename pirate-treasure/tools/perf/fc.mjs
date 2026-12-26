import {connect,sleep} from './tv.mjs';
const t=await connect();await t.traceRun(2500);
const c={};for(const e of t.trace){if(e.ph=='X'&&(e.name=='FunctionCall'||e.name=='TimerFire'||e.name=='EventDispatch'||e.name=='FireAnimationFrame'||e.name=='LocalFrameView::ScheduleAnimation'||e.name.startsWith('ScheduleAnim'))){const d=e.args?.data||{};const k=e.name+' '+(d.functionName||d.type||'')+':'+(d.lineNumber||'')+':'+(d.columnNumber||'');c[k]=(c[k]||0)+1}}
console.log(Object.entries(c).sort((a,b)=>b[1]-a[1]).slice(0,20));
const names={};for(const e of t.trace)if(/Schedule|NeedsAnimate|SetNeedsBeginMainFrame|RequestAnimation|NeedsCommit/i.test(e.name))names[e.name]=(names[e.name]||0)+1;console.log(names);
t.close();process.exit(0)
