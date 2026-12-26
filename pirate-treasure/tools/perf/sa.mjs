import {connect,sleep} from './tv.mjs';
const t=await connect();const exps=JSON.parse(process.argv[2]);
for(const [lab,js] of exps){if(js)await t.ev(js);await sleep(1200);trace:{await t.traceRun(2000)}
 const n=k=>t.trace.filter(e=>e.name==k).length/2;
 console.log(lab.padEnd(30),'ScheduleAnimation/s',n('LocalFrameView::ScheduleAnimation'),'BMF aborted/s',n('Scheduler::BeginMainFrameAborted'),'BMF/s',t.trace.filter(e=>e.ph=='X'&&e.name=='ProxyMain::BeginMainFrame').length/2)}
t.close();process.exit(0)
