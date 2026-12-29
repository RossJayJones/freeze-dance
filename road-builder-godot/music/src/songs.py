"""Road Builder's three tunes, the web game's own, played by a small band instead of plain tones.

The tunes, chords, tempos, keys and bass lines below are copied from the web page's SONGS, and every bar of the melody is played as it
was written. What's new is who plays it, how, and how the eight bars build up over three times round.
A bar is written as eight half-beats: a number is a note, in semitones above the key, and "-" holds it."""
from band import *

SONGS = {
    "bulldozer_bounce": dict(name="Bulldozer bounce", bpm=116, key=0, swing=.56,
        prog=[[0, [0, 4, 7]], [-5, [-1, 2, 7]], [-3, [0, 4, 9]], [-7, [0, 5, 9]]],
        tune="4 7 4 7 12 - 7 -|2 7 11 14 11 - 7 -|0 4 9 12 16 - 12 9|9 7 5 4 2 - - -|7 - 7 4 7 - 12 -|11 - 11 7 14 - 11 -|12 11 9 7 4 7 9 -|5 4 2 4 0 - - -",
        bass={0: 0, 3: 0, 4: 7, 6: 12}),
    "digger_boogie": dict(name="Digger boogie", bpm=128, key=2, swing=.62,
        prog=[[0, [0, 4, 7]], [5, [0, 5, 9]], [0, [0, 4, 7]], [7, [-1, 2, 7]], [0, [0, 4, 7]], [5, [0, 5, 9]], [7, [-1, 2, 7]], [0, [0, 4, 7]]],
        tune="0 - 4 - 7 - 4 -|5 - 9 - 12 - 9 -|7 7 4 4 0 - 4 -|2 - 7 - 11 - - -|12 - 7 - 4 - 7 -|9 - 5 - 9 12 - -|11 - 7 - 2 - 7 -|4 2 0 - - - - -",
        bass={0: 0, 2: 4, 4: 7, 6: 9}),
    "sunny_stroll": dict(name="Sunny stroll", bpm=96, key=-3, swing=.54,
        prog=[[0, [0, 4, 7]], [-3, [0, 4, 9]], [-7, [0, 5, 9]], [-5, [-1, 2, 7]]],
        tune="7 - - 9 7 - 4 -|9 - - 12 9 - 4 -|5 - 9 - 12 - 9 -|7 - - - 2 - - -|4 - 7 - 12 - 11 -|9 - 12 - 16 - - -|14 - 12 - 9 - 5 -|7 - 11 - 14 - - -",
        bass={0: 0, 4: 7}),
}
BARS = 24                                # three times round
WARM = (("low", 110, 2.5), ("peak", 900, -2.5, .6))      # kinder to a TV's small speakers


class Tune:
    def __init__(self, k, cache, seed):
        z = self.z = SONGS[k]
        self.bars = [b.split(" ") for b in z["tune"].split("|")]
        self.o = Band(z["bpm"], BARS, cache, seed, z["swing"], None)

    def melody(self, b):
        """[(16th step, length in 16ths, midi)] for a bar"""
        t = self.bars[b % 8]; out = []
        for i, c in enumerate(t):
            if c != "-":
                j = 1
                while i + j < 8 and t[i + j] == "-": j += 1
                out.append((i * 2, j * 2, 72 + self.z["key"] + int(c)))
        return out

    def chord(self, b, lift=0):
        return [60 + self.z["key"] + n + lift for n in self.z["prog"][b % len(self.z["prog"])][1]]

    def under(self, b, m):
        """The chord note next below a melody note, for a second voice"""
        q = [n + 12 * k for n in self.chord(b) for k in (-1, 0, 1, 2)]
        return max(n for n in q if n <= m - 3)

    def low(self, b, n):
        m = 36 + self.z["key"] + self.z["prog"][b % len(self.z["prog"])][0] + n
        return m + 12 if m < 28 else m


# ---------------------------------------------------------------- a jaunty yard band: tuba, trombone, trumpet, sax and wooden bars
def bulldozer_bounce(cache):
    u = Tune("bulldozer_bounce", cache, 116); o, z = u.o, u.z
    for b in range(BARS):
        turn, odd, fill = b // 8, b % 2, b % 8 == 7
        if b % 8 == 0: o.crash(b, 0, .6)
        for st in (0, 8): o.kick(b, st, .9)
        if odd and not fill: o.kick(b, 14, .5)
        for st in (4, 12):
            if not (fill and st == 12): o.snare(b, st, .62)
            if turn: o.claps(b, st, .6, 3)
        if fill:
            for st, w, v in ((10, "htom", .55), (12, "htom", .7), (13, "htom", .5), (14, "ltom", .8)): o.tom(b, st, w, v)
        for st in range(0, 16, 2): o.hat(b, st, .55 if st % 4 == 0 else .4, "half" if turn == 2 and st % 4 == 2 else "closed")
        for st in range(0, 16, 4): o.perc("cowbell", b, st + 2, .4, .22, .35, .15, .3)
        for st, n in z["bass"].items():
            m = u.low(b, n if n < 12 else 0) + (12 if n == 12 else 0)
            o.bass(b, st * 2, m, 1.7 if st in (3, 6) else 2.6, .85 if st == 0 else .72)
            if st in (0, 4): o.horn("tuba", b, st * 2, m, 2.6, .85, bus="tuba")
        q = u.chord(b)                   # the off-beats: a muted guitar and, later, short horns
        for st in (4, 12): o.strum("gtr", b, st, [n for n in q], 1.6, .62, pan=.4)
        for st in (2, 6, 10, 14): o.chuck("gtr", b, st, q[:2], .45, .4)
        if turn == 2:
            for st in (4, 12):
                for w, n in zip(("tb", "fh"), (q[0] - 12, q[1])): o.horn(w, b, st, n, 1.4, .62, bus="stabs")
        for st, ln, m in u.melody(b):
            v = .85 if st % 8 == 0 else .74
            if turn == 0:                # marimba and a tenor sax below it
                o.mallet("marimba", "mal", b, st, m, ln, v); o.mallet("marimba", "mal", b, st, m - 12, ln, v * .6)
                o.horn("ts", b, st, m - 12, ln, v * .8, bus="lead2", scoop=.4)
            elif turn == 1:              # the trumpet has it, with the marimba still along
                o.horn("tp", b, st, m, ln, v, bus="lead", scoop=.5); o.mallet("marimba", "mal", b, st, m, ln, v * .6)
                if b % 8 >= 4: o.horn("ts", b, st, u.under(b, m), ln, v * .7, bus="lead2", scoop=.4)
            else:                        # everybody
                o.horn("tp", b, st, m, ln, v, bus="lead", scoop=.5); o.horn("ts", b, st, u.under(b, m), ln, v * .8, bus="lead2", scoop=.4)
                o.horn("tb", b, st, m - 12, ln, v * .75, bus="lead2", scoop=.8); o.mallet("xylo", "mal", b, st, m + 12, ln, v * .55, .2)
    o.play_hats(.3); o.kit_chain(); B = o.s.bus
    B["bass"] = comp(eq(B["bass"], ("hp", 36), ("peak", 280, -3, 1)), -18, 4, 14, 110)
    B["tuba"] = comp(eq(B["tuba"], ("hp", 40), ("peak", 900, 2, .8)), -18, 3, 15, 130)
    for k in ("lead", "lead2", "stabs"): B[k] = sat(comp(eq(B[k], ("hp", 150), ("high", 7000, -2)), -18, 3, 10, 130), 1.5, .4)
    want = dict(kick=-17, snare=-20.5, hats=-31, over=-30, toms=-23, claps=-27, perc=-33, bass=-17.5, tuba=-20.5, gtr=-24, mal=-18.5, lead=-18, lead2=-20.5, stabs=-24)
    return o.finish(want, dict(snare=.3, claps=.4, toms=.3, hats=.12, perc=.3, gtr=.25, mal=.3, lead=.3, lead2=.3, stabs=.3, tuba=.1),
                    dict(snare=.1, claps=.15, mal=.25, lead=.3, lead2=.25, stabs=.25), plate_len=1.2, tilt=WARM)


# ---------------------------------------------------------------- a shuffling boogie: piano, walking bass, tenor sax and claps
def digger_boogie(cache):
    u = Tune("digger_boogie", cache, 128); o, z = u.o, u.z
    for b in range(BARS):
        turn, odd, fill = b // 8, b % 2, b % 8 == 7
        if b % 8 == 0: o.crash(b, 0, .55)
        o.kick(b, 0, .9); o.kick(b, 8, .8)
        if odd and not fill: o.kick(b, 6, .5)
        for st in (4, 12):
            if not (fill and st == 12): o.snare(b, st, .68)
            o.claps(b, st, .5 + .1 * turn, 3)
        if fill:
            for st, v in ((10, .5), (11, .35), (12, .7), (14, .6), (15, .75)): o.snare(b, st, v)
        for st in (0, 4, 6, 8, 12, 14): o.hat(b, st, .6 if st in (4, 12) else .42, "closed")      # the shuffle: ding, ding-a
        if turn:
            for st in (3, 7, 11, 15): o.perc("tamb", b, st, .35, .3, -.45, .1, .5)
        for st, n in z["bass"].items(): o.bass(b, st * 2, u.low(b, n), 3.4, .85 if st in (0, 4) else .75)
        r = u.low(b, 0) + 12             # the pianist's left hand rocks, the right hand answers off the beat
        for i, n in enumerate((7, 7, 9, 9, 10 if odd else 9, 9, 7, 7)): o.keys("piano", "piano", b, i * 2, [r, r + n], 1.8, .60 if i % 2 == 0 else .42)
        q = u.chord(b)
        for st in (2, 6, 10, 14): o.keys("piano", "piano", b, st, [n + 12 for n in q], 1.2, .5)
        if turn == 2:
            for st in (6, 14):
                for w, n in zip(("tp2", "tb"), (q[2], q[0] - 12)): o.horn(w, b, st, n, 1.3, .65, bus="stabs")
        for st, ln, m in u.melody(b):
            v = .85 if st % 8 == 0 else .75
            if turn == 0:
                o.keys("piano", "lead", b, st, [m, m + 12], ln, v); o.mallet("vibes", "mal", b, st, m, ln, v * .6)
            elif turn == 1:
                o.horn("ts", b, st, m, ln, v, bus="sax", scoop=.9)
            else:
                o.horn("ts", b, st, m, ln, v, bus="sax", scoop=.9); o.horn("tp", b, st, m, ln, v * .8, bus="sax", scoop=.6)
                o.horn("tb", b, st, u.under(b, m) - 12, ln, v * .7, bus="sax", scoop=.9); o.keys("piano", "lead", b, st, [m + 12], ln, v * .7)
    o.play_hats(.25); o.kit_chain(); B = o.s.bus
    B["bass"] = comp(eq(B["bass"], ("hp", 36), ("peak", 280, -2, 1)), -18, 4, 14, 110)
    B["piano"] = comp(eq(B["piano"], ("hp", 120), ("peak", 400, -2, 1), ("high", 5000, 2)), -20, 2.5, 10, 120)
    B["lead"] = comp(eq(B["lead"], ("hp", 200), ("high", 5000, 2)), -20, 2.5, 8, 120)
    for k in ("sax", "stabs"): B[k] = sat(comp(eq(B[k], ("hp", 130), ("high", 7000, -1)), -18, 3, 10, 130), 1.8, .5)
    want = dict(kick=-17.5, snare=-20, hats=-30, over=-30, claps=-26, perc=-34, bass=-16.5, piano=-21.5, lead=-18, mal=-24, sax=-17.5, stabs=-24)
    return o.finish(want, dict(snare=.3, claps=.4, hats=.12, perc=.3, piano=.25, lead=.25, sax=.3, stabs=.3), dict(snare=.08, claps=.15, lead=.2, sax=.28, stabs=.25, mal=.3), plate_len=1.1, tilt=WARM)


# ---------------------------------------------------------------- an easy walk: whistling, a strummed guitar, flute and marimba
def sunny_stroll(cache):
    u = Tune("sunny_stroll", cache, 96); o, z, s = u.o, u.z, u.o.s
    for b in range(BARS):
        turn, odd, fill = b // 8, b % 2, b % 8 == 7
        o.kick(b, 0, .75, thump=.25)
        if odd: o.kick(b, 10, .45, thump=.25)
        o.snare(b, 8, .42) if turn else o.claps(b, 8, .4, 2)
        for st in range(0, 16, 2): o.shaker(b, st, .62 if st % 4 == 0 else .4)
        if turn == 2:
            for st, w, v in ((4, "conga", .45), (6, "tumba", .5), (12, "conga", .5), (14, "conga", .35)): o.perc(w, b, st, v, .4, -.35)
        for st, n in z["bass"].items(): o.bass(b, st * 2, u.low(b, n), 6.5, .75 if st == 0 else .62)
        if odd: o.bass(b, 14, u.low(b, 7), 1.7, .5)
        q = u.chord(b)
        for st, v, up in ((0, .6, 0), (6, .45, 1), (8, .55, 0), (12, .5, 0), (14, .42, 1)): o.strum("gtr", b, st, q if st % 8 else [q[0] - 12] + q, 2.6 if st in (0, 8) else 1.7, v, bool(up), .35)
        if turn:                         # rocking wooden bars, quietly
            for i, n in enumerate((q[0], q[1], q[2], q[1]) * 2): o.mallet("marimba", "mal", b, i * 2, n, 2, .45, -.35)
        if turn == 2:
            for m in q: o.strings(b, 0, m, 15.5, .5, bite=0)
        for st, ln, m in u.melody(b):
            v = .8 if st % 8 == 0 else .7
            if turn == 1: o.flute(b, st, m, ln, v)
            if turn == 2: o.flute(b, st, u.under(b, m), ln, v * .75); o.mallet("glock", "bell", b, st, m + 12, ln, v * .5, .3)
    step = s.step                        # one person whistling, breath by breath: two bars at a time
    for b in list(range(0, 8, 2)) + list(range(16, 24, 2)):
        ns = []
        for k in (0, 1):
            for st, ln, m in u.melody(b + k):
                a = s.t(b + k, st) - s.t(b, 0)
                ns.append((a, ln * step * (.97 if ln < 8 else .85), m + 12 if m < 84 else m, .85 if st % 8 == 0 else .75))
        s.add("whistle", whistler(o.r, ns, 32 * step + .1), s.t(b, 0), 1.0, -.05)
    o.kit_chain(); B = s.bus
    B["bass"] = comp(eq(B["bass"], ("hp", 36), ("peak", 280, -2, 1)), -18, 3, 14, 110)
    B["gtr"] = comp(eq(B["gtr"], ("hp", 130), ("peak", 300, -2, 1), ("high", 6000, 2)), -20, 2.5, 10, 120)
    want = dict(kick=-20, snare=-25, claps=-28, over=-34, perc=-29, bass=-17.5, gtr=-19.5, mal=-24, strings=-26, flute=-18.5, bell=-29, whistle=-19.5)
    return o.finish(want, dict(snare=.3, claps=.4, perc=.3, gtr=.3, mal=.3, flute=.25, strings=.3), dict(whistle=.35, flute=.35, gtr=.12, mal=.25, strings=.4, bell=.4), plate_len=1.6, tilt=WARM)
