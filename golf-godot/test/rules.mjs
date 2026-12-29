// Test only: are the rules the same as the web game's? Compares every shot from every square of every hole, and the level
// checker's answers, with the functions in golf/web/index.html.   node test/rules.mjs
import {execFileSync} from 'node:child_process';
import fs from 'node:fs';
import {dirname, join} from 'node:path';
import {fileURLToPath} from 'node:url';
const here = dirname(fileURLToPath(import.meta.url)), root = join(here, '..');
const page = fs.readFileSync(join(root, '../golf/web/index.html'), 'utf8');
const code = page.slice(page.indexOf('const CLUBS='), page.indexOf('/* ==== Art ==== */'));
const {CLUBS, shot, parseLevels} = new Function(code + ';return{CLUBS,shot,parseLevels}')();
const want = [];
for (const f of ['../golf/web/levels.md', 'test/awkward.md']) {
	const L = parseLevels(fs.readFileSync(join(root, f), 'utf8'));
	want.push(['problems', L.problems]);
	for (const c of L.courses) for (const g of c.holes) {
		want.push([c.title, g.title, g.w, g.h, g.rows, g.S, g.H, g.par, g.min]);
		for (let y = 0; y < g.h; y++) for (let x = 0; x < g.w; x++) for (const d of ['up', 'down', 'left', 'right']) for (const k of ['putter', 'iron', 'driver', 'wedge'])
			for (let n = CLUBS[k].min; n <= CLUBS[k].max; n++) { const r = shot(g, [x, y], d, CLUBS[k], n); want.push([x, y, d, k, n, r.k, r.land, ...r.p, r.why, r.how]); }
	}
}
const godot = process.env.GODOT || join(process.env.HOME, '.local/opt/godot/Godot_v4.7.2-stable_linux.x86_64');
const got = execFileSync(godot, ['--headless', '--path', root, '--script', 'res://test/rules.gd'], {maxBuffer: 1 << 28}).toString().split('\n').filter(l => l.startsWith('R ')).map(l => JSON.parse(l.slice(2)));
let bad = 0;
for (let i = 0; i < Math.max(got.length, want.length); i++) if (JSON.stringify(got[i]) != JSON.stringify(want[i]) && bad++ < 8) console.log('DIFFERENT\n  web  ', JSON.stringify(want[i]), '\n  godot', JSON.stringify(got[i]));
console.log(`${want.length} compared, ${bad} different`);
process.exit(+(bad > 0));
