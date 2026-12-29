// Copies the Funny Monkey intro's drawings into art/intro/, as plain SVG files. The pictures in art/words and art/icons
// are originals: edit those directly. Run this again if shared/funny-monkey/intro.html changes:  node tools/art.mjs   (then tools/bake.sh)
import {readFileSync, writeFileSync} from 'node:fs';
import {dirname, join} from 'node:path';
import {fileURLToPath} from 'node:url';
const here = dirname(fileURLToPath(import.meta.url)), art = join(here, '../art');
const save = (f, s) => { s = s.replace(/<svg /, s.includes('xmlns=') ? '<svg ' : '<svg xmlns="http://www.w3.org/2000/svg" '); writeFileSync(join(art, f + '.svg'), s + '\n'); };

// The intro: every layer, and where it goes on the 960 x 540 stage (or, for the face, inside the round window)
const intro = readFileSync(join(here, '../../shared/funny-monkey/intro.html'), 'utf8').split('<style>')[0], place = [];
const win = intro.indexOf('id="fmWin"');
const box = s => ['left', 'top', 'width', 'height'].map(k => +(s.match(new RegExp('(?:^|[;"])' + k + ':([-\\d.]+)%')) || [0, 0])[1] / 100);
let n = 0;
for (const m of intro.matchAll(/<svg class="(\w+)"([^>]*)>[\s\S]*?<\/svg>/g)) {
	const name = m[1] + (['fmL', 'fmStar'].includes(m[1]) ? n++ : '');
	save('intro/' + name, m[0].replace(/ (class|style|data-o|aria-hidden)="[^"]*"/g, ''));
	place.push({name, face: /Head|Eyes|Lid|Wink|Brow|Spark/.test(m[1]), box: m[1] == 'fmBg' ? [0, 0, 1, 1] : box(m[2]), out: (m[2].match(/data-o="([^"]*)"/) || [0, ''])[1].split(' ').filter(Boolean).map(Number)});
}
writeFileSync(join(art, 'intro/layers.json'), JSON.stringify({window: box(intro.slice(win, win + 200)), layers: place}, null, 1) + '\n');
console.log(place.map(p => p.name).join(' '));
