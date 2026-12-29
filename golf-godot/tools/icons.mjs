// Draws the flat pictures in art/flat/ (the hint icons, and the sheet of numbers that lies on the squares) with headless
// chromium, in the game's own font. Run it again after changing them:  node tools/icons.mjs   (then tools/bake.sh)
import {spawn} from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import {dirname, join} from 'node:path';
import {fileURLToPath} from 'node:url';
const here = dirname(fileURLToPath(import.meta.url)), out = join(here, '../art/flat');
fs.mkdirSync(out, {recursive: true});
const INK = '#2b1d16', CREAM = '#fbf0d6', RED = '#cf4a2f', MUST = '#e8b33a', TEAL = '#2f7470', EW = '#fffaf0';
// The same ink as the web game's icons: a heavier dark copy behind, then the colour
const I = (tag, fill, w = 3.4) => `<g transform="translate(${w * .3} ${w * .45})"><${tag} fill="${INK}" stroke="${INK}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round"/></g><${tag} fill="${fill}" stroke="${INK}" stroke-width="1.2" stroke-linejoin="round"/>`;
const IS = (d, c, w = 4) => `<path d="${d}" transform="translate(${w * .2 + .6} ${w * .3 + .9})" fill="none" stroke="${INK}" stroke-width="${w + 3}" stroke-linecap="round" stroke-linejoin="round"/><path d="${d}" fill="none" stroke="${INK}" stroke-width="${w + 2}" stroke-linecap="round" stroke-linejoin="round"/><path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
const T = (x, y, s, t, c) => `<text x="${x}" y="${y}" font-size="${s}" text-anchor="middle" fill="${c}">${t}</text>`;
const flag = c => IS('M8 42V4', '#8b5a36', 3) + I('path d="M10 4H34V17H10Z"', c, 2.4);
const pics = {
	pad: ['0 0 150 150', I('rect x="10" y="10" width="130" height="130" rx="34"', '#4a3a34', 4) + ['M75 18l20 26H55Z', 'M75 132l20-26H55Z', 'M18 75l26-20v40Z', 'M132 75l-26-20v40Z'].map(d => I(`path d="${d}"`, CREAM, 2.6)).join('') + I('rect x="60" y="60" width="30" height="30" rx="7"', '#6b5a55', 2.4)],
	eye: ['0 0 120 110', I('path d="M10 55Q60 0 110 55Q60 110 10 55Z"', EW, 4) + I('circle cx="60" cy="55" r="22"', TEAL, 3) + `<circle cx="60" cy="55" r="10" fill="${INK}"/><circle cx="53" cy="48" r="5" fill="#fff"/>`],
	ok: ['0 0 80 80', I('rect x="8" y="8" width="64" height="64" rx="18"', RED, 4) + T(40, 52, 32, 'OK', CREAM)],
	tile: ['0 0 80 80', I('rect x="8" y="8" width="64" height="64" rx="8"', MUST, 4) + T(40, 58, 50, '3', INK)],
	flag: ['0 0 40 44', flag(RED)], flag_done: ['0 0 40 44', flag(MUST)], flag_off: ['0 0 40 44', `<g opacity=".38">${flag('#8a7466')}</g>`],
	slot: ['-20 -20 40 40', `<rect x="-12" y="-12" width="24" height="24" rx="6" fill="#2b1d1611" stroke="#2b1d1677" stroke-width="3" stroke-dasharray="6 4.4"/>`],
	star_off: ['-34 -34 68 68', `<path d="M0-30L8.8-11.2L29.5-9.3L13.9 4.3L18.5 24.3L0 13.8L-18.5 24.3L-13.9 4.3L-29.5-9.3L-8.8-11.2Z" fill="none" stroke="${INK}" stroke-width="4" stroke-dasharray="6 5" opacity=".55"/>`],
	play: ['0 0 100 100', I('path d="M30 16L84 50L30 84Z"', RED, 4)],
	roll: ['0 0 110 34', `<path d="M6 28H104" stroke="#2b1d1666" stroke-width="4" stroke-linecap="round"/><rect x="8" y="11" width="16" height="16" rx="4" fill="#fff" stroke="${INK}" stroke-width="3"/><path d="M34 19H90M80 11l10 8-10 8" stroke="${INK}" stroke-width="4" fill="none" stroke-linecap="round" stroke-linejoin="round"/>`],
	fly: ['0 0 110 34', `<path d="M6 30H104" stroke="#2b1d1666" stroke-width="4" stroke-linecap="round"/><rect x="7" y="14" width="15" height="15" rx="4" fill="#fff" stroke="${INK}" stroke-width="3"/><path d="M24 18Q55 -8 92 22" stroke="${INK}" stroke-width="4" fill="none" stroke-linecap="round" stroke-dasharray="2 8"/><path d="M84 14l9 9-12 3" stroke="${INK}" stroke-width="4" fill="none" stroke-linecap="round" stroke-linejoin="round"/>`],
};
// The sheet of prints that lie on the ground: 16 places, four to a row. 0 to 10 are numbers. They're drawn taller than
// usual, because the camera looks at them at a slant.
let sheet = '';
const at = i => `translate(${(i % 4) * 100 + 50} ${Math.floor(i / 4) * 100 + 50})`;
for (let i = 0; i <= 10; i++) sheet += `<g transform="${at(i)} scale(${i == 10 ? .96 : 1.05} 1.17)"><text x="${i == 10 ? -1 : 0}" y="27" font-size="78" text-anchor="middle" fill="#fff">${i}</text></g>`;
sheet += `<g transform="${at(11)}"><rect x="-41" y="-41" width="82" height="82" rx="8" fill="#ffffff2e" stroke="#fff" stroke-width="5.5" stroke-dasharray="13.5 8.9"/></g>`;
sheet += `<g transform="${at(12)}"><circle r="40" fill="none" stroke="#fff" stroke-width="8" stroke-dasharray="17 14.4"/></g>`;
sheet += `<g transform="${at(13)}"><circle r="44" fill="url(#g)"/></g>`;
sheet += `<g transform="${at(14)}"><circle r="40" fill="none" stroke="#fff" stroke-width="7"/></g>`;
sheet += `<g transform="${at(15)}"><path d="M-22 -34H22V-22H34V22H22V34H-22V22H-34V-22H-22Z" fill="#fff"/></g>`;
const dir = fs.mkdtempSync(join(os.tmpdir(), 'golf3d-icons-'));
const css = `<style>@font-face{font-family:L;src:url(data:font/woff2;base64,${fs.readFileSync(join(here, '../fonts/LilitaOne-Regular.woff2')).toString('base64')})}body{margin:0}text{font-family:L}</style>`;
const port = 9871, chrome = spawn('chromium', ['--headless=new', '--mute-audio', `--remote-debugging-port=${port}`, `--user-data-dir=${dir}`, 'about:blank'], {stdio: 'ignore'});
const rest = ms => new Promise(r => setTimeout(r, ms));
let page;
for (let i = 0; i < 40 && !page; i++) { await rest(250); page = await fetch(`http://127.0.0.1:${port}/json`).then(r => r.json()).then(l => l.find(x => x.type == 'page')).catch(() => 0); }
const ws = new WebSocket(page.webSocketDebuggerUrl), wait = {}; let n = 0;
await new Promise(r => ws.onopen = r);
ws.onmessage = e => { const m = JSON.parse(e.data); wait[m.id]?.(m.result); };
const cmd = (method, params = {}) => new Promise(r => { wait[++n] = r; ws.send(JSON.stringify({id: n, method, params})); });
await cmd('Emulation.setDefaultBackgroundColorOverride', {color: {r: 0, g: 0, b: 0, a: 0}});
const draw = async (name, vb, body, wide) => {
	const [, , w, h] = vb.split(' ').map(Number), high = Math.round(wide * h / w);
	await cmd('Emulation.setDeviceMetricsOverride', {width: wide, height: high, deviceScaleFactor: 1, mobile: false});
	const f = join(dir, name + '.html');
	fs.writeFileSync(f, `<!DOCTYPE html>${css}<svg style="display:block" width="${wide}" height="${high}" viewBox="${vb}"><defs><radialGradient id="g"><stop offset="0" stop-color="#fff"/><stop offset=".5" stop-color="#fff" stop-opacity=".8"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient></defs>${body}</svg>`);
	await cmd('Page.navigate', {url: 'file://' + f}); await rest(250);
	await cmd('Runtime.evaluate', {expression: 'document.fonts.load("40px L").then(()=>document.fonts.ready).then(()=>1)', awaitPromise: true}); await rest(120);
	fs.writeFileSync(join(out, name + '.png'), Buffer.from((await cmd('Page.captureScreenshot', {format: 'png'})).data, 'base64'));
};
for (const [k, [vb, body]] of Object.entries(pics)) await draw(k, vb, body, 200);
await draw('prints', '0 0 400 400', sheet, 1024);
chrome.kill(); await rest(500); fs.rmSync(dir, {recursive: true, force: true});
console.log(Object.keys(pics).join(' '), 'prints'); process.exit();
