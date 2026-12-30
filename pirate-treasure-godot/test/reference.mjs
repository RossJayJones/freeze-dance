// Test only: how levels.md is read and checked, how a voyage's sea is laid out, and how a clue is split into words and sounds,
// exactly as they were in the first Pirate Treasure, a web page (pirate-treasure/web/index.html, now only in git history).
// They were written apart from scripts/levels.gd, so levels.mjs can check one against the other, on any file. If a rule is
// changed on purpose, change it in both.
const Shanty={TUNES:[{name:'Jolly Parrot'},{name:'Sleepy Lagoon'},{name:'Treasure Hop'}]},SQ=50,T=Math.round(SQ/.6),SLOT=80;
const COLS=Math.floor(1560/T),ROWS=Math.floor(668/T),OX=Math.round((1600-COLS*T)/2),OY=680-ROWS*T,SC=T/128;
const START0=[0,Math.floor((ROWS-1)/2)],px=gx=>OX+gx*T,key=(i,j)=>i+","+j;
const trayLeft=n=>1590-(n*SLOT+(n-1)*10+24);
const PAIRS=new Set(['sh','ch','th','ck','sm','ng']);
const groups=w=>{const o=[];for(let i=0;i<w.length;){const two=w.slice(i,i+2).toLowerCase();if(two.length==2&&(PAIRS.has(two)||two[0]==two[1])){o.push(w.slice(i,i+2));i+=2}else{o.push(w[i]);i++}}return o};
const ANIMALS=['pig','dog','cat','hen','frog','crab'],PLACES=['tub','mud','hut','rock','sand','palm'];
const PREP={tub:'in',mud:'in',hut:'on',rock:'on',sand:'on'},ITEMS=['pot','cup','bag','box'];
const lc=s=>s.toLowerCase(),clip=s=>s.length>60?s.slice(0,57)+'…':s,q=s=>`"${s}"`;
const tuneKey=s=>lc(s).replace(/[^a-z0-9]/g,'');
const tuneIndex=s=>{const k=Shanty.TUNES.findIndex(t=>tuneKey(t.name)==tuneKey(s));if(k>=0)return k;const n=+s.trim();return n>=1&&n<=Shanty.TUNES.length?n-1:-1};
/* one island from the Islands line: [big] [animal] [in|on] [place] */
function parseIsland(item){const t=lc(item).replace(/[^a-z\s]/g,' ').split(/\s+/).filter(w=>w&&w!='the'&&w!='a');
 const bad=`${q(item)} isn't an island the game can draw (animals: ${ANIMALS.join(', ')}; places: ${PLACES.join(', ')})`;
 let big=false,animal=null,prep=null,place=null;
 if(t[0]=='big'){big=true;t.shift()}
 if(t.length==1&&(t[0]=='x'||t[0]=='hill'))return{x:1};
 if(ANIMALS.includes(t[0]))animal=t.shift();
 if(t[0]=='in'||t[0]=='on')prep=t.shift();
 if(t.length&&(PLACES.includes(t[0])||t[0]=='hill'))place=t.shift();
 if(t.length||(!animal&&!place)||(prep&&!place)||(!animal&&prep))return{err:bad};
 if(place=='hill')return{err:`${q(item)}: the hill is kept for the X`};
 if(animal&&place=='palm')return{err:`${q(item)}: an animal can't go on a palm`};
 if(animal&&place=='sand')place=null;     /* every island is sand, so "crab on sand" is just the crab */
 if(animal&&place&&prep&&prep!=PREP[place])return{err:`${q(item)} can't be drawn; write "${animal} ${PREP[place]} ${place}"`};
 const label=[big&&'big',animal,animal&&place&&PREP[place],place].filter(Boolean).join(' ');
 return{animal,place,big,label,say:place=='palm'&&!animal?'That is a palm tree.':`That is the ${big?'big ':''}${animal||place}.`}}
/* which island an answer names: its whole name ("pig in tub"), or its animal or its place, "big" telling two apart */
function resolve(ans,isl,at,E){const a=lc(ans).replace(/[^a-z\s]/g,' ').split(/\s+/).filter(w=>w&&w!='the'&&w!='a'),s=a.join(' '),X=isl.length-1;
 if(s=='x'||s=='hill'||s=='x on hill')return X;
 const k=isl.findIndex(o=>!o.x&&o.label==s);if(k>=0)return k;
 const big=a.includes('big'),nouns=a.filter(w=>!['big','in','on'].includes(w));
 let c=isl.map((o,i)=>i).filter(i=>!isl[i].x&&nouns.length&&nouns.every(w=>w==isl[i].animal||w==isl[i].place));
 if(c.length>1)c=c.filter(i=>!!isl[i].big==big);
 if(c.length==1&&(!big||isl[c[0]].big))return c[0];
 if(c.length>1)E.push(`${at} goes to ${q(ans)}, which could be ${c.map(i=>q(isl[i].label)).join(' or ')}: write one of those`);
 else E.push(`${at} goes to ${q(ans)}, but no island is like that`);
 return null}
function checkText(text,at,E,SP,WD){
 if(!/[.!]$/.test(text))E.push(`${at} should end with . or !`);
 const badP=[...new Set(text.replace(/[A-Za-z0-9\s.!]/g,''))];if(badP.length)E.push(`${at} uses ${badP.map(q).join(' ')}: only . and ! are allowed`);
 if(/[.!][A-Za-z0-9]/.test(text))E.push(`${at} needs a space after . or !`);
 const unk=[];text.split(' ').forEach(tok=>{const c=lc(tok.replace(/[^A-Za-z0-9]/g,''));if(!c||/^\d+$/.test(c))return;if(!WD.has(c)&&!SP.has(c)&&!unk.includes(c))unk.push(c)});
 if(unk.length)E.push(`${at} uses ${unk.map(q).join(', ')}, not in the Words list`);
 if(text.length>60)E.push(`${at} is too long to fit (${text.length} letters, 60 at most)`)}
const SEA0='Open Sea',SEA_MAX=18;   /* the sea for voyages not under a "## Sea:" line; how long a sea's name can be */
/* Read the file. Returns null if it has no voyages at all; otherwise the voyages that can be played and a list of problems. */
function parseLevels(text){
 if(typeof text!='string'||!/^\s*##+\s*voyage/im.test(text))return null;
 const sp=[],wd=[],vs=[],problems=[],seas=[];let sec=null,cur=null,m,sea=null;
 const words=s=>s.split(/[\s,;]+/).map(w=>lc(w).replace(/[^a-z0-9]/g,'')).filter(Boolean);
 text.replace(/\r/g,'').replace(/<!--[\s\S]*?-->/g,'').split('\n').forEach(raw=>{const line=raw.trim();if(!line)return;
  if(m=line.match(/^##+\s*(.*)$/)){const h=m[1].replace(/[*_`]/g,'').trim();cur=null;
   if(/^special\s*words?\b/i.test(h))sec='special';
   else if(/^words?\b/i.test(h))sec='words';
   else if(m=h.match(/^voyage\b\s*[:\-–—]?\s*(.*)$/i)){sec='voyage';cur={title:m[1].trim()||'Voyage '+(vs.length+1),n:vs.length,islands:null,clues:[],tune:null,hazards:null,warn:[],sea};vs.push(cur)}
   /* "## Sea: name" starts a sea on the chart: every voyage below it is in that sea, until the next one */
   else if(m=h.match(/^seas?\b\s*[:\-–—]?\s*(.*)$/i)){sec=null;let n=m[1].replace(/\s+/g,' ').trim();
    if(!n){n='Sea '+(seas.length+1);problems.push(`A "## Sea:" line has no name, so its voyages are in ${q(n)}.`)}
    if(n.length>SEA_MAX){problems.push(`The sea name ${q(n)} is too long to fit on the chart (${SEA_MAX} letters at most), so it is cut short.`);const c=n.slice(0,SEA_MAX+1),sp=c.lastIndexOf(' ');n=(sp>3?c.slice(0,sp):c.slice(0,SEA_MAX)).trim()}
    const old=seas.find(o=>lc(o)==lc(n));if(lc(n)==lc(SEA0))n=SEA0;else if(old){problems.push(`The sea ${q(n)} is named twice, so its voyages are put together.`);n=old}else seas.push(n);sea=n}
   else sec=null;return}
  if(/^#(\s|$)/.test(line)||!sec)return;
  if(sec=='special')return void sp.push(...words(line));
  if(sec=='words')return void wd.push(...words(line));
  if(m=line.match(/^\**tunes?\**\s*:\s*(.*)$/i)){cur.tune=m[1].replace(/[*_`]/g,'').trim();return}
  if(m=line.match(/^\**hazards?\**\s*:\s*(.*)$/i)){cur.hazards=(cur.hazards?cur.hazards+',':'')+m[1].replace(/[*_`]/g,'');return}
  if(/^\**seas?\**\s*:/i.test(line))return void cur.warn.push(`the line ${q(clip(line))} was left out (a sea goes on its own line above its voyages, as "## Sea: name")`);
  if(m=line.match(/^\**islands?\**\s*:\s*(.*)$/i)){cur.islands=(cur.islands?cur.islands+',':'')+m[1].replace(/[*_`]/g,'');return}
  if(m=line.match(/^(?:[-*+•]|\d+[.)])\s*(.+)$/)){cur.clues.push(m[1].replace(/[*_`]/g,'').trim());return}
  cur.warn.push(`the line ${q(clip(line))} was left out (start each clue with "- ")`)});
 const SP=new Set(sp.length?sp:['the','is','was','has','and','are']),WD=new Set(wd),out=[],seen=new Set();
 if(!wd.length)problems.push('There is no "## Words" list, so every word in the clues is unknown.');
 vs.forEach(v=>{const E=[],name=q(v.title);
  if(seen.has(lc(v.title)))E.push('another voyage has the same name');seen.add(lc(v.title));
  const isl=[];
  if(!v.islands||!v.islands.trim())E.push('it has no "Islands:" line');
  else v.islands.split(/[,;]/).map(s=>s.trim()).filter(Boolean).forEach(item=>{const r=parseIsland(item);if(r.err)E.push(r.err);else if(!r.x){if(isl.some(o=>o.label==r.label))E.push(`the island ${q(r.label)} is listed twice`);else isl.push(r)}});
  if(isl.length>7)E.push(`it has ${isl.length} islands, and 7 is the most that fit`);
  isl.push({x:1,label:'X',place:'hill',say:'That is the X on the hill.'});
  const X=isl.length-1;
  if(!v.clues.length)E.push('it has no clues');
  if(v.clues.length>5)E.push(`it has ${v.clues.length} clues, and 5 is the most`);
  const clues=v.clues.map((src,ci)=>{const at=`clue ${ci+1}`,parts=src.split(/\s*(?:→|->|=>|⇒)\s*/);
   if(parts.length!=2||!parts[1]||!parts[0]){E.push(`${at} needs "→" and then an island`);return null}
   const text=parts[0].replace(/\s+/g,' ').trim();checkText(text,at,E,SP,WD);
   const to=resolve(parts[1].trim(),isl,at,E);
   const item=text.split(' ').map(w=>lc(w).replace(/[^a-z]/g,'')).find(w=>ITEMS.includes(w))||'coins';
   return{text,to,item,last:ci==v.clues.length-1}});
  clues.forEach((c,ci)=>{if(!c||c.to==null)return;if(c.last&&c.to!=X)E.push('the last clue must go to the X (→ X)');if(!c.last&&c.to==X)E.push(`only the last clue can go to the X, not clue ${ci+1}`)});
  let tune=null;if(v.tune){const k=tuneIndex(v.tune);if(k<0)v.warn.push(`the tune ${q(v.tune)} isn't one of ${Shanty.TUNES.map(t=>t.name).join(', ')}, so the tunes take turns`);else tune=k}
  /* Hazards: shark (up to 3), croc (1), kraken (1), or none. Without the line, they build up voyage by voyage. */
  let haz=null;if(v.hazards!=null){haz=[0,0,0];const MAX=[3,1,1],NAME=['shark','croc','kraken'];
   v.hazards.split(',').map(s=>lc(s).trim()).filter(Boolean).forEach(s=>{const k={shark:0,sharks:0,croc:1,crocs:1,crocodile:1,kraken:2,krakens:2}[s];
    if(s=='none'||s=='no hazards')return;
    if(k==null)return void v.warn.push(`the hazard ${q(s)} isn't one the game knows (shark, croc, kraken), so it's left out`);
    if(haz[k]>=MAX[k])return void v.warn.push(`only ${MAX[k]} ${NAME[k]}${MAX[k]>1?'s':''} fit${MAX[k]>1?'':'s'} on one sea, so the extra one is left out`);
    haz[k]++})}
  v.warn.forEach(w=>problems.push(`${name}: ${w}.`));
  if(E.length){problems.push(`${name} is left out: ${E.join('; ')}.`);return}
  const V2={title:v.title,n:v.n,islands:isl,clues,tune,haz,sea:v.sea||SEA0};V2.L=layout(V2);
  if(!V2.L){problems.push(`${name} is left out: its islands don't fit on the sea. Use fewer or smaller islands.`);return}
  out.push(V2)});
 /* the seas on the chart, in order: voyages before any "## Sea:" line go in the first one */
 const S2=[SEA0,...seas].map(name=>({name,ks:out.map((v,k)=>v.sea==name?k:-1).filter(k=>k>=0)}));
 S2.forEach(o=>{if(!o.ks.length&&o.name!=SEA0)problems.push(`The sea ${q(o.name)} has no voyages that can be played, so it isn't on the chart.`)});
 return{voyages:out,problems,special:[...SP],words:[...WD],total:vs.length,seas:S2.filter(o=>o.ks.length)}}

/* ==== Laying out a voyage: islands, a shoal, sharks and a croc, the same every time for the same voyage name ==== */
const hashStr=s=>{let h=2166136261;for(let i=0;i<s.length;i++)h=Math.imul(h^s.charCodeAt(i),16777619);return h>>>0};
const mkRng=s=>{let x=s%2147483646+1;return()=>(x=x*16807%2147483647)/2147483647};
const islW=is=>is.cloud||is.x?2:Math.min(3,({tub:2,mud:2,hut:2}[is.place]||1)+(is.big?1:0));
const N4=[[1,0],[-1,0],[0,1],[0,-1]];
/* later voyages get more company: one shark, then a shark and the croc, then two sharks and the croc */
function layout(v){const want=v.haz||(v.n==0?[1,0,0]:v.n==1?[1,1,0]:v.n<5?[2,1,0]:[2,1,1]);
 /* if they don't all fit, drop a shark, then the kraken, then the rest */
 const tries=[want,[Math.min(want[0],1),want[1],want[2]],[want[0],want[1],0],[Math.min(want[0],1),want[1],0],[Math.min(want[0],1),0,0],[0,0,0]].filter((a,k,all)=>all.findIndex(b=>b+''==a+'')==k);
 /* wide channels (two squares of sea between islands) when they fit, one otherwise */
 for(const[ns,nc,nk]of tries)for(const gap of[2,1])for(let t=0;t<(gap==2?60:150);t++){const L=tryLayout(v,mkRng(hashStr(v.title)+t*7919),ns,nc,gap,nk);if(L)return L}
 return null}
function tryLayout(v,r,ns,nc,gap=1,nk=0){const start=START0,tl=trayLeft(v.clues.length),pick=a=>a[Math.floor(r()*a.length)];
 const nearStart=(i,j,d=1)=>Math.abs(i-start[0])<=d+1&&Math.abs(j-start[1])<=d;
 const underTray=(i,j)=>j==0&&px(i+1)>tl-8;
 const occ=new Map(),isl=v.islands.map(is=>({...is,t:null,cloud:!!is.x}));
 /* two decoys: plain islands the same size as the X's, under identical clouds, so the clouds don't give the X away */
 for(let d=0;d<2;d++){const pl=r()<.5?'palm':'rocks';isl.push({decoy:1,cloud:true,place:pl,label:'decoy',say:pl=='palm'?'That is a palm tree.':'That is a rock.'})}
 /* the three clouded islands first, in a shuffled order and spread apart; then the widest; every island keeps a ring of open water */
 const cl=isl.map((_,k)=>k).filter(k=>isl[k].cloud).sort(()=>r()-.5);
 const order=[...cl,...isl.map((_,k)=>k).filter(k=>!isl[k].cloud).sort((a,b)=>islW(isl[b])-islW(isl[a]))];
 for(const k of order){const is=isl[k],w=islW(is),c=[];
  for(let j=0;j<ROWS;j++)for(let i=0;i+w<=COLS;i++){let ok=!is.cloud||isl.every(o=>!o.cloud||!o.t||Math.abs(o.t[0][0]-i)+Math.abs(o.t[0][1]-j)>=Math.max(5,Math.round(COLS/3)));
   /* a cloud reaches up into the square above, so clouded islands keep off the edges and out from under the tray */
   if(is.cloud&&(j<1||j>ROWS-2||i<1||i+w>COLS-1||(j<=1&&px(i+w)>tl-8)))ok=false;
   for(let a=0;a<w&&ok;a++)if(nearStart(i+a,j)||underTray(i+a,j))ok=false;
   for(let a=-gap;a<w+gap&&ok;a++)for(let b=-gap;b<=gap&&ok;b++)if(occ.has(key(i+a,j+b)))ok=false;
   if(ok)c.push([i,j])}
  if(!c.length)return null;
  const[i,j]=pick(c);is.t=[];for(let a=0;a<w;a++){is.t.push([i+a,j]);occ.set(key(i+a,j),k)}}
 const blk=new Set(occ.keys()),shoal=[];
 const clearOf=(i,j)=>{for(let a=-1;a<=1;a++)for(let b=-1;b<=1;b++)if(blk.has(key(i+a,j+b)))return false;return true};
 if(r()<.6){const c=[];for(let j=0;j<ROWS;j++)for(let i=0;i<COLS;i++)if(clearOf(i,j)&&!nearStart(i,j,2)&&!underTray(i,j))c.push([i,j]);if(c.length){const s=pick(c);shoal.push(s);blk.add(key(...s))}}
 /* hazards stay off every square next to a clue's island */
 const nearT=new Set();v.clues.forEach(c=>isl[c.to].t.forEach(([i,j])=>N4.forEach(([a,b])=>nearT.add(key(i+a,j+b)))));
 const okH=(i,j)=>i>=0&&j>=0&&i<COLS&&j<ROWS&&!blk.has(key(i,j))&&!nearT.has(key(i,j))&&!nearStart(i,j,1)&&!underTray(i,j);
 for(let tries=0;tries<60;tries++){const hz=new Set(),ring=new Set(),sharks=[];let croc=null,kraken=null,fail=false;
  /* the kraken first: a 2×2 patch of open sea, a square clear of every island, cloud and the tray; nothing else right beside it */
  if(nk){const c=[];for(let j=1;j+1<ROWS;j++)for(let i=0;i+1<COLS;i++){const q=[[i,j],[i+1,j],[i,j+1],[i+1,j+1]];if(q.every(([a,b])=>okH(a,b)&&clearOf(a,b)&&!underTray(a,b-1)))c.push([i,j])}
   if(!c.length)continue;kraken=pick(c);const[ki,kj]=kraken;for(let a=-1;a<=2;a++)for(let b=-1;b<=2;b++){const kk=key(ki+a,kj+b);(a>=0&&a<=1&&b>=0&&b<=1?hz:ring).add(kk)}}
  for(let s=0;s<ns&&!fail;s++){let lane=null;
   /* the longest lane that fits, 5 squares down to 3, running across the sea */
   for(let at=0;at<80&&!lane;at++){const LMAX=Math.max(5,Math.round(COLS/3)),len=LMAX-Math.floor(at/(80/(LMAX-2))),i0=Math.floor(r()*(COLS-len+1)),j0=Math.floor(r()*ROWS),l=[];
    for(let a=0;a<len;a++){const i=i0+a;if(!okH(i,j0)||hz.has(key(i,j0))||ring.has(key(i,j0))||sharks.some(o=>o[0][1]==j0)){l.length=0;break}l.push([i,j0])}
    if(l.length==len)lane=l}
   if(!lane)fail=true;else{lane.forEach(([i,j])=>hz.add(key(i,j)));sharks.push(lane)}}
  if(fail)continue;
  if(nc){const c=[];for(let j=0;j<ROWS;j++)for(let i=0;i<COLS;i++)if(okH(i,j)&&clearOf(i,j)&&!ring.has(key(i,j))&&![[0,0],...N4].some(([a,b])=>hz.has(key(i+a,j+b))))c.push([i,j]);if(!c.length)continue;croc=pick(c);hz.add(key(...croc))}
  /* every island must still be reachable by sea, going round the hazards */
  const seen=new Set([key(...start)]),qq=[start];
  while(qq.length){const[i,j]=qq.shift();for(const[a,b]of N4){const n=[i+a,j+b],kk=key(...n);if(n[0]>=0&&n[1]>=0&&n[0]<COLS&&n[1]<ROWS&&!blk.has(kk)&&!hz.has(kk)&&!seen.has(kk)){seen.add(kk);qq.push(n)}}}
  if(isl.every(is=>is.t.some(([i,j])=>N4.some(([a,b])=>seen.has(key(i+a,j+b))))))return{isl,shoal,start,sharks,croc,kraken}}
 return null}


const WHOLE={x:'ex'};
/* The sentences of a clue, each as words: [as written, its . or !, in small letters, kind, its sounds] */
const wordsOf=(text,SPECIAL)=>(text.trim().match(/[^.!]+[.!]*/g)||[text]).map(sent=>sent.trim().split(/\s+/).map(raw=>{
 const m=raw.match(/^(.*?)([.!]*)$/),word=m[1],low=word.toLowerCase(),kind=SPECIAL.has(low)?'special':WHOLE[low]?'whole':/^[a-z]+$/i.test(word)?'sound':'whole';
 return[word,m[2],low,kind,kind=='sound'?groups(word):[word]]}));
export{parseLevels,wordsOf};
