"""Stomper: a stomping brass band. F sharp minor into A, 120 bpm, F#m D A E.
Tuba and growling low bass, trombones, drum-line snare, big drum, toms, and a
xylophone for the dinosaur's bones."""
from band import *

NAME, BPM, BARS, SWING = "Stomper", 120, 40, .56
SCALE = [9, 11, 1, 2, 4, 6, 8]
SECTIONS = [("big stomp, low brass hook", 0), ("whole band joins the hook", 8), ("B section, marching tune", 16),
            ("tom-toms and bones break", 24), ("big finish", 28), ("tag and turnaround", 36)]
RESTART = [0, 4, 8, 12, 16, 20, 28, 32, 36]
HOOK = ["0..0..3.2...1...", "0..0..3.4...3..."]
T = voicings(57)
TONES = {"F#m": T["vi"], "D": T["IV"], "A": T["I"], "E": T["V"]}
A4 = ["F#m", "D", "A", "E"]
CH = A4 * 4 + ["D", "A", "E", "F#m", "D", "A", "Bm", "E"] + ["F#m", "F#m", "D", "E"] + A4 * 2 + ["D", "E", "F#m", "E"]
ROOT = {"F#m": 30, "D": 38, "A": 33, "E": 28, "Bm": 35}
TRIAD = {"F#m": [61, 66, 69], "D": [62, 66, 69], "A": [61, 64, 69], "E": [59, 64, 68], "Bm": [62, 66, 71]}
BONE = {"F#m": [78, 81, 85, 90], "D": [78, 81, 86, 90], "A": [76, 81, 85, 88], "E": [76, 80, 83, 88], "Bm": [78, 83, 86, 90]}


def build(cache):
    o = Band(BPM, BARS, cache, 120, SWING, CH); s, r = o.s, o.r
    from synths import synthbass
    sec = lambda b: "A1" if b < 8 else "A2" if b < 16 else "B" if b < 24 else "brk" if b < 28 else "A3" if b < 36 else "tag"
    LINE = [.75, .3, .42, .55, .85, .3, .5, .38, .72, .3, .42, .55, .88, .35, .55, .42]
    for b in range(BARS):
        k, odd, last = sec(b), b % 2, b % 4 == 3; fill = b in (7, 15, 23, 27, 35, 39)
        if b in (0, 8, 16, 28, 36): o.crash(b, 0, .85 if b in (0, 28) else .7)
        if b == 32: o.crash(b, 0, .65, "sizzle")
        # STOMP stomp-CLAP: feet on 1 and 3 with a push, claps and snare on 2 and 4
        for st, v in ((0, 1), (3, .7), (4, .72), (8, .95), (12, .72)): o.kick(b, st, v, (118, 48), .42, .3, .22)
        if odd and not fill: o.kick(b, 10, .65, (118, 48), .42, .3, .22)
        o.boom(b, 0, .85); o.boom(b, 8, .62)
        if last and not fill: o.boom(b, 14, .5)
        if k != "brk":
            o.snare(b, 4, .85, "rimshot" if k in ("A3", "tag") else "center", tune=-1.5)
            if not fill: o.snare(b, 12, .9, "rimshot" if k in ("A3", "tag") else "center", tune=-1.5)
        o.claps(b, 4, .8, 4)
        if not fill: o.claps(b, 12, .85, 5)
        if k == "brk":       # everybody stamps the riff
            for st, v in ((0, .8), (3, .75), (6, .8)): o.claps(b, st, v, 3) if b in (25, 27) else None
        # toms answer the kick
        if not fill:
            for st, w, v in (((6, "ltom", .6), (7, "ltom", .45), (14, "htom", .5), (15, "ltom", .6)) if odd else ((6, "ltom", .55), (11, "ltom", .4), (14, "ltom", .55))): o.tom(b, st, w, v, -2)
        if k == "brk":
            for st, w, v in ((0, "ltom", .9), (2, "ltom", .5), (3, "ltom", .8), (5, "htom", .5), (6, "htom", .8), (8, "ltom", .85), (10, "htom", .6), (11, "ltom", .7), (13, "htom", .55)):
                if not (b == 27 and st >= 8): o.tom(b, st, w, v * r.uniform(.93, 1.05), -2)
        if fill:
            if b in (7, 23):
                for st, w, v in ((10, "htom", .6), (12, "htom", .8), (13, "htom", .65), (14, "ltom", .85), (15, "ltom", .8)): o.tom(b, st, w, v, -2)
                o.snare(b, 12, .7)
            elif b == 27:
                for i in range(8): o.march(b, 8 + i, .4 + .07 * i); o.tom(b, 8 + i, "htom" if i % 4 < 2 else "ltom", .45 + .06 * i, -2)
            else:
                for st in (8, 9, 10, 11): o.march(b, st, .5 + .1 * (st - 8), st == 11)
                for st, w, v in ((12, "htom", .85), (13, "htom", .65), (14, "ltom", .9), (15, "ltom", .85)): o.tom(b, st, w, v, -2)
                o.snare(b, 12, .75); o.boom(b, 12, .6)
        # drum line, from the second section on
        if k in ("A2", "A3", "tag") or b in (6, 26):
            for st in range(16):
                if fill and st >= 8: break
                o.march(b, st, LINE[st] * r.uniform(.9, 1.08) * (.95 if k != "A2" else .85), rim=st in (4, 12) and k == "A3")
        elif k == "B":
            for st, v in ((0, .5), (2, .32), (3, .4), (4, .7), (6, .35), (7, .4), (8, .5), (10, .35), (11, .4), (12, .75), (14, .45), (15, .5)):
                if not (fill and st >= 10): o.march(b, st, v)
        # hats: loose, on the beat, so it swaggers
        for st in (range(0, 16, 2) if k != "brk" else (0, 4, 8, 12)):
            if fill and st >= 12: continue
            o.hat(b, st, .8 if st % 4 == 0 else .42, "half" if st % 4 == 0 and k in ("A3", "tag") else "pedal" if k == "brk" else "closed")
        if k in ("A1", "A3", "brk"):
            for st in (0, 4, 8, 12): o.perc("cowbell", b, st, .72 if st % 8 == 0 else .55, .3, .3, .2, .3, tune=-3)
        if k in ("A3", "tag", "B"):
            for st in range(0, 16, 2): o.perc("tamb", b, st, .55 if st in (4, 12) else .3, .42, -.5, .11, .5)
    o.play_hats(.45)

    # ---------------- the low end: tuba, bass guitar and a growl, all one part
    def low(b, st, m, ln, v, slide=0):
        t = s.t(b, st, .001, .0015)
        o.bass(b, st, m, ln, v, "reg", slide)
        o.horn("tuba", b, st, m if m >= 29 else m + 12, ln, v, bus="tuba", scoop=.8)
        s.add("growl", synthbass(r, m, ln * s.step * .92, v, m - slide if slide else None, .8), t, .8)
    for b in range(BARS):
        c, n = CH[b], CH[(b + 1) % BARS]; R, N = ROOT[c], ROOT[n]; up = R + 12 if R + 12 <= 47 else R; five = R + 7 if R + 7 <= 43 else R - 5
        k = sec(b); step = [x for x in range(N - 4, N + 5) if x % 12 in SCALE and x != N and x >= 28]
        a = min(step, key=lambda x: abs(x - (N + (2 if R > N else -2)))); a2 = min(step, key=lambda x: abs(x - (N + (1 if R > N else -1))))
        if k == "brk":
            for st, m, ln, v in ((0, R, 2, 1), (3, R, 2, .9), (6, up if up != R else five, 1.7, .95), (8, five, 1.7, .9), (10, R, 1.6, .85), (12, R, 2, .95)): low(b, st, m, ln, v, 2 if st == 6 else 0)
            low(b, 14, a, 1.6, .8)
        elif k == "B":       # oom-pah, walking
            for st, m, ln, v in ((0, R, 2.6, 1), (4, five, 2, .8), (8, R, 2.4, .92), (11, five, .9, .7)): low(b, st, m, ln, v)
            low(b, 12, a, 1.7, .85); low(b, 14, a2, 1.6, .85)
        else:                # the stomp: 3 + 3 + 2
            low(b, 0, R, 2.6, 1); low(b, 3, R, 2.2, .9); low(b, 6, up if odd_(b) else five, 1.6, .85); low(b, 8, R, 2.4, .95)
            if odd_(b): low(b, 11, five, .9, .7); low(b, 12, a, 1.7, .85); low(b, 14, a2, 1.6, .85)
            else: low(b, 12, R, 1.3, .8); low(b, 14, a, 1.6, .82)

    # ---------------- brass
    def hook(b, who, drop=0, oct_=0, v=.85, lean=False):
        for st, ln, m in hook_notes(HOOK[b % 2], TONES[CH[b]], drop):
            p = -1 if lean and st == 12 else 0
            for w in who: o.horn(w, b, st + p, m + oct_, ln - p, v * (1.08 if st in (0, 6) else .95), scoop=.8)
    def stab(b, st, ln=1, v=.85, fall=0, who=("tp", "tp2", "fh", "tb")):
        q = TRIAD[CH[b]]
        for w, m in zip(who, (q[2], q[1], q[0], q[2] - 12)): o.horn(w, b, st, m, ln, v, fall)
    for b in range(0, 8):
        hook(b, ("tb", "tb2"), 0, -12, .95); hook(b, ("ts",), 0, 0, .7)
        if b >= 4: hook(b, ("fh",), 0, -12, .8); hook(b, ("tp",), 0, 0, .55)
        if b in (3, 7): stab(b, 14, 1.3, .85)
    for b in range(8, 16):
        lean = b % 4 >= 2
        hook(b, ("tp", "ts"), 0, 0, .88, lean); hook(b, ("tb",), 0, -12, .9, lean); hook(b, ("fh",), 1, -12, .75, lean); hook(b, ("tp2",), 1, 0, .7, lean) if b >= 12 else None
        if odd_(b): stab(b, 10, .9, .7)
    MEL = [[(0, 6, 66), (6, 2, 69), (8, 6, 74), (14, 2, 73)], [(0, 6, 73), (6, 2, 69), (8, 5, 64), (14, 2, 69)], [(0, 6, 71), (6, 2, 68), (8, 4, 71), (12, 4, 76)], [(0, 7, 73), (8, 3, 69), (11, 3, 73), (14, 2, 76)],
           [(0, 6, 78), (6, 2, 76), (8, 6, 74), (14, 2, 73)], [(0, 6, 76), (6, 2, 73), (8, 6, 69), (14, 2, 73)], [(0, 4, 74), (4, 4, 73), (8, 4, 71), (12, 4, 74)], [(0, 4, 76), (4, 4, 80), (8, 7, 83)]]
    for i, bar in enumerate(MEL):
        b = 16 + i
        for st, ln, m in bar:
            f = 7 if i == 7 and st == 8 else 0
            o.horn("tp", b, st, m, ln, .84, f, bus="lead", scoop=.5); o.horn("fh", b, st, m - 12, ln, .85, f, bus="lead", gain=1.1)
            if i >= 4: o.horn("ts", b, st, m - 12 if m > 76 else m, ln, .75, f); o.horn("tp2", b, st, m - (4 if (m - 4) % 12 in SCALE else 3), ln, .6, f)
        for st in (2, 6, 10): o.horn("tb", b, st, TRIAD[CH[b]][0] - (0 if st == 6 else 0), 1.2, .6); o.horn("tb2", b, st, TRIAD[CH[b]][1] - 12, 1.2, .6)
    for b in range(24, 28):
        if b in (24, 26):
            for st, ln, m in ((0, 2.6, 0), (3, 2.4, 0), (6, 1.8, 3), (8, 1.8, 2), (10, 1.6, 1), (12, 3.4, 0)):
                m = TONES[CH[b]][m] - 12
                for w in ("tb", "tb2", "fh"): o.horn(w, b, st, m, ln, .92, scoop=1.2, fall=4 if st == 12 else 0)
        else: stab(b, 12, 2 if b == 25 else 1.2, .85)
    for b in range(28, 36):
        lean = b % 4 >= 2
        hook(b, ("tp",), 0, 0, .92, lean); hook(b, ("tp2", "ts"), 1, 0, .8, lean); hook(b, ("tb", "tb2"), 0, -12, .95, lean); hook(b, ("fh",), 2, -12, .75, lean)
        if odd_(b): stab(b, 10, .9, .75)
    for b in (36, 37, 38):
        hook(b, ("tp", "ts"), 0, 0, .9); hook(b, ("tb",), 0, -12, .95); stab(b, 14, 1.3, .8)
    for st, ln, v, f in ((0, 2.4, .95, 0), (3, 2.2, .9, 0), (6, 1.6, .9, 0), (8, 5, 1, 7)): stab(39, st, ln, v, f); o.horn("ts", 39, st, 71, ln, v, f)

    # ---------------- bones: xylophone, doubled quietly by marimba for wood
    def bone(b, st, m, v=.8):
        o.mallet("xylo", "bones", b, st, m, 1.6, v, .25); o.mallet("marimba", "bones", b, st, m - 12, 1.6, v * .7, -.1)
    for b in list(range(0, 16)) + list(range(28, 39)):
        q = BONE[CH[b]]; k = sec(b)
        if k == "A1" and b < 4 and not odd_(b): continue
        for st, i, v in ((13, 1, .6), (14, 2, .7), (15, 3, .85)) if odd_(b) else ((9, 0, .6), (10, 1, .65), (11, 2, .75)): bone(b, st, q[i], v)
        if k in ("A3", "tag"):
            for st, i in ((2, 0), (5, 1), (7, 2)): bone(b, st, q[i], .55)
    for b in (17, 19, 21):
        q = BONE[CH[b]]
        for st, i in ((10, 3), (11, 2), (12, 1), (13, 2)): bone(b, st, q[i], .65)
    SOLO = {25: [(8, 90), (9, 88), (10, 85), (11, 83), (12, 85), (13, 81), (14, 78), (15, 81)], 27: [(0, 80), (1, 83), (2, 88), (3, 83), (4, 80), (5, 83), (6, 88), (8, 92), (9, 88), (10, 83), (11, 88), (12, 90), (13, 92), (14, 93), (15, 95)], 24: [(14, 78), (15, 81)], 26: [(13, 81), (14, 86), (15, 90)]}
    for b, ns in SOLO.items():
        for st, m in ns: bone(b, st, m, .7 + .15 * (st % 4 == 0))
    s.add("fx", riser(r, 8 * s.step * 2, 300, 4500), s.t(27, 0), .16)

    # ---------------- mix
    o.kit_chain(); B = s.bus; pump = duck(s.n, o.kicks, .25, .003, .02, .12)
    bs = comp(eq(B["bass"], ("hp", 34), ("peak", 280, -3, 1)), -18, 4, 14, 110)
    B["bass"] = (bs + eq(sat(bs, 5.0, 1.0), ("hp", 350), ("lp", 2600)) * .3) * pump
    B["tuba"] = sat(comp(eq(B["tuba"], ("hp", 40), ("peak", 250, -1.5, 1), ("peak", 900, 3, .8)), -18, 3, 15, 130), 1.8, .5) * pump
    B["growl"] = sat(eq(B["growl"], ("hp", 36), ("peak", 700, 2, .8), ("lp", 3500)), 2.2, .6) * pump
    B["horns"] = sat(comp(eq(B["horns"], ("hp", 120), ("peak", 260, 1.5, .9), ("peak", 1500, 1, 1), ("high", 7000, -1)), -18, 3, 10, 130), 2.2, .6)
    B["lead"] = sat(comp(eq(B["lead"], ("hp", 150), ("peak", 900, 1, 1)), -18, 3, 10, 130), 1.8, .5)
    B["bones"] = comp(eq(B["bones"], ("hp", 300), ("peak", 2500, -1.5, 1)), -20, 2.5, 5, 90)
    want = dict(kick=-14, boom=-19.5, snare=-17.2, march=-23.5, hats=-29, over=-27, toms=-20, claps=-23, perc=-30, bass=-18, tuba=-18.5, growl=-19, horns=-18.2, lead=-18.8, bones=-22.5, fx=-33)
    small = dict(snare=.3, march=.35, claps=.4, toms=.35, hats=.12, perc=.3, horns=.32, lead=.25, bones=.25, tuba=.12, kick=.05)
    big = dict(snare=.14, claps=.2, toms=.2, boom=.12, march=.12, horns=.28, lead=.34, bones=.26)
    return o.finish(want, small, big, plate_len=1.5, pump=pump, tilt=(("high", 2600, 2.0),))


def odd_(b): return b % 2 == 1
