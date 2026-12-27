// Redraw the TV banner and launcher icon: run `node art/make.mjs` from golf/android (needs node, chromium, ImageMagick).
// Draws Counting golf's banner (320x180) and icon (144x144) as SVG, using the game's own course / flag / ball art
// (copied from golf/web/index.html), renders them with headless chromium at 4x and scales down, as Pirate Treasure does.
// The lettering is Lilita One (Google Fonts, OFL), fetched on each run as shared/funny-monkey/make.py does.
import fs from 'fs'; import os from 'os'; import path from 'path'; import {execFileSync} from 'child_process';
const RES = path.join(path.dirname(new URL(import.meta.url).pathname), '../app/src/main/res');
const D = fs.mkdtempSync(path.join(os.tmpdir(), 'golf-art-')) + '/';
const FONT_URL = 'https://fonts.gstatic.com/s/lilitaone/v17/i7dPIFZ9Zz-WBtRtedDbUEY.ttf';
fs.writeFileSync(D + 'lilita.ttf', Buffer.from(await (await fetch(FONT_URL)).arrayBuffer()));
const f1 = n => (+n).toFixed(1);
const INK='#2b1d16',CREAM='#fbf0d6',RED='#cf4a2f',MUST='#e8b33a';
const ROUGH='#76a04c',TUFT='#638d40',EDGE='#5a8a3e',MOW1='#8db957',MOW2='#9cc564',GREEN1='#a2cb6c',GREEN2='#b0d679';
const I=(tag,fill,w=3.4)=>`<g transform="translate(${(w*.3).toFixed(2)} ${(w*.45).toFixed(2)})"><${tag} fill="${INK}" stroke="${INK}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round"/></g><${tag} fill="${fill}" stroke="${INK}" stroke-width="1.2" stroke-linejoin="round"/>`;
const IS=(d,c,w=4)=>`<path d="${d}" transform="translate(${(w*.2+.6).toFixed(1)} ${(w*.3+.9).toFixed(1)})" fill="none" stroke="${INK}" stroke-width="${w+3}" stroke-linecap="round" stroke-linejoin="round"/><path d="${d}" fill="none" stroke="${INK}" stroke-width="${w+2}" stroke-linecap="round" stroke-linejoin="round"/><path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
let seed=7;const sr=()=>(seed=seed*16807%2147483647)/2147483647;
const scallop=(cx,cy,r,n=9,b=1.16,rot=0)=>{let d='';for(let i=0;i<n;i++){const a=k=>rot+(i+k)/n*2*Math.PI,P=(k,rr)=>`${f1(cx+Math.cos(a(k))*rr)} ${f1(cy+Math.sin(a(k))*rr)}`;
 if(!i)d+='M'+P(0,r);d+=`Q${P(.5,r*b)} ${P(1,r)}`}return d+'Z'};
const TREES=[['#4f8a4c','#6ea85f','#3d7040'],['#3f7a4a','#5d9a5a','#2f6038'],['#5d9248','#7fb262','#4a7a38']];
const tree=(cx,cy,r,k=0)=>{const[c1,c2,c3]=TREES[k%3],rot=k*1.3;
 return`<path d="${scallop(cx+r*.2,cy+r*.3,r,9,1.16,rot)}" fill="${INK}" opacity=".22"/>`+I(`path d="${scallop(cx,cy,r,9,1.16,rot)}"`,c1,3)
  +`<path d="${scallop(cx+r*.12,cy+r*.16,r*.62,7,1.18,rot)}" fill="${c3}" opacity=".55"/><path d="${scallop(cx-r*.24,cy-r*.26,r*.5,7,1.2,rot+1)}" fill="${c2}"/>`};

// the game's flag (pole foot at 0 0), cup and red ball
const flagG=()=>IS('M0 6V-150','#f3ede0',4)+I('path d="M2 -150Q30 -158 60 -144Q76 -136 96 -142L86 -116Q70 -110 54 -118Q30 -128 2 -112Z"',RED,3);
const cup=()=>`<ellipse cx="0" cy="4" rx="22" ry="17" fill="#e9e2c4" stroke="${INK}" stroke-width="2.5"/><ellipse cx="0" cy="6" rx="17" ry="12" fill="${INK}"/>`;
const ballArt=()=>`<ellipse cx="4" cy="14" rx="15" ry="7" fill="${INK}" opacity=".3"/>`+I('circle r="15"','#d9483b',3)+`<circle cx="-5" cy="-6" r="5" fill="#fff" opacity=".65"/><g fill="#8e2a22" opacity=".5"><circle cx="5" cy="2" r="1.8"/><circle cx="0" cy="8" r="1.8"/><circle cx="8" cy="-4" r="1.6"/><circle cx="-7" cy="5" r="1.6"/><circle cx="2" cy="-9" r="1.5"/></g>`;
// a numbered counting square, as the trail draws it
const tile=(n,end)=>`<rect x="-42" y="-42" width="84" height="84" rx="20" fill="${end?CREAM:MUST}" stroke="${INK}" stroke-width="5"/><text x="0" y="20" font-size="56" text-anchor="middle" fill="${INK}">${n}</text>`;

// mown course: rough, a darker edge, one stripe shade per column, faint grid lines
const course=(W,H,x0,y0,cols,rows,T)=>{let s=`<rect width="${W}" height="${H}" fill="${ROUGH}"/>`;
 for(let i=0;i<W*H/900;i++){const x=f1(sr()*W),y=f1(sr()*H);s+=`<path d="M${x} ${y}l2 -6l2 6" stroke="${TUFT}" stroke-width="1.6" fill="none" stroke-linecap="round"/>`}
 s+=`<rect x="${x0-4}" y="${y0-4}" width="${cols*T+8}" height="${rows*T+8}" rx="8" fill="${EDGE}"/>`;
 for(let c=0;c<cols;c++)s+=`<rect x="${x0+c*T}" y="${y0}" width="${T}" height="${rows*T}" fill="${c%2?MOW1:MOW2}"/>`;
 return s};
const grid=(x0,y0,cols,rows,T)=>{let gl='';for(let c=1;c<cols;c++)gl+=`M${x0+c*T} ${y0}v${rows*T}`;for(let r=1;r<rows;r++)gl+=`M${x0} ${y0+r*T}h${cols*T}`;
 return`<path d="${gl}" stroke="${INK}" stroke-width="1.4" opacity=".16"/>`};
const green=(cx,cy,r)=>`<circle cx="${cx}" cy="${cy}" r="${r}" fill="${GREEN1}"/><circle cx="${cx}" cy="${cy}" r="${r*.87}" fill="${GREEN2}"/>`;

const FONT=`<style>@font-face{font-family:L;src:url(${D}lilita.ttf)}text{font-family:L}</style>`;
// lettering like Helicopter Rescue's: cream, thick ink outline, a solid ink drop below
const word=(t,x,y,size,fill)=>{const a=`x="${x}" y="${y}" font-size="${size}" text-anchor="middle"`;
 return `<text ${a} transform="translate(1.5 3)" fill="${INK}" stroke="${INK}" stroke-width="${size*.2}" stroke-linejoin="round">${t}</text>`
  +`<text ${a} fill="${fill}" stroke="${INK}" stroke-width="${size*.2}" stroke-linejoin="round" paint-order="stroke">${t}</text>`};

// ---- banner: 320x180. The course on the left: ball, three counted squares, the green and flag; the name on the right ----
const BT=34;
const banner=`<svg xmlns="http://www.w3.org/2000/svg" width="320" height="180" viewBox="0 0 320 180">${FONT}
 ${course(320,180,-6,-6,5,6,BT)}
 ${green(113,113,40)}
 ${grid(-6,-6,5,6,BT)}
 ${[[45,'1'],[79,'2']].map(([x,n])=>`<g transform="translate(${x} 113) scale(.36)">${tile(n)}</g>`).join('')}
 <g transform="translate(113 113) scale(.62)">${cup()}</g>
 <g transform="translate(113 117) scale(.55)">${flagG()}</g>
 ${tree(-4,24,22,0)}${tree(300,-6,22,1)}${tree(322,178,24,2)}
 <g transform="translate(11 113) scale(.62)">${ballArt()}</g>
 ${word('Counting',245,80,34,CREAM)}
 ${word('golf',245,124,44,MUST)}
</svg>`;

// ---- icon: 144x144 round badge like Helicopter Rescue's and Pirate Treasure's ----
const IT=36;seed=11;
const icon=`<svg xmlns="http://www.w3.org/2000/svg" width="144" height="144" viewBox="0 0 144 144">
 <defs><clipPath id="c"><circle cx="72" cy="72" r="64"/></clipPath></defs>
 <circle cx="73.5" cy="75" r="68" fill="${INK}"/>
 <circle cx="72" cy="72" r="68" fill="${INK}"/>
 <g clip-path="url(#c)">${course(144,144,0,0,4,4,IT)}
  ${green(70,98,44)}
  ${grid(0,0,4,4,IT)}
  <g transform="translate(66 100) scale(.7)">${cup()}</g>
  <g transform="translate(66 104) scale(.52)">${flagG()}</g>
  <g transform="translate(108 100) scale(.85)">${ballArt()}</g>
 </g>
 <circle cx="72" cy="72" r="64" fill="none" stroke="${CREAM}" stroke-width="3" opacity=".9"/>
</svg>`;

const shoot=(svg,name,w,h,transparent,out)=>{const page=D+name+'.html';
 fs.writeFileSync(page,`<!DOCTYPE html><style>html,body{margin:0;background:transparent}svg{display:block}</style>${svg}`);
 const big=D+name+'@4x.png';
 const cmd=['--headless=new','--disable-gpu','--hide-scrollbars','--force-device-scale-factor=4',`--window-size=${w},${h}`,`--screenshot=${big}`,'--virtual-time-budget=2000','file://'+page];
 if(transparent)cmd.unshift('--default-background-color=00000000');
 execFileSync('chromium',cmd,{stdio:'ignore'});
 execFileSync('magick',[big,'-filter','Lanczos','-resize',`${w}x${h}`,...(transparent?[]:['-background',ROUGH,'-alpha','remove','-alpha','off']),out]);
};
shoot(banner,'banner',320,180,false,path.join(RES,'drawable-xhdpi/banner.png'));
shoot(icon,'ic_launcher',144,144,true,path.join(RES,'mipmap-xxhdpi/ic_launcher.png'));
fs.rmSync(D,{recursive:true});
console.log('ok');
