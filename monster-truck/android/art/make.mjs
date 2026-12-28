// Redraw the TV banner and launcher icon: run `node art/make.mjs` from monster-truck/android (needs node, chromium, ImageMagick).
// The truck comes from the drawing code in ../web/index.html itself, so it always matches the game.
// Draws the banner (320x180) and icon (144x144) as SVG, renders them with headless chromium at 4x and scales down.
import fs from 'fs'; import os from 'os'; import path from 'path'; import {execFileSync} from 'child_process'; import {fileURLToPath, pathToFileURL} from 'url';
const HERE = path.dirname(fileURLToPath(import.meta.url)), RES = path.join(HERE, '../app/src/main/res'), WEB = path.join(HERE, '../../web');
const D = fs.mkdtempSync(path.join(os.tmpdir(), 'truck-art-')) + '/';

// The page's art code runs from the "Ink" heading to the "Sound" heading; it needs only these few helpers and colours
const page = fs.readFileSync(path.join(WEB, 'index.html'), 'utf8');
const from = page.indexOf('/* ---- Ink,'), to = page.indexOf('/* ==== Sound');
const colours = page.match(/^const INK=.*$/m)?.[0];
if (from < 0 || to < from || !colours) throw Error('The art code in web/index.html has moved: update make.mjs');
const {INK, CREAM, RED, MUST, truckUnder, truckBody} = new Function(`
 const R=Math.random,f1=v=>+(+v).toFixed(1),clamp=(v,a,b)=>Math.max(a,Math.min(b,v)),any=a=>a[R()*a.length|0];
 ${colours}\n${page.slice(from, to)}
 return {INK,CREAM,RED,MUST,truckUnder,truckBody}`)();

const FONT = `<style>@font-face{font-family:L;src:url(${pathToFileURL(path.join(WEB, 'fonts/LilitaOne-Regular.woff2'))})}text{font-family:L}</style>`;
// lettering like the game's title: thick ink outline, a solid ink drop below
const word = (t, x, y, size, fill) => { const a = `x="${x}" y="${y}" font-size="${size}" text-anchor="middle"`;
  return `<text ${a} transform="translate(1.5 3)" fill="${INK}" stroke="${INK}" stroke-width="${size*.2}" stroke-linejoin="round">${t}</text>`
    + `<text ${a} fill="${fill}" stroke="${INK}" stroke-width="${size*.2}" stroke-linejoin="round" paint-order="stroke">${t}</text>`; };
const truck = (yaw, x, y, s, tilt = 0) => `<g transform="translate(${x} ${y}) scale(${s}) rotate(${tilt})">${truckUnder(yaw, 0)}${truckBody(yaw)}</g>`;
// the arena: dark stands, the red and cream barrier, then the dirt
const arena = (W, H, top, bw, bh) => { let s = `<rect width="${W}" height="${H}" fill="#24393b"/><rect y="${top*.45}" width="${W}" height="${top*.1}" fill="#3d5a59"/><rect y="${top*.55}" width="${W}" height="${top*.45}" fill="#2c4748"/>`;
  s += `<rect y="${top+bh}" width="${W}" height="${H}" fill="#c1905c"/><path d="M0 ${top+bh}H${W}V${top+bh+9}Q${W*.5} ${top+bh+5} 0 ${top+bh+11}Z" fill="#96683f"/>`;
  for (let i = 0; i*bw < W; i++) s += `<rect x="${i*bw}" y="${top}" width="${bw}" height="${bh}" fill="${i%2 ? '#e9d9b2' : RED}" stroke="${INK}" stroke-width="1.4"/>`;
  return s + `<rect y="${top-4}" width="${W}" height="5" fill="#e6d3a8" stroke="${INK}" stroke-width="1.4"/><path d="M0 ${top+bh}H${W}" stroke="${INK}" stroke-width="2.4"/>`; };
const shadow = (x, y, rx, ry) => `<ellipse cx="${x}" cy="${y}" rx="${rx}" ry="${ry}" fill="${INK}" opacity=".28"/>`;

// ---- banner: the truck on the left; the name on the right ----
const banner = `<svg xmlns="http://www.w3.org/2000/svg" width="320" height="180" viewBox="0 0 320 180">${FONT}
 ${arena(320, 180, 38, 32, 19)}
 <path d="M150 180C190 150 250 168 320 146V180Z" fill="#ad7c4b"/>
 ${shadow(84, 142, 78, 24)}${truck(.42, 82, 126, .74)}
 ${word('Monster', 239, 92, 38, CREAM)}${word('Truck', 239, 138, 46, MUST)}
</svg>`;
// ---- icon: a round badge like the other games' ----
const icon = `<svg xmlns="http://www.w3.org/2000/svg" width="144" height="144" viewBox="0 0 144 144">
 <defs><clipPath id="c"><circle cx="72" cy="72" r="64"/></clipPath></defs>
 <circle cx="73.5" cy="75" r="68" fill="${INK}"/><circle cx="72" cy="72" r="68" fill="${INK}"/>
 <g clip-path="url(#c)">${arena(144, 144, 34, 24, 17)}${shadow(74, 104, 56, 18)}</g>
 <circle cx="72" cy="72" r="64" fill="none" stroke="${CREAM}" stroke-width="3" opacity=".9"/>
 ${truck(.6, 71, 93, .56)}
</svg>`;

const shoot = (svg, name, w, h, clear, out) => { const file = D + name + '.html', big = D + name + '.png';
  fs.writeFileSync(file, `<!DOCTYPE html><style>html,body{margin:0;background:transparent}svg{display:block}</style>${svg}`);
  const cmd = ['--headless=new', '--disable-gpu', '--hide-scrollbars', '--allow-file-access-from-files', '--force-device-scale-factor=4', `--window-size=${w},${h}`, `--screenshot=${big}`, '--virtual-time-budget=2000', 'file://' + file];
  if (clear) cmd.unshift('--default-background-color=00000000');
  execFileSync('chromium', cmd, {stdio: 'ignore'});
  execFileSync('magick', [big, '-filter', 'Lanczos', '-resize', `${w}x${h}`, ...(clear ? [] : ['-alpha', 'off']), out]); };
shoot(banner, 'banner', 320, 180, false, path.join(RES, 'drawable-xhdpi/banner.png'));
shoot(icon, 'ic_launcher', 144, 144, true, path.join(RES, 'mipmap-xxhdpi/ic_launcher.png'));
fs.rmSync(D, {recursive: true});
