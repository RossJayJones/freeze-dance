#!/usr/bin/env python3
"""Draw the Funny Monkey badge and write everything made from it.

Writes, next to this file:
  logo.svg                                  the whole splash, 960x540, lettering as outlines
  intro.html                                the page intro snippet that sync.py pastes into each game
  android-res/drawable-nodpi/fm_splash_bg.png     the splash background, 1920x1080
  android-res/drawable-nodpi/fm_splash_badge.png  the badge, 960x960, transparent

Only needed when the art changes. Needs fontTools (pip install fonttools) and Chromium,
and fetches the Lilita One font (SIL Open Font License) from Google Fonts.
Then run sync.py to put the new intro into the games.
"""
import math, os, subprocess, sys, tempfile, urllib.request

from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.boundsPen import BoundsPen
from fontTools.misc.transform import Transform

HERE = os.path.dirname(os.path.abspath(__file__))
FONT_URL = "https://fonts.gstatic.com/s/lilitaone/v17/i7dPIFZ9Zz-WBtRtedDbUEY.ttf"

INK, BROWN, PEACH = "#1c1b3a", "#a0602e", "#fcd5a5"
OUT = f'stroke="{INK}" stroke-linejoin="round" stroke-linecap="round"'
CX, CY = 480, 270              # badge centre on the 960x540 stage
FACE = (480, 280, .92)         # face centre and scale
WIN = 139                      # radius of the window the face peeps through
BADGE_BOX = (240, 30, 480, 480)


def face():
    """Monkey face centred on 0,0, head radius 100."""
    return f'''<g {OUT} stroke-width="7" fill="{BROWN}"><circle cx="-104" cy="6" r="42"/><circle cx="104" cy="6" r="42"/></g>
<g fill="{PEACH}"><circle cx="-106" cy="8" r="23"/><circle cx="106" cy="8" r="23"/></g>
<path d="M-6 -98Q-14 -132 12 -134Q30 -134 26 -116Q22 -104 10 -110" fill="none" {OUT} stroke-width="16"/>
<path d="M-6 -98Q-14 -132 12 -134Q30 -134 26 -116Q22 -104 10 -110" fill="none" stroke="{BROWN}" stroke-width="7" stroke-linecap="round"/>
<circle r="100" fill="{BROWN}" {OUT} stroke-width="7"/>
<g {OUT} stroke-width="12"><circle cx="-34" cy="-16" r="44"/><circle cx="34" cy="-16" r="44"/><ellipse cy="42" rx="74" ry="50"/></g>
<g fill="{PEACH}"><circle cx="-34" cy="-16" r="44"/><circle cx="34" cy="-16" r="44"/><ellipse cy="42" rx="74" ry="50"/></g>
<g fill="#ff8f9e" opacity=".75"><ellipse cx="-58" cy="36" rx="15" ry="10"/><ellipse cx="58" cy="36" rx="15" ry="10"/></g>
<g fill="#fff" {OUT} stroke-width="5"><ellipse cx="-31" cy="-18" rx="20" ry="25"/><ellipse cx="31" cy="-18" rx="20" ry="25"/></g>
<g fill="{INK}"><circle cx="-27" cy="-13" r="12"/><circle cx="27" cy="-13" r="12"/><ellipse cx="-8" cy="20" rx="4" ry="3"/><ellipse cx="8" cy="20" rx="4" ry="3"/></g>
<g fill="#fff"><circle cx="-31" cy="-18" r="4.5"/><circle cx="23" cy="-18" r="4.5"/></g>
<path d="M-50 -54Q-34 -66 -16 -56M16 -56Q34 -66 50 -54" fill="none" {OUT} stroke-width="5"/>
<clipPath id="fmMouth"><path d="M-40 34Q0 104 40 34Z"/></clipPath>
<path d="M-40 34Q0 104 40 34Z" fill="#7a1f2b"/>
<g clip-path="url(#fmMouth)"><path d="M-38 34Q0 46 38 34V30H-38Z" fill="#fff"/><ellipse cy="70" rx="22" ry="14" fill="#ff7a8a"/></g>
<path d="M-40 34Q0 104 40 34Z" fill="none" {OUT} stroke-width="5"/>'''


def rays(n, r, op):
    d = []
    for i in range(n):
        a0 = 2 * math.pi * i / n
        a1 = a0 + math.pi / n
        d.append(f'M{CX} {CY}L{CX + r*math.cos(a0):.0f} {CY + r*math.sin(a0):.0f}L{CX + r*math.cos(a1):.0f} {CY + r*math.sin(a1):.0f}Z')
    return f'<path d="{"".join(d)}" fill="#fff" opacity="{op}"/>'


BG = f'''<defs><radialGradient id="fmBg" cx=".5" cy=".5" r=".7"><stop offset="0" stop-color="#3a3f9a"/><stop offset="1" stop-color="#141640"/></radialGradient></defs>
<rect width="960" height="540" fill="url(#fmBg)"/>{rays(20, 700, .06)}
<g fill="#ffd92e"><circle cx="830" cy="130" r="7"/><circle cx="120" cy="400" r="6"/><circle cx="200" cy="470" r="4"/><circle cx="760" cy="60" r="4"/></g>'''

STARS = [  # big stars that twinkle: (box x, y, size, path)
    (115, 130, 72, "M150 140l9 19 21 3-15 15 4 21-19-10-19 10 4-21-15-15 21-3z"),
    (790, 372, 60, "M820 380l7 15 16 2-12 11 3 16-14-8-14 8 3-16-12-11 16-2z"),
]

RING = f'''<circle cx="{CX}" cy="{CY}" r="238" fill="{INK}"/><circle cx="{CX}" cy="{CY}" r="230" fill="#ff8a00"/>
<circle cx="{CX}" cy="{CY}" r="214" fill="#ffd92e" {OUT} stroke-width="6"/>
<circle cx="{CX}" cy="{CY}" r="142" fill="#4fb3f6" {OUT} stroke-width="7"/>
<g fill="#ff5a7a" {OUT} stroke-width="4"><circle cx="301" cy="270" r="12"/><circle cx="659" cy="270" r="12"/></g>'''


def letters(font):
    """Each letter as its own outlined path, set round the ring like text on a circle."""
    gs, cmap, hmtx = font.getGlyphSet(), font.getBestCmap(), font["hmtx"]
    size, spacing = 64, 4
    sc = size / 1000
    out = []
    for word, r, top in (("FUNNY", 162, True), ("MONKEY", 196, False)):
        names = [cmap[ord(c)] for c in word]
        advs = [hmtx[n][0] * sc for n in names]
        total = sum(advs) + spacing * (len(word) - 1)
        s = math.pi * r / 2 - total / 2         # arc length from the left end of a half circle
        for n, adv in zip(names, advs):
            mid = s + adv / 2
            th = math.pi + mid / r if top else math.pi - mid / r
            x, y = CX + r * math.cos(th), CY + r * math.sin(th)
            rot = th + math.pi / 2 if top else th - math.pi / 2
            t = Transform().translate(x, y).rotate(rot).translate(-adv / 2, 0).scale(sc, -sc)
            sp, bp = SVGPathPen(gs), BoundsPen(gs)
            gs[n].draw(TransformPen(sp, t))
            gs[n].draw(TransformPen(bp, t))
            x0, y0, x1, y1 = bp.bounds
            p = 8
            # outward direction, for the hop
            ox, oy = math.cos(th), math.sin(th)
            out.append(dict(d=sp.getCommands(), box=(x0 - p, y0 - p, x1 - x0 + 2 * p, y1 - y0 + 2 * p), out=(ox, oy)))
            s += adv + spacing
    return out


LETTER_STYLE = f'fill="#fff" stroke="{INK}" stroke-width="12" stroke-linejoin="round" paint-order="stroke"'
FACE_G = f'<g transform="translate({FACE[0]} {FACE[1]}) scale({FACE[2]})">{face()}</g>'


def logo_svg(ls, box="0 0 960 540", bg=True, badge=True, w=960, h=540):
    parts = []
    if bg:
        parts.append(BG)
        parts += [f'<path d="{s[3]}" fill="#ffd92e" opacity=".9"/>' for s in STARS]
    if badge:
        parts += [RING, FACE_G]
        parts += [f'<path d="{l["d"]}" {LETTER_STYLE}/>' for l in ls]
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="{box}">'
            + "\n".join(parts) + "</svg>\n")


def pct(x, y, w, h):
    return f"left:{x/9.6:.3f}%;top:{y/5.4:.3f}%;width:{w/9.6:.3f}%;height:{h/5.4:.3f}%"


def intro(ls):
    """The page snippet: the badge split into small layers that move with transforms only."""
    vb = lambda x, y, w, h: f'viewBox="{x:.1f} {y:.1f} {w:.1f} {h:.1f}"'
    stars = "".join(
        f'<svg class="fmStar" style="{pct(x, y, s, s)}" {vb(x, y, s, s)}><path d="{d}" fill="#ffd92e" opacity=".9"/></svg>'
        for x, y, s, d in STARS)
    lets = "".join(
        f'<svg class="fmL" data-o="{l["out"][0]:.3f} {l["out"][1]:.3f}" style="{pct(*l["box"])}" {vb(*l["box"])}><path d="{l["d"]}" {LETTER_STYLE}/></svg>'
        for l in ls)
    w = (FACE[0] - WIN, CY - WIN, 2 * WIN, 2 * WIN)
    fo = f'{(FACE[0]-w[0])/w[2]*100:.1f}% {(FACE[1]-w[1])/w[3]*100:.1f}%'
    return f'''<!-- funny-monkey:begin (made by shared/funny-monkey: edit there, then run sync.py) -->
<div id="fmIntro" aria-label="Funny Monkey">
<svg class="fmBg" viewBox="0 0 960 540" preserveAspectRatio="none" aria-hidden="true">{BG}</svg>
<div id="fmStage">{stars}<div id="fmBadge">
<svg class="fmP" style="{pct(*BADGE_BOX)}" {vb(*BADGE_BOX)}>{RING}</svg>
<div id="fmWin" style="{pct(*w)}"><div id="fmPop"><svg id="fmFace" style="transform-origin:{fo}" {vb(*w)}>{FACE_G}</svg></div></div>
{lets}</div></div></div>
<style>
#fmIntro{{position:fixed;inset:0;overflow:hidden;z-index:2147483000;background:#141640}}
#fmIntro svg{{display:block;overflow:hidden}}
#fmIntro .fmBg{{position:absolute;left:0;top:0;width:100%;height:100%}}
#fmStage{{position:absolute;inset:0;margin:auto;width:min(100vw,177.78vh);height:min(100vh,56.25vw)}}
#fmBadge{{position:absolute;inset:0}}
#fmStage .fmP,#fmStage .fmL,#fmStage .fmStar,#fmWin{{position:absolute}}
#fmWin{{border-radius:50%;overflow:hidden}}
#fmPop,#fmFace{{width:100%;height:100%}}
</style>
<script>
/* Funny Monkey intro: about 2.5 s, skipped with OK or Back. Moves only with transforms and opacity.
   Games wait for it with FM.after(fn); while FM.showing, it keeps keys and the Back hook to itself. */
(()=>{{
const HOOK='fdBack',box=document.getElementById('fmIntro'),$=s=>box.querySelector(s),q=[],anims=[];
let game,ended=0;
const FM=window.FM={{showing:true,after:f=>FM.showing?q.push(f):f(),skip}};
/* The app calls the Back hook: while the intro shows, Back skips it instead of leaving */
Object.defineProperty(window,HOOK,{{configurable:true,get:()=>()=>FM.showing?(skip(),true):game?game():false,set:f=>game=f}});
function done(){{if(!FM.showing)return;FM.showing=false;box.remove();q.splice(0).forEach(f=>{{try{{f()}}catch(e){{console.error(e)}}}})}}
function skip(){{if(ended)return;ended=1;anims.forEach(a=>a.cancel());box.style.pointerEvents='none';
 box.animate([{{opacity:1}},{{opacity:0}}],{{duration:200,fill:'forwards'}}).onfinish=done}}
/* Swallow every key while it shows. OK and Back skip; a key still held afterwards doesn't reach the game. */
const held=new Set(),SKIP=['Enter',' ','Escape','Backspace','GoBack'];
addEventListener('keydown',e=>{{
 if(FM.showing){{e.preventDefault();e.stopImmediatePropagation();held.add(e.key);if(SKIP.includes(e.key))skip();return}}
 if(held.has(e.key)&&e.repeat){{e.preventDefault();e.stopImmediatePropagation()}}else held.delete(e.key)}},true);
addEventListener('keyup',e=>{{if(FM.showing||held.delete(e.key)){{e.preventDefault();e.stopImmediatePropagation()}}}},true);
box.addEventListener('pointerdown',e=>{{e.preventDefault();e.stopPropagation();skip()}});
box.addEventListener('click',e=>e.stopPropagation());
const A=(el,k,o)=>anims.push(el.animate(k,{{fill:'both',...o}}));
function begin(){{
 if(matchMedia('(prefers-reduced-motion: reduce)').matches)return setTimeout(skip,1500);
 const k=$('#fmStage').clientWidth/960,E='cubic-bezier(.3,1.5,.5,1)';
 /* Peek-a-boo: the monkey ducks out of sight and pops back up */
 A($('#fmPop'),[{{transform:'none'}},{{transform:'translateY(108%)',offset:.35}},{{transform:'translateY(108%)',offset:.55}},{{transform:'translateY(-8%)',offset:.85}},{{transform:'none'}}],{{delay:300,duration:850,easing:'ease-in-out'}});
 /* then giggles */
 A($('#fmFace'),[{{transform:'none'}},{{transform:'rotate(-11deg)'}},{{transform:'rotate(10deg)'}},{{transform:'rotate(-6deg)'}},{{transform:'rotate(3deg)'}},{{transform:'none'}}],{{delay:1150,duration:650,easing:'ease-in-out'}});
 /* The letters hop outwards one after another */
 box.querySelectorAll('.fmL').forEach((l,i)=>{{const[x,y]=l.dataset.o.split(' ').map(v=>v*24*k);
  A(l,[{{transform:'none'}},{{transform:`translate(${{x}}px,${{y}}px) scale(1.15)`}},{{transform:'none'}}],{{delay:950+i*60,duration:380,easing:'ease-out'}})}});
 box.querySelectorAll('.fmStar').forEach((s,i)=>A(s,[{{transform:'none'}},{{transform:'scale(1.35) rotate(20deg)'}},{{transform:'none'}}],{{delay:i*400,duration:800,iterations:3,easing:'ease-in-out'}}));
 /* A happy bounce of the whole badge, then fade to the game */
 A($('#fmBadge'),[{{transform:'none'}},{{transform:'scale(1.07)'}},{{transform:'none'}}],{{delay:1800,duration:320,easing:E}});
 const f=box.animate([{{opacity:1}},{{opacity:0}}],{{delay:2150,duration:350,fill:'both'}});anims.push(f);
 f.onfinish=()=>{{if(!ended){{ended=1;done()}}}}}}
/* Once the first frame is drawn, tell the app it can swap its native splash for the page */
requestAnimationFrame(()=>requestAnimationFrame(()=>{{try{{window.AndroidTV?.ready?.()}}catch{{}}if(!ended)begin()}}));
}})();
</script>
<!-- funny-monkey:end -->
'''


def shoot(svg, png, w, h, transparent):
    with tempfile.TemporaryDirectory() as d:
        page = os.path.join(d, "p.html")
        with open(page, "w") as f:
            f.write(f'<!DOCTYPE html><style>html,body{{margin:0;background:transparent}}svg{{display:block}}</style>{svg}')
        cmd = ["chromium", "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=2",
               f"--window-size={w},{h}", f"--screenshot={png}", "file://" + page]
        if transparent:
            cmd.insert(2, "--default-background-color=00000000")
        subprocess.run(cmd, check=True, capture_output=True)


def main():
    tmp = tempfile.mkdtemp()
    ttf = os.path.join(tmp, "lilita.ttf")
    urllib.request.urlretrieve(FONT_URL, ttf)
    ls = letters(TTFont(ttf))
    with open(os.path.join(HERE, "logo.svg"), "w") as f:
        f.write(logo_svg(ls))
    with open(os.path.join(HERE, "intro.html"), "w") as f:
        f.write(intro(ls))
    res = os.path.join(HERE, "android-res", "drawable-nodpi")
    os.makedirs(res, exist_ok=True)
    shoot(logo_svg(ls, badge=False), os.path.join(res, "fm_splash_bg.png"), 960, 540, False)
    bx = " ".join(map(str, BADGE_BOX))
    shoot(logo_svg(ls, box=bx, bg=False, w=480, h=480), os.path.join(res, "fm_splash_badge.png"), 480, 480, True)
    print("Wrote logo.svg, intro.html and the splash PNGs. Now run sync.py.")


if __name__ == "__main__":
    sys.exit(main())
