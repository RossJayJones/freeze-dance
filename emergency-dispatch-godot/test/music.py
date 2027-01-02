#!/usr/bin/env python3
"""Test only: checks the music files by numbers: the join of each loop, and that every siren is quieter than the music,
as an ear hears it, at the levels set in scripts/siren.gd and scripts/music.gd.   test/music.py"""
import cmath
import math
import re
import struct
import sys
import wave
from pathlib import Path

here = Path(__file__).resolve().parent.parent
bad = 0


def check(ok, what):
    global bad
    bad += not ok
    print(("ok    " if ok else "FAIL  ") + what)


def read(p):
    with wave.open(str(p)) as f:
        n, r = f.getnframes(), f.getframerate()
        assert (f.getnchannels(), f.getsampwidth()) == (1, 2)
        return [v / 32767 for v in struct.unpack("<%dh" % n, f.readframes(n))], r


def fft(x):
    n = len(x)
    if n == 1:
        return x
    a, b = fft(x[0::2]), fft(x[1::2])
    t = [cmath.exp(-2j * math.pi * k / n) * b[k] for k in range(n // 2)]
    return [a[k] + t[k] for k in range(n // 2)] + [a[k] - t[k] for k in range(n // 2)]


def heard(s, rate):
    """How loud it is in dB, weighted as an ear does (the A curve)"""
    n, total, lots = 8192, 0.0, 0
    for at in range(0, len(s) - n, n * 2):
        y = fft([s[at + i] * (0.5 - 0.5 * math.cos(2 * math.pi * i / n)) for i in range(n)])
        for k in range(1, n // 2):
            f = (k * rate / n) ** 2
            a = 1.2589 * 12194 ** 2 * f * f / ((f + 20.6 ** 2) * math.sqrt((f + 107.7 ** 2) * (f + 737.9 ** 2)) * (f + 12194 ** 2))
            total += 2 * abs(y[k] * a) ** 2 / (n * n * 0.375)
        lots += 1
    return 10 * math.log10(total / lots)


def level(file):
    return float(re.search(r"^const LEVEL := (-?[\d.]+)", (here / "scripts" / file).read_text(), re.M)[1])


music = {}
for name in ("town", "party"):
    s, rate = read(here / "music" / (name + ".wav"))
    top = max(map(abs, s))
    check(0.5 < top < 0.8, f"{name}: {len(s) / rate:.1f} s, loudest {top:.2f} of full")
    step = [abs(s[(i + 1) % len(s)] - s[i]) for i in range(len(s))]
    usual = sorted(step)[int(len(step) * 0.995)]
    check(step[-1] <= usual, f"{name}: no click at the join: a step of {step[-1]:.4f}, elsewhere up to {usual:.4f}")
    music[name] = heard(s, rate) + level("music.gd")
for name in ("wail", "hilo", "yelp"):
    s, rate = read(here / "sirens" / (name + ".wav"))
    db = heard(s, rate) + level("siren.gd")
    check(db < music["town"] - 1.0, f"{name}: {db:.1f} dB, and the music {music['town']:.1f}")
print("TEST DONE, %d failed" % bad)
sys.exit(bad > 0)
