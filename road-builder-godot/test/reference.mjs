// Test only: the making of maps and the rule for boulders, exactly as they were in the first Road Builder, a web page
// (road-builder/web/index.html, last changed in commit b672f0f). They were written apart from scripts/board.gd, so rules.mjs
// can check one against the other, on any maps. If a rule is changed on purpose, change it in both.
let R;const ri=n=>R()*n|0,any=a=>a[ri(a.length)],GEMC=[0,1,2,3,4],BI='',FIX={1:'hammer',2:'bridge',3:'dirt',7:'key'},busyCell=i=>i==id(S.goal);

const seeded=a=>()=>{a|=0;a=a+0x6D2B79F5|0;let t=Math.imul(a^a>>>15,1|a);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296};
const SIZES=[
 {name:'Little road',cols:9,rows:5,lv:[[3,0,0,0],[3,1,0,0],[3,1,1,1],[4,1,2,1],[4,2,2,2]],ex:[[0,0,0,0],[1,0,0,0],[1,1,1,0],[2,1,1,1],[2,2,1,1]]},
 {name:'Big road',cols:12,rows:6,lv:[[5,1,1,1],[6,2,2,1],[7,2,3,2],[8,3,3,2]],ex:[[1,1,0,0],[2,1,1,1],[2,2,1,1],[3,2,1,1]]}];
const GRASS=0,ROCKT=1,WATER=2,PIT=3,DRAGON=4,LION=5, /* a dragon's lair or a lion's den: no power-up helps, just go round */
 BOULDER=6, /* round boulder: push it along, or into a hole or water to fill it */
 GATE=7,FENCE=8; /* a hedge (FENCE) can't be crossed; its gate opens with a key */
const exOf=()=>S.size.ex[Math.min(S.level-1,S.size.ex.length-1)];
let S={},sceneAt=0,scene='title',sel=0,row=0,mode=0,f1=0,busy=0,queued=null,lastIn=0,nags=0,since=0;
const id=c=>c.y*S.cols+c.x,at=i=>({x:i%S.cols,y:i/S.cols|0});
const inside=c=>c.x>=0&&c.y>=0&&c.x<S.cols&&c.y<S.rows;
const nbrs=c=>[[1,0],[-1,0],[0,1],[0,-1]].map(([dx,dy])=>({x:c.x+dx,y:c.y+dy})).filter(inside);
const cx=c=>S.ox+(c.x+.5)*S.C,cy=c=>S.oy+(c.y+.5)*S.C;
/* The house's square. On the bottom edge it stays left of the power-up counter. */
function placeGoal(side,h){const{cols,rows,C,ox}=S,bmax=Math.min(cols-1,Math.floor((1160-C*.6-ox)/C-.5));if(side=='b'&&bmax<h)side='t';
 const g=side=='r'?{x:cols-1,y:ri(rows)}:{x:h+ri((side=='b'?bmax:cols-1)-h+1),y:side=='t'?0:rows-1};g.side=side;return g}
/* Steps from a to b through open ground, or −1 */
function dist(g,a,b){const d=new Array(g.length).fill(-1),q=[a];d[id(a)]=0;
 while(q.length){const c=q.shift();if(c.x==b.x&&c.y==b.y)return d[id(c)];for(const n of nbrs(c))if(!g[id(n)]&&d[id(n)]<0){d[id(n)]=d[id(c)]+1;q.push(n)}}return -1}
/* Random map with a guaranteed way through, and obstacles on the direct route */
function gen(){const{cols,rows}=S,[nr,np,nh,nd]=S.size.lv[Math.min(S.level-1,S.size.lv.length-1)],easy=S.size==SIZES[0]&&S.level==1;
 for(let t=0;;t++){const g=new Array(cols*rows).fill(GRASS),start={x:0,y:ri(rows)},side=easy?'r':any('rrtb');
  const h=Math.ceil(cols/2),goal=placeGoal(side,h);
  const inner=side=='r'?{x:cols-2,y:goal.y}:{x:goal.x,y:side=='t'?1:rows-2};
  const keep=new Set([start,{x:1,y:start.y},goal,inner].map(id));
  const bx=side=='r'?1+ri(cols-2):goal.x,line=[];
  for(let x=0;x<=bx;x++)line.push({x,y:start.y});
  for(let y=Math.min(start.y,goal.y);y<=Math.max(start.y,goal.y);y++)line.push({x:bx,y});
  for(let x=bx;x<=goal.x;x++)line.push({x,y:goal.y});
  const free=c=>inside(c)&&!g[id(c)]&&!keep.has(id(c));
  const seed=()=>{for(let k=0;k<40;k++){const c=R()<.6?any(line):{x:ri(cols),y:ri(rows)};if(free(c))return c}};
  const put=(type,size)=>{let c=seed();if(!c)return;g[id(c)]=type;for(let k=1;k<size;k++){const n=any(nbrs(c).filter(free));if(!n)break;g[id(n)]=type;if(R()<.5)c=n}};
  for(let i=0;i<np;i++)put(WATER,2+ri(3));
  for(let i=0;i<nr;i++)put(ROCKT,R()<.3?2:1);
  for(let i=0;i<nh;i++)put(PIT,1);
  for(let i=0;i<nd;i++)put(R()<.5?DRAGON:LION,1);
  const[nb,,,ng]=exOf();
  for(let i=0;i<nb;i++)put(BOULDER,1);
  /* A gate across the direct route, with a short fence either side */
  for(let i=0;i<ng;i++){const c=any(line.filter(free));if(!c)break;const k=line.indexOf(c),n=line[k+1]||line[k-1],v=n&&n.y==c.y;
   g[id(c)]=GATE;for(const s of[-1,1])for(let j=1;j<=2;j++){const f=v?{x:c.x,y:c.y+s*j}:{x:c.x+s*j,y:c.y};if(free(f))g[id(f)]=FENCE;else break}}
  const d=dist(g,start,goal),man=goal.x+Math.abs(goal.y-start.y);
  if(d>=0&&(t>400||d>=man+(easy?0:2)))return{g,start,goal}}}

/* Squares reachable from a, crossing open ground plus any obstacle types in allow */
function reach(g,a,allow){const d=new Array(g.length).fill(-1),q=[a];d[id(a)]=0;
 while(q.length){const c=q.shift();for(const n of nbrs(c)){const t=g[id(n)];if((!t||allow.has(t))&&d[id(n)]<0){d[id(n)]=d[id(c)]+1;q.push(n)}}}return d}
const K2U={[WATER]:'bridge',[ROCKT]:'hammer',[PIT]:'dirt',[GATE]:'key'};
/* Hard: a river, rock wall or ditch runs right across the board, so the matching power-up is
   needed. Later levels have two, with the second power-up waiting between them. */
function genHard(){const{cols,rows}=S,[nr,np,nh,nd]=S.size.lv[Math.min(S.level-1,S.size.lv.length-1)];
 for(let t=0;;t++){const g=new Array(cols*rows).fill(GRASS),start={x:0,y:ri(rows)},side=S.level==1?'r':any('rrtb');
  const h=Math.ceil(cols/2),goal=placeGoal(side,h);
  const inner=side=='r'?{x:cols-2,y:goal.y}:{x:goal.x,y:side=='t'?1:rows-2};
  const keep=new Set([start,{x:1,y:start.y},goal,inner].map(id));
  const hi=side=='r'?goal.x-2:goal.x-1,two=S.level>=(S.size==SIZES[0]?3:2)&&hi-2>=4,mid=(2+hi)>>1;
  const bands=two?[[2,mid-1],[mid+1,hi]]:[[2,hi]],walls=[WATER,ROCKT,PIT,GATE].sort(()=>R()-.5).slice(0,bands.length);
  /* Each wall wanders a little but stays joined up, so nothing slips past it */
  let noGap=0;
  bands.forEach(([lo,up],b)=>{let x=lo+ri(up-lo+1);const one=[];for(let y=0;y<rows;y++){const nx=y?Math.max(lo,Math.min(up,x+any([-1,0,0,1]))):x;const w=walls[b]==GATE?FENCE:walls[b];g[y*cols+x]=g[y*cols+nx]=w;x=nx;one.push(y)}
   /* A fence gets one gate, in a row where the fence is one square thick */
   if(walls[b]==GATE){const rowsOk=one.filter(y=>g.slice(y*cols,y*cols+cols).filter(t=>t==FENCE).length==1);if(!rowsOk.length){noGap=1;return}const y=any(rowsOk),x=g.slice(y*cols,y*cols+cols).indexOf(FENCE);g[y*cols+x]=GATE}});
  if(noGap)continue;
  const free=c=>inside(c)&&!g[id(c)]&&!keep.has(id(c));
  const put=(type,size)=>{let c;for(let k=0;k<40&&!c;k++){const m={x:ri(cols),y:ri(rows)};if(free(m))c=m}if(!c)return;g[id(c)]=type;for(let k=1;k<size;k++){const n=any(nbrs(c).filter(free));if(!n)break;g[id(n)]=type;if(R()<.5)c=n}};
  for(let i=0;i<(np>>1);i++)put(WATER,2+ri(2));
  for(let i=0;i<Math.ceil(nr/2);i++)put(ROCKT,1);
  for(let i=0;i<(nh>>1);i++)put(PIT,1);
  for(let i=0;i<nd;i++)put(R()<.5?DRAGON:LION,1);
  for(let i=0;i<exOf()[0];i++)put(BOULDER,1);
  /* Each power-up sits where you can get to with the ones before it, but not without them */
  const allow=new Set,upsAt=[];let prev=null,bad=0;
  for(const w of walls){const d=reach(g,start,allow),c=[];
   d.forEach((v,i)=>{if(v>=2&&!g[i]&&i!=id(goal)&&!(prev&&prev[i]>=0))c.push(i)});
   if(!c.length){bad=1;break}upsAt.push({i:any(c),k:K2U[w]});prev=d;allow.add(w)}
  if(bad)continue;
  const d=reach(g,start,allow);if(d[id(goal)]<0)continue;
  if(reach(g,start,new Set)[id(goal)]>=0)continue;
  const c=[];d.forEach((v,i)=>{if(v>=1&&!g[i]&&i!=id(goal)&&!upsAt.some(u=>u.i==i))c.push(i)});
  if(c.length)upsAt.push({i:any(c),k:'hat'});
  return{g,start,goal,upsAt,walls}}}
function placeUps(){const{g,start,goal}=S,n=S.size==SIZES[0]?2:3,d=new Array(g.length).fill(-1),q=[start],ok=[];d[id(start)]=0;
 while(q.length){const c=q.shift();for(const m of nbrs(c))if(!g[id(m)]&&d[id(m)]<0){d[id(m)]=d[id(c)]+1;q.push(m)}}
 d.forEach((v,i)=>{if(v>=2&&i!=id(goal))ok.push(i)});
 const kinds=[g.includes(WATER)&&'bridge',g.includes(PIT)&&'dirt',g.includes(ROCKT)&&'hammer','hat'].filter(Boolean).sort(()=>R()-.5);if(g.includes(GATE))kinds.unshift('key');
 S.upsAt=[];for(let i=0;i<n&&ok.length;i++){const j=ok.splice(ri(ok.length),1)[0];S.upsAt.push({i:j,k:kinds[i%kinds.length]})}}
/* Rabbit holes in pairs, far apart, on open ground you can reach without any power-up */
const PORTC=[BI,'#86689f','#2f8a86'];
function placeTunnels(){const{g,start,goal,cols}=S,d=reach(g,start,new Set),ok=[];S.ports=[];S.portOf={};
 d.forEach((v,i)=>{const c=at(i);if(v>=2&&!g[i]&&i!=id(goal)&&c.x>0&&!S.upsAt.some(u=>u.i==i)&&!(c.x==1&&c.y==start.y))ok.push(i)});
 for(let k=0;k<exOf()[2];k++){const a=any(ok);if(a==null)break;const far=ok.filter(b=>Math.abs(at(b).x-at(a).x)+Math.abs(at(b).y-at(a).y)>=Math.ceil(cols/2));if(!far.length)break;const b=any(far);
  S.ports.push([a,b]);S.portOf[a]=b;S.portOf[b]=a;for(const x of[a,b])ok.splice(ok.indexOf(x),1);
  for(let j=ok.length-1;j>=0;j--)if(nbrs(at(ok[j])).some(n=>id(n)==a||id(n)==b))ok.splice(j,1)}}
/* Sheep start on open ground away from the start */
function placeSheep(){const{g,start,goal}=S,d=reach(g,start,new Set(S.hard?S.walls:[])),ok=[];
 d.forEach((v,i)=>{if(v>=3&&!g[i]&&i!=id(goal)&&!S.upsAt.some(u=>u.i==i)&&!S.gemsAt.some(u=>u.i==i)&&S.portOf[i]==null)ok.push(i)});
 S.sheepAt=[];for(let k=0;k<exOf()[1]&&ok.length;k++)S.sheepAt.push(ok.splice(ri(ok.length),1)[0])}
/* Gems on reachable open squares that hold nothing else */
function placeGems(){const{g,start,goal}=S,n=S.size==SIZES[0]?3:5,ok=[],d=reach(g,start,new Set(S.hard?S.walls:[]));
 d.forEach((v,i)=>{if(v>=1&&!g[i]&&i!=id(goal)&&!S.upsAt.some(u=>u.i==i)&&S.portOf[i]==null)ok.push(i)});
 S.gemsAt=[];for(let k=0;k<n&&ok.length;k++)S.gemsAt.push({i:ok.splice(ri(ok.length),1)[0],c:any(GEMC)})}
function pushOk(to,b){if(!inside(b))return 0;const bi=id(b),bt=S.g[bi];
 if(!(bt==GRASS||bt==WATER||bt==PIT))return 0;if(bt==GRASS&&busyCell(bi))return 0;if(S.sheep.some(s=>s.i==bi))return 0;
 const g2=S.g.slice();g2[id(to)]=GRASS;g2[bi]=bt==GRASS?BOULDER:GRASS;
 const allow=new Set(S.hard?S.walls:[]);for(const t in FIX)if(S.inv.includes(FIX[t]))allow.add(+t);
 return reach(g2,to,allow)[id(S.goal)]>=0}

/* Every size, Easy and Hard, and seven levels, n maps of each, with all that's on them, and which boulders may be pushed */
export function maps(n){const out=[];for(let size=0;size<2;size++)for(let hard=0;hard<2;hard++)for(let level=1;level<8;level++)for(let k=0;k<n;k++){
 R=seeded(size*1000003+hard*500009+level*70001+k);const z=SIZES[size];S={size:z,cols:z.cols,rows:z.rows,level,hard:hard==1,inv:[],sheep:[]};
 S.C=Math.min(1600/(z.cols+1),900/(z.rows+1));S.ox=(1600-S.C*z.cols)/2;S.oy=(900-S.C*z.rows)/2;
 if(S.hard)Object.assign(S,genHard());else{Object.assign(S,gen());placeUps()}ri(1e9);placeTunnels();placeGems();placeSheep();
 const o=[size,hard,level,k,S.g,id(S.start),id(S.goal),S.goal.side,S.upsAt.map(u=>[u.i,u.k]),S.walls||[],S.ports,S.gemsAt.map(u=>[u.i,u.c]),S.sheepAt];
 S.g.forEach((t,i)=>{if(t==6)for(const c of nbrs(at(i)))for(const inv of[[],['bridge','key']]){S.inv=inv;o.push(!!pushOk(at(i),c))}});
 o.push(true);out.push(o)}
 return out}
