#!/usr/bin/env python3
"""Draw the Funny Monkey badge and write everything made from it.

Writes, next to this file:
  logo.svg                                  the whole splash, 960x540, lettering as outlines
  intro.html                                the page intro snippet that sync.py pastes into each game
  android-res/drawable/fm_splash.xml        the native splash: base colour, background, badge
  android-res/drawable-nodpi/fm_splash_bg.png     the splash background, 1920x1080
  android-res/drawable-nodpi/fm_splash_badge.png  the badge, 960x960, transparent

Only needed when the art changes. Needs fontTools (pip install fonttools) and Chromium,
and fetches the Lilita One font (SIL Open Font License) from Google Fonts.
Then put the new art into the games: see "Changing the art" in README.md.

The look matches the games' classic cartoon style (see helicopter-rescue): a warm, muted palette,
flat painted planes behind, and inked shapes in front. Each inked shape is drawn twice, a heavier
ink copy nudged down and right, then the colour on top with a hairline, so the outline runs thin
at the top-left and thick at the bottom-right.
"""
import math, os, subprocess, sys, tempfile, urllib.request

from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.boundsPen import BoundsPen
from fontTools.misc.transform import Transform

HERE = os.path.dirname(os.path.abspath(__file__))
FONT_URL = "https://fonts.gstatic.com/s/lilitaone/v17/i7dPIFZ9Zz-WBtRtedDbUEY.ttf"

# The games' classic palette
INK, CREAM, RED, MUST, TEAL, DK, EW = "#2b1d16", "#fbf0d6", "#cf4a2f", "#e8b33a", "#2f7470", "#3b2723", "#fffaf0"
FUR, FURD, SKIN, EAR = "#8b5a36", "#74472a", "#efcf9f", "#dca277"
MOUTH, TONGUE, BLUSH = "#6b231b", "#e0706a", "#e0603e"
SKY = ["#1f4a50", "#29595c", "#346866", "#467872", "#668b7e", "#b39a6a"]   # dusk, top to horizon
WINSKY, WINRAY, WINSHADE, WINHILL = "#6c9fa3", "#7aabab", "#55878c", "#93b49c"

CX, CY = 480, 270              # badge centre on the 960x540 stage
FACE = (480, 284, .93)         # face centre and scale: face units are drawn round 0,0, head about 100 across
WIN = 139                      # radius of the window the face peeps through
WINBOX = (CX - WIN, CY - WIN, 2 * WIN, 2 * WIN)
BADGE_BOX = (240, 30, 480, 480)


def I(tag, fill, w=3.4, hair=None):
    """An inked shape: a heavier ink copy nudged down-right, then the colour with a hairline."""
    hair = hair or max(1.2, w * .3)
    return (f'<g transform="translate({w*.3:.2f} {w*.45:.2f})"><{tag} fill="{INK}" stroke="{INK}" stroke-width="{w}" '
            f'stroke-linejoin="round" stroke-linecap="round"/></g>'
            f'<{tag} fill="{fill}" stroke="{INK}" stroke-width="{hair:g}" stroke-linejoin="round"/>')


def brush(x1, y1, x2, y2, b, t, c=INK):
    """A tapered brush mark from left to right, bulging up by b, t thick in the middle."""
    mx, my, dx, dy = (x1 + x2) / 2, (y1 + y2) / 2, x2 - x1, y2 - y1
    l = math.hypot(dx, dy) or 1
    nx, ny = dy / l, -dx / l
    p = lambda k: f"{mx + nx*k:.1f} {my + ny*k:.1f}"
    return f'<path d="M{x1} {y1}Q{p(b + t)} {x2} {y2}Q{p(b)} {x1} {y1}Z" fill="{c}"/>'


def twinkle(x, y, r, c=CREAM, op=1):
    """A four-point twinkle, as in the games' night skies."""
    k = .3 * r
    d = (f"M{x} {y-2*r}Q{x+k} {y-k} {x+2*r} {y}Q{x+k} {y+k} {x} {y+2*r}"
         f"Q{x-k} {y+k} {x-2*r} {y}Q{x-k} {y-k} {x} {y-2*r}Z")
    return f'<path d="{d}" fill="{c}"' + (f' opacity="{op}"' if op != 1 else "") + "/>"


# ---- The monkey, in face units: lean, cheeky, with a lopsided grin and one brow up ----

HEAD = "M0 -98C56 -98 86 -62 84 -16C82 30 50 90 0 90C-50 90-82 30-84 -16C-86 -62-56 -98 0 -98Z"
MASK = ("M0 -52C12 -80 62 -82 65 -36C67 -12 60 2 57 14C70 38 52 80 0 82"
        "C-52 80-70 38-57 14C-60 2-67 -12-65 -36C-62 -82-12 -80 0 -52Z")
EYE = (27, -20, 19, 25)        # right eye: x, y, rx, ry
MOUTH_D = "M-42 34Q-4 48 46 26Q42 76 4 77Q-34 76-42 34Z"


def face_base():
    ex, ey, rx, ry = EYE
    ear = lambda s: (I(f'ellipse cx="{s*88}" cy="-4" rx="28" ry="32" transform="rotate({s*14} {s*88} -4)"', FUR, 7, 2)
                     + f'<ellipse cx="{s*86}" cy="-2" rx="15" ry="20" fill="{EAR}" transform="rotate({s*14} {s*86} -2)"/>'
                     + f'<path d="M{s*80} -14Q{s*90} -4 {s*82} 10" fill="none" stroke="{FURD}" stroke-width="4" stroke-linecap="round"/>')
    tuft = "M-20 -92C-28 -112-18 -128-6 -132C-12 -120-8 -110 0 -104C2 -122 16 -134 32 -128C20 -120 18 -108 20 -92Z"
    return (ear(-1) + ear(1) + I(f'path d="{tuft}"', FUR, 7, 2) + I(f'path d="{HEAD}"', FUR, 8, 2.2)
            # a flat darker plane down the shaded side of the head
            + f'<path d="M50 -82C82 -60 92 -6 74 40C64 66 46 82 24 88C56 62 74 14 66 -34C63 -54 58 -70 50 -82Z" fill="{FURD}"/>'
            + f'<path d="M-46 -76Q-34 -86-18 -88" fill="none" stroke="#a9744a" stroke-width="5" stroke-linecap="round"/>'
            + I(f'path d="{MASK}"', SKIN, 5, 1.6)
            + f'<g fill="{BLUSH}" opacity=".35"><ellipse cx="-50" cy="34" rx="12" ry="7.5"/><ellipse cx="52" cy="30" rx="12" ry="7.5"/></g>'
            + I(f'ellipse cx="{-ex}" cy="{ey}" rx="{rx}" ry="{ry}"', EW, 4.4, 1.6)
            + I(f'ellipse cx="{ex}" cy="{ey}" rx="{rx}" ry="{ry}"', EW, 4.4, 1.6)
            # snout and nostrils
            + brush(-16, 10, 16, 10, 5, 2.6, DK)
            + f'<g fill="{INK}"><ellipse cx="-7" cy="17" rx="4" ry="3" transform="rotate(-20 -7 17)"/><ellipse cx="7" cy="17" rx="4" ry="3" transform="rotate(20 7 17)"/></g>'
            # the cheeky grin: wider and higher on one side, teeth on top, a tongue below
            + I(f'path d="{MOUTH_D}"', MOUTH, 5, 1.8)
            + f'<clipPath id="fmMouth"><path d="{MOUTH_D}"/></clipPath>'
            + f'<g clip-path="url(#fmMouth)"><path d="M-46 28L50 18V32Q-4 54-46 42Z" fill="{EW}"/>'
            + f'<ellipse cx="10" cy="72" rx="20" ry="10" fill="{TONGUE}"/></g>'
            + f'<path d="{MOUTH_D}" fill="none" stroke="{INK}" stroke-width="2.4" stroke-linejoin="round"/>'
            + f'<path d="M-50 28Q-49 36-42 40M42 17Q52 18 55 27" fill="none" stroke="{INK}" stroke-width="3.4" stroke-linecap="round"/>')


def pupils():
    ex, ey, rx, ry = EYE
    o = ""
    for x in (-ex + 4, ex + 4):
        o += (f'<ellipse cx="{x}" cy="{ey + 4}" rx="9.5" ry="13" fill="{INK}"/>'
              f'<circle cx="{x - 2.5}" cy="{ey - 2}" r="3.6" fill="#fff"/>')
    return o


BROW_L = brush(-48, -53, -14, -50, 1, 14, DK)      # the sly one, low and level
BROW_R = brush(14, -56, 49, -60, 9, 14, DK)       # the cheeky one, raised high


def lid():
    """A heavy upper lid on the left eye, for a sly, cheeky look."""
    ex, ey, rx, ry = EYE
    return (f'<clipPath id="fmLid"><ellipse cx="{-ex}" cy="{ey}" rx="{rx - .6}" ry="{ry - .6}"/></clipPath>'
            f'<path clip-path="url(#fmLid)" d="M{-ex-22} {ey-28}H{-ex+22}V{ey-12}Q{-ex} {ey-8} {-ex-22} {ey-11}Z" fill="{SKIN}"/>'
            + brush(-ex - 18, ey - 10.5, -ex + 18, ey - 11.5, 2.5, 4.5))


def wink():
    """The left eye shut in a wink: a patch of face over the open eye, a happy arc, two lashes."""
    ex, ey, rx, ry = EYE
    return (f'<ellipse cx="{-ex + 1}" cy="{ey + 1.5}" rx="{rx + 4.5}" ry="{ry + 5}" fill="{SKIN}"/>'
            + brush(-ex - 17, ey + 4, -ex + 17, ey + 4, 10, 5)
            + f'<path d="M{-ex-17} {ey+4}l-9 -5M{-ex-16} {ey+9}l-9 1" stroke="{INK}" stroke-width="3.4" stroke-linecap="round"/>')


SPARK = I('path d="M0 -20Q3 -3 20 0Q3 3 0 20Q-3 3-20 0Q-3 -3 0 -20Z"', CREAM, 3, 1.4)
PUFF = (I('path d="M-50 22C-66 22-66 0-46 0C-48 -20-24 -28-12 -14C-4 -32 26 -30 28 -10C46 -16 62 0 50 22Z"', "#f1e3c2", 5, 1.8)
        + '<path d="M-38 6Q-30 -4-20 -2M2 -14Q10 -20 18 -16" stroke="#fff8e6" stroke-width="4" fill="none" stroke-linecap="round"/>')

# Face layers: (class, box in face units, drawing). The intro moves each one on its own.
FACE_LAYERS = [
    ("fmHead", (-132, -144, 264, 244), face_base()),
    ("fmEyes", (-52, -50, 104, 60), pupils()),
    ("fmLid", (-50, -50, 46, 34), lid()),
    ("fmWink", (-62, -54, 64, 62), wink()),
    ("fmBrowL", (-58, -70, 52, 26), BROW_L),
    ("fmBrowR", (6, -84, 52, 32), BROW_R),
    ("fmSpark", (-90, -90, 44, 44), f'<g transform="translate(-68 -68)">{SPARK}</g>'),
]
STILL = ("fmHead", "fmEyes", "fmLid", "fmBrowL", "fmBrowR")   # what the still picture shows


def face_still():
    return "".join(d for c, _, d in FACE_LAYERS if c in STILL)


FACE_G = f'<g transform="translate({FACE[0]} {FACE[1]}) scale({FACE[2]})">{face_still()}</g>'


# ---- Background: a dusk sky in flat painted bands, hills, twinkles and a moon ----

def background():
    o = f'<rect width="960" height="540" fill="{SKY[0]}"/>'
    for c, y in zip(SKY[1:], (128, 212, 282, 342, 392)):
        o += f'<path d="M0 {y}Q240 {y-10} 480 {y}T960 {y-4}V540H0Z" fill="{c}"/>'
    o += (f'<path d="M60 70h110M196 88h46M770 168h120M820 186h50M70 250h90M800 300h80" stroke="#3a6a6a" '
          f'stroke-width="3" stroke-linecap="round" opacity=".8"/>')
    # a crescent moon with a dashed halo
    o += (f'<circle cx="850" cy="92" r="30" fill="#f6e7b8"/><circle cx="864" cy="82" r="26" fill="{SKY[0]}"/>'
          f'<circle cx="850" cy="92" r="46" fill="none" stroke="#f6e7b8" stroke-width="3" stroke-dasharray="7 12" opacity=".5"/>')
    for x, y, r, op in ((70, 40, 3, .9), (205, 150, 2.4, .7), (40, 200, 2, .6), (230, 34, 2, .7), (180, 330, 2.6, .6),
                        (760, 40, 2.4, .8), (900, 200, 3, .7), (740, 250, 2, .6), (930, 300, 2, .6), (40, 330, 2.4, .5)):
        o += twinkle(x, y, r, op=op)
    # hills and a few trees, flat planes, on either side of the badge
    o += '<path d="M0 420Q120 392 250 416T520 412T760 410T960 398V540H0Z" fill="#2c5850"/>'
    for x, y, h in ((30, 430, 70), (70, 424, 54), (118, 420, 78), (842, 410, 74), (888, 414, 58), (930, 404, 82)):
        o += f'<path d="M{x} {y-h}C{x+10} {y-h*.6} {x+16} {y-18} {x+14} {y}H{x-14}C{x-16} {y-18} {x-10} {y-h*.6} {x} {y-h}Z" fill="#244a43"/>'
    o += '<path d="M0 480Q160 462 330 484T660 476T960 468V540H0Z" fill="#1f3f38"/>'
    o += '<path d="M0 516Q240 506 480 514T960 510V540H0Z" fill="#1a352f"/>'
    return o


BG = background()
STARS = [(130, 150, 28), (800, 384, 22)]     # big twinkles that twinkle in the intro: centre and size


def star_svg(x, y, s):
    b = 2.4 * s
    box = (x - b / 2, y - b / 2, b, b)
    return box, twinkle(x, y, s / 2, "#f6e7b8")


# ---- The badge ----

def window():
    rays = "".join(
        f'<path d="M{CX} {CY}L{CX + 160*math.cos(a):.0f} {CY + 160*math.sin(a):.0f}L{CX + 160*math.cos(a + math.pi/14):.0f} {CY + 160*math.sin(a + math.pi/14):.0f}Z"/>'
        for a in (2 * math.pi * i / 14 for i in range(14)))
    return (f'<clipPath id="fmWinClip"><circle cx="{CX}" cy="{CY}" r="142"/></clipPath>'
            f'<g clip-path="url(#fmWinClip)"><rect x="{CX-150}" y="{CY-150}" width="300" height="300" fill="{WINSHADE}"/>'
            f'<g transform="translate(5 7)"><circle cx="{CX}" cy="{CY}" r="142" fill="{WINSKY}"/>'
            f'<g fill="{WINRAY}">{rays}</g>'
            f'<path d="M{CX-150} {CY+82}Q{CX-60} {CY+66} {CX+20} {CY+80}T{CX+150} {CY+74}V{CY+150}H{CX-150}Z" fill="{WINHILL}"/></g></g>'
            f'<circle cx="{CX}" cy="{CY}" r="142" fill="none" stroke="{INK}" stroke-width="7"/>')


DOT = I('path d="M0 -13Q2 -2 13 0Q2 2 0 13Q-2 2-13 0Q-2 -2 0 -13Z"', CREAM, 4, 1.6)
RING = (I(f'circle cx="{CX}" cy="{CY}" r="228"', RED, 8, 2.4)
        + f'<circle cx="{CX}" cy="{CY}" r="220" fill="none" stroke="{CREAM}" stroke-width="3" stroke-dasharray="1 9" stroke-linecap="round" opacity=".85"/>'
        + I(f'circle cx="{CX}" cy="{CY}" r="210"', MUST, 7, 2.2)
        + f'<circle cx="{CX}" cy="{CY}" r="203" fill="none" stroke="#f3d07a" stroke-width="3" opacity=".8"/>'
        + window()
        + "".join(f'<g transform="translate({x} {CY})">{DOT}</g>' for x in (CX - 177, CX + 177)))


def letters(font):
    """Each letter as its own outlined path, set round the ring like text on a circle."""
    gs, cmap, hmtx = font.getGlyphSet(), font.getBestCmap(), font["hmtx"]
    size, spacing = 60, 4
    sc = size / 1000
    out = []
    for word, r, top in (("FUNNY", 160, True), ("MONKEY", 192, False)):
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
            p = 12
            ox, oy = math.cos(th), math.sin(th)    # outward, for the hop
            out.append(dict(d=sp.getCommands(), box=(x0 - p, y0 - p, x1 - x0 + 2 * p, y1 - y0 + 2 * p), out=(ox, oy)))
            s += adv + spacing
    return out


def letter(d):
    return (f'<path d="{d}" transform="translate(3 4.5)" fill="{INK}" stroke="{INK}" stroke-width="10" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="{CREAM}" stroke="{INK}" stroke-width="5.5" stroke-linejoin="round" paint-order="stroke"/>')


def logo_svg(ls, box="0 0 960 540", bg=True, badge=True, w=960, h=540):
    parts = []
    if bg:
        parts.append(BG)
        parts += [star_svg(*s)[1] for s in STARS]
    if badge:
        parts += [RING, FACE_G]
        parts += [letter(l["d"]) for l in ls]
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="{box}">'
            + "\n".join(parts) + "</svg>\n")


def pct(x, y, w, h, within=(0, 0, 960, 540)):
    X, Y, W, H = within
    return (f"left:{(x-X)/W*100:.3f}%;top:{(y-Y)/H*100:.3f}%;"
            f"width:{w/W*100:.3f}%;height:{h/H*100:.3f}%")


def intro(ls):
    """The page snippet: the badge split into small layers that move with transforms and opacity only."""
    vb = lambda x, y, w, h: f'viewBox="{x:.1f} {y:.1f} {w:.1f} {h:.1f}"'
    stars = "".join(f'<svg class="fmStar" style="{pct(*b)}" {vb(*b)}>{d}</svg>' for b, d in (star_svg(*s) for s in STARS))
    lets = "".join(
        f'<svg class="fmL" data-o="{l["out"][0]:.3f} {l["out"][1]:.3f}" style="{pct(*l["box"])}" {vb(*l["box"])}>{letter(l["d"])}</svg>'
        for l in ls)
    fx, fy, fs = FACE
    layers = "".join(
        f'<svg class="{c}" style="{pct(fx + x*fs, fy + y*fs, w*fs, h*fs, WINBOX)}" {vb(x, y, w, h)}>{d}</svg>'
        for c, (x, y, w, h), d in FACE_LAYERS)
    chin = f'50% {(fy + 90*fs - WINBOX[1]) / WINBOX[3] * 100:.1f}%'
    pb = (-70, -36, 140, 72)
    puff = f'<svg class="fmPuff" style="{pct(CX + pb[0], CY + 20 + pb[1], pb[2], pb[3], WINBOX)}" {vb(*pb)}>{PUFF}</svg>'
    return f'''<!-- funny-monkey:begin (made by shared/funny-monkey: edit there, then run sync.py) -->
<div id="fmIntro" aria-label="Funny Monkey">
<svg class="fmBg" viewBox="0 0 960 540" preserveAspectRatio="none" aria-hidden="true">{BG}</svg>
<div id="fmStage">{stars}<div id="fmBadge">
<svg class="fmP" style="{pct(*BADGE_BOX)}" {vb(*BADGE_BOX)}>{RING}</svg>
<div id="fmWin" style="{pct(*WINBOX)}"><div id="fmPop"><div id="fmFace" style="transform-origin:{chin}">{layers}</div></div>{puff}</div>
{lets}</div></div></div>
<style>
#fmIntro{{position:fixed;inset:0;overflow:hidden;z-index:2147483000;background:{SKY[0]}}}
#fmIntro svg{{display:block;overflow:hidden}}
#fmIntro .fmBg{{position:absolute;left:0;top:0;width:100%;height:100%}}
#fmStage{{position:absolute;inset:0;margin:auto;width:min(100vw,177.78vh);height:min(100vh,56.25vw)}}
#fmBadge{{position:absolute;inset:0}}
#fmStage .fmP,#fmStage .fmL,#fmStage .fmStar,#fmWin,#fmFace,#fmFace svg,#fmIntro .fmPuff{{position:absolute}}
#fmWin{{border-radius:50%;overflow:hidden}}
#fmPop,#fmFace{{width:100%;height:100%}}
#fmFace .fmWink,#fmFace .fmSpark,#fmIntro .fmPuff{{opacity:0}}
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
/* One animation per layer, from keys at times in ms: [ms, value, easing to the next key] */
const K=(el,p,keys)=>{{const t0=keys[0][0],d=keys[keys.length-1][0]-t0;
 A(el,keys.map(([t,v,e])=>({{offset:(t-t0)/d,[p]:v,easing:e||'ease-in-out'}})),{{delay:t0,duration:d}})}};
function begin(){{
 if(matchMedia('(prefers-reduced-motion: reduce)').matches)return setTimeout(skip,1500);
 const k=$('#fmStage').clientWidth/960,u=k*{fs},px=(x,y)=>`translate(${{x*u}}px,${{y*u}}px)`;
 /* Anticipation: the monkey crouches, then zips down out of sight, stretching as he goes */
 K($('#fmPop'),'transform',[[300,'none'],[470,'none','ease-in'],[660,'translateY(112%)'],[860,'translateY(112%)','ease-out'],
  /* peek-a-boo: just his eyes come up over the edge, then he pops right up and lands */
  [990,'translateY(40%)'],[1250,'translateY(40%)','ease-in'],[1400,'translateY(-9%)','ease-out'],[1520,'none']]);
 K($('#fmFace'),'transform',[[300,'none','ease-out'],[470,'scale(1.12,.84)','ease-in'],[560,'scale(.86,1.18)'],[860,'none'],
  [1250,'none','ease-in'],[1400,'scale(.88,1.16)','ease-out'],[1520,'scale(1.14,.86)'],[1620,'scale(.96,1.05)'],[1720,'none'],
  /* a cheeky tilt with the wink */
  [1800,'rotate(-6deg)'],[2080,'rotate(-6deg)'],[2160,'none']]);
 K($('.fmEyes'),'transform',[[990,'none'],[1050,px(-8,2)],[1130,px(-8,2)],[1190,px(8,2)],[1260,px(8,2)],[1340,'none']]);
 /* the wink, a raised brow and a twinkle */
 K($('.fmWink'),'opacity',[[1780,0],[1820,1],[2060,1],[2100,0]]);
 K($('.fmBrowL'),'transform',[[1760,'none'],[1820,px(0,6)],[2060,px(0,6)],[2120,'none']]);
 K($('.fmBrowR'),'transform',[[1760,'none'],[1840,px(0,-12)+' rotate(-8deg)'],[2060,px(0,-12)+' rotate(-8deg)'],[2140,'none']]);
 A($('.fmSpark'),[{{opacity:0,transform:'scale(0)'}},{{opacity:1,transform:'scale(1.3) rotate(45deg)'}},{{opacity:0,transform:'scale(0) rotate(90deg)'}}],{{delay:1820,duration:320,easing:'ease-out'}});
 /* a puff of dust where he was */
 A($('.fmPuff'),[{{opacity:0,transform:'scale(.5)'}},{{opacity:1,transform:'scale(1)',offset:.3}},{{opacity:0,transform:'translateY(-14%) scale(1.25)'}}],{{delay:600,duration:420,easing:'ease-out'}});
 /* The letters hop outwards one after another as he lands */
 box.querySelectorAll('.fmL').forEach((l,i)=>{{const[x,y]=l.dataset.o.split(' ').map(v=>v*22*k);
  A(l,[{{transform:'none'}},{{transform:`translate(${{x}}px,${{y}}px) scale(1.14) rotate(${{i%2?6:-6}}deg)`,offset:.45}},{{transform:'scale(1.04,.94)',offset:.8}},{{transform:'none'}}],{{delay:1420+i*55,duration:420,easing:'ease-out'}})}});
 box.querySelectorAll('.fmStar').forEach((s,i)=>A(s,[{{transform:'none'}},{{transform:'scale(1.4) rotate(45deg)'}},{{transform:'none'}}],{{delay:i*400,duration:800,iterations:3,easing:'ease-in-out'}}));
 /* A squashy bounce of the whole badge, then fade to the game */
 K($('#fmBadge'),'transform',[[1880,'none','ease-out'],[1960,'scale(1.06,.94)'],[2060,'scale(.97,1.04)'],[2150,'none']]);
 const f=box.animate([{{opacity:1}},{{opacity:0}}],{{delay:2150,duration:350,fill:'both'}});anims.push(f);
 f.onfinish=()=>{{if(!ended){{ended=1;done()}}}}}}
/* Once the first frame is drawn, tell the app it can swap its native splash for the page */
requestAnimationFrame(()=>requestAnimationFrame(()=>{{try{{window.AndroidTV?.ready?.()}}catch{{}}if(!ended)begin()}}));
}})();
</script>
<!-- funny-monkey:end -->
'''


SPLASH_XML = f'''<?xml version="1.0" encoding="utf-8"?>
<!-- The Funny Monkey splash, shown as the window background the moment the app starts.
     It matches the page intro's first frame exactly on a 960x540 dp TV screen, so the hand-over
     to the page doesn't show. Made by shared/funny-monkey/make.py. -->
<layer-list xmlns:android="http://schemas.android.com/apk/res/android">
    <item><color android:color="{SKY[0]}" /></item>
    <item><bitmap android:src="@drawable/fm_splash_bg" android:gravity="fill" android:filter="true" /></item>
    <item android:width="480dp" android:height="480dp" android:gravity="center">
        <bitmap android:src="@drawable/fm_splash_badge" android:filter="true" />
    </item>
</layer-list>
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
    res = os.path.join(HERE, "android-res")
    with open(os.path.join(res, "drawable", "fm_splash.xml"), "w") as f:
        f.write(SPLASH_XML)
    png = os.path.join(res, "drawable-nodpi")
    os.makedirs(png, exist_ok=True)
    shoot(logo_svg(ls, badge=False), os.path.join(png, "fm_splash_bg.png"), 960, 540, False)
    bx = " ".join(map(str, BADGE_BOX))
    shoot(logo_svg(ls, box=bx, bg=False, w=480, h=480), os.path.join(png, "fm_splash_badge.png"), 480, 480, True)
    print("Wrote logo.svg, intro.html, fm_splash.xml and the splash PNGs. Now put them into the games: see 'Changing the art' in README.md.")


if __name__ == "__main__":
    sys.exit(main())
