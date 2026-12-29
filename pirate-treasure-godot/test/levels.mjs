// Test only: does the game read levels.md, lay out the seas and split up the words just as the web version does? Compares
// them over the real file and many damaged and made-up ones.   node test/levels.mjs [how many]
import {execFileSync} from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import {dirname, join} from 'node:path';
import {fileURLToPath} from 'node:url';
const here = dirname(fileURLToPath(import.meta.url)), root = join(here, '..'), web = join(root, '../pirate-treasure/web');
const page = fs.readFileSync(join(web, 'index.html'), 'utf8');
const cut = (a, b) => { const i = page.indexOf(a), j = page.indexOf(b, i); if (i < 0 || j < 0) throw Error('the page has changed: ' + a); return page.slice(i, j); };
const code = `const Shanty={TUNES:[{name:'Jolly Parrot'},{name:'Sleepy Lagoon'},{name:'Treasure Hop'}]},SQ=50,T=Math.round(SQ/.6),SLOT=80;`
	+ cut('const COLS=', 'START0=').replace(/SC=[^;]*;.*$/s, 'SC=T/128;') + 'const START0=[0,Math.floor((ROWS-1)/2)],px=gx=>OX+gx*T,key=(i,j)=>i+","+j;'
	+ cut('const trayLeft=', 'const slotXY') + cut('const PAIRS=', 'const scrollEl') + cut('const ANIMALS=', '/* ==== The cloud over')
	+ `const WHOLE={x:'ex'};const wordsOf=(text,SPECIAL)=>(text.trim().match(/[^.!]+[.!]*/g)||[text]).map(sent=>sent.trim().split(/\\s+/).map(raw=>{const m=raw.match(/^(.*?)([.!]*)$/),word=m[1],low=word.toLowerCase(),kind=SPECIAL.has(low)?'special':WHOLE[low]?'whole':/^[a-z]+$/i.test(word)?'sound':'whole';return[word,m[2],low,kind,kind=='sound'?groups(word):[word]]}));return{parseLevels,wordsOf}`;
const {parseLevels, wordsOf} = new Function(code)();
let x = 12345; const R = () => (x = x * 16807 % 2147483647) / 2147483647, pick = a => a[Math.floor(R() * a.length)];
const real = fs.readFileSync(join(web, 'levels.md'), 'utf8'), texts = [real, '', '# nothing', real.replace(/\n/g, '\r\n'), '\ufeff' + real];
const A = ['pig', 'dog', 'cat', 'hen', 'frog', 'crab'], P = ['tub', 'mud', 'hut', 'rock', 'sand', 'palm'], PR = {tub: 'in', mud: 'in', hut: 'on', rock: 'on', sand: 'on'};
const isle = () => { const a = pick(A), p = pick(P); let s = pick([a, p, a + ' ' + (PR[p] || 'on') + ' ' + p, a + ' ' + PR.tub + ' ' + p]); if (R() < .25) s = 'big ' + s; if (R() < .03) s = pick(['the pig', 'X', 'hill', 'cow', 'pig on hill', 'pig palm', 'big', 'PIG in TUB', 'pig-tub', '']); return s; };
const voyage = n => {
	const isl = Array.from({length: 1 + Math.floor(R() * (R() < .1 ? 9 : 7))}, isle), c = [];
	for (let k = 0; k < (R() < .06 ? 6 : Math.floor(R() * 5)); k++) c.push(`- The ${pick(['pot', 'cup', 'bag', 'box', 'big mud'])} is ${pick(['on', 'in', 'not in'])} the ${pick([...A, ...P])}${pick(['.', '!', '. It is big.', '', '?', '.It'])} ${pick(['→', '->', '=>', '⇒', '→', '→', ':'])} ${pick([...isl, ...isl, pick(A), 'x'])}`);
	c.push(`- The box is on the hill! → ${R() < .95 ? 'X' : pick(isl)}`);
	return `${pick(['##', '##', '###'])} Voyage${pick([':', ' -', '', ' –'])} ${pick(['Trip ' + n, 'Trip ' + Math.floor(R() * 1e6), 'Übung ' + n + ' 🏴‍☠️', '**Bold ' + n + '**', ''])}\n${R() < .3 ? 'Tune: ' + pick(['Jolly Parrot', 'treasurehop', '2', '9', 'Bagpipes', '3 ']) + '\n' : ''}${R() < .5 ? 'Hazards: ' + pick(['none', 'shark', 'shark, shark, shark, croc, kraken', 'croc,kraken', 'whale, croc', 'shark, shark, shark, shark', 'sharks, crocodile', '', 'kraken, kraken']) + '\n' : ''}Islands: ${isl.join(pick([', ', ',', '; ']))}\n${c.join('\n')}\n`;
};
const junk = ['## Sea: Bay', '## Sea:', '## Sea: A very long name for a sea', '## Sea: bay', '## Seaside', 'Sea: Wrong', 'hello', '<!-- a\nb -->', '#', '# title', '* The pot is on the pig. → pig', '1. The pot. → pig', '##Voyage: x', '\u00a0', '## Notes', '\t- The box is on the hill! →X', 'Island: pig', '**Hazards:** croc', '## Words', '+ The 2 pigs. -> pig', 'a very long line that goes on and on and on, for more than sixty letters in all, see', '- The box is on the hill! → X → X', '- → X', '## Sea: Open sea'];
const N = +process.argv[2] || 400;
for (let n = 0; n < N; n++) {
	if (n % 2) { const l = real.split('\n'); for (let k = 0; k < 1 + R() * 5; k++) { const i = Math.floor(R() * l.length); const w = R(); if (w < .3) l.splice(i, 1); else if (w < .6) l.splice(i, 0, pick(junk)); else if (w < .8) l[i] = l[i].slice(0, Math.floor(R() * l[i].length)); else l[i] = l[i].replace(pick([/the/, /[.!]/, /→/, / /, /pig/, /cat/g]), pick(['', '?', ' ', 'dog', '->', '\u2003', "'"])); } texts.push(l.join('\n')); }
	else texts.push((R() < .9 ? real.slice(0, real.indexOf('## Sea: Pig')) : '## Words\nthe, is\n') + Array.from({length: 1 + Math.floor(R() * 5)}, (_, k) => (R() < .3 ? pick(junk) + '\n' : '') + voyage(k)).join('\n'));
}
const pair = p => p && [...p];
const show = P => P && [P.voyages.map(v => [v.title, v.n, v.sea, v.tune ?? -1, v.haz, v.islands.map(i => [i.label, i.say, !!i.x, !!i.big]), v.clues.map(c => [c.text, c.to, c.item, c.last]),
	[v.L.isl.map(i => [i.label, i.place || '', !!i.cloud, i.t]), v.L.shoal, v.L.sharks, pair(v.L.croc), pair(v.L.kraken)]]), P.problems, P.special.sort(), P.words.sort(), P.total, P.seas.map(s => [s.name, s.ks])];
const lines = ['The pot is on the duck. It fell!', 'X', 'The hogs will buzz off.', 'Shh! 2 ships ring.', 'No stop', ' A.  B! ', '...', 'The smell is 12.'];
const dir = fs.mkdtempSync(join(process.env.XDG_CACHE_HOME || join(os.homedir(), '.cache'), 'pt-levels-'));
fs.writeFileSync(join(dir, 'in.json'), JSON.stringify({texts, lines}));
const godot = process.env.GODOT || join(os.homedir(), '.local/opt/godot/Godot_v4.7.2-stable_linux.x86_64');
try { execFileSync(godot, ['--headless', '--path', root, '--script', 'res://test/levels.gd', '--', dir], {maxBuffer: 1 << 28, stdio: ['ignore', 'pipe', 'pipe']}); } catch (e) { console.log(String(e.stdout) + String(e.stderr)); }
const got = JSON.parse(fs.readFileSync(join(dir, 'out.json'), 'utf8'));
let bad = 0, voyages = 0, problems = 0;
const canon = v => JSON.stringify(v, (k, y) => typeof y == 'number' ? Math.round(y * 1e6) / 1e6 : y);
texts.forEach((t, i) => { const w = show(parseLevels(t)); if (w) { voyages += w[0].length; problems += w[1].length; }
	if (canon(w) != canon(got.levels[i]) && bad++ < 4) { console.log('DIFFERENT, text', i); (w || [0]).forEach((p, k) => { const a = canon(p), b = canon(got.levels[i]?.[k]); if (a != b) { let c = 0; while (a[c] == b?.[c]) c++; console.log(' part', k, '\n  web  ', a.slice(Math.max(0, c - 150), c + 150), '\n  godot', b?.slice(Math.max(0, c - 150), c + 150)); } }); } });
lines.forEach((l, i) => { if (canon(wordsOf(l, new Set(['the', 'is', 'was', 'has', 'and', 'are']))) != canon(got.words[i])) { bad++; console.log('WORDS DIFFER', l, canon(wordsOf(l, new Set(['the', 'is']))), canon(got.words[i])); } });
fs.rmSync(dir, {recursive: true, force: true});
console.log(`${texts.length} files (${voyages} voyages laid out, ${problems} problems told) and ${lines.length} clues compared, ${bad} different`);
process.exit(+(bad > 0));
