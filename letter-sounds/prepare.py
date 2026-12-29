#!/usr/bin/env python3
"""Makes clips/ from recordings/, ready for any game: <letter>.wav, and phrases/<id>.wav for those in phrases.json.

    python3 letter-sounds/prepare.py             only what's missing or out of date
    python3 letter-sounds/prepare.py --check     list what's out of date, and change nothing
    python3 letter-sounds/prepare.py --try       make try/listen.html, to hear every voice in voices.py side by side
    python3 letter-sounds/prepare.py --voice slightly-higher
                                                 change clips/ to that voice, and keep to it; "natural" changes it back

Each clip has the quiet cut off both ends, a tiny fade, and about the same loudness as the others. The recordings are
only ever read. Git ignores the clips, as it does the recordings. Needs nothing but Python 3.
"""
import array
import base64
import hashlib
import json
import math
import os
import string
import sys
import wave
from pathlib import Path

from voices import VOICES, change

HERE = Path(__file__).resolve().parent
FROM, TO = HERE / "recordings", HERE / "clips"
NOTES = TO / "made-from.json"
TRY = HERE / "try"
CHOSEN = TO / "voice.txt"     # not there means the natural voice
# Clips are made again if their recording changes, or this number does. The family has heard these and likes them, so
# raise it only for a change they should hear.
WAY = 1

LOUD = -18.0        # what every clip aims for: its loudest 100 ms, weighted the way ears hear, in dB below full scale
PEAK = -1.5         # and no sample goes above this
MOST = 18.0         # never turned up by more than this...
HISS = -55.0        # ...nor so far that the room's own noise gets louder than this
FRAME = 0.005       # seconds in one step of the search for the sound's ends


def db(power):
    return 10 * math.log10(power + 1e-12)


def biquad(x, b0, b1, b2, a1, a2):
    out, x1, x2, y1, y2 = [], 0.0, 0.0, 0.0, 0.0
    for v in x:
        y = b0 * v + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        x2, x1, y2, y1 = x1, v, y1, y
        out.append(y)
    return out


def high_pass(x, rate, hz, q=0.7071):
    w = 2 * math.pi * hz / rate
    c, a = math.cos(w), math.sin(w) / (2 * q)
    n = 1 + a
    return biquad(x, (1 + c) / 2 / n, -(1 + c) / n, (1 + c) / 2 / n, -2 * c / n, (1 - a) / n)


def high_shelf(x, rate, hz, gain, q=0.7071):
    w, g = 2 * math.pi * hz / rate, 10 ** (gain / 40)
    c, s = math.cos(w), 2 * math.sqrt(g) * math.sin(w) / (2 * q)
    n = (g + 1) - (g - 1) * c + s
    return biquad(x, g * ((g + 1) + (g - 1) * c + s) / n, -2 * g * ((g - 1) + (g + 1) * c) / n,
                  g * ((g + 1) + (g - 1) * c - s) / n, 2 * ((g - 1) - (g + 1) * c) / n, ((g + 1) - (g - 1) * c - s) / n)


def ears(x, rate):
    """Weighted about as broadcast loudness is: less for rumble, more for hiss"""
    return high_pass(high_shelf(x, rate, 1500, 4.0), rate, 50)


def levels(x, step):
    return [db(sum(v * v for v in x[i:i + step]) / step) for i in range(0, len(x) - step + 1, step)]


def find(level, text=""):
    """The sound's first and last frames. There's one sound in a recording; the rest is quiet, with a click or two from
    the mouse, which can be louder than a soft "mmm". So it's the stretch with most sound in it, not the loudest."""
    floor = sorted(level)[len(level) // 5]
    over = max(floor + 10, max(level) - 35)
    runs, start, last = [], None, 0
    for i, v in enumerate(level + [-200.0] * 20):
        if v > over:
            if start is None:
                start = i
            last = i
        elif start is not None and i - last > 0.06 / FRAME:     # x and k go quiet for a moment in the middle
            runs.append((start, last))
            start = None
    if not runs:
        raise ValueError("no sound found")
    a, b = max(runs, key=lambda r: sum(max(0.0, v - over) for v in level[r[0]:r[1] + 1]))
    if text:
        # Words have quiet moments in them and sentences have pauses, but a click can come as soon after. So a close sound
        # is taken in; one further off only if it's as strong as speech. A tick at the very end only belongs to a word
        # that ends in one, like "hat", and only once.
        top = max(level[a:b + 1])
        last = text.lower().rstrip(".!?").rstrip("e")[-1:]        # the e of "garage" is silent
        tick = last in "ptkcbdg" or last == "x" and " " not in text
        for after in (True, False):
            for r in runs if after else reversed(runs):
                gap = (r[0] - b if after else a - r[1]) * FRAME
                peak = max(level[r[0]:r[1] + 1]) - top
                secs = (r[1] - r[0]) * FRAME
                if gap <= 0 or peak < -33:
                    continue
                usual = sorted(level[r[0]:r[1] + 1])[(r[1] - r[0]) // 2] - top      # a click dies away at once; speech doesn't
                strong = " " in text and gap < 0.7 and peak > -17 and secs > 0.12 and usual > -28
                if after and not strong:
                    if (secs < 0.09 or usual < -28) and not tick or gap > (0.4 if tick and last in "ptkcx" and " " not in text else 0.2):
                        continue
                    tick = False
                elif not strong and (gap > 0.2 or secs < 0.09 and gap > 0.08):
                    continue
                a, b = min(a, r[0]), max(b, r[1])
        # the faint last of an s or a z, which comes and goes
        k, quiet = b + 1, 0
        while k < len(level) and quiet < 0.06 / FRAME and level[k] < level[b] + 8:
            quiet = 0 if level[k] > max(top - 42, floor + 6) else quiet + 1
            k += 1
            if not quiet:
                b = k - 1
    # soft beginnings and endings: carry on outwards while it's above the room and still dying away. A click is a rise.
    end = max(floor + 4, max(level[a:b + 1]) - 45)

    def outwards(k, way, most):
        low, n = level[k], 0
        while 0 < k < len(level) - 1 and n < most / FRAME:
            v = level[k + way]
            if v < end or v > low + 5:
                break
            low = min(low, v)
            k += way
            n += 1
        return k

    return outwards(a, -1, 0.12), outwards(b, 1, 0.25)


def read(source):
    with wave.open(str(source)) as w:
        if w.getsampwidth() != 2 or w.getnchannels() != 1:
            raise ValueError("needs to be 16-bit mono")
        rate = w.getframerate()
        raw = array.array("h", w.readframes(w.getnframes()))
    if sys.byteorder == "big":
        raw.byteswap()
    return [v / 32768 for v in raw], rate


def prepare(source, target, voice=None, text=""):
    x, rate = read(source)
    x = high_pass(x, rate, 60)
    step = int(rate * FRAME)
    a, b = find(levels(x, step), text)
    first = max(0, a * step - int(rate * 0.012))
    clip = x[first:min(len(x), (b + 1) * step + int(rate * 0.030))]
    quiet = sorted(levels(ears(x, rate), step))
    hiss = quiet[len(quiet) // 5]
    if voice:
        clip = change(clip, rate, *voice)
    heard = ears(clip, rate)
    # the loudest 100 ms, so that a short "t" isn't turned up just for being short
    n = rate // 10
    near = max(sum(v * v for v in heard[i:i + n]) / n for i in range(0, max(1, len(heard) - n), step))
    top = 20 * math.log10(max(map(abs, clip)))
    want = LOUD - db(near)
    gain = min(want, PEAK - top, MOST, HISS - hiss if want > 0 else want)
    fade_in, fade_out = int(rate * 0.006), int(rate * 0.025)
    g = 10 ** (gain / 20)
    out = array.array("h")
    for i, v in enumerate(clip):
        k = min(1.0, i / fade_in, (len(clip) - 1 - i) / fade_out)
        out.append(int(round(v * g * (0.5 - 0.5 * math.cos(math.pi * k)) * 32767)))
    if sys.byteorder == "big":
        out.byteswap()
    target.parent.mkdir(parents=True, exist_ok=True)
    part = target.with_suffix(".part")
    with wave.open(str(part), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(out.tobytes())
    os.replace(part, target)
    return {"from": round(first / rate, 3), "secs": round(len(clip) / rate, 3), "gain": round(gain, 1),
            "loud": round(db(near) + gain, 1), "peak": round(top + gain, 1), "noise": round(hiss + gain, 1)}


def main(args):
    if args == ["--try"]:
        return listen()
    if args[:1] == ["--voice"] and len(args) == 2:
        if args[1] not in VOICES:
            sys.exit("The voices are: " + ", ".join(VOICES))
        TO.mkdir(exist_ok=True)
        CHOSEN.write_text(args[1] + "\n")
    elif args not in ([], ["--check"]):
        sys.exit(__doc__)
    voice = CHOSEN.read_text().strip() if CHOSEN.exists() else "natural"
    try:
        made = json.loads(NOTES.read_text())
    except (OSError, ValueError):
        made = {}
    bad = False
    listed = json.loads((HERE / "phrases.json").read_text())["groups"]
    phrases = {f"phrases/{p['id']}": p["text"] for g in listed for p in g["phrases"]}
    for c in [*string.ascii_lowercase, *phrases]:
        source, target = FROM / f"{c}.wav", TO / f"{c}.wav"
        if not source.exists():     # with no recordings here, any clips are used as they are
            continue
        stamp = hashlib.sha256((str(WAY) + ("" if voice == "natural" else voice)).encode() + source.read_bytes()).hexdigest()
        if target.exists() and made.get(c, {}).get("stamp") == stamp:
            continue
        if args == ["--check"]:
            print(f"{c} is missing or out of date")
            continue
        try:
            info = prepare(source, target, VOICES[voice], phrases.get(c, ""))
        except (ValueError, wave.Error, EOFError) as e:
            print(f"{c}: {e}, so it was left alone", file=sys.stderr)
            bad = True
            continue
        print(f"{c}: {info['secs']:.2f} s, {info['gain']:+5.1f} dB, loudness {info['loud']}, peak {info['peak']}, noise {info['noise']}")
        made[c] = {"stamp": stamp, **info}
        NOTES.write_text(json.dumps(made, indent=1) + "\n")
    print(f"clips/ has {len(list(TO.glob('?.wav')))} letters and {len(list(TO.glob('phrases/*.wav')))} of {len(phrases)} phrases, in the {voice} voice")
    return bad


def listen():
    """A page with every letter in every voice, and a few words"""
    data = {}
    for name, voice in VOICES.items():
        data[name] = {}
        for c in string.ascii_lowercase:
            if (FROM / f"{c}.wav").exists():
                prepare(FROM / f"{c}.wav", TRY / name / f"{c}.wav", voice)
                data[name][c] = base64.b64encode((TRY / name / f"{c}.wav").read_bytes()).decode()
        print(f"{name}: {len(data[name])} letters", flush=True)
    page = (HERE / "listen.template.html").read_text()
    (TRY / "listen.html").write_text(page.replace("/*CLIPS*/", json.dumps(data)))
    print(f"Open it with:  xdg-open {TRY / 'listen.html'}")
    return False


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
