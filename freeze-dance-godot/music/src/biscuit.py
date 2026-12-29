"""Biscuit: warm funk-pop. C major, 124 bpm, C G Am F. Whistled hook, horn section,
fingered bass, scratchy guitar, a real kit and hand claps."""
import numpy as np
from engine import *

NAME, BPM, BARS = "Biscuit", 124, 40
SECTIONS = [("groove, whistled hook", 0), ("horns take the hook", 8), ("B section, sax", 16),
            ("clap-along break", 24), ("big finish", 28), ("tag and turnaround", 36)]
RESTART = [0, 4, 8, 12, 16, 20, 28, 32, 36]

TRI = {"C": [0, 4, 7], "G": [-1, 2, 7], "Am": [0, 4, 9], "F": [0, 5, 9]}   # the game's own voicings
HOOK = ["3.3.4.3.2...1.2.", "3.3.4.5.4...2..."]
A = ["C", "G", "Am", "F"]
CH = A * 4 + ["Dm7", "G", "Em7", "Am7", "Dm7", "Em7", "F", "G"] + ["C", "C", "F", "G"] + A * 2 + ["F", "G", "Am", "G"]
ROOT = {"C": 36, "G": 31, "Am": 33, "F": 29, "Dm7": 38, "Em7": 28}
GTR = {"C": [64, 67, 72], "G": [62, 67, 71], "Am": [64, 69, 72], "F": [65, 69, 72], "Dm7": [65, 69, 72], "Em7": [62, 67, 71], "Am7": [64, 67, 72]}
EP = {"C": [52, 55, 60, 64], "G": [50, 55, 59, 62], "Am": [52, 57, 60, 64], "F": [53, 57, 60, 64], "Dm7": [53, 57, 60, 65],
      "Em7": [52, 55, 59, 62], "Am7": [52, 55, 60, 67]}
ROOT["Am7"] = 33


def hook_notes(bar, chord, which, drop=0):
    """The original hook, read against the chord: (step, length, midi)."""
    tones = [60 + s for s in TRI[chord]]; tones += [t + 12 for t in tones]
    h = HOOK[which]; out = []
    for i, c in enumerate(h):
        if c != ".":
            j = 1
            while i + j < 16 and h[i + j] == ".": j += 1
            out.append((bar, i, j, tones[max(0, int(c) - drop)]))
    return out


def build(cache):
    s = Song(BPM, BARS, cache, seed=124, swing=0.535)
    r = s.rng
    kicks = []

    # ---------------- drums
    def kick(b, st, v=.9):
        t = s.t(b, st, 0.0, .0012); kicks.append(t)
        s.drum("kick", r"drums/Samples/{m}/kick/.*snoff", [("kickmic", 1.0, None), ("oh", .5, "over")], t, v, .8, dur=.34, rel=.12)
        s.add("kick", kick_synth(130, 54, .026, .24, .3), t, .34 * v ** 1.2)

    def snare(b, st, v=.85, kind="center", late=.003):
        s.drum("snare", r"drums/Samples/{m}/snare/\w+_snare_%s_" % kind, [("snaremic", 1.0, None), ("oh", .8, "over"), ("room", .35, "over")],
               s.t(b, st, late, .0018), v, 1.15, dur=.4, rel=.18, spread=4)

    def ghost(b, st, v=.3): snare(b, st, v, "offcenter", .002)

    hats = []
    def hat(b, st, v=.6, kind="closed"): hats.append((s.t(b, st, .001, .0022), v, kind))

    def crash(b, st=0, v=.8, kind="crash"):
        s.drum("over", r"drums/Samples/{m}/crash/\w+_crash_%s_" % kind, [("oh", 1.0, None), ("mid", .4, None)], s.t(b, st), v, 1.0, dur=2.6, rel=1.6)

    def tom(b, st, which, v=.8):
        s.drum("toms", r"drums/Samples/{m}/%s/\w+_center_" % which, [("mid", 1.0, None), ("oh", .5, None)], s.t(b, st, .001, .002), v, 1.0, dur=.6, rel=.3,
               pan=-.25 if which == "htom" else .3)

    def claps(b, st, v=.8, wide=1.0):
        t = s.t(b, st, .001, .001)
        for k in range(3):     # a few people, never quite together
            s.drum("claps", r"vcsl/.*/Claps/{m}_", [("Clap" if k < 2 else "SoloClap", 1, None)], t + max(0, r.normal(.006, .005)), v * r.uniform(.8, 1),
                   .55, pan=(-.6, .6, .1)[k] * wide, dur=.25, rel=.12, tune=r.uniform(-1.5, 1.5))
        s.add("claps", noise_hit(r, .16, 900, 3600, .045), t + .002, .10 * v)

    def shaker(b, st, v=.5):
        s.drum("perc", r"drums/Samples/perc/{m}/shaker/LShaker_Shake1%s" % ("D" if st % 4 == 0 else "U"), [("close", 1, None)],
               s.t(b, st, -.012 if st % 16 else 0, .003), v, .5, pan=.45, dur=.13, rel=.06)

    def tamb(b, st, v=.5):
        s.drum("perc", r"drums/Samples/perc/{m}/tambourine/", [("close", 1, None), ("mid", .5, None)], s.t(b, st, 0, .003), v, .42, pan=-.5, dur=.11, rel=.08)

    def conga(b, st, v, open_=True):
        s.drum("perc", r"drums/Samples/perc/{m}/%s" % ("tumba/Tumba_24" if open_ else "conga/Conga_22"), [("close", 1, None), ("mid", .4, None)], s.t(b, st, 0, .004), v, .5, pan=-.35, dur=.35, rel=.15)

    def cowbell(b, st, v):
        s.drum("perc", r"drums/Samples/perc/{m}/cowbell/", [("close", 1, None)], s.t(b, st, 0, .002), v, .32, pan=.3, dur=.2, rel=.1)

    HAT = [.62, .2, .42, .24, .8, .22, .45, .3, .62, .2, .46, .22, .82, .24, .42, .32]
    for b in range(BARS):
        sec = "A1" if b < 8 else "A2" if b < 16 else "B" if b < 24 else "brk" if b < 28 else "A3" if b < 36 else "tag"
        odd, last = b % 2, b % 4 == 3
        fill = b in (7, 15, 23, 27, 35, 39)
        if b in (0, 8, 16, 28, 36): crash(b, 0, .85 if b in (0, 28) else .7)
        if b == 32: crash(b, 0, .7, "sizzle")
        # kick: four to the floor so the beat is obvious to dance to, plus pushes
        for st in (0, 4, 8, 12):
            if fill and st == 12 and b != 7: continue
            kick(b, st, .95 if st in (0, 8) else .82)
        if sec != "brk":
            if odd: kick(b, 10 if sec != "B" else 7, .6)
            if last and not fill: kick(b, 14, .6)
        # snare and ghosts
        if sec != "brk" or b == 26:
            snare(b, 4, .84 + r.uniform(-.03, .03), "rimshot" if sec in ("A3", "tag") else "center")
            if not fill: snare(b, 12, .88 + r.uniform(-.03, .03), "rimshot" if sec in ("A3", "tag") else "center")
            for st, v in ((7, .3), (9, .26), (15, .22)) if odd else ((9, .3), (7, .18)):
                if r.random() < .85 and not (fill and st > 8): ghost(b, st, v + r.uniform(-.04, .04))
        # fills
        if b == 7: snare(b, 12, .8); snare(b, 14, .6); snare(b, 15, .75)
        if b in (15, 35):
            for st, k, v in ((10, "s", .55), (11, "s", .5), (12, "htom", .8), (13, "htom", .65), (14, "ltom", .85), (15, "ltom", .75)):
                snare(b, st, v, "offcenter") if k == "s" else tom(b, st, k, v)
            kick(b, 12, .8)
        if b == 23:
            for st, v in ((8, .5), (10, .55), (11, .5), (12, .8), (14, .7), (15, .85)): snare(b, st, v)
            tom(b, 13, "htom", .7)
        if b == 27:
            for i, st in enumerate((4, 6, 8, 9, 10, 11, 12, 13, 14, 15)): snare(b, st, .35 + .055 * i, "offcenter" if i < 6 else "center", .001)
            kick(b, 12, .8); kick(b, 14, .8)
        if b == 39:
            for st, k, v in ((8, "s", .7), (10, "htom", .75), (11, "htom", .65), (12, "s", .85), (13, "ltom", .75), (14, "ltom", .85), (15, "s", .75)):
                snare(b, st, v) if k == "s" else tom(b, st, k, v)
            kick(b, 12, .85)
        # hats
        if sec == "brk":
            for st in range(16): shaker(b, st, HAT[st])
            for st in (2, 6, 10, 14): hat(b, st, .5, "pedal")
        elif sec == "B":
            for st in range(0, 16, 2): hat(b, st, .75 if st % 4 == 2 else .5, "half" if st % 4 == 2 else "closed")
            for st in range(0, 16, 2): tamb(b, st, .5 if st % 8 == 4 else .3)
        else:
            for st in range(16):
                op = (st == 14 and last and not fill) or (st == 6 and b % 4 == 1 and sec != "A1")
                if fill and st >= 12: continue
                hat(b, st, HAT[st] + r.uniform(-.06, .06), "half" if op else "closed")
            if sec in ("A3", "tag"):
                for st in range(0, 16, 2): tamb(b, st, .6 if st in (4, 12) else .32)
                for st in range(1, 16, 2): shaker(b, st, .28)
            elif sec == "A2":
                for st in range(16): shaker(b, st, HAT[st] * .8)
        # claps on the backbeat, and the clap-along answers
        if sec in ("A2", "B", "A3", "tag") or b in (4, 5, 6):
            claps(b, 4, .75); claps(b, 12, .8) if not (fill and b != 7) else None
        if b in (25,):
            for st in (0, 3, 6, 8, 10, 12): claps(b, st, .9 if st in (0, 6, 12) else .75)
        if b == 24: claps(b, 12, .7)
        if b == 26: claps(b, 12, .8)
        if b == 27:
            for st in (0, 3, 6): claps(b, st, .85)
        if sec in ("brk", "A3") or b in (12, 13, 14):
            for st, v, o in ((3, .45, 1), (6, .6, 1), (7, .5, 0), (11, .45, 0), (14, .65, 1), (15, .5, 1)): conga(b, st, v, o)
        if sec == "brk":
            for st in (0, 4, 8, 12): cowbell(b, st, .6 if st % 8 else .75)
    # hats choke each other, the way one pair of cymbals must
    hats.sort()
    for i, (t, v, k) in enumerate(hats):
        nxt = hats[i + 1][0] if i + 1 < len(hats) else s.exact + hats[0][0]
        d = min(nxt - t + .004, 1.2 if k != "closed" else .16)
        s.drum("hats", r"drums/Samples/{m}/hh/\w+_hh_%s_" % k, [("oh", .8, None), ("mid", .8, None)], t, max(.12, v), .95, dur=d, rel=min(.03, d * .4), exp=1.25, spread=4, pan=.12)

    # ---------------- bass: fingered, with ghosts, octaves and slides into the change
    REG = r"bass/Samples/darkblack/reg/"; STC = r"bass/Samples/darkblack/stac/"; GHO = r"bass/Samples/darkblack/ghost/"
    def bass(b, st, m, ln, v=.8, kind="reg", slide=0):
        t = s.t(b, st, .002, .0025); d = ln * s.step - .012
        if kind == "ghost":     # a muffled thud, so the exact pitch of the sample doesn't matter
            p, me = s.pick("bg", s.bank.find(GHO), v, 12); x, sr = s.bank.load(p)
            return s.add("bass", fade(play(x, sr, me["onset"] - .002, .07, 0), .001, .04), t, .05 / me["rms"] * v)
        bend = (lambda tt, dur: -slide * np.exp(-np.clip(tt, 0, None) / .022)) if slide else None
        s.note("bass", STC if kind == "st" else REG, m, t, d, v, 1.0, rel=.035, bend=bend)

    def nearest(m, ref): return min((m + 12 * k for k in range(-2, 3) if 28 <= m + 12 * k <= 50), key=lambda x: abs(x - ref))
    for b in range(BARS):
        c = CH[b]; n = CH[(b + 1) % BARS]; R0, R1 = ROOT[c], ROOT[n]; oct_ = R0 + 12
        five = R0 + 7 if R0 + 7 <= 45 else R0 - 5
        app = [R1 + 2 if R1 < R0 else R1 - 2, R1 - 1 if R1 >= R0 else R1 + (2 if R1 + 1 in (30, 32) else 1)]
        app = [a if a >= 28 else a + 12 for a in app]
        if 24 <= b < 28:                                 # the break: a riff to chant along to
            for st, m, ln, v in ((0, R0, 2.4, .95), (3, R0, 1, .7), (4, oct_, 1.4, .85), (6, oct_ - 2 if c == "C" else five, 1.5, .8), (8, five, 1.8, .85), (10, R0, 1.2, .75), (12, R0, 1.6, .9)):
                bass(b, st, m, ln, v, "reg")
            bass(b, 14, app[0], 1, .75); bass(b, 15, app[1], 1, .8)
        elif 16 <= b < 24:                               # B: longer notes, more tune
            for st, m, ln, v in ((0, R0, 3, .92), (3, R0, 2.6, .78), (6, oct_ if R0 < 36 else five, 3.6, .85), (10, five, 1.8, .74), (12, R0, 1.8, .82)):
                bass(b, st, m, ln, v)
            bass(b, 14, app[0], 1, .74); bass(b, 15, app[1], .95, .78)
        else:
            v2 = b % 2
            bass(b, 0, R0, 2.5, .95); bass(b, 3, R0, .5, .5, "ghost")
            bass(b, 4, R0, 1.0, .6, "st") if v2 else bass(b, 5, R0, .5, .4, "ghost")
            bass(b, 6, oct_, 1.1, .88, "st"); bass(b, 7, R0, .5, .45, "ghost")
            bass(b, 8, R0, 1.5, .85); bass(b, 10, oct_, 1.6, .84, slide=2 if b % 4 == 2 else 0)
            bass(b, 12, five, 1.3, .8, "reg"); bass(b, 13, R0, .5, .45, "ghost")
            bass(b, 14, app[0], .95, .78); bass(b, 15, app[1], .95, .8)

    # ---------------- guitars
    CLEAN = r"guitar/samples/bridge/[A-G]#?\d_s\d_0"; SOFT = r"guitar/samples/bridge/[A-G]#?\d_s\d_soft"; MUTE = r"guitar_muted/Samples/black/stac/"
    def strum(bus, b, st, notes, ln, v, up=False, pan=0.0):
        t = s.t(b, st, .001, .003)
        for k, m in enumerate(notes[::-1] if up else notes):
            s.note(bus, CLEAN if v > .6 else SOFT, m, t + k * r.uniform(.003, .006), ln * s.step, v * r.uniform(.9, 1.05), .55, pan, rel=.045, key=bus, spread=3)
    def chuck(bus, b, st, v, up=False, pan=0.0):
        t = s.t(b, st, .001, .003)
        for k, m in enumerate(GTR[CH[b]]):
            s.note(bus, MUTE, m, t + k * .003, .028, v, .5, pan, rel=.02, key=bus + "x")
    PAT = {0: "x.xC.xCx.xCxX.xC", 1: "x.xC.xCx.xCxC.C."}
    for b in range(BARS):
        c = CH[b]; g = GTR[c]
        if b >= 24 and b < 28:
            for st in (2, 3, 6, 7, 10, 11, 14, 15): chuck("gtrL", b, st, .55 if st % 4 == 2 else .4, st % 2)
            continue
        if 16 <= b < 24:
            for st, ln, v in ((0, 2.5, .75), (3, 2.2, .65), (6, 3.6, .8), (12, 1, .55), (14, 1.2, .6)): strum("gtrL", b, st, g, ln, v, st % 4 == 2)
        else:
            for st, ch in enumerate(PAT[b % 2]):
                if ch == "C": strum("gtrL", b, st, g, .8 if st != 15 else .7, .82 if st in (3, 10) else .7, st % 2)
                elif ch in "xX": chuck("gtrL", b, st, .7 if ch == "X" else .42, st % 2)
        # second guitar: a little palm-muted line on the other side
        if b >= 8:
            R2 = {"C": 60, "G": 55, "Am": 57, "F": 53, "Dm7": 62, "Em7": 64, "Am7": 57}[c]; q = R2 + 7
            for st, m, v in ((0, R2, .8), (2, R2, .55), (3, q, .75), (6, R2 + 12 if c != "Em7" else R2, .8), (8, q, .6), (10, R2, .7), (11, q, .7), (14, R2 + 12 if c != "Em7" else q, .75)):
                s.note("gtrR", MUTE, m, s.t(b, st, .002, .0035), .13, v, .95, rel=.05, lead=.01)

    # ---------------- electric piano
    FM = r"vcsl/Electrophones/TX81Z/FM Piano/"
    def ep(b, st, ns, ln, v):
        t = s.t(b, st, .002, .004)
        for m in ns: s.note("keys", FM, m, t + r.uniform(0, .006), ln * s.step, v * r.uniform(.88, 1.05), .5, (m - 60) / 40, rel=.09, spread=2)
    for b in range(BARS):
        c = CH[b]; e = EP[c]
        if 16 <= b < 24: ep(b, 0, e, 5.6, .68); ep(b, 6, e, 7, .72); ep(b, 14, e[1:], 1.4, .5)
        elif 24 <= b < 28: ep(b, 0, e, 2, .6) if b % 2 == 0 else None
        elif b % 2: ep(b, 2, e, 1.2, .6); ep(b, 6, e, 2.5, .68); ep(b, 11, e, 1, .52); ep(b, 14, e, 1.5, .6)
        else: ep(b, 0, e, 2, .58); ep(b, 3, e, 1, .6); ep(b, 6, e, 3, .66); ep(b, 12, e[1:], 1.5, .5)

    # ---------------- horns: trumpet, tenor sax and trombone, each a different player
    TP = (r"orchestra/Brass/Trumpet/stac/", r"orchestra/Brass/Trumpet/sus/")
    TS = (r"vcsl/.*Tenor Saxophone/Staccato/", r"vcsl/.*Tenor Saxophone/Non-Vibrato/")
    TB = (r"orchestra/Brass/Tenor Trombone/stac/", r"orchestra/Brass/Tenor Trombone/sus/")
    WHO = {"tp": (TP, .02, -.18, 1.0), "ts": (TS, .022, .22, .85), "tb": (TB, .03, .42, .8), "tp2": (TP, .02, -.42, .7)}
    late = {k: r.normal(.004, .003) for k in WHO}
    def horn(who, b, st, m, ln, v=.8, fall=0, scoop=.6, bus="horns", gain=1.0):
        pats, lead, pan, g = WHO[who]; dur = ln * s.step * .93
        short = ln <= 2 and not fall
        sc = scoop * r.uniform(.6, 1.3)
        vib = r.uniform(5, 5.7)
        def bend(tt, d):
            y = -sc * np.exp(-np.clip(tt + lead, 0, None) / .03)
            if d > .35: y = y + .13 * np.clip((tt - .22) / .2, 0, 1) * np.sin(2 * np.pi * vib * tt)
            if fall: y = y - fall * np.clip((tt - d * .45) / (d * .55), 0, 1.3) ** 1.6
            return y
        s.note(bus, pats[0] if short else pats[1], m, s.t(b, st, late[who], .004), min(dur, .24) if short else dur, v, g * gain * (.85 if short else .7), pan,
               attack=.004, rel=.16 if fall else .06, lead=lead, bend=bend, spread=2, tune=r.uniform(-.04, .04))
    def stab(b, st, c, ln=1, v=.85, fall=0):
        g = GTR[c]
        horn("tp", b, st, g[2], ln, v, fall); horn("tp2", b, st, g[1], ln, v * .9, fall); horn("ts", b, st, g[0], ln, v, fall); horn("tb", b, st, g[2] - 12 if g[2] - 12 <= 62 else 55, ln, v, fall)

    for b in (1, 3, 5, 7):                      # A1: short answers to the whistle
        c = CH[b]
        if b in (3, 7): stab(b, 10, c, 1.2, .8); stab(b, 13 if b == 3 else 14, c, 2.4 if b == 3 else 1.2, .9, 5 if b == 3 else 0)
        else: stab(b, 14, c, 1.2, .72)
    for b in range(8, 16):                      # A2: the section plays the hook
        ns = hook_notes(b, CH[b], b % 2)
        lo = hook_notes(b, CH[b], b % 2, 1)
        for (bb, st, ln, m), (_, _, _, h) in zip(ns, lo):
            push = -1 if (b >= 12 and st == 8) else 0      # second time round it leans forward
            horn("tp", bb, st + push, m, ln - push, .84 if st % 4 == 0 else .76); horn("ts", bb, st + push, m - 12, ln - push, .8); horn("tb", bb, st + push, h - 12, ln - push, .62)
            if b >= 12: horn("tp2", bb, st + push, h, ln - push, .66)
    MEL = [[(0, 3, 69), (3, 3, 72), (6, 5, 74), (12, 2, 72), (14, 2, 69)], [(0, 6, 71), (8, 2, 67), (10, 2, 69), (12, 3.6, 71)],
           [(0, 3, 71), (3, 3, 74), (6, 5, 76), (12, 2, 74), (14, 2, 71)], [(0, 6, 72), (8, 2, 69), (10, 2, 71), (12, 2, 72), (14, 2, 74)],
           [(0, 3, 77), (3, 3, 74), (6, 5, 69), (12, 2, 74), (14, 2, 76)], [(0, 3, 79), (3, 3, 76), (6, 5, 71), (12, 2, 76), (14, 2, 77)],
           [(0, 4, 81), (4, 2, 79), (6, 4, 77), (10, 2, 79), (12, 3.6, 81)], [(0, 7, 83)]]
    for i, bar in enumerate(MEL):               # B: tenor sax sings, the trumpets join halfway
        b = 16 + i
        for st, ln, m in bar:
            horn("ts", b, st, m, ln, .85, bus="lead", scoop=.9, gain=1.15, fall=6 if (i == 7) else 0)
            if i >= 4: horn("tp", b, st, m, ln, .7, fall=6 if i == 7 else 0); horn("tb", b, st, m - 12 if m - 12 <= 65 else m - 24, ln, .55, fall=6 if i == 7 else 0)
        if i in (1, 3): stab(b, 7, CH[b], 1, .6); stab(b, 14 if i == 1 else 6, CH[b], 1, .6)
    for b in (24, 26):                          # break: horns call, claps answer
        up = 5 if b == 26 else 0
        for st, ln, m in ((0, 1.6, 72), (3, 1.4, 72), (6, 1.4, 76), (8, 1.6, 74), (10, 1.6, 72), (12, 3, 67)):
            m = m + up if not (b == 26 and m == 76) else 81
            horn("tp", b, st, m, ln, .85); horn("ts", b, st, m - 12, ln, .85); horn("tb", b, st, m - 12 if m - 12 <= 65 else m - 24, ln, .75)
    for b in range(28, 36):                     # A3: hook in harmony, everyone in
        for (bb, st, ln, m), (_, _, _, h), (_, _, _, h2) in zip(hook_notes(b, CH[b], b % 2), hook_notes(b, CH[b], b % 2, 1), hook_notes(b, CH[b], b % 2, 2)):
            push = -1 if (st == 8 and b % 4 >= 2) else 0
            horn("tp", bb, st + push, m, ln - push, .86); horn("tp2", bb, st + push, h, ln - push, .74); horn("ts", bb, st + push, h2 if h2 >= 56 else h, ln - push, .78); horn("tb", bb, st + push, m - 12 if m <= 77 else h - 12, ln - push, .66)
    stab(35, 14, "F", 1.4, .9)
    for b, w in ((36, 1), (37, 1), (38, 1)):    # tag
        for bb, st, ln, m in hook_notes(b, CH[b], w):
            horn("tp", bb, st, m, ln, .85); horn("ts", bb, st, m - 12, ln, .8)
        stab(b, 13, CH[b], 2, .75)
    for st, ln, v, f in ((0, 1.4, .9, 0), (3, 1.4, .85, 0), (6, 1.6, .9, 0), (8, 5, .95, 7)): stab(39, st, "G", ln, v, f)

    # ---------------- the whistle: three friends, one tune
    def whistle(bars, notes, up=12, v=1.0, crowd=3):
        t0 = s.t(bars[0], 0); T = len(bars) * 16 * s.step + .3
        for k in range(crowd):
            ph = []
            for b, st, ln, m in notes:
                a = s.t(b, st, 0, .005 if k else .003) - t0 + (.004 * k)
                gap = .012 if ln > 2 else .03
                ph.append((max(0, a), ln * s.step - gap, m + up, v * r.uniform(.86, 1.0) * (1.05 if st % 8 == 0 else .93)))
            s.add("whistle", whistler(r, ph, T, vib=(.2, .26, .15)[k], breath=(.03, .05, .06)[k]), t0, (1, .5, .45)[k], (0, -.55, .55)[k])
    for a in (0, 4):
        ns = [n for b in range(a, a + 4) for n in hook_notes(b, CH[b], b % 2)]
        if a == 4:   # second time: a turn on the way out of bar 2 and a skip into the top note
            ns = [n for n in ns if not (n[0] == 5 and n[1] == 12)] + [(5, 12, 1, 67), (5, 13, 1, 69), (5, 14, 2, 71)]
            ns = [n for n in ns if not (n[0] == 7 and n[1] == 12)] + [(7, 12, 2, 69), (7, 14, 2, 72)]
        whistle(range(a, a + 4), sorted(ns))
    for a in (8, 12):                           # answers the horns
        whistle([a + 1], [(a + 1, 12, 1, 74), (a + 1, 13, 1, 76), (a + 1, 14, 2, 79)], v=.8)
        whistle([a + 3], [(a + 3, 11, 1, 72), (a + 3, 12, 1, 74), (a + 3, 13, 1, 77), (a + 3, 14, 2, 81)], v=.8)
    whistle([25], [(25, 12, 1, 67), (25, 13, 1, 69), (25, 14, 2, 72)], v=.8)
    for a in (28, 32):
        whistle(range(a, a + 4), [n for b in range(a, a + 4) for n in hook_notes(b, CH[b], b % 2)], v=.85)
    whistle([39], [(39, 12, 1, 67), (39, 13, 1, 69), (39, 14, 1, 71), (39, 15, 1, 74)], v=.75)

    s.add("fx", riser(r, 8 * s.step * 4 / 4 * 2, 500, 7000), s.t(27, 0), .16)

    # ---------------- mix
    B = s.bus
    pump = duck(s.n, kicks, .32, .003, .02, .13)
    B["kick"] = comp(eq(B["kick"], ("hp", 38), ("peak", 62, 2.5, 1.0), ("peak", 300, -5, 1.0), ("peak", 3500, 3, .9)), -16, 3, 12, 90)
    B["snare"] = comp(eq(B["snare"], ("hp", 110), ("peak", 200, 2, 1.2), ("peak", 700, -2.5, 1.2), ("high", 6000, 3)), -20, 3, 9, 110)
    B["hats"] = eq(B["hats"], ("hp", 420), ("peak", 3800, -2, 1.2), ("high", 9000, 2))
    B["over"] = comp(eq(B["over"], ("hp", 160), ("peak", 420, -3, .9)), -24, 2.5, 8, 140)
    B["toms"] = eq(B["toms"], ("hp", 65), ("peak", 420, -4, 1), ("peak", 3500, 3, 1))
    B["claps"] = eq(B["claps"], ("hp", 420), ("peak", 1500, 2, .9), ("lp", 11000))
    B["perc"] = eq(B["perc"], ("hp", 180), ("peak", 6100, -5, 4), ("peak", 10300, -5, 4))
    bs = comp(eq(B["bass"], ("hp", 36), ("peak", 95, 1.5, .9), ("peak", 280, -3, 1.0)), -18, 4, 14, 110)
    grit = eq(sat(bs, 5.0, 1.0), ("hp", 350), ("lp", 3200))      # so it still reads on small speakers
    B["bass"] = (bs + grit * .35) * pump
    for k in ("gtrL", "gtrR"): B[k] = comp(eq(B[k], ("hp", 190), ("peak", 420, -2, 1), ("peak", 2600, 1.5, 1), ("high", 7500, -1)), -20, 3, 6, 90)
    B["gtrL"] = B["gtrL"] * np.array([1.0, .3], np.float32); B["gtrR"] = B["gtrR"] * np.array([.3, 1.0], np.float32)
    B["keys"] = chorus(sat(eq(B["keys"], ("hp", 170), ("peak", 350, -2, 1), ("high", 5000, -2)), 1.6, .6), .002, .8, .6) * (1 - (1 - pump) * .7)
    B["horns"] = sat(comp(eq(B["horns"], ("hp", 170), ("peak", 420, -1.5, 1), ("peak", 1200, 1, 1), ("high", 7000, 1)), -18, 3, 10, 130), 1.6, .5)
    B["lead"] = sat(comp(eq(B["lead"], ("hp", 170), ("peak", 900, 1, 1), ("peak", 2800, 1.5, 1)), -18, 3, 10, 130), 1.7, .5)
    B["whistle"] = comp(eq(B["whistle"], ("hp", 420), ("peak", 3000, -2, 1), ("lp", 9000)), -20, 2.5, 8, 120)

    # each part's place in the balance, as loudness relative to the whole (LUFS-ish, while playing)
    want = dict(kick=-14.5, snare=-16.8, hats=-29, over=-28, toms=-21, claps=-24.5, perc=-30, bass=-15.5, gtrL=-26, gtrR=-28.5, keys=-25, horns=-20.8, lead=-19.3, whistle=-22, fx=-33)
    dry = np.zeros((s.n, 2), np.float32); stems = {}
    for k, x in B.items():
        frames = x[: s.n // 4800 * 4800].reshape(-1, 4800, 2); e = (frames ** 2).mean((1, 2))
        act = e[e > e.max() * .02].mean() ** .5
        stems[k] = x * (db(want[k]) / act)
    room1 = room(3, .4, .006, 6500, .004, 1.1) * .62; plate = room(9, 1.3, .02, 5200, .022, .9) * .55
    small = stems["snare"] * .30 + stems["claps"] * .35 + stems["toms"] * .3 + stems["hats"] * .15 + stems["perc"] * .3 + stems["gtrL"] * .22 + stems["gtrR"] * .22 + stems["horns"] * .3 + stems["lead"] * .2 + stems["keys"] * .2 + stems["kick"] * .05 + stems["whistle"] * .15
    big = stems["snare"] * .10 + stems["claps"] * .16 + stems["horns"] * .22 + stems["lead"] * .3 + stems["whistle"] * .34 + stems["keys"] * .15 + stems["toms"] * .12
    echo = delay(stems["whistle"] * .22 + stems["lead"] * .22, 3 * s.step, .42, 3, 3500, 500)
    stems["room"] = eq(reverb(small, room1), ("hp", 200)); stems["plate"] = eq(reverb(big, plate), ("hp", 320), ("lp", 9000)) * (1 - (1 - pump) * .5); stems["echo"] = echo
    drums = sum(stems[k] for k in ("kick", "snare", "hats", "over", "toms"))
    crush = comp(drums, -30, 6, 4, 80) ; stems["drums+"] = crush * .9     # parallel compression for weight
    mix = sum(stems.values())
    return s, stems, master(mix, tilt=(("low", 90, 0.0), ("peak", 1300, -1.2, .6), ("high", 9000, 0.0)))
