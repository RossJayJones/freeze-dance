import {connect,sleep} from './tv.mjs';import fs from 'fs';
const label=process.argv[2]||'run',only=process.argv[3]?.split(',');const VOY=+(process.env.VOY??3);
const t=await connect();const ev=t.ev;
/* helpers in page */
await ev(`window.__k=(k,type='keydown',rep=false)=>dispatchEvent(new KeyboardEvent(type,{key:k,repeat:rep,bubbles:true}));
window.__hold=(k,ms)=>new Promise(r=>{__k(k);let n=0;const iv=setInterval(()=>__k(k,'keydown',true),50);setTimeout(()=>{clearInterval(iv);__k(k,'keyup');r()},ms)});1`);
const st=()=>ev('ptState()');
async function toTitle(){const s=await st();if(s.scr!='title'){await ev('fdBack()');await sleep(800)}}
async function startVoy(k){await toTitle();await ev(`ptTest.setup(${k})`);await ev('fdBack()');await sleep(600);await ev(`__k('Enter')`);await sleep(5200);}
/* a free sea square next to island n */
const nextTo=`(n=>{const s=ptState(),b=new Set(s.blocked),hz=new Set(s.hazards.map(x=>x+''));const [C,R]=s.grid;for(const[i,j]of s.islands[n].t)for(const[a,c]of[[0,1],[0,-1],[1,0],[-1,0]]){const p=[i+a,j+c];if(p[0]>=0&&p[1]>=0&&p[0]<C&&p[1]<R&&!b.has(p+'')&&!hz.has(p+''))return p}})`;
const SC={
 title:{prep:toTitle,act:null,ms:5000},
 idle:{prep:()=>startVoy(VOY),act:null,ms:6000},
 sail:{prep:async()=>{await ev(`ptTest.go(ptState().start[0],ptState().start[1],90)`)},act:async()=>{await ev(`__hold('ArrowDown',900).then(()=>__hold('ArrowRight',1800)).then(()=>__hold('ArrowLeft',1800))`)},ms:5000},
 deliver:{prep:async()=>{},act:()=>ev(`ptTest.deliver(1),1`),ms:4500},
 read:{prep:async()=>{await sleep(500);await ev(`__k('Enter')`);await sleep(300)},act:()=>ev(`__k('Enter'),1`),ms:4000,post:async()=>{await sleep(1500);await ev(`__k('ArrowUp'),__k('ArrowUp','keyup')`);}},
 cannon:{prep:async()=>{await sleep(1200)},act:()=>ev(`ptFire()`),ms:2500},
 find:{prep:async()=>{await sleep(1200);await ev(`(()=>{const s=ptState(),p=${nextTo}(s.target);ptTest.go(p[0],p[1])})()`)},act:()=>ev(`ptTest.rest(),1`),ms:3500,post:()=>sleep(1500)},
 reveal:{prep:()=>sleep(6000),act:null,ms:5500},
};
const out=fs.createWriteStream('results.jsonl',{flags:'a'});
const order=only||['title','idle','sail','deliver','read','cannon','find','reveal'];
for(const pass of ['raf','trace'])for(const name of order){const s=SC[name];
 try{
  await s.prep();let act=s.act;
  let r;
  if(name=='reveal'){const last=await ev(`(()=>{let n=0;try{n=document.querySelectorAll('#tray .slot').length}catch{}return n-1})()`);act=()=>ev(`ptTest.deliver(${last}),1`)}
  if(pass=='raf'){const p=t.frames(s.ms);if(act){await sleep(30);await act()}r=await p}
  else{r=(await t.traceRun(s.ms,act)).o}
  if(s.post)await s.post();
  const line={label,pass,name,...r};console.log(JSON.stringify(line));out.write(JSON.stringify(line)+'\n');
 }catch(e){console.log(name,'ERR',e.message)}
 if(name=='reveal'&&pass=='raf'){await startVoy(VOY)}
}
if(t.logs.length)console.log(t.logs.join('\n'));
await toTitle();t.close();process.exit(0)
