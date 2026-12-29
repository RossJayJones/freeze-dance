"""Is each tune right?  python check.py CACHE_DIR [tune ...]     (after shanty.py)

Looks for every note of the melody in the parts that play it, checks when each starts, that the loop has no seam, how
loud the tune is against the band, and the tonal balance."""
import os, sys
import numpy as np, soundfile as sf
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shanty import TUNES, bar, SR
from engine import hz
from scipy import signal

cache = os.path.abspath(sys.argv[1])
for name in sys.argv[2:] or TUNES:
    T = TUNES[name]; e8 = 20 / T["bpm"]; L = T["lilt"]
    get = lambda k: sf.read(f"{cache}/work/{name}-{k}.wav", dtype="float32")[0].mean(1) if os.path.exists(f"{cache}/work/{name}-{k}.wav") else 0
    lead = get("reeds") + get("fiddle") + get("whistle")
    x, _ = sf.read(f"{cache}/work/{name}.wav"); mono = x.mean(1)
    N = 8192; win = np.hanning(N); f = np.fft.rfftfreq(N, 1 / SR)
    ok = [0, 0]; mixok = 0; late = []
    for rnd in (0, 1):
        for part, S in enumerate("AABB"):
            for b, s in enumerate(T[S]["lead"]):
                for p, m, l in bar(s):
                    n = ((rnd * 4 + part) * 8 + b) * 6 + p; g, r = divmod(n, 3)
                    t = (g * 3 + [0, 1 + L, 2 + L / 2][r]) * e8
                    i = int((t + .05) * SR)
                    P = np.abs(np.fft.rfft(np.resize(lead[i:i + N], N) * win)); Q = np.abs(np.fft.rfft(np.resize(mono[i:i + N], N) * win))
                    en = lambda P, k: sum(P[(f > hz(k + o) * .985) & (f < hz(k + o) * 1.015)].max() for o in (0, 12))
                    near = [k for k in range(m - 5, m + 7)]
                    # the harmony is under the tune, so compare with the notes beside it, which nobody plays
                    ok[0] += en(P, m) > 2 * max(en(P, m - 1), en(P, m + 1)); ok[1] += 1
                    mixok += en(Q, m) > 1.5 * max(en(Q, m - 1), en(Q, m + 1))
                    band = signal.sosfilt(signal.butter(2, [hz(m) * .94, hz(m) * 1.06], "band", fs=SR, output="sos"), lead[max(0, i - 19200):i + 7200])[9600 if i >= 19200 else 0:]
                    env = np.abs(signal.hilbert(band)); env = signal.savgol_filter(env, 481, 2); d = np.gradient(env)
                    if i >= 19200: late.append((np.argmax(d) - 9600) / SR + .05)
    late = np.array(late)
    seam = np.abs(np.diff(np.concatenate([mono[-4000:], mono[:4000]]))); 
    F, W = signal.welch(mono, SR, nperseg=16384); band = lambda a, b: 10 * np.log10(W[(F >= a) & (F < b)].sum() + 1e-12)
    rest = mono.std(); r = 10 * np.log10((lead ** 2).mean() / (sum((get(k) ** 2).mean() if np.ndim(get(k)) else 0 for k in ("bass", "drum", "pluck", "harp", "taps", "shake", "claps", "drone"))))
    sec = [round(20 * np.log10(mono[int(k * len(mono) / 8):int((k + 1) * len(mono) / 8)].std()), 1) for k in range(8)]
    print(f"{name}: melody notes heard {ok[0]}/{ok[1]} in the lead parts, {mixok} in the mix; start {np.median(late)*1000:.0f} ms late (middle), {np.percentile(late,90)*1000:.0f} (90%); seam {seam[3990:4010].max():.4f} against {seam.max():.4f}")
    print("   tune against the rest %.1f dB; low %.1f, middle %.1f, presence %.1f, air %.1f dB; loudness by section %s; peak %.2f; stereo %.2f" % (r, *[band(*q) for q in ((30, 160), (160, 1000), (1000, 4000), (4000, 12000))], sec, np.abs(x).max(), np.corrcoef(x.T)[0, 1]))
