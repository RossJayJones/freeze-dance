#!/usr/bin/env python3
"""Test only: checks the siren files by numbers: the join of each loop, the pitches, the loudness.   test/sirens.py"""
import struct
import sys
import wave
from pathlib import Path

bad = 0


def check(ok, what):
    global bad
    bad += not ok
    print(("ok    " if ok else "FAIL  ") + what)


def pitches(s, rate):
    """[when, Hz] for each wave, from where it crosses zero going up. The loop is taken twice, so the join is in it"""
    cross = [i + s[i] / (s[i] - s[i + 1]) for i in range(len(s) - 1) if s[i] < 0 <= s[i + 1]]
    return [((a + b) / 2 / rate, rate / (b - a)) for a, b in zip(cross, cross[1:])]


for name in ("wail", "yelp", "hilo"):
    with wave.open(str(Path(__file__).resolve().parent.parent / "sirens" / (name + ".wav"))) as f:
        rate, n = f.getframerate(), f.getnframes()
        check((f.getnchannels(), f.getsampwidth(), rate) == (1, 2, 44100), f"{name}: mono, 16 bits, 44100 a second, {n / rate:.2f} s")
        s = struct.unpack("<%dh" % n, f.readframes(n))
    top = max(map(abs, s))
    check(0.5 * 32767 < top < 0.8 * 32767, f"{name}: loudest {top / 32767:.2f} of full, so nothing is cut off")
    two = s + s
    step = [two[i + 1] - two[i] for i in range(len(two) - 1)]
    bend = [step[i + 1] - step[i] for i in range(len(step) - 1)]
    near = range(n - 160, n - 4)          # two whole waves of the lowest note
    # at the join itself, against what's usual just beside it at the same pitch
    check(abs(step[n - 1]) <= max(abs(step[i]) for i in near) * 1.05, f"{name}: the wave carries on over the join: a step of {step[n - 1]}, beside it up to {max(abs(step[i]) for i in near)}")
    at = max(abs(bend[n - 2]), abs(bend[n - 1]))
    check(at <= max(abs(bend[i]) for i in near) * 1.05, f"{name}: and so does its slope: {at}, beside it up to {max(abs(bend[i]) for i in near)}")
    p = pitches(two, rate)
    jump = max(abs(b[1] / a[1] - 1) for a, b in zip(p, p[1:]) if abs(a[0] - n / rate) < 0.01)
    usual = max(abs(b[1] / a[1] - 1) for a, b in zip(p, p[1:]))
    check(jump <= usual + 1e-9 and usual < 0.12, f"{name}: the pitch doesn't jump at the join: {jump * 100:.2f}% from one wave to the next, {usual * 100:.2f}% at most anywhere")
    low, high = min(x[1] for x in p), max(x[1] for x in p)
    if name == "hilo":
        ok = lambda f: abs(f - 660) < 4 or abs(f - 880) < 4
        check(abs(low - 660) < 4 and abs(high - 880) < 4, f"{name}: two tones, {low:.0f} and {high:.0f} Hz")
        check(sum(ok(x[1]) for x in p) / len(p) > 0.9, f"{name}: and hardly anything between them")
    else:
        check(abs(low - 600) < 12 and abs(high - 1400) < 20, f"{name}: from {low:.0f} to {high:.0f} Hz")
    mid = (low + high) / 2
    three = pitches(s * 3, rate)
    ups = sum(1 for a, b in zip(three, three[1:]) if a[1] < mid <= b[1] and 0.5 * n < a[0] * rate <= 1.5 * n)
    want = {"wail": 1, "yelp": 6, "hilo": 2}[name]
    check(ups == want, f"{name}: goes up and down {ups} times in {n / rate:.1f} s")
print("TEST DONE, %d failed" % bad)
sys.exit(bad > 0)
