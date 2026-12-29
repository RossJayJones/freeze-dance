"""A small offline studio: sampler, synths, effects and mastering, all loop-safe.

Everything is rendered into a buffer exactly one loop long. Notes that ring past the
end wrap round to the start, and every effect runs on the loop as if it had already
been playing, so the join is as continuous as any other point in the track.
"""
import json, os, re
import numpy as np
import soundfile as sf
from numba import njit
from scipy import signal, fft as sfft
import pedalboard as pb

SR = 48000
db = lambda x: 10 ** (x / 20)
hz = lambda m: 440 * 2 ** ((m - 69) / 12)


# ---------------------------------------------------------------- playback
@njit(cache=True, fastmath=True)
def _sinc_read(src, pos, table, half, res, out):
    n = len(src)
    for i in range(len(pos)):
        p = pos[i]
        if p < 0 or p >= n - 1:
            continue
        k = int(p)
        f = p - k
        t = f * res
        ti = int(t)
        tf = t - ti
        s = 0.0
        for j in range(-half + 1, half + 1):
            q = k + j
            if 0 <= q < n:
                w = table[ti, j + half - 1] * (1 - tf) + table[ti + 1, j + half - 1] * tf
                s += src[q] * w
        out[i] = s


def _table(half=12, res=512):
    f = np.arange(res + 1)[:, None] / res
    x = np.arange(-half + 1, half + 1)[None, :] - f
    w = np.cos(np.pi * x / (2 * half + 0.5)) ** 2
    return (np.sinc(x * 0.96) * 0.96 * w).astype(np.float32)


HALF, RES = 12, 512
TABLE = _table(HALF, RES)


def play(x, sr, start, dur, semis=0.0):
    """Read mono/stereo x from `start` seconds for `dur` seconds, shifted by semis
    (a number, or a curve as long as the output)."""
    n = int(dur * SR)
    rate = sr / SR * 2.0 ** (np.asarray(semis, dtype=np.float64) / 12)
    if rate.ndim == 0:
        pos = start * sr + np.arange(n) * float(rate)
    else:
        r = np.resize(rate, n) if len(rate) < n else rate[:n]
        pos = start * sr + np.concatenate([[0], np.cumsum(r[:-1])])
    x = x if x.ndim == 2 else x[:, None]
    out = np.zeros((n, x.shape[1]), np.float32)
    for c in range(x.shape[1]):
        o = np.zeros(n, np.float32)
        _sinc_read(x[:, c], pos, TABLE, HALF, RES, o)
        out[:, c] = o
    return out


def fade(x, a=0.0, r=0.0, curve=2.0):
    n = len(x)
    e = np.ones(n, np.float32)
    k = min(n, int(a * SR))
    if k: e[:k] = np.sin(np.linspace(0, np.pi / 2, k)) ** 2
    k = min(n, int(r * SR))
    if k: e[-k:] *= np.linspace(1, 0, k) ** curve
    return x * (e[:, None] if x.ndim == 2 else e)


# ---------------------------------------------------------------- sample bank
class Bank:
    def __init__(self, cache):
        self.root = cache + "/samples/"
        self.idx = json.load(open(cache + "/index.json"))
        self.mem = {}

    def load(self, p):
        if p not in self.mem:
            x, sr = sf.read(self.root + p, dtype="float32", always_2d=True)
            self.mem[p] = (x, sr)
        return self.mem[p]

    def find(self, pat):
        r = re.compile(pat)
        out = [(p, m) for p, m in self.idx.items() if r.search(p)]
        if not out: raise KeyError(pat)
        return out


class Pick:
    """Chooses a sample for a strength, avoiding the one just used."""
    def __init__(self, rng): self.rng, self.last = rng, {}

    def __call__(self, key, items, v, spread=2):
        items = sorted(items, key=lambda i: i[1]["rms"])
        n = len(items)
        c = np.clip(v, 0, 1) * (n - 1)
        near = sorted(range(n), key=lambda i: abs(i - c))[:max(2, spread)]
        near = [i for i in near if items[i][0] != self.last.get(key)] or near
        i = near[self.rng.integers(len(near))]
        self.last[key] = items[i][0]
        return items[i]


# ---------------------------------------------------------------- the song grid
class Song:
    def __init__(self, bpm, bars, cache, seed=1, swing=0.5):
        self.bpm, self.bars, self.beats = bpm, bars, bars * 4
        self.exact = self.beats * 60 / bpm
        self.n = int(round(self.exact * SR))
        self.step = 15 / bpm
        self.swing = swing
        self.bank = Bank(cache)
        self.rng = np.random.default_rng(seed)
        self.pick = Pick(self.rng)
        self.bus = {}

    def t(self, bar, step=0.0, late=0.0, loose=0.0):
        """Seconds for a 16th step, with swing and a hand-like wobble. Anything on a
        bar line is never early: the game may start playback exactly there."""
        s16 = bar * 16 + step
        k = int(np.floor(s16)); f = s16 - k
        pos = (k // 2) * 2 + (2 * self.swing if k % 2 else 0)
        width = 2 * (1 - self.swing) if k % 2 else 2 * self.swing
        w = np.clip(self.rng.normal(0, loose), -2 * loose, 2 * loose) if loose else 0
        off = late + w
        if abs(step % 16) < 1e-6: off = min(max(off, 0), 0.004)
        return (pos + f * width) * self.step + off

    def add(self, name, x, t, gain=1.0, pan=0.0):
        b = self.bus.setdefault(name, np.zeros((self.n, 2), np.float32))
        if x.ndim == 1: x = x[:, None]
        l, r = np.cos((pan + 1) * np.pi / 4) * 2 ** .5, np.sin((pan + 1) * np.pi / 4) * 2 ** .5
        if x.shape[1] == 1:
            x = np.concatenate([x * l, x * r], 1)
        elif pan:
            x = x * np.array([min(l, 1.2), min(r, 1.2)], np.float32)
        i = int(round(t * SR)) % self.n
        x = x * gain
        while len(x):
            k = min(len(x), self.n - i)
            b[i:i + k] += x[:k]
            x, i = x[k:], 0

    # ---- drums: several microphones per hit, mixed like a real kit
    def drum(self, bus, pat, mics, t, v, gain=1.0, pan=0.0, dur=None, spread=3, tune=0.0, exp=1.5, rel=0.04):
        """pat has {m} for the microphone; mics is [(name, gain, bus or None)]."""
        key = pat
        ref = self.bank.find(pat.replace("{m}", mics[0][0]))
        p, m = self.pick(key, ref, v, spread)
        top = max(i[1]["rms"] for i in ref)
        g0 = gain * 0.12 * v ** exp / m["rms"]
        for name, g, b in mics:
            q = p.replace(mics[0][0], name) if name != mics[0][0] else p
            if q not in self.bank.idx: q = p.replace(mics[0][0].title(), name.title()).replace(mics[0][0], name)
            if q not in self.bank.idx: continue
            x, sr = self.bank.load(q)
            st = max(0, m["onset"] - 0.001)
            d = min(dur or 9, (len(x) / sr - st) / 2 ** (tune / 12) - 0.002)
            y = fade(play(x, sr, st, d, tune), 0.0004, rel if dur else 0.02)
            self.add(b or bus, y, t, g0 * g, pan)

    # ---- tuned samples
    def note(self, bus, pat, midi, t, dur, v, gain=1.0, pan=0.0, attack=0.002, rel=0.05, lead=0.0,
             bend=None, layers=None, tune=0.0, spread=4, skip=0.0, level=0.12, key=None):
        """One sampled note at its measured pitch. `lead` starts it early so a slow
        attack speaks on the beat; `bend` is a curve f(seconds, dur) in semitones."""
        items = [i for i in self.bank.find(pat) if i[1].get("midi") is not None and i[1]["conf"] > .7]
        best = min(abs(i[1]["midi"] - midi) for i in items)
        items = [i for i in items if abs(i[1]["midi"] - midi) <= best]
        p, m = self.pick((key or pat, midi), items, v, spread)
        x, sr = self.bank.load(p)
        sh = midi - m["midi"] - m["cents"] / 100 + tune
        total = dur + rel + lead
        st = max(0, m["onset"] - 0.002) + skip
        total = min(total, (len(x) / sr - st) / 2 ** (max(sh, 0) / 12) - 0.005)
        if bend is not None:
            tt = np.arange(int(total * SR)) / SR - lead
            sh = sh + bend(tt, dur)
        y = play(x, sr, st, total, sh)
        # clear anything beneath the note, then set the level from what is left
        y = signal.sosfilt(signal.butter(4, hz(midi) * .62, "high", fs=SR, output="sos"), y, axis=0).astype(np.float32)
        rms = np.sqrt((y[: int(.4 * SR)] ** 2).mean() * min(1, max(.25, total / .4)))
        y = fade(y, attack, min(rel, total * .8))
        self.add(bus, y, t - lead, gain * level * v ** 1.3 / (rms + 1e-9), pan)


# ---------------------------------------------------------------- effects (loop-safe)
def circ(x, fn, pre=3.0):
    """Run a causal effect on a loop as though it had already been round once."""
    k = min(len(x), int(pre * SR))
    y = fn(np.concatenate([x[-k:], x]))
    return y[k:k + len(x)].astype(np.float32)


def biquad(kind, f, g=0.0, q=0.707):
    A = 10 ** (g / 40); w = 2 * np.pi * f / SR; c, s = np.cos(w), np.sin(w); al = s / (2 * q)
    if kind == "peak":
        b, a = [1 + al * A, -2 * c, 1 - al * A], [1 + al / A, -2 * c, 1 - al / A]
    elif kind in ("low", "high"):
        r = 2 * A ** .5 * al; k = 1 if kind == "low" else -1
        b = [A * ((A + 1) - k * (A - 1) * c + r), k * 2 * A * ((A - 1) - k * (A + 1) * c), A * ((A + 1) - k * (A - 1) * c - r)]
        a = [(A + 1) + k * (A - 1) * c + r, -k * 2 * ((A - 1) + k * (A + 1) * c), (A + 1) + k * (A - 1) * c - r]
    elif kind == "hp":
        b, a = [(1 + c) / 2, -(1 + c), (1 + c) / 2], [1 + al, -2 * c, 1 - al]
    elif kind == "lp":
        b, a = [(1 - c) / 2, 1 - c, (1 - c) / 2], [1 + al, -2 * c, 1 - al]
    return np.array([*np.array(b) / a[0], *np.array(a) / a[0]])


def eq(x, *bands):
    sos = np.array([biquad(*b) for b in bands])
    return circ(x, lambda y: signal.sosfilt(sos, y, axis=0), 0.5)


def comp(x, thr, ratio=3, att=10, rel=120, makeup=0.0):
    c = pb.Compressor(threshold_db=thr, ratio=ratio, attack_ms=att, release_ms=rel)
    return circ(x, lambda y: c(y.astype(np.float32), SR), 3) * db(makeup)


def sat(x, drive=1.5, mix=1.0, bias=0.0):
    """Soft, tape-like saturation, oversampled so it stays smooth."""
    def f(y):
        u = signal.resample_poly(y, 2, 1, axis=0)
        w = (np.tanh(u * drive + bias) - np.tanh(bias)) / (drive * (1 - np.tanh(bias) ** 2))
        return signal.resample_poly(w, 1, 2, axis=0)[:len(y)]
    w = circ(x, f, 0.2)
    return x * (1 - mix) + w * mix


def chorus(x, depth=0.0025, rate=0.7, mix=0.4):
    n = len(x); cyc = max(1, round(rate * n / SR))
    ph = 2 * np.pi * cyc * np.arange(n) / n
    out = np.empty_like(x)
    for c in (0, 1):
        d = 0.011 + depth * np.sin(ph + c * np.pi / 2)
        pos = (np.arange(n) - d * SR) % n
        i = pos.astype(np.int64); f = (pos - i).astype(np.float32)
        out[:, c] = x[i, c] * (1 - f) + x[(i + 1) % n, c] * f
    return x * (1 - mix * .5) + out * mix


def delay(x, secs, fb=0.3, times=4, lp=4000, hp=300, pingpong=True):
    y = eq(x, ("hp", hp), ("lp", lp)); out = np.zeros_like(x)
    for k in range(1, times + 1):
        z = np.roll(y, int(round(secs * k * SR)), 0) * fb ** (k - 1)
        out += z[:, ::-1] if pingpong and k % 2 else z
    return out


def room(seed, rt, size=0.012, damp=5000, pre=0.008, bright=1.0):
    """A stereo room: a few early reflections, then a dense tail that darkens as it dies."""
    r = np.random.default_rng(seed); n = int(rt * 1.3 * SR); t = np.arange(n) / SR
    tail = r.normal(size=(n, 2))
    out = np.zeros((n, 2))
    edges = [(120, 500, 1.1), (500, 2000, 1.0), (2000, damp, .75 * bright), (damp, 14000, .45 * bright)]
    for lo, hi, k in edges:
        s = signal.butter(2, [lo, hi], "band", fs=SR, output="sos")
        out += signal.sosfilt(s, tail, axis=0) * np.exp(-6.9 * t / (rt * min(k, 1.1)))[:, None] * (k if k < 1 else 1)
    out *= (1 - np.exp(-t / size))[:, None]
    for _ in range(14):
        i = int(r.uniform(.002, .035) * SR)
        out[i, r.integers(2)] += r.choice([-1, 1]) * r.uniform(1.5, 4) * np.exp(-i / SR / .02)
    out = np.concatenate([np.zeros((int(pre * SR), 2)), out])
    return (out / np.sqrt((out ** 2).sum(0))).astype(np.float32)


def reverb(x, ir):
    n = len(x); m = sfft.next_fast_len(n + len(ir)); out = np.empty_like(x)
    for c in (0, 1):
        y = np.fft.irfft(np.fft.rfft(x[:, c], m) * np.fft.rfft(ir[:, c], m), m)[:n + len(ir)]
        z = y[:n].copy(); tail = y[n:]
        z[:len(tail)] += tail
        out[:, c] = z
    return out


def duck(n, times, depth, attack=0.004, hold=0.03, rel=0.16):
    """A gain curve that dips on each time (seconds), wrapping round the loop."""
    k = int((attack + hold + rel) * SR); t = np.arange(k) / SR
    e = np.where(t < attack, t / attack, np.where(t < attack + hold, 1, 1 - (t - attack - hold) / rel))
    e = (.5 - .5 * np.cos(np.pi * np.clip(e, 0, 1))) * depth
    g = np.zeros(n)
    for a in times:
        i = (int(a * SR) + np.arange(k)) % n
        g[i] = np.maximum(g[i], e)
    return (1 - g)[:, None].astype(np.float32)


# ---------------------------------------------------------------- synths
def kick_synth(f0=135, f1=52, drop=0.028, dur=0.26, click=0.25, rng=None):
    n = int(dur * SR); t = np.arange(n) / SR
    f = f1 + (f0 - f1) * np.exp(-t / drop)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / (dur * .38))
    x += click * np.exp(-t / .0025) * np.sin(2 * np.pi * 2600 * t)
    return fade(np.tanh(x * 1.6)[:, None].astype(np.float32), .0006, .04)


def noise_hit(rng, dur, lo, hi, decay, attack=0.001):
    n = int(dur * SR); t = np.arange(n) / SR
    x = signal.sosfilt(signal.butter(2, [lo, hi], "band", fs=SR, output="sos"), rng.normal(size=(n, 2)), axis=0)
    x *= (np.exp(-t / decay) * np.minimum(1, t / attack))[:, None]
    return fade((x / np.abs(x).max()).astype(np.float32), 0, .02)


def riser(rng, dur, lo=400, hi=6000):
    n = int(dur * SR); x = rng.normal(size=(n, 2)); out = np.zeros((n, 2)); B = 1024
    zi = np.zeros((1, 2, 2))
    for i in range(0, n, B):
        k = i / n; f = lo * (hi / lo) ** k
        sos = signal.butter(1, [f * .7, min(f * 1.4, 20000)], "band", fs=SR, output="sos")
        out[i:i + B], zi = signal.sosfilt(sos, x[i:i + B], axis=0, zi=zi)
    return fade((out * (np.arange(n) / n)[:, None] ** 2 / np.abs(out).max()).astype(np.float32), .01, .015)


def whistler(rng, notes, dur_total, vib=0.22, breath=0.05):
    """One person whistling a whole phrase in a single breath of pitch: notes are
    (start s, length s, midi, strength). Slides between notes that touch."""
    n = int(dur_total * SR); t = np.arange(n) / SR
    p = np.zeros(n); a = np.zeros(n); prev_end = -9; prev = None
    p[:] = notes[0][2]
    for s, d, m, v in notes:
        i, j = int(s * SR), min(n, int((s + d) * SR))
        tt = np.arange(n - i) / SR
        near = prev is not None and s - prev_end < .06
        frm = prev if near else m - rng.uniform(.8, 1.8)
        gl = rng.uniform(.016, .026) if near else rng.uniform(.014, .022)
        p[i:] = m + (frm - m) * np.exp(-tt / gl)
        vi = np.clip((tt - .13) / .15, 0, 1) * vib
        p[i:] += vi * np.sin(2 * np.pi * rng.uniform(5.2, 6) * tt)
        k = j - i; e = np.ones(k); at = int(.018 * SR); rl = min(k, int(.05 * SR))
        e[:at] = np.linspace(0, 1, at) ** 1.3
        e *= .82 + .18 * np.exp(-np.arange(k) / SR / .08)
        e[-rl:] *= np.linspace(1, 0, rl)
        a[i:j] = np.maximum(a[i:j], e * v)
        prev, prev_end = m, s + d
    drift = np.interp(t, np.arange(0, dur_total + .3, .15), rng.normal(0, .05, int((dur_total + .3) / .15) + 1)[:len(np.arange(0, dur_total + .3, .15))])
    f = hz(p + drift + rng.uniform(-.06, .06)); ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(ph) + .06 * np.sin(2 * ph + .4) + .018 * np.sin(3 * ph)
    nz = signal.sosfilt(signal.butter(2, 900, "low", fs=SR, output="sos"), rng.normal(size=n))
    nz2 = signal.sosfilt(signal.butter(1, [1500, 7000], "band", fs=SR, output="sos"), rng.normal(size=n))
    x = x * (1 + nz * .35) + nz2 * breath * 3 + np.sin(ph) * nz * .5
    a = signal.sosfiltfilt(signal.butter(1, 60, "low", fs=SR, output="sos"), a)
    return (x * a * .3).astype(np.float32)


# ---------------------------------------------------------------- master
@njit(cache=True)
def _limit(peak, ceil, look, rel):
    n = len(peak); g = np.ones(n); cur = 1.0
    need = np.ones(n)
    for i in range(n):
        need[i] = min(1.0, ceil / peak[i]) if peak[i] > ceil else 1.0
    # sliding minimum over the look-ahead, then smooth release
    dq = np.zeros(n + 1, np.int64); h = 0; tl = 0
    for i in range(n + look):
        if i < n:
            while tl > h and need[dq[tl - 1]] >= need[i]: tl -= 1
            dq[tl] = i; tl += 1
        j = i - look
        if j >= 0:
            while dq[h] < j: h += 1
            m = need[dq[h]]
            cur = m if m < cur else cur + (min(m, 1.0) - cur) * rel
            g[j] = min(cur, m)
    return g


def limiter(x, ceil_db=-1.4, look=0.003, rel=0.08):
    def f(y):
        up = signal.resample_poly(y, 4, 1, axis=0)
        pk = np.abs(up).max(1); pk = pk[:len(y) * 4].reshape(-1, 4).max(1)
        L = int(look * SR)
        g = _limit(pk.astype(np.float64), db(ceil_db), L, 1 - np.exp(-1 / (rel * SR)))
        w = np.hanning(L + 2)[1:-1]; w /= w.sum()
        g = np.convolve(np.concatenate([np.full(L, g[0]), g]), w)[L - 1:L - 1 + len(g)]
        return y * g[:, None]
    k = SR
    y = f(np.concatenate([x[-3 * k:], x, x[:k]]))
    return y[3 * k:3 * k + len(x)].astype(np.float32)


def lufs(x):
    import pyloudnorm as pyln
    return pyln.Meter(SR).integrated_loudness(np.concatenate([x, x[:SR]]))


def master(x, target=-14.0, ceil=-2.4, tilt=()):
    x = eq(x, ("hp", 32), *tilt) if tilt else eq(x, ("hp", 32))
    x = x * db(-17 - lufs(x))
    x = comp(x, -19, 1.7, 25, 180)          # glue
    x = x * db(-13.5 - lufs(x))
    x = sat(x, 1.15, .7)
    for _ in range(4):
        y = limiter(x, ceil)
        x = x * db(target - lufs(y))
    return limiter(x, ceil)
