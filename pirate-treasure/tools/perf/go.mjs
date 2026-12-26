import {connect,sleep} from './tv.mjs';
// usage: node go.mjs reload|voy N
const t=await connect();const ev=t.ev;
if(process.argv[2]=='reload'){await ev('location.reload(),1');t.close();await sleep(7000);const t2=await connect();await t2.ev('window.FM?.showing&&FM.skip(),1');await sleep(1500);console.log(await t2.ev('JSON.stringify(ptState().scr)'));t2.close()}
if(process.argv[2]=='voy'){const k=+process.argv[3];await ev(`(async()=>{if(ptState().scr!='title'){fdBack();await new Promise(r=>setTimeout(r,800))}ptTest.setup(${k});fdBack();await new Promise(r=>setTimeout(r,600));dispatchEvent(new KeyboardEvent('keydown',{key:'Enter'}));await new Promise(r=>setTimeout(r,5500));return 1})()`);console.log(await ev('JSON.stringify({s:ptState().scr,up:ptState().up,t:ptState().title})'));t.close()}
process.exit(0)
