"""The players Stomper, Beep and Pip share: drum kit, percussion, bass, guitar, horns,
strings, mallets and keys, then the final balance. Biscuit's file has its own copy."""
import numpy as np
from engine import *

SUS = "sus"


class Band:
    def __init__(self, bpm, bars, cache, seed, swing, chords):
        self.s = Song(bpm, bars, cache, seed, swing); self.r = self.s.rng; self.ch = chords
        self.kicks, self.hats, self.bars = [], [], bars
        self.late = {}

    def t(self, *a, **k): return self.s.t(*a, **k)

    # ---------------- drums
    def kick(self, b, st, v=.9, f=(130, 54), thump=.34, dur=.24, click=.3, skin=.8):
        s = self.s; t = s.t(b, st, 0, .0012); self.kicks.append(t)
        s.drum("kick", r"drums/Samples/{m}/kick/.*snoff", [("kickmic", 1.0, None), ("oh", .5, "over")], t, v, skin, dur=.34, rel=.12)
        s.add("kick", kick_synth(f[0], f[1], .026, dur, click), t, thump * v ** 1.2)

    def snare(self, b, st, v=.85, kind="center", late=.003, tune=0.0, gain=1.15, dur=.4):
        self.s.drum("snare", r"drums/Samples/{m}/snare/\w+_snare_%s_" % kind, [("snaremic", 1.0, None), ("oh", .8, "over"), ("room", .35, "over")],
                    self.s.t(b, st, late if st % 16 else 0, .0018), v, gain, dur=dur, rel=.18, spread=4, tune=tune)

    def march(self, b, st, v, rim=False):
        self.s.drum("march", r"orchestra/.*drum3_marching/{m}_%s_" % ("rimshot_ff?" if rim else "(p|pp|mp|f|fff)"), [("snare3", 1, None)],
                    self.s.t(b, st, 0, .003), v, .8, pan=-.12, dur=.24, rel=.12, spread=4)

    def boom(self, b, st, v):
        self.s.drum("boom", r"vcsl/.*Bass Drum 2/{m}", [("bassdrum_hit", 1, None)], self.s.t(b, st, 0, .002), v, 1, dur=.55, rel=.35)

    def hat(self, b, st, v=.6, kind="closed"): self.hats.append((self.s.t(b, st, .001 if st % 16 else 0, .0022), v, kind))

    def play_hats(self, openlen=1.2):
        s = self.s; h = sorted(self.hats)
        for i, (t, v, k) in enumerate(h):
            nxt = h[i + 1][0] if i + 1 < len(h) else s.exact + h[0][0]
            d = min(nxt - t + .004, openlen if k != "closed" else .16)
            s.drum("hats", r"drums/Samples/{m}/hh/\w+_hh_%s_" % k, [("oh", .8, None), ("mid", .8, None)], t, max(.12, v), .95, dur=d, rel=min(.03, d * .4), exp=1.25, spread=4, pan=.12)

    def crash(self, b, st=0, v=.8, kind="crash"):
        self.s.drum("over", r"drums/Samples/{m}/crash/\w+_crash_%s_" % kind, [("oh", 1.0, None), ("mid", .4, None)], self.s.t(b, st), v, 1.0, dur=2.6, rel=1.6)

    def tom(self, b, st, which, v=.8, tune=0.0, dur=.6):
        self.s.drum("toms", r"drums/Samples/{m}/%s/\w+_center_" % which, [("mid", 1.0, None), ("oh", .5, None)], self.s.t(b, st, 0, .002), v, 1.0, dur=dur, rel=.3,
                    pan=-.25 if which == "htom" else .3, tune=tune)

    def claps(self, b, st, v=.8, people=3, wide=1.0, noise=.10):
        t = self.s.t(b, st, 0, .001); r = self.r
        for k in range(people):
            self.s.drum("claps", r"vcsl/.*/Claps/{m}_", [("SoloClap" if k % 3 == 2 else "Clap", 1, None)], t + max(0, r.normal(.006, .005)), v * r.uniform(.8, 1),
                        .55, pan=(-.6, .6, .1, -.9, .9)[k] * wide, dur=.25, rel=.12, tune=r.uniform(-1.5, 1.5))
        if noise: self.s.add("claps", noise_hit(r, .16, 900, 3600, .045), t + .002, noise * v)

    def perc(self, what, b, st, v, gain=.5, pan=0.0, dur=.3, mid=.4, late=0.0, tune=0.0):
        P = dict(shakerD="shaker/LShaker_Shake1D", shakerU="shaker/LShaker_Shake1U", tamb="tambourine/", tumba="tumba/Tumba_24", conga="conga/Conga_22", cowbell="cowbell/", bongoh="bongoh/", bongol="bongol/")
        self.s.drum("perc", r"drums/Samples/perc/{m}/" + P[what], [("close", 1, None), ("mid", mid, None)], self.s.t(b, st, late if st % 16 else 0, .0035), v, gain, pan=pan, dur=dur, rel=dur * .45, tune=tune)

    def shaker(self, b, st, v): self.perc("shakerD" if st % 4 == 0 else "shakerU", b, st, v, .5, .45, .13, 0, -.012)

    # ---------------- bass guitar
    def bass(self, b, st, m, ln, v=.8, kind="reg", slide=0, bus="bass"):
        s = self.s; t = s.t(b, st, .002, .0025); d = ln * s.step - .012
        if kind == "ghost":
            p, me = s.pick("bg", s.bank.find(r"bass/Samples/darkblack/ghost/"), v, 12); x, sr = s.bank.load(p)
            return s.add(bus, fade(play(x, sr, me["onset"] - .002, .07, 0), .001, .04), t, .05 / me["rms"] * v)
        bend = (lambda tt, dur: -slide * np.exp(-np.clip(tt, 0, None) / .022)) if slide else None
        s.note(bus, r"bass/Samples/darkblack/%s/" % ("stac" if kind == "st" else "reg"), m, t, d, v, 1.0, rel=.035, bend=bend)

    # ---------------- guitars
    def strum(self, bus, b, st, notes, ln, v, up=False, pan=0.0):
        s = self.s; t = s.t(b, st, .001, .003)
        for k, m in enumerate(notes[::-1] if up else notes):
            s.note(bus, r"guitar/samples/bridge/[A-G]#?\d_s\d_" + ("0" if v > .6 else "soft"), m, t + k * self.r.uniform(.003, .006), ln * s.step, v * self.r.uniform(.9, 1.05), .55, pan, rel=.045, key=bus, spread=3)

    def chuck(self, bus, b, st, notes, v, pan=0.0):
        t = self.s.t(b, st, .001, .003)
        for k, m in enumerate(notes): self.s.note(bus, r"guitar_muted/Samples/black/stac/", m, t + k * .003, .028, v, .5, pan, rel=.02, key=bus + "x")

    # ---------------- horns
    WHO = {"tp": ("orchestra/Brass/Trumpet", "stac/", "sus/", .02, -.18, 1.0, 84), "tp2": ("orchestra/Brass/Trumpet", "stac/", "sus/", .02, -.45, .75, 84),
           "ts": ("vcsl/.*Tenor Saxophone", "Staccato/", "Non-Vibrato/", .022, .22, .85, 88), "ts2": ("vcsl/.*Tenor Saxophone", "Staccato/", "Non-Vibrato/", .022, .6, .7, 88),
           "tb": ("orchestra/Brass/Tenor Trombone", "stac/", "sus/", .03, .42, .9, 67), "tb2": ("orchestra/Brass/Tenor Trombone", "stac/", "sus/", .03, -.5, .8, 67),
           "fh": ("orchestra/Brass/F Horn", "stac/.*(A|C|D|F)#?\\d_v[23]", "sus/.*(A|C|D|F)#?\\d_v[23]", .05, -.35, .8, 63),
           "tuba": ("orchestra/Brass/Tuba", "stac/.*_v2", "sus/.*_v[23]", .035, 0.0, 1.0, 62)}

    def horn(self, who, b, st, m, ln, v=.8, fall=0, scoop=.6, bus="horns", gain=1.0):
        root, stac, sus, lead, pan, g, top = self.WHO[who]; s, r = self.s, self.r
        while m > top: m -= 12
        late = self.late.setdefault(who, r.normal(.004, .003)); dur = ln * s.step * .93; short = ln <= 2 and not fall
        sc, vib = scoop * r.uniform(.6, 1.3), r.uniform(5, 5.7)
        def bend(tt, d):
            y = -sc * np.exp(-np.clip(tt + lead, 0, None) / .03)
            if d > .35: y = y + .13 * np.clip((tt - .22) / .2, 0, 1) * np.sin(2 * np.pi * vib * tt)
            if fall: y = y - fall * np.clip((tt - d * .45) / (d * .55), 0, 1.3) ** 1.6
            return y
        s.note(bus, f"{root}/{stac if short else sus}", m, s.t(b, st, late, .004), min(dur, .26) if short else dur, v, g * gain * (.85 if short else .7), pan,
               attack=.004, rel=.16 if fall else .06, lead=lead, bend=bend, spread=2, tune=r.uniform(-.04, .04))

    # ---------------- strings: a short bow for the bite, a long one for the body
    def strings(self, b, st, m, ln, v=.8, bus="strings", low=False, bite=1.0, fall=0, scoop=0.0):
        s, r = self.s, self.r; d = ln * s.step; root = "orchestra/Strings/" + ("Viola Section/" if low else "Violin Section/"); pan = .35 if low else -.3
        t = s.t(b, st, .003, .004)
        def bend(tt, dd):
            y = -scoop * np.exp(-np.clip(tt, 0, None) / .05)
            return y - fall * np.clip((tt - dd * .3) / (dd * .7), 0, 1.2) ** 1.5 if fall else y + np.zeros(len(tt))
        if bite: s.note(bus, root + "[Ss]pic/", m, t, min(d, .22), v, bite * (.9 if ln > 2 else 1.15), pan, attack=.004, rel=.09, lead=.045, spread=2, bend=bend if scoop else None, tune=r.uniform(-.04, .04))
        if ln > 1.5: s.note(bus, root + "sus[Vv]ib/", m, t, d * .97, v, .75, pan * .6, attack=.05, rel=.13, lead=.05, skip=.18, spread=2, bend=bend, tune=r.uniform(-.05, .05))

    # ---------------- mallets, flute, keys
    MAL = {"xylo": r"vcsl/.*Xylophone/Medium", "marimba": r"vcsl/.*Marimba/", "vibes": r"vcsl/.*Vibraphone/Hard Mallets/Vibes_hard_[A-G]", "glock": r"vcsl/.*Glockenspiel/glock_(medium|soft)"}

    def mallet(self, what, bus, b, st, m, ln=2, v=.8, pan=0.0, gain=1.0, tail=.25):
        self.s.note(bus, self.MAL[what], m, self.s.t(b, st, .001, .003), ln * self.s.step, v * self.r.uniform(.92, 1.05), gain * .8, pan + self.r.uniform(-.08, .08), attack=.0005, rel=tail, spread=3)

    def flute(self, b, st, m, ln, v=.8, bus="flute", scoop=.4, pan=.2):
        s = self.s; d = ln * s.step
        bend = lambda tt, dd: -scoop * np.exp(-np.clip(tt, 0, None) / .03)
        s.note(bus, "orchestra/Woodwinds/Flute/" + ("stac/" if ln <= 2 else "susvib/"), m, s.t(b, st, .003, .004), min(d * .95, .24) if ln <= 2 else d * .95, v, .9, pan, attack=.006, rel=.07, lead=.022, bend=bend, spread=2)

    def keys(self, what, bus, b, st, notes, ln, v):
        pat = {"fm": r"vcsl/Electrophones/TX81Z/FM Piano/", "piano": r"vcsl/.*Upright Piano, Yamaha/Sustains/Upright1_Sus_[CG]"}[what]; t = self.s.t(b, st, .002, .004)
        for m in notes: self.s.note(bus, pat, m, t + self.r.uniform(0, .006), ln * self.s.step, v * self.r.uniform(.88, 1.05), .5, (m - 62) / 40, rel=.09, spread=2)

    # ---------------- mix
    def kit_chain(self):
        B = self.s.bus
        E = dict(kick=lambda x: comp(eq(x, ("hp", 38), ("peak", 62, 2.5, 1.0), ("peak", 300, -5, 1.0), ("peak", 3500, 3, .9)), -16, 3, 12, 90),
                 snare=lambda x: comp(eq(x, ("hp", 110), ("peak", 200, 2, 1.2), ("peak", 700, -2.5, 1.2), ("high", 6000, 3)), -20, 3, 9, 110),
                 march=lambda x: comp(eq(x, ("hp", 180), ("peak", 600, -2, 1), ("high", 6000, 2)), -22, 3, 6, 100),
                 boom=lambda x: comp(eq(x, ("hp", 36), ("peak", 80, 2, 1), ("peak", 350, -4, 1)), -18, 3, 12, 140),
                 hats=lambda x: eq(x, ("hp", 420), ("peak", 3800, -2, 1.2), ("high", 9000, 1)),
                 over=lambda x: comp(eq(x, ("hp", 160), ("peak", 420, -3, .9)), -24, 2.5, 8, 140),
                 toms=lambda x: comp(eq(x, ("hp", 60), ("peak", 420, -4, 1), ("peak", 3500, 3, 1)), -20, 3, 12, 120),
                 claps=lambda x: eq(x, ("hp", 420), ("peak", 1500, 2, .9), ("lp", 11000)),
                 perc=lambda x: eq(x, ("hp", 180), ("peak", 6100, -5, 4), ("peak", 10300, -5, 4)))
        for k, f in E.items():
            if k in B: B[k] = f(B[k])

    def finish(self, want, small, big, echo=None, plate_len=1.3, tilt=(), pump=None, plate_level=.55):
        """want: each part's loudness while it plays. small/big: how much goes to the room and the plate."""
        s = self.s; stems = {}
        for k, x in s.bus.items():
            e = (x[: s.n // 4800 * 4800].reshape(-1, 4800, 2) ** 2).mean((1, 2))
            stems[k] = x * (db(want[k]) / e[e > e.max() * .02].mean() ** .5)
        zero = np.zeros((s.n, 2), np.float32); send = lambda d: sum((stems[k] * g for k, g in d.items() if k in stems), zero)
        room1 = room(3, .4, .006, 6500, .004, 1.1) * .62; plate = room(9, plate_len, .02, 5200, .022, .9) * plate_level
        g = 1 if pump is None else 1 - (1 - pump) * .5
        a, c = send(small), send(big)
        if echo: stems["echo"] = delay(send(echo[0]), echo[1] * s.step, .42, 3, 3500, 500)
        stems["room"] = eq(reverb(a, room1), ("hp", 200)); stems["plate"] = eq(reverb(c, plate), ("hp", 320), ("lp", 9000)) * g
        stems["drums+"] = comp(send({k: 1 for k in ("kick", "snare", "hats", "over", "toms", "march", "boom")}), -30, 6, 4, 80) * .9
        return s, stems, master(sum(stems.values()), tilt=(("low", 90, 0.0), ("peak", 1300, -1.2, .6), *tilt))


def hook_notes(hook, tones, drop=0):
    """The game's own hook string for one bar, read against that bar's chord."""
    out = []
    for i, c in enumerate(hook):
        if c != ".":
            j = 1
            while i + j < 16 and hook[i + j] == ".": j += 1
            out.append((i, j, tones[max(0, int(c) - drop)]))
    return out


def voicings(key):
    """The game's close voicings and an octave above, from a key note (I, IV, V, vi)."""
    return {n: [key + x for x in c + [y + 12 for y in c]] for n, c in {"I": [0, 4, 7], "IV": [0, 5, 9], "V": [-1, 2, 7], "vi": [0, 4, 9]}.items()}
