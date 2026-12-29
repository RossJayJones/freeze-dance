// Test only: are the maps the same as the web version's? Both are given the same random numbers, the web page's own functions
// are cut out of it and run, and everything on every map is compared, and which boulders may be pushed.
//   node test/rules.mjs [maps of each kind, 300]
import {execFileSync} from 'node:child_process';
import {readFileSync, existsSync} from 'node:fs';
import {dirname, join} from 'node:path';
import {fileURLToPath} from 'node:url';
const root = join(dirname(fileURLToPath(import.meta.url)), '..'), n = +(process.argv[2] || 300);
const web = [process.env.WEB, join(root, '../road-builder/web/index.html')].find(f => f && existsSync(f));
if (!web) { console.log('the web version is gone; it is in git history as road-builder/web/index.html. Give a copy as WEB=<file>'); process.exit(1); }
const page = readFileSync(web, 'utf8');
const cut = (a, b) => { const i = page.indexOf(a), j = page.indexOf(b, i); if (i < 0 || j < 0) throw 'not in the page: ' + a; return page.slice(i, j); };
const src = `let R;const ri=n=>R()*n|0,any=a=>a[ri(a.length)],GEMC=[0,1,2,3,4],BI='',FIX={1:'hammer',2:'bridge',3:'dirt',7:'key'},busyCell=i=>i==id(S.goal);
${cut('const seeded=', '/* ---- Scenery')}${cut('const SIZES=', '/* ---- Drawing ---- */')}${cut('function placeUps', 'function spawnGems')}${cut('function pushOk', 'function pushBoulder')}
const out=[];for(let size=0;size<2;size++)for(let hard=0;hard<2;hard++)for(let level=1;level<8;level++)for(let k=0;k<n;k++){
 R=seeded(size*1000003+hard*500009+level*70001+k);const z=SIZES[size];S={size:z,cols:z.cols,rows:z.rows,level,hard:hard==1,inv:[],sheep:[]};
 S.C=Math.min(1600/(z.cols+1),900/(z.rows+1));S.ox=(1600-S.C*z.cols)/2;S.oy=(900-S.C*z.rows)/2;
 if(S.hard)Object.assign(S,genHard());else{Object.assign(S,gen());placeUps()}ri(1e9);placeTunnels();placeGems();placeSheep();
 const o=[size,hard,level,k,S.g,id(S.start),id(S.goal),S.goal.side,S.upsAt.map(u=>[u.i,u.k]),S.walls||[],S.ports,S.gemsAt.map(u=>[u.i,u.c]),S.sheepAt];
 S.g.forEach((t,i)=>{if(t==6)for(const c of nbrs(at(i)))for(const inv of[[],['bridge','key']]){S.inv=inv;o.push(!!pushOk(at(i),c))}});
 o.push(true);out.push(o)}
return out`;
const want = new Function('n', src)(n);
const godot = process.env.GODOT || join(process.env.HOME, '.local/opt/godot/Godot_v4.7.2-stable_linux.x86_64');
const lines = execFileSync(godot, ['--headless', '--path', root, '--script', 'res://test/rules.gd', '--', n], {maxBuffer: 1 << 29}).toString().split('\n');
const got = lines.filter(l => l.startsWith('R ')).map(l => JSON.parse(l.slice(2)));
let bad = 0;
for (let i = 0; i < Math.max(got.length, want.length); i++) if (JSON.stringify(got[i]) != JSON.stringify(want[i]) && bad++ < 4) console.log('DIFFERENT\n  want ', JSON.stringify(want[i]), '\n  godot', JSON.stringify(got[i]));
console.log(lines.filter(l => l.startsWith('N ')).join('\n').slice(2));
console.log(`${want.length} maps compared, ${bad} different, ${got.filter(g => g.at(-1) !== true).length} that can't be solved`);
process.exit(+(bad > 0));
