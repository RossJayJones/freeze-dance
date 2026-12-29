"""The old built-in tune, rendered offline from the web game's recipe, for comparison.
    python old_tune.py OUT.wav [hero]      (10 bars, played four times)"""
import sys, numpy as np, soundfile as sf
from scipy import signal
SR = 48000
H = {"biscuit": (124, "tri", "I V vi IV", "3.3.4.3.2...1.2.3.3.4.5.4...2...", 262), "stomper": (120, "sqr", "vi IV I V", "0..0..3.2...1...0..0..3.4...3...", 220),
     "beep": (128, "saw", "I IV vi V", "02350235023502355320532053205320", 294), "pip": (122, "sin", "IV I V vi", "4...3...2.3.4...5...4...3.2.1...", 330)}
CH = {"I": (0, [0, 4, 7]), "IV": (5, [0, 5, 9]), "V": (-5, [-1, 2, 7]), "vi": (-3, [0, 4, 9])}
bpm, wave, ch, hook, key = H[sys.argv[2] if len(sys.argv) > 2 else "biscuit"]
prog = [CH[k] for k in ch.split()]; step = 15 / bpm; rng = np.random.default_rng(1); BARS = 40
N = int(BARS * 16 * step * SR); st = lambda n: 2 ** (n / 12); mk = lambda: np.zeros(N + SR * 3)
bus, duck, pf, bf, lf = mk(), mk(), mk(), mk(), mk()
def osc(kind, f, n):
    ph = np.cumsum(np.broadcast_to(f, n)) / SR
    if kind == "sin": return np.sin(2 * np.pi * ph)
    f0 = float(np.mean(f)); out = np.zeros(n)
    for k in range(1, int(20000 / f0) + 1):
        a = {"saw": -2 / np.pi * (-1) ** k / k, "sqr": 4 / np.pi / k * (k % 2), "tri": 8 / np.pi ** 2 / k ** 2 * (k % 2) * (-1) ** ((k - 1) // 2)}[kind]
        if a: out += a * np.sin(2 * np.pi * k * ph)
    return out
def note(f, at, ln, kind, v, out, slide=None):
    n = int(ln * SR); t = np.arange(n) / n; i = int(at * SR)
    out[i:i + n] += osc(kind, f * (slide / f) ** t if slide else f, n) * v * (.001 / v) ** t
def bi(x, kind, f, q):
    w = 2 * np.pi * f / SR; c = np.cos(w); al = np.sin(w) / (2 * (q if kind == "bp" else 10 ** (q / 20)))
    b = {"lp": [(1 - c) / 2, 1 - c, (1 - c) / 2], "hp": [(1 + c) / 2, -1 - c, (1 + c) / 2], "bp": [al, 0, -al]}[kind]
    return signal.lfilter(b, [1 + al, -2 * c, 1 - al], x)
def noise(at, ln, v, kind, f, out, q=1, up=0, sweep=None):
    n = int(ln * SR); t = np.arange(n) / n; x = rng.uniform(-1, 1, n)
    if sweep:
        y = np.zeros(n)
        for j in range(0, n, 2048): y[j:j + 2048] = bi(x[max(0, j - 2048):j + 2048], kind, f * (sweep / f) ** (j / n), q)[-len(y[j:j + 2048]):]
    else: y = bi(x, kind, f, q)
    i = int(at * SR); out[i:i + n] += y * (.001 * (v / .001) ** t if up else v * (.001 / v) ** t)
dg = np.ones(N + SR * 3); loud = .26 if wave in ("sin", "tri") else .08
def kick(at):
    note(160, at, .22, "sin", .95, bus, 42); i = int(at * SR); n = int(step * 3.2 * SR); dg[i:i + n] = np.linspace(.18, 1, n)
def clap(at, v=.9): noise(at, .03, v * .7, "bp", 1300, bus, 1.4); noise(at + .012, .18, v, "bp", 1300, bus, 1.4)
for n in range(BARS * 16):
    at = n * step; i = n % 16; bar = (n >> 4) % 10; root, c = prog[bar % 4]; pos = (bar - 8) * 16 + i
    if bar < 8:
        if i % 4 == 0: kick(at)
        if i in (4, 12): clap(at)
        if i % 4 == 2: noise(at, .11, .28, "hp", 7000, bus); note(key / 4 * st(root), at, step * 1.7, "saw", .32, bf); note(key / 4 * st(root), at, step * 1.7, "sin", .4, duck)
        if i == 0:
            for t in c:
                for d in (-11, 11):
                    m = int(step * 16 * SR); e = np.interp(np.arange(m) / SR, [0, .03, step * 16 - .06, step * 16], [0, .045, .045, 0]); j = int(at * SR)
                    pf[j:j + m] += osc("saw", key / 2 * st(t) * 2 ** (d / 1200), m) * e
            if bar == 0: noise(at, 1.4, .35, "hp", 3500, bus)
    else:
        if (i % 4 == 0 if pos < 16 else pos < 28 and i % 2 == 0): kick(at)
        if pos < 28 and (i % 4 == 0 if pos < 8 else i % 2 == 0 if pos < 16 else True): clap(at, .25 + .6 * pos / 28)
        if pos == 0: noise(at, step * 28, .3, "bp", 300, bus, 2, 1, 7000)
    if i % 2 and not (bar == 9 and i >= 12): noise(at, .035, .09, "hp", 9000, bus)
    h = hook[n % 32]
    if h != "." and not (bar == 9 and i >= 12):
        tones = c + [t + 12 for t in c]; j = 1
        while j < 4 and hook[(n + j) % 32] == ".": j += 1
        note(key * st(tones[int(h)]), at, step * j * .95, wave, loud, lf)
x = (bus + (duck + bi(pf, "lp", 2000, 1) + bi(bf, "lp", 700, 1)) * dg + bi(lf, "lp", 3800, 1))[:N]
import os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from engine import limiter, lufs, db            # same loudness as the new one, so the comparison is fair
x = np.stack([x, x], 1).astype(np.float32)
for _ in range(4): x = x * db(-14 - lufs(limiter(x, -2)))
sf.write(sys.argv[1], limiter(x, -2), SR, subtype="PCM_16")
