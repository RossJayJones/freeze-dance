#!/usr/bin/env python3
"""Works out the three sirens and writes them to sirens/ as WAV files that loop without a join:  tools/sirens.py

wail   fire engine   a slow sweep, 600 to 1400 Hz and back, 2.4 s
yelp   police car    the same sweep six times as fast
hilo   ambulance     two tones in turn, 0.6 s each

Nothing but sums. Each pitch goes round in a smooth circle that ends where it began, and the whole is stretched by a
hair so that a loop holds a whole number of waves. So both the wave and its slope carry straight on over the join.
Run tools/bake.sh afterwards. test/sirens.py checks the files.
"""
import math
import struct
import wave
from pathlib import Path

RATE = 44100
LONG = 2.4                              # seconds, for all three, so a child hears a full rise and fall within the 3 s limit
LOW, HIGH = 600.0, 1400.0
TONES = 660.0, 880.0
SLIDE = 0.03                            # seconds from one tone to the other: a sudden change would click
TONE = (1.0, 0.30, 0.10)                # how much of the note, and of 2 and 3 times it: more would be harsher
PEAK = 0.7


def sweep(times):
    return lambda t: LOW * (HIGH / LOW) ** (0.5 - 0.5 * math.cos(2 * math.pi * times * t / LONG))


def hilo(t):
    t = (t + SLIDE / 2) % 1.2           # the join is in the middle of a slide, where it's hardest: a good test of the sums
    u = min(1.0, t / SLIDE) if t < 0.6 else 1.0 - min(1.0, (t - 0.6) / SLIDE)
    u = u * u * (3 - 2 * u)
    return TONES[0] + (TONES[1] - TONES[0]) * u


def make(pitch):
    n = round(LONG * RATE)
    # where in its wave each sample is: the pitch added up, with its middle value between two samples
    at = [0.0]
    for i in range(n):
        at.append(at[-1] + pitch((i + 0.5) / RATE) / RATE)
    fit = round(at[-1]) / at[-1]
    wave_ = [sum(k * math.sin(2 * math.pi * (h + 1) * a * fit) for h, k in enumerate(TONE)) for a in at[:-1]]
    top = max(map(abs, wave_))
    return [round(v / top * PEAK * 32767) for v in wave_], fit


if __name__ == "__main__":
    to = Path(__file__).resolve().parent.parent / "sirens"
    to.mkdir(exist_ok=True)
    for name, pitch in {"wail": sweep(1), "yelp": sweep(6), "hilo": hilo}.items():
        data, fit = make(pitch)
        with wave.open(str(to / (name + ".wav")), "wb") as f:
            f.setnchannels(1)
            f.setsampwidth(2)
            f.setframerate(RATE)
            f.writeframes(struct.pack("<%dh" % len(data), *data))
        print("%s: %.2f s, stretched by %.4f%%" % (name, len(data) / RATE, abs(fit - 1) * 100))
