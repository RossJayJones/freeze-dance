import {open,sleep} from './cdp.mjs';import {waitFor,playVoyage} from './play.mjs';
const b=await open('http://127.0.0.1:8765/index.html?levels=local',{port:9380});
await sleep(2500);await b.ev('window.FM?.showing&&FM.skip(),1');await sleep(800);
await b.ev(`window.__k=(k,type='keydown',rep=false)=>dispatchEvent(new KeyboardEvent(type,{key:k,repeat:rep,bubbles:true}));
window.__hold=(k,ms)=>new Promise(r=>{__k(k);const iv=setInterval(()=>__k(k,'keydown',true),50);setTimeout(()=>{clearInterval(iv);__k(k,'keyup');r()},ms)});
window.__trace=(ms)=>new Promise(r=>{const o=[];const t0=performance.now();const iv=setInterval(()=>{const s=ptState();o.push([Math.round(performance.now()-t0),+s.x.toFixed(3),+s.y.toFixed(3),Math.round(new DOMMatrix(getComputedStyle(document.getElementById('ship')).transform).m41)])},20);setTimeout(()=>{clearInterval(iv);r(o)},ms)});1`);
await b.ev(`ptTest.setup(0)`);await sleep(300);
const free=await b.ev(`(()=>{const s=ptState(),B=new Set([...s.blocked,...s.hazards.map(h=>h+'')]);const[C,R]=s.grid;for(let j=0;j<R;j++)for(let i=0;i<C-5;i++){let ok=1;for(let a=0;a<5;a++)for(let c=0;c<2;c++)if(B.has((i+a)+','+(j+c)))ok=0;if(ok)return[i,j]}})()`);
console.log('free run at',free);
const go=async()=>{await b.ev(`ptTest.go(${free[0]},${free[1]},90)`);await sleep(300)};
// 1 tap
await go();let tr=b.ev('__trace(1000)');await b.ev(`__k('ArrowRight')`);await sleep(40);await b.ev(`__k('ArrowRight','keyup')`);tr=await tr;
let s=await b.ev('ptState()');console.log('TAP end',s.x,s.y,'moving',s.moving,'stops at ms',tr.find(r=>r[1]==free[0]+1)?.[0]);
// 2 hold
await go();tr=b.ev('__trace(2200)');await b.ev(`__hold('ArrowRight',1100)`);tr=await tr;s=await b.ev('ptState()');
const xs=tr.map(r=>r[1]);let stalls=0;for(let i=2;i<tr.length;i++){if(tr[i][0]<1050&&tr[i][0]>200&&xs[i]-xs[i-1]<0.005)stalls++}
console.log('HOLD end',s.x,s.y,'stalls during hold',stalls,'samples',tr.filter((r,i)=>i%5==0).map(r=>r[0]+':'+r[1]).join(' '));
const sp=tr.map((r,i)=>i?((xs[i]-xs[i-1])/((r[0]-tr[i-1][0])/1000)).toFixed(1):0);console.log('speed sq/s',sp.join(' '));
// screen vs state agreement
console.log('screen px vs state', tr.slice(10,14).map(r=>r[3]+'~'+r[1]));
// 3 turn while gliding
await go();await b.ev(`__hold('ArrowRight',700)`);const p1=await b.ev('[ptState().x,ptState().y]');await b.ev(`__hold('ArrowDown',400)`);await sleep(900);s=await b.ev('ptState()');console.log('TURN: after right',p1,'end',s.x,s.y,'ang',s.ang);
// 4 bump into edge
await b.ev(`ptTest.go(0,${free[1]},90)`);await sleep(200);await b.ev(`__hold('ArrowLeft',500)`);await sleep(700);s=await b.ev('ptState()');console.log('EDGE bump end',s.x,s.y,'ang',s.ang);
// 5 cannon
await b.ev(`ptTest.deliver(0)`);await waitFor(b,'ptState().up==1&&!ptState().show');console.log('fire',await b.ev('ptFire()'));
// 6 hazard: sail into a shark lane square
const hz=await b.ev(`(()=>{const s=ptState();return s.sharks[0]})()`);console.log('shark at',hz);
if(hz){const ok=await b.ev(`(()=>{const s=ptState(),h=${JSON.stringify(hz)},B=new Set(s.blocked);for(const[a,c,k]of[[-1,0,'ArrowRight'],[1,0,'ArrowLeft'],[0,-1,'ArrowDown'],[0,1,'ArrowUp']]){const p=[h[0]+a,h[1]+c];if(p[0]>=0&&p[1]>=0&&!B.has(p+'')&&!s.hazards.some(x=>x+''==p+'')){ptTest.go(p[0],p[1]);return k}}})()`);
 await b.ev(`__k('${ok}')`);await sleep(60);await b.ev(`__k('${ok}','keyup')`);await sleep(900);s=await b.ev('ptState()');console.log('HAZARD hit: ship now',s.x,s.y,'moving',s.moving)}
// 7 full play of voyage
await b.ev(`(()=>{fdBack();return 1})()`);await sleep(600);await b.ev(`ptTest.setup(0)`);await b.ev('fdBack()');await sleep(600);await b.key('Enter');await sleep(1000);
await playVoyage(b);console.log('voyage played OK');
console.log(b.logs.join('\n')||'no errors');b.close();process.exit(0)
