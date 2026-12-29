"""Per-part checks: notes against each bar's chord, attacks against the 16th grid.
    python check_stems.py CACHE_DIR hero"""
import sys, os, importlib, numpy as np, soundfile as sf
from scipy import signal
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
tr = importlib.import_module(sys.argv[2]); SR = 48000; step = 15 / tr.BPM; bar = int(16 * step * SR)
swing = getattr(tr, "SWING", .535)
SC = getattr(tr, "SCALE", [0, 2, 4, 5, 7, 9, 11]); N = "C C# D D# E F F# G G# A A# B".split()
for k in sys.argv[3:] or ["bass", "gtrL", "gtrR", "keys", "horns", "lead", "whistle"]:
    x = sf.read(f"{sys.argv[1]}/work/stems/{sys.argv[2]}/{k}.wav", dtype="float32")[0].mean(1)
    rows = []; f = np.fft.rfftfreq(bar, 1 / SR); mask = (f > 60) & (f < 2000); midi = 69 + 12 * np.log2(f[mask] / 440)
    cents = []; out = np.zeros(12)
    for b in range(tr.BARS):
        P = np.abs(np.fft.rfft(x[b * bar:(b + 1) * bar] * np.hanning(bar))) ** 2; P = P[mask]
        if P.sum() < 1e-3: rows.append("-"); continue
        c = np.bincount(np.round(midi).astype(int) % 12, P, 12); c /= c.sum(); out += c
        cents.append(np.average((midi - np.round(midi)) * 100, weights=P)); rows.append("/".join(N[i] for i in np.argsort(-c)[:3] if c[i] > .08))
    off = [(N[i], round(100 * out[i] / out.sum(), 1)) for i in range(12) if i not in SC]
    hop = 48; S = np.abs(signal.stft(x, SR, nperseg=1024, noverlap=1024 - hop, boundary=None, padded=False)[2]); fl = np.maximum(0, np.diff(np.log1p(100 * S), axis=1)).sum(0)
    t = (np.arange(len(fl)) * hop + 512 + hop) / SR; pk = signal.find_peaks(fl, height=np.quantile(fl, .9), distance=60)[0]; tt = t[pk]
    i = np.floor(tt / (2 * step)); r = tt - i * 2 * step; g = np.array([0, 2 * swing * step, 2 * step]); d = (r[:, None] - g); e = d[np.arange(len(r)), np.abs(d).argmin(1)] * 1000
    act = np.sqrt((x[: len(x) // 4800 * 4800].reshape(-1, 4800) ** 2).mean(1))
    print(f"{k}: cents {np.mean(cents):+.1f}, off-scale {off}, attacks {len(tt)} median {np.median(e):+.1f} ms, IQR {np.quantile(e,.25):+.1f}..{np.quantile(e,.75):+.1f}, peak/active-rms {20*np.log10(abs(x).max()/act[act>act.max()*.1].mean()):.0f} dB")
    print("   ", " ".join(f"{b}:{r}" for b, r in enumerate(rows)))
