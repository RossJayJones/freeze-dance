"""Measure every fetched sample: true pitch, tuning error, onset and level.

    python -I index_samples.py CACHE_DIR      -> CACHE_DIR/index.json
"""
import concurrent.futures as cf, glob, json, os, re, sys
import numpy as np, soundfile as sf
from scipy.signal import resample_poly

PC = {"c": 0, "d": 2, "e": 4, "f": 5, "g": 7, "a": 9, "b": 11}
NOTE = re.compile(r"(?:^|_)([a-gA-G])(#|b)?(-?\d)(?=_|\.)")


def named_pc(fn):
    m = NOTE.search(fn)
    if not m:
        return None, None
    pc = PC[m[1].lower()] + {"#": 1, "b": -1, None: 0}[m[2]]
    return pc % 12, pc + 12 * (int(m[3]) + 1)


def f0_of(x, sr, lo=25, hi=2400):
    """Normalised autocorrelation (YIN-like), refined over many periods."""
    n = len(x)
    if n < 1024:
        return None, 0
    x = x - x.mean()
    f = np.fft.rfft(x, 2 * n)
    ac = np.fft.irfft(np.abs(f) ** 2)[:n]
    e = np.concatenate([[0], np.cumsum(x ** 2)])
    k = np.arange(n)
    norm = np.sqrt((e[n - k] - e[0]) * (e[n] - e[k]) + 1e-20)
    r = ac / norm
    a, b = int(sr / hi), min(int(sr / lo), n // 2)
    if b - a < 4:
        return None, 0
    s = r[a:b]
    pk = np.where((s[1:-1] > s[:-2]) & (s[1:-1] >= s[2:]))[0] + 1
    if not len(pk):
        return None, 0
    best = s[pk].max()
    p = a + pk[np.argmax(s[pk] > 0.93 * best)]
    conf = r[p]
    para = lambda i: i + 0.5 * (r[i - 1] - r[i + 1]) / (r[i - 1] - 2 * r[i] + r[i + 1] - 1e-20)
    per = para(p)
    m = 2
    while per * m < n * 0.5 and m < 40:          # follow later peaks for precision
        c = int(round(per * m)); w = max(2, int(per * 0.08))
        if c + w + 2 >= n: break
        i = c - w + int(np.argmax(r[c - w:c + w + 1]))
        if r[i] < 0.6: break
        per = para(i) / m
        m += 1
    return sr / per, float(conf)


def measure(path):
    x, sr = sf.read(path, dtype="float32", always_2d=True)
    m = x.mean(1)
    fn = os.path.basename(path)
    pk = float(np.abs(x).max()) or 1e-9
    h = max(1, sr // 1000)
    env = np.abs(m[: len(m) // h * h]).reshape(-1, h).max(1)
    top = env.max()
    first = int(np.argmax(env > top * 0.05))
    onset = first * h / sr
    peak_t = float(np.argmax(env > top * 0.7)) * h / sr
    seg = m[first * h: first * h + int(sr * 0.4)]
    pc, named = named_pc(fn)
    rec = dict(sr=sr, ch=x.shape[1], dur=len(m) / sr, onset=round(onset, 4), rise=round(peak_t - onset, 4),
               peak=round(pk, 4), rms=round(float(np.sqrt((seg ** 2).mean())), 5))
    if pc is not None:
        a = first * h + int(sr * 0.08)
        s = m[a: a + int(sr * 0.5)]
        f, conf = f0_of(s, sr)
        if f:
            midi = 69 + 12 * np.log2(f / 440)
            d = (midi - pc + 6) % 12 - 6
            rec.update(named=named, midi=int(round(midi - d)), cents=round(100 * d, 1), conf=round(conf, 3))
    if re.search("Glockenspiel|Xylophone|Marimba|Vibraphone", path):
        # Struck bars don't have harmonic overtones, which fools the detector above. They all
        # sound an octave above their file names, so look for the strongest peak just there.
        s = m[first * h + int(sr * .03):][: int(sr * .5)]; n = 1 << 18
        P = np.abs(np.fft.rfft(s * np.hanning(len(s)), n)); f = np.fft.rfftfreq(n, 1 / sr)
        near = 440 * 2 ** ((named + 12 - 69) / 12); w = (f > near * .97) & (f < near * 1.03)
        rec.update(named=named, midi=named + 12, conf=1.0,
                   cents=round(1200 * float(np.log2(f[w][P[w].argmax()] / near)), 1))
    return path, rec


if __name__ == "__main__":
    cache = os.path.abspath(sys.argv[1])
    files = sorted(p for p in glob.glob(cache + "/samples/**/*", recursive=True) if p.lower().endswith((".wav", ".flac")))
    with cf.ProcessPoolExecutor(4) as ex:
        out = {os.path.relpath(p, cache + "/samples"): r for p, r in ex.map(measure, files, chunksize=16)}
    json.dump(out, open(cache + "/index.json", "w"), indent=0)
    print(len(out), "samples")
