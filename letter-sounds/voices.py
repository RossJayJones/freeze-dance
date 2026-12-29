"""Changes a recorded letter into another voice saying the same thing. Used by prepare.py."""
import math

# How much higher the pitch is, how much smaller the mouth and throat (which moves the vowels' own frequencies), and the
# same for sounds without a pitch, such as s, f and the burst of a t. Those are changed less, or an s turns towards sh.
# Between a man and a woman the middle number is about 1.17, and between a man and a child about 1.28.
VOICES = {
    "natural": None,
    "slightly-higher": (1.25, 1.08, 1.03),
    "clearly-higher": (1.70, 1.20, 1.08),
    "slightly-lower": (0.90, 0.93, 0.97),
    "clearly-lower": (0.80, 0.86, 0.95),
}


def levels(x, step):
    return [10 * math.log10(sum(v * v for v in x[i:i + step]) / step + 1e-12) for i in range(0, len(x) - step + 1, step)]


def smooth_low(x, rate, hz, taps=128):
    """Only what's below hz, with nothing moved in time"""
    w = []
    for i in range(-taps // 2, taps // 2 + 1):
        t = 2 * hz / rate * i
        w.append((math.sin(math.pi * t) / (math.pi * t) if i else 1.0) * (0.5 + 0.5 * math.cos(2 * math.pi * i / (taps + 2))))
    total = sum(w)
    w = [v / total for v in w]
    pad = [0.0] * (taps // 2)
    y = pad + x + pad
    n = len(w)
    return [sum(map(float.__mul__, w, y[i:i + n])) for i in range(len(x))]


def squeeze(x, by):
    """Played `by` times as fast, so higher and shorter, without anything folding back"""
    cut, half = min(1.0, 1 / by) * 0.97, 24
    out = []
    for i in range(int(len(x) / by)):
        c = i * by
        a = int(c) - half + 1
        s = 0.0
        for j in range(max(0, a), min(len(x), a + 2 * half)):
            t = j - c
            u = math.pi * t * cut
            s += x[j] * cut * (math.sin(u) / u if abs(u) > 1e-9 else 1.0) * (0.5 + 0.5 * math.cos(math.pi * t / half))
        out.append(s)
    return out


def alike(x, i, j, n, by=1):
    a, b = x[i:i + n:by], x[j:j + n:by]
    return sum(map(float.__mul__, a, b)) / math.sqrt(sum(v * v for v in a) * sum(v * v for v in b) + 1e-12)


def pulses(x, rate):
    """Where the voice is on, as lists of the places its pulses fall, one a cycle. Found by their peaks rather than by how
    alike the cycles are, because the "uh" of a "buh" is only a few cycles long, and a creaky one isn't regular."""
    low = smooth_low(x, rate, 900)
    if -min(low) > max(low):
        low = [-v for v in low]
    hop = rate // 200
    deep, loud = levels(low, hop), levels(x, hop)
    top = max(deep)
    # voiced where most of the sound is deep, and it isn't dying away
    on = [d > top - 30 and d > a - 4 for d, a in zip(deep, loud)]
    spans, f = [], 0
    while f < len(on):
        if on[f]:
            g = f
            while any(on[g + 1:g + 4]):
                g += 1
            if g - f >= 6:
                spans.append((f * hop, (g + 1) * hop))
            f = g
        f += 1
    found = []
    for a, b in spans:
        if max(loud[a // hop:b // hop]) < max(loud) - 18:
            continue        # only the last of a breath
        # its usual cycle: the shift at which each bit of it is most like the next. If that's hard to tell, as in a creaky
        # voice, it's taken to be near the 100 a second that this voice has everywhere else.
        def fits(lag):
            n = rate // 60
            cs = [alike(low, k, k + lag, n, 8) for k in range(a, b - lag - n, n // 2)]
            return (sum(cs) / len(cs) if cs else 0) - 0.5 * abs(math.log2(lag * 100 / rate))

        usual = max(range(rate // 190, rate // 70, 4), key=fits)
        first = max(range(a, b), key=lambda i: low[i])

        def onwards(k, way):
            p, marks = usual, []
            while True:
                near, far = int(p * 0.65), int(p * 1.45)
                around = [q for q in range(near, far, 2) if a <= k + way * q < b]
                if len(around) < (far - near) // 4:
                    return marks
                q = max(around, key=lambda q: low[k + way * q] * (1 - 0.8 * abs(q / p - 1)))
                k += way * q
                marks.append(k)
                p = 0.6 * p + 0.3 * q + 0.1 * usual

        marks = onwards(first, -1)[::-1] + [first] + onwards(first, 1)
        if len(marks) > 3 and (not found or marks[0] > found[-1][-1]):
            found.append(marks)
    return found


def lay(out, x, by, marks, places, sizes):
    """Lays a two-cycle piece of x, taken around each mark, at each place. x has been squeezed `by` already."""
    for m, at, size in zip(marks, places, sizes):
        half = size / by
        for i in range(max(0, math.ceil(at - half)), min(len(out), int(at + half) + 1)):
            t = i - at
            c = m / by + t
            j = int(c)
            if 0 <= c and j + 1 < len(x):
                k = c - j
                out[i] += (x[j] * (1 - k) + x[j + 1] * k) * (0.5 + 0.5 * math.cos(math.pi * t / half))


def change(x, rate, pitch, size, hiss):
    """Another voice saying the same thing. A voiced stretch is cut into its pulses, each is squeezed to change the size
    of the mouth, and they're set out closer together or further apart to change the pitch, so it lasts as long as before.
    Everything else, and whatever is above 4 kHz, is only squeezed a little."""
    out = []
    tight = squeeze(x, hiss)
    spans = pulses(x, rate)
    low = smooth_low(x, rate, 4000) if spans else []
    high = squeeze([a - b for a, b in zip(x, low)], hiss) if spans else []
    low = squeeze(low, size) if spans else []
    done = 0                                     # how much of x is used up
    for marks in spans + [None]:
        # the unvoiced part before, fading over the first cycle or the last one of the voiced parts beside it
        stop = marks[0] if marks else len(x)
        fade_in = last if done else 0
        fade_out = marks[1] - marks[0] if marks else 0
        start = len(out) if not done else ended
        n = max(0, int((stop - done) / hiss))
        out += [0.0] * (start + n - len(out))
        for i in range(n):
            k = min(1.0, (i / fade_in) if fade_in else 1.0)
            j = int(done / hiss) + i
            if j < len(tight):
                left = n - i
                k *= min(1.0, left / fade_out) if fade_out else 1.0
                out[start + i] += tight[j] * k
        if not marks:
            break
        start += n
        gaps = [q - p for p, q in zip(marks, marks[1:])]
        gaps.append(gaps[-1])
        long_ = marks[-1] - marks[0]
        out += [0.0] * (start + long_ + gaps[-1] - len(out))
        lay(out, high, hiss, marks, [start + m - marks[0] for m in marks], [g * 1.0 for g in gaps])
        used, places, sizes, at, i = [], [], [], 0.0, 0
        while at <= long_:
            while i + 1 < len(marks) and abs(marks[i + 1] - marks[0] - at) < abs(marks[i] - marks[0] - at):
                i += 1
            used.append(marks[i])
            places.append(start + at)
            sizes.append(gaps[i])
            at += gaps[i] / pitch
        piece = [0.0] * len(out)
        lay(piece, low, size, used, places, sizes)
        for q, v in enumerate(piece):
            out[q] += v * size / pitch           # closer pieces add up to more
        done, last, ended = marks[-1], gaps[-1], start + long_
    return out
