#!/usr/bin/env python3
"""Works out the music and writes it to music/ as WAV files that loop without a join:  tools/music.py

town    while they play: an easy, strolling tune
party   the celebration after the last call: faster, with more drums

Both tunes were made up for this game, and every instrument here is a few sums. Whatever still sounds at the end of a
loop is added to its beginning, so it goes round without a gap. Run tools/bake.sh afterwards. test/music.py checks them,
and that the sirens are quieter.
"""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
PEAK = 0.72
NOTES = {n: i for i, n in enumerate("C C# D D# E F F# G G# A A# B".split())}


def hz(name):
    return 440.0 * 2 ** ((NOTES[name[:-1]] + 12 * (int(name[-1]) + 1) - 69) / 12)


class Tune:
    def __init__(self, bpm, bars):
        self.beat = 60.0 / bpm
        self.n = round(bars * 4 * self.beat * RATE)
        self.s = [0.0] * self.n
        self.rng = random.Random(5)

    def add(self, at, long, f):
        """f(t) is added from beat `at`, for so many seconds"""
        i0 = round(at * self.beat * RATE)
        for i in range(int(long * RATE)):
            self.s[(i0 + i) % self.n] += f(i / RATE)

    def pluck(self, at, note, v, beats=1.0):
        """A marimba: a wooden knock, and a note that dies away"""
        w = 2 * math.pi * hz(note)
        fade = 4.2 + w / 1500
        self.add(at, min(1.3, 0.5 + beats * self.beat), lambda t: v * min(1.0, t * 400) * (
            math.sin(w * t) * math.exp(-t * fade) + 0.28 * math.sin(3.93 * w * t) * math.exp(-t * 22) + 0.10 * math.sin(2 * w * t) * math.exp(-t * 9)))

    def horn(self, at, note, v, beats):
        """Soft and round, for the tune itself"""
        w = 2 * math.pi * hz(note)
        long = beats * self.beat * 0.94

        def f(t):
            env = min(1.0, t / 0.03) * min(1.0, max(0.0, (long + 0.09 - t) / 0.09))
            p = w * t + 0.09 * min(1.0, t / 0.3) * math.sin(34 * t)
            return v * env * (math.sin(p) + 0.42 * math.sin(2 * p) * math.exp(-t * 2) + 0.20 * math.sin(3 * p) * math.exp(-t * 4) + 0.07 * math.sin(4 * p))
        self.add(at, long + 0.09, f)

    def bass(self, at, note, v, beats=0.9):
        w = 2 * math.pi * hz(note)
        long = beats * self.beat
        self.add(at, long + 0.05, lambda t: v * min(1.0, t * 150) * min(1.0, max(0.0, (long + 0.05 - t) / 0.05)) * math.exp(-t * 2.6) * (
            math.sin(w * t) + 0.5 * math.sin(2 * w * t) * math.exp(-t * 6) + 0.2 * math.sin(3 * w * t) * math.exp(-t * 9)))

    def drum(self, at, v):
        self.add(at, 0.22, lambda t: v * math.exp(-t * 22) * math.sin(2 * math.pi * (52 * t + 2.3 * (1 - math.exp(-t * 32)))))

    def brush(self, at, v, fade=38.0):
        last = [0.0]

        def f(t):
            x = self.rng.uniform(-1, 1)
            y = x - last[0]                 # only its bright part
            last[0] = x
            return v * 0.5 * y * math.exp(-t * fade) * min(1.0, t * 700)
        self.add(at, 4.0 / fade, f)

    def save(self, name):
        top = max(map(abs, self.s))
        soft = [math.tanh(1.5 * x / top) for x in self.s]
        top = max(map(abs, soft))
        to = Path(__file__).resolve().parent.parent / "music"
        to.mkdir(exist_ok=True)
        with wave.open(str(to / (name + ".wav")), "wb") as f:
            f.setnchannels(1)
            f.setsampwidth(2)
            f.setframerate(RATE)
            f.writeframes(struct.pack("<%dh" % self.n, *(round(x / top * PEAK * 32767) for x in soft)))
        print("%s: %.1f s" % (name, self.n / RATE))


CHORDS = {"F": ("F2", "C3", ("A3", "C4", "F4")), "Dm": ("D2", "A2", ("A3", "D4", "F4")), "Bb": ("A#2", "F2", ("A#3", "D4", "F4")),
          "C": ("C3", "G2", ("G3", "C4", "E4")), "Gm": ("G2", "D3", ("A#3", "D4", "G4")), "Am": ("A2", "E3", ("A3", "C4", "E4")), "C7": ("C3", "G2", ("A#3", "C4", "E4"))}


def play(tune, chords, lines, lively):
    for b, c in enumerate(chords):
        low, fifth, three = CHORDS[c]
        at = b * 4
        for i in range(4):
            tune.bass(at + i, low if i % 2 == 0 else fifth, 0.50 if i % 2 == 0 else 0.38)
            for n in three:                 # the chord, between the beats
                tune.pluck(at + i + 0.5, n, 0.115 if lively else 0.10, 0.4)
            tune.brush(at + i + 0.5, 0.20 if lively else 0.12)
            if lively:
                tune.brush(at + i, 0.10)
                tune.brush(at + i + 0.75, 0.07)
        for i in (0, 2) if not lively else (0, 1, 2, 3):
            tune.drum(at + i, 0.55)
        for i in (1, 3):
            tune.brush(at + i, 0.26 if lively else 0.15, 20.0)
    for line, instrument, v in lines:
        at = 0.0
        for w in line.split():
            note, long = w.split(":")
            if note != "-":
                getattr(tune, instrument)(at, note, v, float(long))
            at += float(long)
        assert abs(at - 4 * len(chords)) < 1e-6, at


def town():
    t = Tune(108, 16)
    chords = "F Dm Bb C F Dm Gm C Bb C Am Dm Gm C7 F C7".split()
    line = """C5:1 A4:.5 C5:.5 F5:1.5 E5:.5  D5:1 A4:1 -:2    D5:1 A#4:.5 D5:.5 G5:1 F5:1  E5:2 -:2
              C5:1 A4:.5 C5:.5 F5:1.5 G5:.5  A5:1 F5:1 -:2    G5:.5 F5:.5 D5:1 A#4:1 D5:1   C5:2 -:2
              F5:1.5 D5:.5 A#4:1 D5:1  E5:1.5 C5:.5 G4:1 C5:1   C5:1 E5:1 A5:1 E5:1  F5:2 D5:1 -:1
              A#4:.5 D5:.5 G5:1 F5:.5 D5:.5 A#4:1   C5:.5 E5:.5 G5:1 E5:1 C5:1   F5:1 C5:1 A4:1 F4:1   -:4"""
    high = """-:8 -:6 F5:.5 G5:.5 A5:1  -:2 G5:.5 E5:.5 C5:1   -:6 C6:.5 A5:.5 F5:1   -:6 E5:.5 D5:.5 C5:1
              -:12   -:12   C6:.5 A#5:.5 G5:.5 E5:.5 C5:1 -:1"""
    play(t, chords, [(line, "horn", 0.30), (high, "pluck", 0.20)], False)
    t.save("town")


def party():
    t = Tune(138, 8)
    chords = "F Bb F C F Bb C7 F".split()
    line = """F5:.5 F5:.5 A5:1 C6:1 A5:1   D6:1 C6:.5 A#5:.5 F5:2    A5:.5 A5:.5 C6:1 A5:.5 G5:.5 F5:1   G5:3 -:1
              F5:.5 F5:.5 A5:1 C6:1 A5:1   D6:1 C6:.5 A#5:.5 D6:2   C6:.5 A#5:.5 G5:1 E5:1 G5:1   F5:2 -:2"""
    low = """C5:2 F5:2  F5:2 D5:2  F5:2 C5:2  E5:.5 D5:.5 C5:1 E5:1 -:1
             C5:2 F5:2  F5:2 A#5:2  E5:2 A#4:2  A4:.5 C5:.5 F5:.5 A5:.5 C6:1 -:1"""
    play(t, chords, [(line, "horn", 0.28), (line, "pluck", 0.16), (low, "pluck", 0.16)], True)
    t.save("party")


if __name__ == "__main__":
    town()
    party()
