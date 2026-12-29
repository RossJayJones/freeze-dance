"""Pip: bubbly disco. E major, 122 bpm, A E B C#m. Marimba and flute with the hook,
sweeping strings, scratchy clean guitar, octave bass, piano, congas and bubbles."""
from band import *
from synths import blip

NAME, BPM, BARS, SWING = "Pip", 122, 40, .52
SCALE = [4, 6, 8, 9, 11, 1, 3]
SECTIONS = [("disco groove, marimba and flute hook", 0), ("strings take the hook", 8), ("B section, sweeping strings", 16),
            ("bubble and conga break", 24), ("big finish", 28), ("tag and turnaround", 36)]
RESTART = [0, 4, 8, 12, 16, 20, 28, 32, 36]
HOOK = ["4...3...2.3.4...", "5...4...3.2.1..."]
V = voicings(64); TONES = {"A": V["IV"], "E": V["I"], "B": V["V"], "C#m": V["vi"]}
A4 = ["A", "E", "B", "C#m"]
CH = A4 * 4 + ["A", "B", "G#m7", "C#m", "F#m7", "B", "E", "B"] + ["A", "A", "B", "B"] + A4 * 2 + ["A", "B", "C#m", "B"]
ROOT = {"A": 33, "E": 28, "B": 35, "C#m": 37, "G#m7": 32, "F#m7": 30}
GTR = {"A": [64, 69, 73], "E": [64, 68, 71], "B": [63, 66, 71], "C#m": [64, 68, 73], "G#m7": [63, 66, 71], "F#m7": [64, 69, 73]}
PNO = {"A": [57, 61, 64, 69], "E": [56, 59, 64, 68], "B": [54, 59, 63, 66], "C#m": [56, 61, 64, 68], "G#m7": [56, 59, 63, 66], "F#m7": [57, 61, 64, 66]}
E_SCALE = [m for m in range(52, 97) if m % 12 in SCALE]


def build(cache):
    o = Band(BPM, BARS, cache, 122, SWING, CH); s, r = o.s, o.r
    sec = lambda b: "A1" if b < 8 else "A2" if b < 16 else "B" if b < 24 else "brk" if b < 28 else "A3" if b < 36 else "tag"
    HAT = [.5, .2, 0, .25, .55, .2, 0, .3, .5, .2, 0, .25, .55, .22, 0, .32]
    K = dict(f=(125, 55), thump=.36, dur=.22)
    for b in range(BARS):
        k, odd, last = sec(b), b % 2, b % 4 == 3; fill = b in (7, 15, 23, 27, 35, 39)
        if b in (0, 8, 16, 28, 36): o.crash(b, 0, .8 if b in (0, 28) else .65)
        if b in (20, 32): o.crash(b, 0, .6, "sizzle")
        for st in (0, 4, 8, 12):
            if not (fill and st == 12 and b in (27, 39)): o.kick(b, st, .95 if st % 8 == 0 else .88, **K)
        if k != "brk":
            o.snare(b, 4, .8, "center", .002, .5); o.claps(b, 4, .75)
            if not fill: o.snare(b, 12, .84, "center", .002, .5); o.claps(b, 12, .8)
            for st, v in ((7, .24), (15, .28)) if odd else ((10, .22),):
                if not fill: o.snare(b, st, v, "offcenter", .001, .5)
        else:
            o.claps(b, 4, .75, 4)
            if b != 27: o.claps(b, 12, .8, 4)
            if b == 25: [o.claps(b, st, .75, 3) for st in (6, 8, 10)]
        # fills: disco tom runs
        if b in (7, 23):
            for st, v in ((12, .8), (14, .6), (15, .75)): o.snare(b, st, v, "center", 0, .5)
        if b in (15, 35):
            for st, w, v in ((12, "htom", .8), (13, "htom", .65), (14, "ltom", .8), (15, "ltom", .72)): o.tom(b, st, w, v, 2, .35)
            o.snare(b, 12, .75, "center", 0, .5)
        if b == 27:
            for i in range(12): o.snare(b, 4 + i, .3 + .045 * i, "offcenter" if i < 6 else "center", 0, .5, dur=.2)
        if b == 39:
            for st, w, v in ((8, "htom", .75), (9, "htom", .6), (10, "htom", .75), (11, "htom", .6), (12, "ltom", .85), (13, "ltom", .65), (14, "ltom", .8), (15, "ltom", .75)): o.tom(b, st, w, v, 2, .35)
            o.snare(b, 12, .75, "center", 0, .5); o.kick(b, 12, .85, **K)
        # the disco hat: tss on every offbeat
        for st in range(16):
            if fill and st >= 12: continue
            if st % 4 == 2: o.hat(b, st, .82 if k != "brk" else .6, "34" if k != "brk" else "half")
            elif HAT[st] and (k != "brk" or st % 4 == 0): o.hat(b, st, HAT[st] + r.uniform(-.04, .04))
        for st, w, v in ((0, "conga", .4), (2, "conga", .5), (3, "conga", .38), (6, "tumba", .62), (7, "tumba", .5), (9, "conga", .36), (10, "conga", .55), (11, "conga", .4), (13, "conga", .42), (14, "tumba", .64), (15, "tumba", .52)):
            if not (fill and st >= 12) or k == "brk": o.perc(w, b, st, v * (1.1 if k == "brk" else .9) * r.uniform(.93, 1.06), .5, -.4 if w == "conga" else -.15, .3)
        if k in ("A2", "B", "A3", "tag"):
            for st in range(16): o.shaker(b, st, (.5 if st % 4 == 2 else .28))
        if k in ("B", "A3", "tag"):
            for st in (4, 12): o.perc("tamb", b, st, .6, .42, .55, .12, .5)
        if k == "brk":
            for st in (0, 3, 6, 10, 12): o.perc("cowbell", b, st, .55, .28, .35, .15, .3, tune=2)
    o.play_hats(.24)

    # ---------------- bass: disco octaves with a walk into each change
    for b in range(BARS):
        c, n = CH[b], CH[(b + 1) % BARS]; R, N = ROOT[c], ROOT[n]; U = R + 12; k = sec(b); five = R + 7
        near = [x for x in range(28, 50) if x % 12 in SCALE and x != N]; d = 1 if R > N else -1
        a1 = min(near, key=lambda x: abs(x - (N + 3.6 * d))); a2 = min((x for x in near if x != a1), key=lambda x: abs(x - (N + 1.8 * d)))
        if k == "brk":
            for st, m, ln, v, kd in ((0, R, 1.8, .95, "reg"), (3, U, 1, .8, "st"), (4, U, 1, .7, "st"), (6, five, 1.6, .85, "reg"), (8, R, 1.7, .9, "reg"), (10, U, 1, .85, "st"), (11, U - 2, 1, .7, "st"), (12, five, 1.6, .85, "reg"), (14, a1 if CH[b] != n else five - 2, 1, .8, "reg"), (15, a2 if CH[b] != n else five, 1, .75, "reg")): o.bass(b, st, m, ln, v, kd)
        elif k == "B":
            for st, m, ln, v, kd in ((0, R, 1.8, .95, "reg"), (2, U, 1.3, .8, "st"), (4, R, 1.7, .82, "reg"), (6, U, 1.4, .85, "st"), (8, five, 1.8, .85, "reg"), (10, U, 1.4, .82, "st"), (12, a1, 1.8, .85, "reg"), (14, a2, 1.8, .85, "reg")): o.bass(b, st, m, ln, v, kd)
        else:
            for st, m, ln, v, kd in ((0, R, 1.7, .95, "reg"), (2, U, 1.2, .84, "st"), (3, R, .5, .4, "ghost"), (4, R, 1.6, .82, "reg"), (6, U, 1.2, .86, "st"), (7, R, .5, .4, "ghost"), (8, R, 1.6, .9, "reg"), (10, U, 1, .85, "st"), (11, U, .8, .62, "st")): o.bass(b, st, m, ln, v, kd)
            if b % 2: o.bass(b, 12, a1, 1.7, .85); o.bass(b, 14, a2, 1.7, .86, slide=1)
            else: o.bass(b, 12, five, 1.5, .8); o.bass(b, 14, a2, 1.6, .82)

    # ---------------- guitar: clean sixteenth-note chops
    for b in range(BARS):
        g = GTR[CH[b]]; k = sec(b)
        if k == "brk":
            for st in (2, 3, 6, 10, 11, 14): o.chuck("gtr", b, st, g, .5)
            continue
        for st, c in enumerate("CxxCxxCxxxCxCxCx" if b % 2 == 0 else "xxCxxCxxCxCxxCxx"):
            if c == "C": o.strum("gtr", b, st, g, .75, (.8 if st % 4 == 2 else .7) * (.9 if k == "B" else 1), st % 2)
            else: o.chuck("gtr", b, st, g, .3 + .15 * (st % 4 == 0))
        if k in ("B", "A3"):       # a second guitar rolls the chord
            for st, i in ((0, 0), (3, 1), (6, 2), (8, 1), (11, 2), (14, 1)): s.note("gtr2", r"guitar/samples/bridge/[A-G]#?\d_s\d_soft", g[i], s.t(b, st, .002, .003), 3 * s.step, .7, .8, .0, rel=.12, spread=2)

    # ---------------- piano: bright offbeat chords, octaves in the chorus
    for b in range(BARS):
        p, k = PNO[CH[b]], sec(b)
        if k == "brk": continue
        if k == "B": o.keys("piano", "piano", b, 0, p, 5.5, .7); o.keys("piano", "piano", b, 6, p, 3, .62); o.keys("piano", "piano", b, 10, p, 5, .68)
        else:
            for st, ln, v in ((2, 1.3, .7), (6, 1.3, .74), (10, 1.3, .7), (13, 1, .55), (14, 1.4, .7)) if b % 2 else ((2, 1.3, .7), (5, 1, .55), (6, 1.6, .74), (10, 1.3, .7), (14, 1.3, .72)): o.keys("piano", "piano", b, st, p[1:] + ([p[1] + 12] if k in ("A3", "tag") else []), ln, v)

    # ---------------- the hook
    def hook(b, play, skip_last=False):
        for st, ln, m in hook_notes(HOOK[b % 2], TONES[CH[b]]): play(b, st, ln, m)
    def mar(b, st, ln, m):
        v = .85 if st % 8 == 0 else .72
        o.mallet("marimba", "mallets", b, st, m, 2, v, -.2)
        if ln >= 4 and st % 8 == 4: o.mallet("marimba", "mallets", b, st + 2, m, 1.5, .45, -.2); o.mallet("marimba", "mallets", b, st + 3, m, 1.5, .55, -.2)   # bounce
    def flu(b, st, ln, m): o.flute(b, st, m, min(ln, 3.4) if ln > 2 else ln * .9, .78)
    def stl(v, up=0, low=True):
        def f(b, st, ln, m):
            o.strings(b, st, m + up, ln * .95, v, scoop=.3)
            if low: o.strings(b, st, m - 12 + up, ln * .95, v * .85, low=True)
        return f
    def run(b, st0, n, top, v=.6, gain=1.0):
        i = E_SCALE.index(top)
        for j in range(n): o.strings(b, st0 + j, E_SCALE[i - n + 1 + j], .95, v + .25 * j / n, bite=gain)
    for b in range(0, 8): hook(b, mar); hook(b, flu)
    for b in (2, 6): o.strings(b, 0, 71, 8, .5); o.strings(b, 8, 75, 7.6, .55, low=True)
    run(3, 12, 4, 80); run(7, 10, 6, 80, .6)
    for b in (0, 4): o.strings(b, 0, 69, 15, .42, low=True, bite=0)
    for b in (1, 5): o.strings(b, 0, 68, 15, .42, low=True, bite=0)
    for b in range(8, 16): hook(b, stl(.85, -12 if b < 12 else 0, b >= 12))
    for b in (9, 13):          # flute and marimba answer
        for st, m in ((12, 76), (13, 80), (14, 83), (15, 88)): o.flute(b, st, m, .9, .7); o.mallet("marimba", "mallets", b, st, m - 12, 1.5, .6)
    for b in (11, 15):
        for st, m in ((9, 73), (10, 76), (11, 80), (12, 85), (14, 88)): o.flute(b, st, m, 1.2, .7); o.mallet("marimba", "mallets", b, st, m - 12, 1.5, .62)
    MEL = [[(0, 6, 73), (6, 2, 76), (8, 6, 81), (14, 2, 80)], [(0, 6, 78), (6, 2, 75), (8, 6, 71), (14, 2, 73)], [(0, 6, 75), (6, 2, 78), (8, 6, 83), (14, 2, 80)], [(0, 8, 76), (8, 4, 73), (12, 4, 76)],
           [(0, 6, 81), (6, 2, 80), (8, 6, 78), (14, 2, 76)], [(0, 6, 75), (6, 2, 76), (8, 6, 78), (14, 2, 80)], [(0, 8, 83), (8, 4, 80), (12, 4, 76)], [(0, 9.5, 83)]]
    for i, bar in enumerate(MEL):
        for st, ln, m in bar:
            stl(.85)(16 + i, st, ln, m)
            if i >= 4: o.flute(16 + i, st, m, ln * .92, .6)
    run(23, 10, 6, 88, .6)
    for b in range(16, 23):    # vibraphone sparkle under the strings
        t = TONES.get(CH[b], [68, 71, 75, 80, 83, 87] if CH[b] == "G#m7" else [66, 69, 73, 78, 81, 85])
        for st, i in ((2, 1), (5, 2), (8, 3), (10, 4), (13, 3)): o.mallet("vibes", "mallets", b, st, t[i], 4, .5, .4, .8, .5)
    for b in (24, 26):         # break: strings stab, marimba chatters back
        q = GTR[CH[b]]
        for st in (0, 3, 6): [o.strings(b, st, m, 1.2, .85, low=m < 66) for m in (q[2], q[0])]
        for st, m in ((8, 0), (9, 1), (10, 2), (11, 3), (12, 2), (14, 4)): o.mallet("marimba", "mallets", b, st, TONES[CH[b]][m], 1.5, .8, -.1)
    for st, m in ((0, 85), (2, 81), (3, 76), (6, 73), (7, 76), (8, 81), (11, 76), (12, 73), (14, 69)): o.mallet("marimba", "mallets", 25, st, m, 1.5, .8, -.1)
    run(27, 4, 12, 83, .5)
    for b in range(28, 36):
        hook(b, mar); hook(b, stl(.88)); hook(b, lambda b, st, ln, m: o.flute(b, st, m, min(ln, 3.6) if ln > 2 else ln * .9, .72))
        hook(b, lambda b, st, ln, m: o.mallet("glock", "glock", b, st, m if m >= 80 else m + 12, 3, .6, .3, 1, .5))
    TAG = {36: [(0, 4, 81), (4, 4, 76), (8, 2, 73), (10, 2, 76), (12, 4, 81)], 37: [(0, 4, 83), (4, 4, 78), (8, 2, 75), (10, 2, 78), (12, 4, 83)], 38: [(0, 4, 85), (4, 4, 80), (8, 2, 76), (10, 2, 80), (12, 4, 85)], 39: [(0, 2, 83), (3, 2, 83), (6, 2, 83)]}
    for b, ns in TAG.items():
        for st, ln, m in ns: mar(b, st, ln, m); stl(.88)(b, st, ln, m); o.flute(b, st, m, min(ln, 3.6) if ln > 2 else ln * .9, .72)
    run(39, 8, 8, 88, .55)

    # ---------------- bubbles: they rise off the ends of phrases
    def bubbles(b, sts, base, v=.7):
        for i, st in enumerate(sts): s.add("bubbles", blip(base[i % len(base)] - 12, v * r.uniform(.75, 1), r.uniform(4, 9), r.uniform(.06, .1)), s.t(b, st, 0, .004), 1, r.uniform(-.8, .8))
    for b in range(BARS):
        q = TONES.get(CH[b], [68, 71, 75, 80]); k = sec(b)
        if k in ("A1", "A3") and b % 2: bubbles(b, (9, 11, 13.5, 14, 15), q[1:])
        elif k == "brk": bubbles(b, (1, 2.5, 4, 5, 7, 9.5, 10, 13, 13.5, 15), q[1:], .85)
        elif k == "A2" and b % 4 == 1: bubbles(b, (5, 6.5, 7), q[2:])
        elif k == "tag": bubbles(b, (6, 7, 14, 15), q[2:], .6)
    s.add("fx", riser(r, 8 * s.step * 2, 500, 7000), s.t(27, 0), .16)

    # ---------------- mix
    o.kit_chain(); B = s.bus; pump = duck(s.n, o.kicks, .3, .003, .02, .13); soft = 1 - (1 - pump) * .5
    bs = comp(eq(B["bass"], ("hp", 36), ("peak", 95, 1.5, .9), ("peak", 280, -3, 1)), -18, 4, 12, 110)
    B["bass"] = (bs + eq(sat(bs, 5.0, 1.0), ("hp", 350), ("lp", 3200)) * .35) * pump
    B["gtr"] = comp(eq(B["gtr"], ("hp", 220), ("peak", 420, -2, 1), ("peak", 2600, 1.5, 1), ("high", 7500, -1)), -20, 3, 6, 90) * np.array([1, .35], np.float32)
    B["gtr2"] = chorus(eq(B["gtr2"], ("hp", 220), ("peak", 400, -2, 1)), .002, .6, .6) * np.array([.4, 1], np.float32)
    B["piano"] = comp(eq(B["piano"], ("hp", 200), ("peak", 380, -3, 1), ("peak", 2500, 1.5, 1)), -20, 3, 10, 110) * soft
    B["strings"] = comp(eq(B["strings"], ("hp", 200), ("peak", 450, -1.5, 1), ("peak", 2800, -1.5, .9), ("high", 7000, 1)), -20, 2.5, 15, 150) * soft
    B["flute"] = comp(eq(B["flute"], ("hp", 350), ("peak", 2600, -1.5, 1)), -20, 2.5, 10, 120)
    B["mallets"] = comp(eq(B["mallets"], ("hp", 200), ("peak", 3200, 1.5, 1)), -20, 2.5, 8, 100)
    B["glock"] = eq(B["glock"], ("hp", 600), ("high", 6000, -3))
    want = dict(kick=-14.3, snare=-18, hats=-29, over=-28, toms=-21, claps=-23.5, perc=-26, bass=-15.2, gtr=-24.5, gtr2=-29, piano=-25.5, strings=-20.8, flute=-23, mallets=-21.6, glock=-31, bubbles=-26, fx=-33)
    small = dict(snare=.28, claps=.35, toms=.3, hats=.12, perc=.3, gtr=.2, gtr2=.2, piano=.2, strings=.25, flute=.2, mallets=.22)
    big = dict(snare=.1, claps=.16, toms=.12, strings=.34, flute=.34, mallets=.2, glock=.3, bubbles=.35, piano=.14, gtr2=.2)
    return o.finish(want, small, big, echo=(dict(flute=.14, bubbles=.3, mallets=.06), 3), plate_len=1.5, pump=pump, tilt=(("peak", 720, -2.4, .8), ("low", 60, 1.2), ("high", 9000, -1.5)))
