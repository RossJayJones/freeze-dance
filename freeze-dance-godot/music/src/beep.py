"""Beep: bright electro-pop. D major, 128 bpm, D G Bm A. The old rippling hook on
plucked synths, a talking robot, wide chords, and a real kit and hand claps under it."""
from band import *
from synths import *

NAME, BPM, BARS, SWING = "Beep", 128, 40, .505
SCALE = [2, 4, 6, 7, 9, 11, 1]
SECTIONS = [("ripple hook and robot", 0), ("sliding lead joins", 8), ("B section, wide chords", 16),
            ("robot conversation break", 24), ("big finish", 28), ("tag and turnaround", 36)]
RESTART = [0, 4, 8, 12, 16, 20, 28, 32, 36]
HOOK = ["0235023502350235", "5320532053205320"]
V = voicings(62); TONES = {"D": V["I"], "G": V["IV"], "Bm": V["vi"], "A": V["V"], "F#m": [61, 66, 69, 73, 78, 81]}
A4 = ["D", "G", "Bm", "A"]
CH = A4 * 4 + ["G", "A", "F#m", "Bm", "G", "A", "D", "A"] + ["D", "D", "G", "A"] + A4 * 2 + ["G", "A", "Bm", "A"]
ROOT = {"D": 38, "G": 31, "Bm": 35, "A": 33, "F#m": 30}
PAD = {"D": [57, 62, 66, 69], "G": [55, 59, 62, 67], "Bm": [54, 59, 62, 66], "A": [57, 61, 64, 69], "F#m": [54, 57, 61, 66]}

TOP = [[(0, 3, 78), (3, 3, 78), (6, 2, 76), (8, 4, 74), (12, 2, 76), (14, 2, 78)], [(0, 3, 79), (3, 3, 78), (6, 2, 76), (8, 5, 74), (14, 2, 71)],
       [(0, 3, 74), (3, 3, 74), (6, 2, 76), (8, 4, 78), (12, 2, 76), (14, 2, 74)], [(0, 6, 76), (6, 2, 73), (8, 4, 69)]]
TOP2 = TOP[:3] + [[(0, 3, 76), (3, 3, 79), (6, 2, 81), (8, 6, 81)]]
BTUNE = [[(0, 6, 83), (6, 2, 81), (8, 4, 79), (12, 4, 78)], [(0, 6, 81), (6, 2, 79), (8, 5, 76), (14, 2, 73)], [(0, 6, 78), (6, 2, 76), (8, 4, 73), (12, 4, 69)], [(0, 7, 74), (8, 2, 73), (10, 2, 74), (12, 4, 78)],
         [(0, 6, 83), (6, 2, 81), (8, 4, 79), (12, 4, 83)], [(0, 6, 85), (6, 2, 83), (8, 5, 81), (14, 2, 85)], [(0, 9, 86), (10, 2, 85), (12, 2, 83), (14, 2, 81)], [(0, 3, 81), (3, 3, 79), (6, 5, 76)]]


def build(cache):
    o = Band(BPM, BARS, cache, 128, SWING, CH); s, r = o.s, o.r
    sec = lambda b: "A1" if b < 8 else "A2" if b < 16 else "B" if b < 24 else "brk" if b < 28 else "A3" if b < 36 else "tag"
    HAT = [.55, .22, .5, .28, .7, .22, .55, .34, .55, .2, .5, .26, .72, .26, .55, .36]
    K = dict(f=(165, 54), thump=.55, dur=.27, click=.4, skin=.4)
    for b in range(BARS):
        k, odd, last = sec(b), b % 2, b % 4 == 3; fill = b in (7, 15, 23, 27, 35, 39)
        if b in (0, 8, 16, 28, 36): o.crash(b, 0, .8 if b in (0, 28) else .65)
        if b == 32: o.crash(b, 0, .65, "sizzle")
        for st in (0, 4, 8, 12):
            if not (fill and st == 12 and b in (27, 39)): o.kick(b, st, .95, **K)
        if k != "brk" and not fill:
            if k == "B": o.kick(b, 7, .6, **K)
            else: o.kick(b, 11 if odd else 10, .6, **K)
            if last: o.kick(b, 14, .6, **K)
        # real snare and claps
        if k != "brk" or b == 26:
            for st in (4, 12):
                if fill and st == 12: continue
                o.snare(b, st, .86, "rimshot" if k in ("B", "A3", "tag") else "center", .001, 1.5, dur=.26); o.claps(b, st, .82, 3, noise=.16)
            for st, v in ((7, .26), (15, .3)) if odd else ((9, .26),):
                if not fill: o.snare(b, st, v, "offcenter", .001, 1.5, dur=.2)
        else:
            for st in (4, 12): o.claps(b, st, .8, 4, noise=.16) if not (b == 27 and st == 12) else None
            if odd: [o.claps(b, st, .75, 3) for st in (7, 10)] if b == 25 else None
        if b in (7, 23):
            for st, v in ((12, .85), (13, .5), (14, .7), (15, .8)): o.snare(b, st, v, "center", 0, 1.5, dur=.2)
        if b in (15, 35):
            for st, v in ((10, .5), (12, .85), (14, .7), (15, .6)): o.snare(b, st, v, "center", 0, 1.5, dur=.2)
            o.claps(b, 12, .8)
        if b == 27:
            for i in range(16): o.snare(b, i, .28 + .038 * i, "offcenter" if i < 9 else "center", 0, i * .12, dur=.16)
        if b == 39:
            for st, w, v in ((8, "htom", .7), (9, "htom", .55), (10, "htom", .75), (12, "ltom", .8), (13, "ltom", .65), (14, "ltom", .85), (15, "ltom", .8)): o.tom(b, st, w, v, 3, .3)
            o.snare(b, 12, .75, "center", 0, 1.5); o.kick(b, 12, .85, **K); o.claps(b, 14, .8)
        for st in range(16):
            if fill and st >= 12: continue
            if k == "brk": o.hat(b, st, HAT[st] * .8, "pedal" if st % 4 == 2 else "closed") if st % 2 == 0 else None
            elif k in ("B", "A3"): o.hat(b, st, .74 if st % 4 == 2 else HAT[st] * .85, "half" if st % 4 == 2 else "closed")
            else: o.hat(b, st, HAT[st] + r.uniform(-.05, .05), "half" if st == 14 and last else "closed")
        if k in ("A2", "A3", "tag"):
            for st in range(16): o.shaker(b, st, HAT[st] * .7)
        if k in ("B", "A3", "tag"):
            for st in range(2, 16, 4): o.perc("tamb", b, st, .5, .42, -.5, .11, .5)
        if k in ("brk", "A3") or 12 <= b < 15:       # little hand drums chatter with the robot
            for st, w, v in ((2, "bongoh", .5), (3, "bongoh", .35), (6, "bongol", .6), (9, "bongoh", .4), (11, "bongoh", .55), (14, "bongol", .55), (15, "bongoh", .4)): o.perc(w, b, st, v, .5, .4 if w == "bongoh" else .2, .2)
    o.play_hats(.5)

    # ---------------- bass: rubbery octaves with little slides
    for b in range(BARS):
        c, n = CH[b], CH[(b + 1) % BARS]; R, N = ROOT[c], ROOT[n]; U = R + 12; five = R + 7; k = sec(b)
        near = [x for x in range(26, 52) if x % 12 in SCALE and x != N]; a = min(near, key=lambda x: abs(x - (N + (2 if R > N else -2)) + .1))
        if k == "B": P = [(0, R, 2.5, 1, 0), (3, R, 1, .7, 0), (4, U, 1.5, .8, 0), (6, R, 2, .85, 0), (8, R, 1.5, .95, 0), (10, U, 1.5, .8, 0), (12, five, 1.5, .8, 0), (14, a, 1.7, .8, 0)]
        elif k == "brk": P = [(0, R, 1.8, 1, 0), (3, U, 1.2, .8, 2), (6, R, 1.6, .85, 0), (10, five, 1, .75, 0), (11, U, 1.6, .85, 0), (14, a, 1.6, .75, 0)]
        elif b % 2: P = [(0, R, 1.6, 1, 0), (2, U, .8, .7, 0), (3, R, 1, .7, 0), (6, U, 1.6, .9, 5), (8, R, 1.5, .95, 0), (10, U, .8, .75, 0), (11, five, 1, .75, 0), (12, R, 1.4, .85, 0), (14, a, .9, .8, 0), (15, a, .8, .65, 0)]
        else: P = [(0, R, 1.6, 1, 0), (2, U, .8, .7, 0), (3, R, 1, .7, 0), (6, U, 1.6, .9, 0), (8, R, 1.5, .95, 0), (10, U, .8, .75, 0), (11, R, 1, .75, 0), (14, a, 1.6, .85, 3)]
        for st, m, ln, v, sl in P: s.add("bass", synthbass(r, m, ln * s.step * .9, v, m - sl if sl else None, 1 if k != "B" else .7), s.t(b, st, 0, .0012), 1)

    # ---------------- the hook: rippling plucks, with the accents making the rhythm
    ACC = [1, .45, .55, .92, .5, .5, .95, .45, .9, .5, .55, .95, .5, .6, .9, .5]
    for b in range(BARS):
        k = sec(b); T = TONES[CH[b]]
        if k == "B" and b < 20 or k == "brk": continue
        up = 0
        for st, ln, m in hook_notes(HOOK[b % 2], T):
            v = ACC[st] * r.uniform(.92, 1.05) * (.75 if k == "B" else 1); br = .55 + .45 * ((b % 4) * 16 + st) / 64 if k != "A3" else 1
            t = s.t(b, st, 0, .0012)
            s.add("pluck", pluck(r, m, .07 + .05 * v, v, br), t, 1, .5 * np.sin(st * 2.4 + b))
            if k in ("A3", "tag") and ACC[st] > .85: s.add("pluck", pluck(r, m + 12, .06, v * .5, 1), t, 1, -.4)
        # a round, woody note under each accent keeps it from being all machine
        if k != "B":
            for st, ln, m in hook_notes(HOOK[b % 2], T):
                if ACC[st] > .85: o.mallet("marimba", "wood", b, st, m, 1.5, ACC[st] * .8, .15)

    # ---------------- wide chords, pumping against the kick
    for b in range(BARS):
        k, p = sec(b), PAD[CH[b]]
        if k == "B": s.add("saws", supersaw(r, p, 15.6 * s.step, .85, 900, 5200), s.t(b, 0), 1)
        elif k in ("A1", "A2"):
            for st, ln, v in ((0, 1.4, .6), (3, 1.4, .62), (6, 2.4, .7), (11, 1.2, .5)) if b % 2 == 0 else ((2, 1.2, .55), (6, 2.4, .7), (10, 1.2, .55), (12, 2.5, .6)): s.add("saws", supersaw(r, p[:3], ln * s.step, v, 700, 3000, .02), s.t(b, st, 0, .002), 1)
        elif k in ("A3", "tag"):
            for st, ln, v in ((0, 2.8, .9), (3, 2.7, .85), (6, 5.5, .9), (12, 3.5, .8)): s.add("saws", supersaw(r, p, ln * s.step, v, 900, 5000, .02), s.t(b, st, 0, .0015), 1)
        elif b % 2 == 0:
            for st in (0, 6): s.add("saws", supersaw(r, p, 1.3 * s.step, .7, 700, 3500, .01), s.t(b, st), 1)

    # ---------------- lead and robot
    def sing(bars, tune, fn, bus, up=0, v=1.0, gain=1.0, **kw):
        t0 = s.t(bars[0], 0); ns = [(max(0, s.t(b, st, 0, .003) - t0), ln * s.step - (.012 if ln > 2 else .025), m + up, v * r.uniform(.86, 1) * (1 if st % 8 in (0, 3) else .9)) for b, bar in zip(bars, tune) for st, ln, m in bar]
        s.add(bus, fn(r, ns, len(bars) * 16 * s.step + .2, **kw), t0, gain)
    third = lambda m: next(x for x in range(m - 3, m - 6, -1) if x % 12 in SCALE)
    for a in (8, 28): sing(range(a, a + 4), TOP, lead, "lead"); sing(range(a + 4, a + 8), TOP2, lead, "lead")
    for a in (28, 32): sing(range(a, a + 4), [[(st, ln, third(m)) for st, ln, m in bar] for bar in (TOP if a == 28 else TOP2)], lead, "lead2", wide=.12)
    sing(range(16, 24), BTUNE, lead, "lead"); sing(range(20, 24), [[(st, ln, third(m)) for st, ln, m in bar] for bar in BTUNE[4:]], lead, "lead2", wide=.12)
    sing(range(36, 40), [[(0, 3, 79), (3, 3, 78), (6, 2, 76), (8, 4, 74), (12, 4, 71)], [(0, 3, 76), (3, 3, 74), (6, 2, 73), (8, 4, 69), (12, 4, 73)], [(0, 3, 74), (3, 3, 76), (6, 2, 78), (8, 4, 78), (12, 4, 81)], [(0, 3, 81), (3, 3, 81), (6, 2, 79), (8, 4, 76)]], lead, "lead")
    def say(b, ns, vow, v=.9): sing([b], [ns], robot, "robot", v=v, vowels=vow)
    for b in (1, 5): say(b, [(8, 1.7, 62), (10, 1.7, 67), (12, 1.5, 71), (14, 1.8, 74)], ["ua", "oa", "ui", "ae"])
    for b in (3,): say(b, [(6, 1, 69), (7, 1, 69), (8, 2, 73), (11, 1, 69), (12, 3, 64)], ["a", "a", "ai", "o", "ou"])
    say(7, [(4, 1, 64), (5, 1, 69), (6, 2, 73), (8, 1, 69), (9, 1, 73), (10, 4, 76)], ["o", "a", "ae", "o", "a", "aui"])
    for b in (11, 15): say(b, [(12, 1, 69), (13, 1, 69), (14, 1.8, 73)], ["a", "o", "ai"], .8)
    say(24, [(0, 2, 62), (3, 2, 62), (6, 2, 66), (8, 1, 69), (9, 1, 69), (10, 3, 66)], ["oa", "oa", "ai", "e", "e", "ao"])
    say(25, [(12, 1.4, 69), (14, 1.6, 74)], ["ui", "ui"])
    say(26, [(0, 2, 67), (3, 2, 67), (6, 2, 71), (8, 1, 74), (9, 1, 74), (10, 3, 71)], ["oa", "oa", "ai", "e", "e", "ao"])
    say(27, [(0, 1, 69), (2, 1, 69), (4, 1, 73), (6, 1, 73), (8, 1, 76), (9, 1, 76), (10, 1, 76), (11, 1, 76), (12, 3.5, 81)], ["a", "o"] * 4 + ["ui"])
    for b in (29, 33): say(b, [(12, 1.5, 62), (14, 1.6, 67)], ["ua", "ai"], .75)
    say(37, [(12, 1.5, 64), (14, 1.6, 69)], ["ua", "ai"], .75)
    # computer chirps answer in the gaps
    def chirp(b, ns):
        for st, m in ns:
            n = int(.055 * SR); f = hz(m) * np.ones(n + 1500); x = lowpass((osc(f, "pulse", .5) * env(n + 1500, .001, .05, .5, .03, .055)).astype(np.float32), np.full(n + 1500, 4200.), .1)
            s.add("chirp", x * .3, s.t(b, st, 0, .001), 1, r.uniform(-.7, .7))
    for b, up in ((25, 0), (27, 0)):
        if b == 25: chirp(b, [(0, 86), (1, 81), (2, 78), (3, 81), (4, 86), (6, 90), (8, 86), (9, 90), (10, 93)])
    for b in (10, 14, 18, 22, 30, 34): chirp(b, [(13, 86), (14, 90), (15, 93)] if CH[b] in ("Bm", "D") else [(13, 85), (14, 90), (15, 93)])
    for b in (2, 6): chirp(b, [(8, 86), (9, 90), (11, 86), (12, 93)])
    s.add("fx", riser(r, 8 * s.step * 2, 500, 7500), s.t(27, 0), .16); s.add("fx", riser(r, 8 * s.step, 500, 7000), s.t(15, 8), .10); s.add("fx", riser(r, 8 * s.step, 500, 7000), s.t(23, 8), .10)

    # a stutter into two of the section changes: the synths catch on one slice
    B = s.bus; cell = int(round(s.step * SR))
    for b in (15, 35):
        a = int(round((b * 16 + 12) * s.step * SR))
        for k in ("pluck", "lead", "saws"):
            cut = fade(B[k][a:a + cell].copy(), .002, .006, 1); cut2 = fade(B[k][a:a + cell // 2].copy(), .002, .006, 1)
            for i in range(2): B[k][a + i * cell:a + (i + 1) * cell] = cut
            for i in range(4): B[k][a + 2 * cell + i * (cell // 2):a + 2 * cell + i * (cell // 2) + len(cut2)] = cut2 * (.6 + .13 * i)

    # ---------------- mix
    o.kit_chain(); pump = duck(s.n, o.kicks, .45, .003, .03, .17); soft = 1 - (1 - pump) * .5
    B["bass"] = comp(eq(B["bass"], ("hp", 34), ("peak", 250, -2, 1), ("peak", 900, 1.5, .8)), -18, 4, 10, 110) * pump
    B["pluck"] = eq(B["pluck"], ("hp", 220), ("peak", 3200, -1.5, 1), ("high", 8000, -2)) * soft
    B["wood"] = eq(B["wood"], ("hp", 220))
    B["saws"] = eq(B["saws"], ("hp", 190), ("peak", 420, -2, 1), ("high", 7000, -2)) * pump
    B["lead"] = sat(comp(eq(B["lead"], ("hp", 220), ("peak", 2800, -1.5, 1)), -20, 3, 8, 120), 1.5, .5) * soft
    B["lead2"] = eq(B["lead2"], ("hp", 250), ("high", 5000, -2)) * soft
    B["robot"] = comp(eq(chorus(B["robot"], .0015, .9, .4), ("hp", 200), ("peak", 3000, -1, 1)), -20, 3, 6, 100)
    B["chirp"] = eq(B["chirp"], ("hp", 400), ("lp", 7500))
    want = dict(kick=-14.4, snare=-18, hats=-29.5, over=-28, toms=-21, claps=-22, perc=-29.5, bass=-15.5, pluck=-20.5, wood=-25.5, saws=-22.5, lead=-20.3, lead2=-25.5, robot=-20, chirp=-28, fx=-32)
    small = dict(snare=.25, claps=.35, toms=.3, hats=.12, perc=.3, wood=.25, robot=.15, pluck=.08)
    big = dict(snare=.1, claps=.16, toms=.12, pluck=.2, saws=.14, lead=.28, lead2=.35, robot=.2, chirp=.4, wood=.15)
    return o.finish(want, small, big, echo=(dict(pluck=.16, lead=.2, robot=.16, chirp=.4), 3), pump=pump, tilt=(("low", 55, -1.0), ("peak", 750, -1.2, .8), ("high", 2400, 2.6), ("high", 9000, -3.0)))
