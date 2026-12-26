import {sleep} from './cdp.mjs';
export async function waitFor(b,expr,ms=40000){const t0=Date.now();while(Date.now()-t0<ms){if(await b.ev(expr))return true;await sleep(100)}throw Error('timeout: '+expr+' '+JSON.stringify(await b.ev('ptState()')).slice(0,400))}
export async function sailTo(b,maxSteps=150){
 for(let n=0;n<maxSteps;n++){const s=await b.ev('ptState()');if(s.show||!s.up)return n;
  const G=(await b.ev('ptState().grid')),tgt=s.islands[s.target].t,blk=new Set(s.blocked),hz=new Set(s.hazards.map(h=>h+'')),K=(i,j)=>i+','+j;
  const goal=new Set();tgt.forEach(([i,j])=>[[1,0],[-1,0],[0,1],[0,-1]].forEach(([a,c])=>goal.add(K(i+a,j+c))));
  const st=[Math.round(s.x),Math.round(s.y)];const prev=new Map([[K(...st),null]]);const q=[st];let end=null;
  while(q.length){const[i,j]=q.shift();if(goal.has(K(i,j))){end=[i,j];break}for(const[a,c,d]of[[1,0,'ArrowRight'],[-1,0,'ArrowLeft'],[0,1,'ArrowDown'],[0,-1,'ArrowUp']]){const ni=i+a,nj=j+c,k=K(ni,nj);if(ni<0||nj<0||ni>=G[0]||nj>=G[1]||blk.has(k)||hz.has(ni+','+nj)||prev.has(k))continue;prev.set(k,[K(i,j),d]);q.push([ni,nj])}}
  if(!end)throw Error('no route '+JSON.stringify(s).slice(0,300));
  let k=K(...end),first=null;while(prev.get(k)){first=prev.get(k)[1];k=prev.get(k)[0]}
  if(!first){if(process.env.DBG)console.log('AT GOAL?',st,'target',s.target,JSON.stringify(tgt),'show',s.show,'up',s.up,'clue',s.clue,'moving',s.moving,'reading',s.reading,'scr',s.scr);await sleep(400);continue}
  await b.key(first,40);await sleep(150);await waitFor(b,'!ptState().moving');await sleep(120)}
 throw Error('too many steps')}
export async function playVoyage(b,shots={}){const s0=await b.ev('ptState()'),v0=s0.voyage,n=s0.voyages.length;
 const nClues=await b.ev('document.querySelectorAll("#tray .slot").length');
 for(let c=0;c<nClues;c++){await waitFor(b,`ptState().up==1&&ptState().show==0&&ptState().clue==${c}`);
  if(shots.clue&&c==0)await b.shot(shots.clue);
  const steps=await sailTo(b);console.log(' clue',c,'reached in',steps,'moves')}
 if(shots.end){await sleep(2600);await b.shot(shots.end)}
 /* after the chest: the sea chart, where the ship sails on to the next island; OK sets off */
 await waitFor(b,`ptState().scr=='chart'&&!ptState().chart.sailing`);await sleep(300);await b.key('Enter');
 await waitFor(b,`ptState().voyage==${(v0+1)%n}&&ptState().clue==0`)}
