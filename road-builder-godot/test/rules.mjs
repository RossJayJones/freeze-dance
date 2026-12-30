// Test only: do scripts/board.gd and test/reference.mjs, which were written apart, make the same maps? Both are given the same
// random numbers, and everything on every map is compared, and which boulders may be pushed.
//   node test/rules.mjs [maps of each kind, 300]
import {execFileSync} from 'node:child_process';
import {dirname, join} from 'node:path';
import {fileURLToPath} from 'node:url';
import {maps} from './reference.mjs';
const root = join(dirname(fileURLToPath(import.meta.url)), '..'), n = +(process.argv[2] || 300);
const want = maps(n);
const godot = process.env.GODOT || join(process.env.HOME, '.local/opt/godot/Godot_v4.7.2-stable_linux.x86_64');
const lines = execFileSync(godot, ['--headless', '--path', root, '--script', 'res://test/rules.gd', '--', n], {maxBuffer: 1 << 29}).toString().split('\n');
const got = lines.filter(l => l.startsWith('R ')).map(l => JSON.parse(l.slice(2)));
let bad = 0;
for (let i = 0; i < Math.max(got.length, want.length); i++) if (JSON.stringify(got[i]) != JSON.stringify(want[i]) && bad++ < 4) console.log('DIFFERENT\n  want ', JSON.stringify(want[i]), '\n  godot', JSON.stringify(got[i]));
console.log(lines.filter(l => l.startsWith('N ')).join('\n').slice(2));
console.log(`${want.length} maps compared, ${bad} different, ${got.filter(g => g.at(-1) !== true).length} that can't be solved`);
process.exit(+(bad > 0));
