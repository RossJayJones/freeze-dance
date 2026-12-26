// Redraw the TV banner and launcher icon: run `node art/make.mjs` from pirate-treasure/android (needs node, chromium, ImageMagick).
// Draws Pirate Treasure's banner (320x180) and icon (144x144) as SVG, using the game's own ship / palm / X art
// (copied from pirate-treasure/web/topdown.html), renders them with headless chromium at 4x and scales down.
// The lettering is Lilita One (Google Fonts, OFL), fetched on each run as shared/funny-monkey/make.py does.
import fs from 'fs'; import os from 'os'; import path from 'path'; import {execFileSync} from 'child_process';
const RES = path.join(path.dirname(new URL(import.meta.url).pathname), '../app/src/main/res');
const D = fs.mkdtempSync(path.join(os.tmpdir(), 'pt-art-')) + '/';
const FONT_URL = 'https://fonts.gstatic.com/s/lilitaone/v17/i7dPIFZ9Zz-WBtRtedDbUEY.ttf';
fs.writeFileSync(D + 'lilita.ttf', Buffer.from(await (await fetch(FONT_URL)).arrayBuffer()));
const f1 = n => (+n).toFixed(1);
const INK='#2b1d16',S3=`stroke="${INK}" stroke-width="3" stroke-linejoin="round"`;
const RED='#cf4a2f',CREAM='#fbf0d6',MUST='#e8b33a';
const SEA='#5a9da0',SEA2='#5fa3a5',FOAM='#e6f3f0',SHALLOW='#80b5ab';
const I=(tag,fill,w=3.4)=>`<g transform="translate(${(w*.3).toFixed(2)} ${(w*.45).toFixed(2)})"><${tag} fill="${INK}" stroke="${INK}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round"/></g><${tag} fill="${fill}" stroke="${INK}" stroke-width="1.2" stroke-linejoin="round"/>`;
const IS=(d,c,w=4)=>`<path d="${d}" transform="translate(${(w*.2+.6).toFixed(1)} ${(w*.3+.9).toFixed(1)})" fill="none" stroke="${INK}" stroke-width="${w+3}" stroke-linecap="round" stroke-linejoin="round"/><path d="${d}" fill="none" stroke="${INK}" stroke-width="${w+2}" stroke-linecap="round" stroke-linejoin="round"/><path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;

const leaf=(x,y,a,len,w,dr,lt)=>{const c=Math.cos(a),sn=Math.sin(a),tx=x+c*len,ty=y+sn*len*.55+dr,mx=x+c*len*.5,my=y+sn*len*.3-8,px_=-sn*w,py_=c*w*.6;
 return`<path d="M${f1(x)} ${f1(y)}Q${f1(mx+px_)} ${f1(my+py_-10)} ${f1(tx)} ${f1(ty)}Q${f1(mx-px_)} ${f1(my-py_)} ${f1(x)} ${f1(y)}Z" fill="${lt?'#668a63':'#557457'}" stroke="${INK}" stroke-width="2.5" stroke-linejoin="round"/><path d="M${f1(x)} ${f1(y)}Q${f1(mx)} ${f1(my-4)} ${f1(tx)} ${f1(ty)}" stroke="#3d5a48" stroke-width="2.5" fill="none"/>`};
const palm=(flip)=>{const k=flip?-1:1,tx=18*k,ty=-112;
 let s=`<ellipse cx="0" cy="2" rx="24" ry="8" fill="#c9ad68"/>`;
 s+=I(`path d="M-7 0C-4-40 ${2*k}-80 ${tx-5*k} ${ty}L${tx+5*k} ${ty+2}C${8*k}-78 6-40 8 0Z"`,'#8b5a36',3)+`<path d="M2 0C4-40 ${6*k}-78 ${tx+5*k} ${ty+2}" stroke="#74472a" stroke-width="5" fill="none"/>`;
 for(let n=1;n<6;n++){const y=-n*19,x=(1-Math.cos(n/6))*tx*1.1;s+=`<path d="M${f1(x-6)} ${y}q6 4 12 0" stroke="#6e4a2e" stroke-width="2.5" fill="none" stroke-linecap="round"/>`}
 [[-2.9,58,10,18],[-.25,58,10,18],[-1.6,46,9,-4],[-2.2,52,9,10],[-.9,52,9,8],[1.2,40,9,6],[2.0,40,9,6]].forEach(([a,l,w,d],i)=>s+=leaf(tx,ty,flip?Math.PI-a-Math.PI:a,l,w,d,i%2));
 s+=`<circle cx="${tx-7}" cy="${ty+7}" r="6" fill="#4a3226" stroke="${INK}" stroke-width="2"/><circle cx="${tx+6}" cy="${ty+8}" r="6" fill="#5a3a28" stroke="${INK}" stroke-width="2"/>`;
 return s};
const xmark=()=>{const L='M-26-26L26 26M26-26L-26 26';
 return `<path d="${L}" stroke="#c9ad68" stroke-width="22" stroke-linecap="round" transform="translate(2 4)"/><path d="${L}" stroke="${INK}" stroke-width="19" stroke-linecap="round"/><path d="${L}" stroke="${RED}" stroke-width="11" stroke-linecap="round"/>`};
const HULL='M0-96C26-80 40-46 40 0C40 40 34 68 26 84L-26 84C-34 68-40 40-40 0C-40-46-26-80 0-96Z';
const shipArt=()=>{let s='';
 s+=`<path d="${HULL}" fill="#2f6f70" opacity=".35" transform="translate(7 10)"/>`;
 s+=IS('M0-90L0-124','#74472a',4);
 s+=I(`path d="${HULL}"`,'#a83c26',5);
 s+=`<path d="${HULL}" fill="#cf4a2f" transform="scale(.92 .95)"/><path d="${HULL}" fill="none" stroke="${CREAM}" stroke-width="3" transform="scale(.86 .9)"/>`;
 s+=`<path d="${HULL}" fill="#dca277" stroke="${INK}" stroke-width="2" transform="translate(0 -2) scale(.76 .82)"/>`;
 s+=[-14,0,14].map(x=>`<path d="M${x} ${x?-50:-64}V64" stroke="#b9804f" stroke-width="2"/>`).join('');
 s+=I('rect x="-25" y="40" width="50" height="34" rx="4"','#2a6560',3.2)+`<rect x="-20" y="44" width="40" height="26" rx="3" fill="${MUST}" stroke="${INK}" stroke-width="2"/><path d="M-20 57H20" stroke="#c9902f" stroke-width="2.5"/>`;
 s+=I('circle cx="-20" cy="80" r="4.5"','#fbe3a0',2)+I('circle cx="20" cy="80" r="4.5"','#fbe3a0',2);
 s+=I('ellipse cx="0" cy="26" rx="15" ry="9"','#244a43',2.8)+`<path d="M-15 26h30" stroke="${CREAM}" stroke-width="3"/>`;
 s+=I('circle cx="0" cy="22" r="10"',RED,2.8)+I('path d="M4 30l6 10l-10-4Z"',RED,2)+`<circle cx="-3" cy="18" r="2.5" fill="#fbf0d6"/><circle cx="4" cy="21" r="2" fill="#fbf0d6"/>`;
 s+=I('circle cx="0" cy="-6" r="8"','#74472a',2.6);
 s+=I('path d="M-64-8Q-72-46-56-70Q0-90 56-70Q72-46 64-8Q0-24-64-8Z"',CREAM,3.4);
 s+=`<path d="M10-82Q56-76 60-56Q66-34 64-8Q40-14 18-16Q34-48 10-82Z" fill="#e8d9b8"/>`;
 s+=`<path d="M-64-8Q0-24 64-8" fill="none" stroke="${INK}" stroke-width="2"/>`;
 s+=`<path transform="translate(0 -46)" d="M0-17L5-6L17-5.5L7.5 2.7L10.8 15.3L0 8.1L-10.8 15.3L-7.5 2.7L-17-5.5L-5-6Z" fill="${RED}" ${S3}/>`;
 s+=IS('M-74-6L74-6','#74472a',5);
 s+=I('path d="M0-84L0-100L-22-94Z"',MUST,2.4);
 return s};
// the ship's wake: two foam trails fanning back from the stern, and a ring of ripples
const wake=()=>`<path d="M-30 70Q-70 150-110 230M30 70Q70 150 110 230" fill="none" stroke="${FOAM}" stroke-width="9" stroke-linecap="round" stroke-dasharray="30 18" opacity=".8"/>`;

// an island blob in the game's layers: shallow ring, dashed surf line, wet sand, sand, pale top
const island=(w,h)=>{const r=(i,f)=>`<rect x="${-w/2-i}" y="${-h/2-i}" width="${w+2*i}" height="${h+2*i}" rx="${Math.min(h/2+i,w/2+i)}" ${f}/>`;
 return `<g transform="translate(0 4)">${r(14,`fill="${SHALLOW}"`)}${r(8,`fill="none" stroke="${FOAM}" stroke-width="3" stroke-dasharray="14 10" opacity=".75"`)}</g>`
  +`<g transform="translate(0 6)">${r(0,`fill="#b8995a"`)}</g>${r(0,`fill="#e6d08f" stroke="${INK}" stroke-width="2.5"`)}`
  +`<rect x="${-w/2+14}" y="${-h/2+10}" width="${w-28}" height="${h-24}" rx="${(h-24)/2}" fill="#efdca4"/>`};

const sea=(W,H,T)=>{let s=`<rect width="${W}" height="${H}" fill="${SEA}"/>`;
 for(let i=0;i*T<W;i++)for(let j=0;j*T<H;j++)if((i+j)%2)s+=`<rect x="${i*T}" y="${j*T}" width="${T}" height="${T}" fill="${SEA2}"/>`;
 return s};
const waves=pts=>pts.map(([x,y,s])=>`<path transform="translate(${x} ${y}) scale(${s})" d="M-14 0q7-7 14 0t14 0" fill="none" stroke="${FOAM}" stroke-width="3" stroke-linecap="round" opacity=".7"/>`).join('');

const FONT=`<style>@font-face{font-family:L;src:url(${D}lilita.ttf)}text{font-family:L}</style>`;
// lettering like Helicopter Rescue's: cream, thick ink outline, a solid ink drop below
const word=(t,x,y,size,fill)=>{const a=`x="${x}" y="${y}" font-size="${size}" text-anchor="middle"`;
 return `<text ${a} transform="translate(1.5 3)" fill="${INK}" stroke="${INK}" stroke-width="${size*.2}" stroke-linejoin="round">${t}</text>`
  +`<text ${a} fill="${fill}" stroke="${INK}" stroke-width="${size*.2}" stroke-linejoin="round" paint-order="stroke">${t}</text>`};

// ---- banner: 320x180 ----
const banner=`<svg xmlns="http://www.w3.org/2000/svg" width="320" height="180" viewBox="0 0 320 180">${FONT}
 ${sea(320,180,45)}
 ${waves([[262,22,.7],[300,160,.8],[190,165,.7],[150,18,.6]])}
 <g transform="translate(60 66)">${island(80,34)}
  <g transform="translate(-18 6) scale(.36)">${palm(0)}</g>
  <g transform="translate(18 1) scale(.3)">${xmark()}</g></g>
 <g transform="translate(122 130) rotate(-42) scale(.4)">${wake()}${shipArt()}</g>
 ${word('Pirate',236,80,38,CREAM)}
 ${word('Treasure',236,124,38,MUST)}
</svg>`;

// ---- icon: 144x144 round badge like Helicopter Rescue's ----
const icon=`<svg xmlns="http://www.w3.org/2000/svg" width="144" height="144" viewBox="0 0 144 144">
 <defs><clipPath id="c"><circle cx="72" cy="72" r="64"/></clipPath></defs>
 <circle cx="73.5" cy="75" r="68" fill="${INK}"/>
 <circle cx="72" cy="72" r="68" fill="${INK}"/>
 <g clip-path="url(#c)">${sea(144,144,36)}
  ${waves([[110,120,.6],[30,110,.55],[118,64,.5]])}
  <g transform="translate(58 56)">${island(60,26)}
   <g transform="translate(-13 5) scale(.27)">${palm(0)}</g>
   <g transform="translate(13 1) scale(.24)">${xmark()}</g></g>
  <g transform="translate(90 96) rotate(-42) scale(.31)">${wake()}${shipArt()}</g>
 </g>
 <circle cx="72" cy="72" r="64" fill="none" stroke="${CREAM}" stroke-width="3" opacity=".9"/>
</svg>`;

const shoot=(svg,name,w,h,transparent,out)=>{const page=D+name+'.html';
 fs.writeFileSync(page,`<!DOCTYPE html><style>html,body{margin:0;background:transparent}svg{display:block}</style>${svg}`);
 const big=D+name+'@4x.png';
 const cmd=['--headless=new','--disable-gpu','--hide-scrollbars','--force-device-scale-factor=4',`--window-size=${w},${h}`,`--screenshot=${big}`,'--virtual-time-budget=2000','file://'+page];
 if(transparent)cmd.unshift('--default-background-color=00000000');
 execFileSync('chromium',cmd,{stdio:'ignore'});
 execFileSync('magick',[big,'-filter','Lanczos','-resize',`${w}x${h}`,...(transparent?[]:['-background',SEA,'-alpha','remove','-alpha','off']),out]);
};
shoot(banner,'banner',320,180,false,path.join(RES,'drawable-xhdpi/banner.png'));
shoot(icon,'ic_launcher',144,144,true,path.join(RES,'mipmap-xxhdpi/ic_launcher.png'));
fs.rmSync(D,{recursive:true});
console.log('ok');
