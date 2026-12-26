import {connect,sleep} from './tv.mjs';
const t=await connect();const act=process.argv[2],ms=+(process.argv[3]||4000);
await t.C('Profiler.enable');await t.C('Profiler.setSamplingInterval',{interval:500});await t.C('Profiler.start');
await t.ev(act);await sleep(ms);const {profile}=await t.C('Profiler.stop');
const self={},byId={};profile.nodes.forEach(n=>byId[n.id]=n);
const dt=profile.timeDeltas;const cnt={};profile.samples.forEach((s,i)=>{cnt[s]=(cnt[s]||0)+(dt[i]||0)});
for(const [id,us] of Object.entries(cnt)){const n=byId[id],cf=n.callFrame,k=`${cf.functionName||'(anon)'}:${cf.lineNumber+1}`;self[k]=(self[k]||0)+us/1000}
Object.entries(self).sort((a,b)=>b[1]-a[1]).slice(0,22).forEach(([k,v])=>console.log(v.toFixed(1).padStart(7),'ms',k));
t.close();process.exit(0)
