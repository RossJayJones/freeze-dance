// Test only: the rules of a shot and the reader of levels.md, exactly as they were in the first Counting golf, a web page
// (golf/web/index.html, last changed in commit 9ff122f). They were written apart from scripts/levels.gd, so rules.mjs can
// check one against the other, on any levels. If a rule is changed on purpose, change it in both.
const CLUBS={putter:{k:'putter',n:'Putter',min:1,max:3,roll:1},iron:{k:'iron',n:'Iron',min:3,max:6},driver:{k:'driver',n:'Driver',min:6,max:10},wedge:{k:'wedge',n:'Sand wedge',min:1,max:3}};
const BAG=[CLUBS.putter,CLUBS.iron,CLUBS.driver];
const DIRS={up:[0,-1],down:[0,1],left:[-1,0],right:[1,0]};

/* ==== Holes: the rules of a shot, shared by the game and the checker ==== */
const cellAt=(g,[x,y])=>x<0||y<0||x>=g.w||y>=g.h?null:g.rows[y][x];
const same=(a,b)=>a[0]==b[0]&&a[1]==b[1];
const clubsAt=(g,p)=>cellAt(g,p)==':'?[CLUBS.wedge]:BAG;
/* Where a shot ends. k is how many squares the ball travels (and is counted); land is where it stops.
   Rolling: stops on reaching sand, in the square before a tree or the edge, and sinks in water.
   Flying: only the landing square matters. If it would leave the course it hits the hedge at the edge;
   if it lands on a tree it drops back to the square before. */
function shot(g,[x,y],d,club,n){const[dx,dy]=DIRS[d],at=i=>[x+dx*i,y+dy*i],c=i=>cellAt(g,at(i));let k,land,why='';
 if(club.roll){k=0;for(let i=1;i<=n;i++){const t=c(i);if(t==null||t=='^'){why=t?'tree':'edge';break}k=i;if(t=='~'||t==':')break}land=k}
 else{k=n;for(let i=1;i<=n;i++)if(c(i)==null){k=i;why='edge';break}
  land=why?k-1:k;if(!why&&c(land)=='^')why='tree';while(land>0&&c(land)=='^')land--}
 const t=c(land),p=at(land);
 return{k,land,p,why,how:t=='~'?'water':same(p,g.H)?'hole':t==':'?'sand':'grass'}}
/* Fewest shots to finish, by trying every club, direction and number */
function solve(g){const key=p=>p[0]+','+p[1],seen=new Set([key(g.S)]);let front=[g.S];
 for(let depth=1;depth<=8&&front.length;depth++){const nx=[];
  for(const p of front)for(const cl of clubsAt(g,p))for(const d in DIRS)for(let n=cl.min;n<=cl.max;n++){const r=shot(g,p,d,cl,n);if(r.how=='hole')return depth;
   if(r.how!='water'&&!seen.has(key(r.p))){seen.add(key(r.p));nx.push(r.p)}}
  front=nx}
 return 0}

/* ==== levels.md: plain text, checked before use ==== */
function parseLevels(text){const courses=[],problems=[];let c=null,h=null;
 const endHole=()=>{if(!h)return;const H=h;h=null;const where=`"${H.title}" (line ${H.line})`;
  if(!H.rows.length){problems.push(`${where} has no map.`);return}
  const w=Math.max(...H.rows.map(r=>r.length)),rows=H.rows.map(r=>r.padEnd(w,'.'));
  if(w>30||rows.length>20){problems.push(`${where} is too big: at most 30 across and 20 down.`);return}
  const find=ch=>{const at=[];rows.forEach((r,y)=>[...r].forEach((v,x)=>v==ch&&at.push([x,y])));return at};
  const S=find('S'),Hh=find('H');
  if(S.length!=1||Hh.length!=1){problems.push(`${where} needs exactly one S and one H.`);return}
  const g={title:H.title,w,h:rows.length,rows:rows.map(r=>r.replace(/[SH]/g,'.')),S:S[0],H:Hh[0],par:H.par};
  if(Math.abs(g.S[0]-g.H[0])>10||Math.abs(g.S[1]-g.H[1])>10)problems.push(`${where}: the tee is more than 10 squares from the hole, so a count could pass 10.`);
  g.min=solve(g);if(!g.min){problems.push(`${where} can't be finished, so it's left out.`);return}
  if(!g.par){g.par=g.min+1;problems.push(`${where} has no "Par:", so it's ${g.par}.`)}
  else if(g.par<g.min){problems.push(`${where}: par ${g.par} is less than the ${g.min} shots it needs, so it's ${g.min}.`);g.par=g.min}
  c.holes.push(g)};
 text.split(/\r?\n/).forEach((raw,li)=>{const line=raw.trim();let m;
  if(m=line.match(/^##\s*Course:\s*(.+)$/i)){endHole();c={title:m[1].trim().slice(0,40),holes:[]};courses.push(c);return}
  if(m=line.match(/^(?:#+\s*)?Hole:\s*(.+)$/i)){endHole();if(!c){problems.push(`Line ${li+1}: a hole before any "## Course:".`);return}h={title:m[1].trim().slice(0,40),rows:[],par:0,line:li+1};return}
  if(!h)return;
  if(m=line.match(/^Par:\s*(\d+)\s*$/i)){h.par=Math.min(9,Math.max(1,+m[1]));return}
  if(/^[.^:~SH]{2,}$/.test(line)){h.rows.push(line);return}
  if(line&&!line.startsWith('#'))problems.push(`Line ${li+1}: "${line.slice(0,30)}" isn't a map row (use only . S H ^ : ~).`)});
 endHole();
 const ok=courses.filter(c=>{if(!c.holes.length){problems.push(`Course "${c.title}" has no holes that can be played.`);return false}
  if(c.holes.length<3)problems.push(`Course "${c.title}" has ${c.holes.length} hole(s); a round is 3.`);return true});
 return{courses:ok,problems}}
export{CLUBS,shot,parseLevels};
