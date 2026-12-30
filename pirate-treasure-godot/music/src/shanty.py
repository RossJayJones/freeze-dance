"""The three shanties, played by a small ship's band from recorded instruments.

    python shanty.py CACHE_DIR OUT_DIR [tune ...]

The melodies, harmonies and chords are the first version's, note for note. Each tune goes round twice (A A B B, A A B B): the
squeezebox has the tune first, then the fiddle and the whistle join in. Output: band_<tune>.ogg, one seamless loop each.
"""
import json, os, re, subprocess, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from engine import SR, Song, comp, db, eq, limiter, lufs, master, reverb, room, sat, signal
import soundfile as sf

TUNES = {
 "jolly_parrot": dict(bpm=100, lilt=.07, mood="jig",
  A=dict(ch="Dm C Dm G Dm C F,C Dm", lead=["D5:2 A4 D5 E5 F5", "E5:2 C5 G4:2 C5", "D5:2 F5 A5:2 F5", "G5 F5 E5 D5:2 B4", "A4:2 D5 F5 E5 D5", "E5:2 G5 C5:2 E5", "F5:2 A5 G5 E5 C5", "D5:3 - A4 C5"]),
  B=dict(ch="F C G Dm F C G,A D", lead=["A5:2 C6 A5 G5 F5", "G5:2 E5 C5:2 E5", "D5 G5 B5 A5:2 G5", "F5:2 E5 D5:3", "A5:2 F5 C6:2 A5", "G5 E5 C5 E5 G5 C6", "B5:2 G5 A5 G5 E5", "F#5:2 E5 D5:2 -"],
   fid=["C5:3 A4:3", "G4:3 C5:3", "B4:3 D5:3", "A4:3 F4:3", "C5:3 F5:3", "E5:3 G4:3", "D5:3 C#5:3", "D5:6"])),
 "sleepy_lagoon": dict(bpm=84, lilt=.05, mood="rock",
  A=dict(ch="Em D Em A Em D C,D Em", lead=["B4:3 G4:2 E4", "F#4:2 A4 D5:3", "E5:2 D5 B4:2 G4", "A4:3 C#5:3", "B4:2 E5 G5:2 E5", "F#5:2 D5 A4:3", "G4:2 E4 F#4:2 A4", "E4:3 - G4 A4"]),
  B=dict(ch="G D C G Em A C,D Em", lead=["D5:3 B4:2 D5", "F#5:2 E5 D5:3", "E5:2 G5 E5:2 C5", "D5:3 B4:3", "G5:2 E5 B4:2 E5", "C#5:2 E5 A5:3", "G5:2 E5 F#5 E5 D5", "E5:3 - G4 A4"],
   fid=["B4:6", "A4:6", "G4:6", "B4:6", "B4:3 G4:3", "A4:3 C#5:3", "C5:3 A4:3", "B4:3 G4:3"])),
 "treasure_hop": dict(bpm=108, lilt=.08, mood="hop",
  A=dict(ch="G F G D G F C,D G", lead=["G4 B4 D5 G5:2 D5", "F5 E5 D5 C5:2 A4", "B4:2 D5 G4:2 B4", "A4 F#4 A4 D5:3", "G5:2 D5 B4 C5 D5", "C5:2 A4 F5:2 C5", "E5 D5 C5 D5 C5 A4", "G4:3 - D4 F4"]),
  B=dict(ch="C G F G C G F,D G", lead=["E5:2 G5 C6:2 G5", "D5 B4 D5 G5:3", "F5:2 A5 C6 A5 F5", "D5:2 B4 G4:3", "C5 E5 G5 E5 C5 E5", "D5 G5 B5 G5 D5 B4", "A4 C5 F5 F#5:2 A5", "G5:3 - D4 F4"],
   fid=["G4:3 C5:3", "B4:3 D5:3", "A4:3 C5:3", "B4:6", "G4:3 C5:3", "B4:3 G4:3", "C5:3 A4:3", "B4:6"])),
}
STEPS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def midi(s):
    m = re.match(r"([A-G])(#|b)?(-?\d)$", s)
    return 12 * (int(m[3]) + 1) + STEPS[m[1]] + {"#": 1, "b": -1, None: 0}[m[2]]


def chord(c):
    minor = c.endswith("m"); r = midi(c.rstrip("m") + "3")
    return [r, r + (3 if minor else 4), r + 7]


def bar(s):
    p, out = 0, []
    for w in s.split():
        n, _, l = w.partition(":"); l = int(l or 1)
        if n != "-": out.append((p, midi(n), l))
        p += l
    assert p == 6, s
    return out


REED = r"Super64/Sustains/Normal"
REED2 = r"Special20-F/Sustains/Normal"
STAC = r"Special20-F/Sustains/Stac"
ARCO, SPIC = r"Solo Violin/Arco Vib", r"Solo Violin/spic"
PIPE, PIPES = r"Soprano Recorder/Sustain", r"Soprano Recorder/Staccato"
PLUCK, HARP, BASS = r"Strumstick/Finger", r"Folk Harp", r"Cello Section/pizzT"


class Band:
    def __init__(self, name, cache):
        T = TUNES[name]
        self.T, self.lilt = T, T["lilt"]
        self.s = Song(T["bpm"], 32, cache, seed=sum(map(ord, name)))
        self.r = self.s.rng
        self.e8 = 20 / T["bpm"]

    def at(self, n, late=0.0, loose=.006):
        g, r = divmod(n, 3); L = self.lilt; k = int(r)
        pos = [0, 1 + L, 2 + L / 2, 3]
        t = (g * 3 + pos[k] + (r - k) * (pos[k + 1] - pos[k])) * self.e8
        w = float(np.clip(self.r.normal(0, loose), -2 * loose, 2 * loose))
        return max(0.0, t + late + w) if n < .5 else t + late + w

    def beat(self, n):                       # the lean of a jig: strong, then weaker, then a lift
        return [1, .72, .8, .92, .7, .82][int(n) % 6]

    # ---- a squeezebox: two sets of reeds a hair apart, as in a concertina
    def reeds(self, n, m, l, v, bus="reeds", grace=False, long=False):
        t = self.at(n); d = l * self.e8 * (.98 if long else .86 if l > 1 else .74)
        if grace:
            up = m + (2 if (m % 12) in (0, 2, 5, 7, 9) else 1)
            for p, c, pan in ((REED, -5, -.12), (REED2, 6, .12)):
                self.s.note(bus, p, up, t, .045, v * .7, .8, pan, attack=.004, rel=.02, tune=c / 100, skip=.05)
            t += .05; d -= .05
        for p, c, pan, g in ((REED, -5, -.12, 1), (REED2, 6, .12, .8)):
            self.s.note(bus, p, m, t, d, v, g, pan, attack=.012 if not long else .06, rel=.05 if not long else .14, tune=c / 100, skip=.035)

    # ---- a fiddle, with a slide into the long notes now and then
    def fiddle(self, n, m, l, v, bus="fiddle", soft=False):
        t = self.at(n, loose=.009); d = l * self.e8
        if l == 1 and not soft:
            self.s.note(bus, SPIC, m, t, d * .8, v, .75, .25, attack=.002, rel=.06)
            self.s.note(bus, ARCO, m, t, d * .82, v, .55, .25, attack=.015, rel=.05, skip=.22)
        else:
            slide = (lambda tt, dd: -.5 * np.exp(-np.maximum(tt, 0) / .035)) if l >= 2 and self.r.random() < .35 else None
            self.s.note(bus, ARCO, m, t, d * (.97 if soft else .92), v, .9, .25, attack=.05 if soft else .022, rel=.11 if soft else .07, skip=.1 if soft else .2, bend=slide)

    def whistle(self, n, m, l, v):
        t = self.at(n, loose=.007); d = l * self.e8
        if l >= 2 and self.r.random() < .5:   # a cut: a flick of the finger
            self.s.note("whistle", PIPES, m + 2, t, .035, v * .6, .6, -.3, rel=.015); t += .038; d -= .038
        self.s.note("whistle", PIPE if l > 1 else PIPES, m, t, d * .9, v, .8, -.3, attack=.008, rel=.05,
                    bend=(lambda tt, dd: np.clip((tt - .16) / .2, 0, 1) * .16 * np.sin(2 * np.pi * 5.3 * tt)) if l > 1 else None)

    def pluck(self, n, notes, v, up=False):
        for i, m in enumerate(reversed(notes) if up else notes):
            self.s.note("pluck", PLUCK, m, self.at(n) + i * .011, self.e8 * 1.3, v * (.9 if i else 1), .5, .38, attack=.001, rel=.12)

    def bass(self, n, m, l, v):
        while m > 50: m -= 12
        while m < 36: m += 12
        self.s.note("bass", BASS, m, self.at(n, loose=.004), l * self.e8, v, 1, 0, attack=.002, rel=.12)

    def hit(self, bus, pat, n, v, gain=1, pan=0, tune=0.0, dur=None, late=0.0):
        self.s.drum(bus, pat, [("", 1, None)], self.at(n, late), v, gain, pan, tune=tune, dur=dur)

    def build(self):
        T, s, mood = self.T, self.s, self.T["mood"]
        slow = mood == "rock"
        for rnd in (0, 1):
            for part, S in enumerate("AABB"):
                sec = T[S]; b0 = (rnd * 32 + part * 8) * 6; rep = part % 2
                full = rnd * 4 + part             # 0..7, how far the tune has got
                chs = sec["ch"].split()
                for b in range(8):
                    n0 = b0 + b * 6
                    c1, *c2 = [chord(c) for c in chs[b].split(",")]; c2 = c2[0] if c2 else c1
                    same = c2 is c1
                    # ---- the tune
                    for p, m, l in bar(sec["lead"][b]):
                        v = .55 + .35 * self.beat(p) + (.05 if m > 79 else 0)
                        if rnd == 0 or S == "B" or (slow and rep):
                            self.reeds(n0 + p, m, l, v * (1 if rnd == 0 or S == "B" else .75), grace=not slow and l >= 2 and p in (0, 3) and self.r.random() < .28)
                        if rnd == 1 and S == "A":
                            self.fiddle(n0 + p, m, l, v)
                        if (rnd == 1 and S == "A" and rep) or (full == 7) or (slow and full == 3):
                            self.whistle(n0 + p, m + 12 if m < 82 else m, l, v * .8)
                    # ---- the fiddle's own part, or long notes under it
                    if S == "B":
                        for p, m, l in bar(sec["fid"][b]):
                            self.fiddle(n0 + p, m, l, .62, soft=True)
                    elif rnd == 1 or rep:
                        for p, c, l in ([(0, c1, 6)] if same else [(0, c1, 3), (3, c2, 3)]):
                            root = c[0] + 12 if c[0] < 53 else c[0]
                            self.reeds(n0 + p, root, l, .32, "drone", long=True)
                            self.reeds(n0 + p, c[2], l, .28, "drone", long=True)
                    # ---- the strummer: the lift on three and six
                    lay = lambda c: sorted(m + 12 if m < 53 else m for m in c)
                    if slow:
                        for i, k in enumerate((0, 1, 2)):
                            s.note("harp", HARP, lay(c1)[k] , self.at(n0 + i), 1.4, .5 - .05 * i, .7, .3, rel=.5)
                            s.note("harp", HARP, lay(c2)[2 - k] + (12 if k == 0 else 0), self.at(n0 + 3 + i), 1.4, .46 - .05 * i, .7, .3, rel=.5)
                    elif full:
                        self.pluck(n0 + 2, lay(c1), .55); self.pluck(n0 + 5, lay(c2), .6, True)
                        if full >= 3: self.pluck(n0 + 3, lay(c2)[:2], .36)
                    # ---- plucked bass: the root, then the fifth below or the next chord
                    self.bass(n0, c1[0], 2.6, .85); self.bass(n0 + 3, c1[0] - 5 if same else c2[0], 2.4, .7)
                    if b == 7 and rep: self.bass(n0 + 5, c2[0] - 2, .9, .5)
                    # ---- a hand drum, like a bodhran, and little things that shake
                    g = .75 if slow else 1
                    self.hit("drum", r"Frame Drum/HDrumL_Hand", n0, .9, 1.0 * g, tune=-3)
                    self.hit("drum", r"Frame Drum/HDrumL_Hand", n0 + 3, .7, .75 * g, tune=-1)
                    if full >= 1 and not slow:
                        for p, v in ((1, .25), (2, .45), (4, .25), (5, .5)):
                            self.hit("taps", r"bongol/BongoL_Hit1", n0 + p, v, .5, -.15, tune=-4)
                    if full >= 3 or (full == 2 and not slow):
                        for p, v in ((2, .6), (5, .7)) + (((1, .3), (4, .3)) if full >= 5 and not slow else ()):
                            self.hit("shake", r"Tambourine 1/Tamb1_Hit", n0 + p, v, .42 * (.6 if slow else 1), .3, dur=.25)
                    if mood == "hop" and full in (3, 7) or mood == "jig" and full == 7:
                        self.hit("claps", r"/Claps/", n0 + 3, .8, .55, .1)
                    if b == 7 and rep and not slow:
                        for p, v in ((3.5, .4), (4, .6), (4.5, .5), (5, .8), (5.5, .6)):
                            self.hit("taps", r"bongol/BongoL_Hit1", n0 + p, v, .6, -.15, tune=-4)
        return self.mix(slow)

    def mix(self, slow):
        B = self.s.bus
        B["reeds"] = comp(eq(B["reeds"], ("hp", 180), ("peak", 2600, -4, .9), ("high", 6500, -4)), -20, 2.2)
        B["drone"] = eq(B["drone"], ("hp", 150), ("lp", 2200))
        B["fiddle"] = comp(eq(B["fiddle"], ("hp", 190), ("peak", 3100, -3.5, 1.0), ("high", 7000, -2)), -20, 2)
        if "whistle" in B: B["whistle"] = eq(B["whistle"], ("hp", 450), ("high", 6000, -4))
        if "pluck" in B: B["pluck"] = eq(B["pluck"], ("hp", 170), ("peak", 900, -2, 1))
        B["bass"] = comp(sat(eq(B["bass"], ("lp", 2600), ("peak", 95, 2.5, .8)), 1.6, .5), -18, 3)
        B["drum"] = eq(B["drum"], ("hp", 50), ("peak", 95, 3, .9), ("lp", 5200))
        level = dict(reeds=2, drone=-8, fiddle=.5, whistle=-7, pluck=-3, harp=-.5, bass=.5, drum=1, taps=-6, shake=-11, claps=-9)
        send = dict(reeds=.16, drone=.2, fiddle=.24, whistle=.3, pluck=.12, harp=.3, bass=.03, drum=.08, taps=.12, shake=.14, claps=.2)
        dry = np.zeros((self.s.n, 2), np.float32); wet = dry.copy(); stems = {}
        # every part to a known loudness first, so that no one take of a sample decides the balance
        for k, x in B.items():
            act = np.abs(x).max(1) > 1e-4
            x = x * (0.1 / (np.sqrt((x[act] ** 2).mean()) + 1e-9)) * db(level[k])
            stems[k] = x; dry += x; wet += x * send[k]
        x = dry + reverb(wet, room(7, 1.5 if slow else 1.05, damp=4200)) * 1.0
        return self.s, stems, master(x, target=-15.5, ceil=-2.0, tilt=[("low", 160, 1.0), ("peak", 420, -1.0, .8), ("high", 7000, 1.0)])


if __name__ == "__main__":
    cache, out = map(os.path.abspath, sys.argv[1:3]); os.makedirs(out, exist_ok=True); os.makedirs(cache + "/work", exist_ok=True)
    for name in sys.argv[3:] or TUNES:
        s, stems, x = Band(name, cache).build()
        for k, y in stems.items(): sf.write(f"{cache}/work/{name}-{k}.wav", y, SR, subtype="FLOAT")
        wav = f"{cache}/work/{name}.wav"; sf.write(wav, x, SR, subtype="PCM_24")
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-c:a", "libvorbis", "-q:a", "4", "-map_metadata", "-1", f"{out}/band_{name}.ogg"], check=True)
        print(name, round(s.exact, 3), "s", "LUFS %.1f" % lufs(x), {k: round(float(np.abs(v).max()), 2) for k, v in stems.items()})
