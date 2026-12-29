// Test only: the web page itself, in a hidden Chromium, works out charts, trails, pushes and clues for many made-up
// voyages, and test/web.gd checks that the game gets the same.   node test/web.mjs [how many]
import {createServer} from 'node:http';import {readFileSync,writeFileSync,existsSync,mkdtempSync,rmSync} from 'node:fs';
import {spawn,execFileSync} from 'node:child_process';import {homedir} from 'node:os';import {join} from 'node:path';
const here=new URL('.',import.meta.url).pathname,web=join(here,'../../pirate-treasure/web/'),N=+process.argv[2]||60;
function work(N){
 let x=4242;const R=()=>(x=x*16807%2147483647)/2147483647,pick=a=>a[Math.floor(R()*a.length)],out={charts:[],pushes:[],sides:[],clues:[]};
 const A=['pig','dog','cat','hen','frog','crab'],P=['tub','mud','hut','rock','sand'],W='the,is,was,has,and,are,pot,cup,bag,box,pig,cat,frog,hill,in,on,mud,not,big,dog,it,crab,duck,smell,long,shed,X,a,sunk'.split(',');
 let cap=null;chartShip.animate=f=>{cap=f;return{cancel(){}}};
 for(let n=0;n<N;n++){
  let t=n?'## Special words\nthe, is\n## Words\nbox, on, hill, it\n':'',v=0;
  if(n)for(let s=0,S=1+Math.floor(R()*(n%7==0?10:4));s<S;s++){if(R()<.9)t+=`\n## Sea: ${pick(['Pig','Mud','Big Crab','Long Frog','X'])} ${pick(['Bay','Sea','Lagoon'])} ${s}\n`;
   for(let k=0,K=1+Math.floor(R()*6);k<K&&v<26;k++){const i=A.map(a=>a+' '+pick(['in tub','on hut','on rock','in mud','',''])).sort(()=>R()-.5).slice(0,3+Math.floor(R()*3)).map(z=>z.trim());
    t+=`## Voyage: ${pick(['Trip','A very odd trip','Hop'])} ${++v}\nHazards: ${pick(['none','shark','shark, shark','shark, croc','shark, kraken','croc, kraken'])}\nIslands: ${i.join(', ')}\n- The box is on it. → ${i[0]}\n- The box is on the hill! → X\n`}}
  else t=document.webText;
  const L=levelsFrom(t,'built-in',0);if(!L)continue;applyLV(L);
  PR.done=new Set(LV.voyages.filter(()=>R()<.5).map(v=>v.title));cur=Math.floor(R()*LV.voyages.length);
  chNext=nextUp();renderChart(null);
  const c={text:t,done:[...PR.done],cur,next:chNext,order:[...ORDER],isl:CH.map(c=>[c.x,c.y,c.r,c.sea,c.E,c.X,...c.dock]),route:ROUTE.map(r=>[r.draw,r.sail]),ways:[],beside:[]};
  for(let k=0;k<4;k++){const a=Math.floor(R()*CH.length),b=Math.floor(R()*CH.length);cap=null;sailChart(a,b,()=>0);if(cap)c.ways.push([a,b,cap.slice(1,-1).map(f=>f.transform.match(/-?[\d.]+/g).slice(0,2).map(Number)),cap.length])}
  for(const k of ORDER.slice(0,8))for(const d of'LRUD'){let to=-1;const[dx,dy]=DIRS[d],a=CH[k];const f=chFocus,s=chSel;chSel=k;chMove(d);to=chSel==k?-1:chSel;chSel=s;c.beside.push([k,d,to])}
  out.charts.push(c);
  for(let k=0;k<Math.min(3,LV.voyages.length);k++){const vk=Math.floor(R()*LV.voyages.length);setup(vk);
   for(const z of HAZ)for(const o of z.h.occ)for(const d of['L','R','U','D']){const F=[o[0]-DIRS[d][0],o[1]-DIRS[d][1]];if(!isFree(...F))continue;
    for(const push of[null,...(z.h.lane?[DIRS.L,DIRS.R,DIRS.U,DIRS.D]:[])]){haltGlide();S.x=F[0];S.y=F[1];if(!push){S.to=o;S.dir=d}
     hazardHit('x',o,push);out.pushes.push([n,vk,HAZ.flatMap(q=>q.h.occ.map(p=>[...p])),F,d,o,push,[S._x,S._y]]);haltGlide()}}
   for(let q=0;q<30;q++){const F=[Math.floor(R()*COLS),Math.floor(R()*ROWS)];if(isFree(...F))for(const d of'LRUD')if(!isFree(F[0]+DIRS[d][0],F[1]+DIRS[d][1])){const alt=(d=='L'||d=='R'?['U','D']:['L','R']).filter(s=>{const a=[F[0]+DIRS[s][0],F[1]+DIRS[s][1]];return isFree(...a)&&isFree(a[0]+DIRS[d][0],a[1]+DIRS[d][1])});out.sides.push([n,vk,F,d,alt.length==1?alt[0]:''])}}}}
 resetPlay();showScr('play');const real=LV.voyages.flatMap(v=>v.clues.map(c=>c.text));
 for(let n=0;n<220;n++){const s=n<real.length?real[n]:Array.from({length:1+Math.floor(R()*3)},()=>Array.from({length:2+Math.floor(R()*8)},()=>pick(W)).join(' ')+pick('.!')).join(' ');
  const w=ptTest.words(s);out.clues.push([s,parseFloat(w.font),w.two,w.strip,w.words,[...txt.querySelectorAll('.tok')].map(k=>{const r=k.getBoundingClientRect();return[k.textContent,r.left,r.top,r.right,r.bottom]})])}
 out.scale=Math.min(innerWidth/1600,innerHeight/900);return out}
const dir=mkdtempSync(join(homedir(),'.cache/pt-web-'));let b;
const end=c=>{b?.kill();s.close();setTimeout(()=>{rmSync(dir,{recursive:true,force:true});process.exit(c)},400)};
const s=createServer((q,r)=>{const p=q.url.split('?')[0].slice(1);
 if(q.method=='POST'){const a=[];q.on('data',c=>a.push(c)).on('end',()=>{r.end();const d=String(Buffer.concat(a));if(p=='bad'){console.log(d);return end(1)}
  writeFileSync(join(dir,'in.json'),d);let o='';try{o=execFileSync(process.env.GODOT||join(homedir(),'.local/opt/godot/Godot_v4.7.2-stable_linux.x86_64'),['--headless','--path',join(here,'..'),'--script','res://test/web.gd','--',dir],{maxBuffer:1<<28,stdio:['ignore','pipe','pipe']})}catch(e){o=String(e.stdout)+String(e.stderr)}
  o=String(o);console.log(o.split('\n').filter(l=>l&&!l.startsWith('Godot')).slice(0,40).join('\n'));end(/ 0 different/.test(o)?0:1)});return}
 if(!p){r.setHeader('content-type','text/html');return r.end(readFileSync(join(web,'index.html'),'utf8').replace(/\}\s*<\/script>\s*<\/body>/,()=>`;const F0=window.fetch;window.fetch=(u,o)=>String(u).includes('github')?Promise.reject(1):F0(u,o);
  addEventListener('error',e=>F0('/bad',{method:'POST',body:e.message+' '+e.lineno}));
  setTimeout(async()=>{try{await document.fonts.load('700 82px Andika');await document.fonts.load('400 60px "Lilita One"');document.webText=await(await F0('levels.md')).text();const o=(${work})(${N});F0('/out',{method:'POST',body:JSON.stringify(o)})}catch(e){F0('/bad',{method:'POST',body:String(e.stack)})}},2500)}</script></body>`))}
 if(existsSync(join(web,p)))return r.end(readFileSync(join(web,p)));r.statusCode=404;r.end()}).listen(0,'127.0.0.1',()=>{
 b=spawn('chromium',['--headless=new','--mute-audio','--no-first-run','--hide-scrollbars','--window-size=1600,900',`--user-data-dir=${dir}/prof`,`http://127.0.0.1:${s.address().port}/`],{stdio:'ignore'})});
setTimeout(()=>{console.error('took too long');end(1)},80000).unref();
