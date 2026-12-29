"""Synth voices for the electro sounds: clean oscillators through a moving filter."""
import numpy as np
from numba import njit
from scipy import signal
from engine import SR, hz, fade


@njit(cache=True, fastmath=True)
def _osc(freq, kind, width, ph0):
    """Band-limited saw (0) or pulse (1), smoothed at each edge."""
    n = len(freq); out = np.empty(n, np.float32); p = ph0
    for i in range(n):
        d = freq[i] / SR
        def_ = 0.0
        if p < d: t = p / d; def_ = t + t - t * t - 1.0
        elif p > 1 - d: t = (p - 1) / d; def_ = t * t + t + t + 1.0
        v = 2 * p - 1 - def_
        if kind == 1:
            q = p + width[i]
            if q >= 1: q -= 1
            e = 0.0
            if q < d: t = q / d; e = t + t - t * t - 1.0
            elif q > 1 - d: t = (q - 1) / d; e = t * t + t + t + 1.0
            v = (v - (2 * q - 1 - e)) * .7
        out[i] = v
        p += d
        if p >= 1: p -= 1
    return out


@njit(cache=True, fastmath=True)
def lowpass(x, cut, res):
    """Two state-variable stages in a row (24 dB/octave), cutoff per sample."""
    out = np.empty_like(x); a1 = a2 = b1 = b2 = 0.0; k = 2 - 1.9 * res
    for i in range(len(x)):
        g = np.tan(np.pi * min(cut[i], 18000.0) / SR)
        d = 1 / (1 + g * (g + k))
        v1 = d * (a1 + g * (x[i] - a2)); v2 = a2 + g * v1
        a1 = 2 * v1 - a1; a2 = 2 * v2 - a2
        d2 = 1 / (1 + g * (g + 1.6))
        w1 = d2 * (b1 + g * (v2 - b2)); w2 = b2 + g * w1
        b1 = 2 * w1 - b1; b2 = 2 * w2 - b2
        out[i] = w2
    return out


def osc(freq, kind="saw", width=.5, phase=0.0):
    w = np.broadcast_to(np.asarray(width, np.float64), len(freq)).copy()
    return _osc(np.asarray(freq, np.float64), 0 if kind == "saw" else 1, w, phase)


def env(n, a, d, s, r, hold):
    t = np.arange(n) / SR
    e = np.where(t < a, t / a, s + (1 - s) * np.exp(-(t - a) / d))
    rel = np.clip((t - hold) / r, 0, 1)
    return (e * (1 - rel) ** 2).astype(np.float32)


def pluck(rng, midi, dur, v, bright=1.0):
    n = int((dur + .25) * SR); t = np.arange(n) / SR; f = hz(midi)
    out = np.zeros((n, 2), np.float32)
    cut = 350 + f * .8 + (2600 + 5200 * v) * bright * np.exp(-t / (.045 + .05 * v))
    for c, det in enumerate((-.055, .055)):
        x = osc(np.full(n, f * 2 ** (det / 12)), "saw", phase=rng.random()) + .7 * osc(np.full(n, f * 2 ** (-det * .6 / 12)), "pulse", .32, rng.random())
        out[:, c] = lowpass(x.astype(np.float32), cut, .45)
    return out * (env(n, .0015, .16, .12, .12, dur) * v)[:, None] * .4


def supersaw(rng, midis, dur, v, cut0=900, cut1=4200, swell=.06):
    n = int((dur + .12) * SR); t = np.arange(n) / SR; out = np.zeros((n, 2), np.float32)
    for m in midis:
        for k, det in enumerate((-.19, -.11, -.05, 0, .06, .12, .2)):
            x = osc(np.full(n, hz(m + det + rng.normal(0, .01))), "saw", phase=rng.random()); p = (k / 6 * 2 - 1) * .9 * (1 if k % 2 else -1)
            out[:, 0] += x * (1 - p) * .5; out[:, 1] += x * (1 + p) * .5
    cut = cut0 + (cut1 - cut0) * v * np.minimum(1, t / swell) * np.exp(-t / 1.6)
    for c in (0, 1): out[:, c] = lowpass(out[:, c], cut, .12)
    return out * (env(n, .012, .5, .75, .1, dur) * v * .1)[:, None]


def synthbass(rng, midi, dur, v, frm=None, growl=1.0):
    n = int((dur + .04) * SR); t = np.arange(n) / SR
    m = midi + ((frm - midi) * np.exp(-t / .02) if frm is not None else 0)
    f = hz(m + np.zeros(n)); x = osc(f, "saw") * .8 + osc(f * 1.004, "pulse", .4, .3) * .6
    y = lowpass(x.astype(np.float32), 120 + f * 1.5 + growl * (500 + 1900 * v) * np.exp(-t / .09), .5)
    y = np.tanh(y * 1.6) * .6 + .75 * np.sin(2 * np.pi * np.cumsum(f) / SR)
    return (y * env(n, .003, .35, .7, .035, dur) * v * .5)[:, None].astype(np.float32)


VOWEL = {"a": (800, 1200, 2600), "e": (480, 1900, 2600), "i": (300, 2250, 3000), "o": (480, 850, 2500), "u": (330, 780, 2300)}


def _glide(notes, n, gl):
    p = np.full(n, float(notes[0][2])); a = np.zeros(n); prev = None; t0 = -9
    for s, d, m, v in notes:
        i, j = max(0, int(s * SR)), min(n, int((s + d) * SR)); tt = np.arange(n - i) / SR
        frm = prev if prev is not None and s - t0 < .05 else m - .7
        p[i:] = m + (frm - m) * np.exp(-tt / gl) + .16 * np.clip((tt - .16) / .2, 0, 1) * np.sin(2 * np.pi * 5.6 * tt)
        k = j - i; e = .85 + .15 * np.exp(-np.arange(k) / SR / .06); u = min(k, int(.008 * SR)); w = min(k, int(.04 * SR))
        e[:u] *= np.linspace(0, 1, u); e[-w:] *= np.linspace(1, 0, w); a[i:j] = np.maximum(a[i:j], e * v)
        prev, t0 = m, s + d
    return p, a


def lead(rng, notes, total, wide=.07):
    """A sliding lead: notes are (start, length, midi, strength)."""
    n = int(total * SR); p, a = _glide(notes, n, .022); t = np.arange(n) / SR; out = np.zeros((n, 2), np.float32)
    pw = .5 + .22 * np.sin(2 * np.pi * .7 * t)
    for c, d in enumerate((-wide, wide)):
        x = osc(hz(p + d), "pulse", pw, .2 * c) + .55 * osc(hz(p), "saw", phase=.5) + .3 * osc(hz(p - 12), "pulse", .5)
        out[:, c] = lowpass((x * a).astype(np.float32), 700 + 3800 * a, .2)
    return out * .3


def robot(rng, notes, total, vowels):
    """A friendly talking robot: a buzzy voice through moving vowel shapes, no words."""
    n = int(total * SR); p, a = _glide(notes, n, .012)
    x = osc(hz(p), "saw") + .5 * osc(hz(p + .06), "pulse", .3, .4); x = np.concatenate([[0], np.diff(x)]) * .4 + x * .6
    F = np.zeros((3, n))
    for i, (s, d, m, v) in enumerate(notes):
        w = vowels[i % len(vowels)]; k = max(0, int(s * SR)); z = min(n, int((s + d) * SR))
        for q in range(3): F[q, k:] = np.interp(np.arange(n - k), [0, max(1, (z - k) * .6)], [VOWEL[w[0]][q], VOWEL[w[-1]][q]])
    out = np.zeros(n)
    B = 96
    for q, g in enumerate((1, .7, .35)):
        zi = np.zeros((1, 2))
        for i in range(0, n, B):
            f = F[q, i] or 500; bw = 90 + f * .07; r = np.exp(-np.pi * bw / SR); w = 2 * np.pi * f / SR
            sos = np.array([[(1 - r), 0, -(1 - r) * r, 1, -2 * r * np.cos(w), r * r]])
            y, zi = signal.sosfilt(sos, x[i:i + B], zi=zi); out[i:i + B] += y * g
    return (np.tanh(out * a * 2.2) * .35 + 0)[:, None].astype(np.float32)


def blip(midi, v=.8, up=7, dur=.09):
    """A little bubble: a round tone that hops upward as it pops."""
    n = int(dur * SR); t = np.arange(n) / SR
    p = midi + up * (t / dur) ** 1.7
    x = np.sin(2 * np.pi * np.cumsum(hz(p)) / SR) + .12 * np.sin(4 * np.pi * np.cumsum(hz(p)) / SR)
    return fade((x * np.minimum(1, t / .003) * np.exp(-t / (dur * .55)) * v * .4)[:, None].astype(np.float32), 0, .02)
