"""Check a finished track without ears.   python analyse.py CACHE_DIR file.ogg bpm beats [stems_dir]"""
import sys, glob, os, subprocess, re, numpy as np, soundfile as sf
from scipy import signal
cache, path, bpm, beats = sys.argv[1], sys.argv[2], float(sys.argv[3]), int(sys.argv[4]); SR = 48000
x, sr = sf.read(path, dtype="float32", always_2d=True); n = len(x); exact = beats * 60 / bpm
print(f"{os.path.basename(path)}: {os.path.getsize(path)/1e6:.2f} MB, {sr} Hz, {x.shape[1]} ch, {n} samples = {n/sr:.6f} s, exact {exact:.6f} s, off by {(n/sr-exact)*1e6:.1f} us")
e = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", path, "-af", "ebur128=peak=true", "-f", "null", "-"], capture_output=True, text=True).stderr
print("  ".join(re.findall(r"(?:I|LRA|Peak):\s+-?[\d.]+ \w+", e[e.rfind("Summary"):])))
m = x.mean(1); s = (x[:, 0] - x[:, 1]) / 2
L = lambda y: 10 * np.log10((y ** 2).mean() + 1e-12)
print(f"clipped samples {int((abs(x)>=.999).sum())}, crest {20*np.log10(abs(x).max())-L(x):.1f} dB, L-R balance {L(x[:,0])-L(x[:,1]):+.2f} dB, correlation {np.corrcoef(x.T)[0,1]:.2f}, mono fold loses {(10*np.log10((x**2).mean())-L(m)):.2f} dB, DC {x.mean():.5f}")
f, P = signal.welch(x, sr, nperseg=16384, axis=0); P = P.mean(1)
Pm = signal.welch(m, sr, nperseg=16384)[1]
bands = [(25, 60), (60, 120), (120, 250), (250, 500), (500, 1000), (1000, 2000), (2000, 4000), (4000, 8000), (8000, 16000)]
b = np.array([10 * np.log10(P[(f >= a) & (f < c)].sum()) for a, c in bands]); bm = np.array([10 * np.log10(Pm[(f >= a) & (f < c)].sum()) for a, c in bands])
ref = np.array([-7.5, -4.5, -7, -9, -11, -12.5, -15, -18, -22]); ref = ref - 10 * np.log10((10 ** (ref / 10)).sum()); tot = 10 * np.log10((10 ** (b / 10)).sum())
print("band Hz    level  pop~  diff  mono-loss")
for (a, c), v, r, q in zip(bands, b - tot, ref, b - bm): print(f"{a:>5}-{c:<6}{v:6.1f}{r:6.1f}{v-r:+6.1f}{q:7.2f}")
# loop seam: the jump and the high-frequency energy at the join against everywhere else
d = np.abs(np.diff(x, axis=0)).max(1); j = np.abs(x[0] - x[-1]).max()
hp = signal.sosfilt(signal.butter(4, 6000, "high", fs=sr, output="sos"), np.concatenate([x[-sr:], x[:sr]]), axis=0); w = int(.002 * sr)
pre = L(hp[sr - w * 2:sr - w]); at = L(hp[sr - w // 2:sr + w // 8])
print(f"seam: step {j:.4f} (typical {np.median(d):.4f}, 99.9% {np.quantile(d,.999):.4f}); 6k+ just before {pre:.0f} dB, across join {at:.0f} dB; first 50 ms peak {abs(x[:2400]).max():.2f}")
# onsets against the grid
hop = 48; sp = np.abs(signal.stft(m, sr, nperseg=512, noverlap=512 - hop, boundary=None, padded=False)[2]); fl = np.maximum(0, np.diff(np.log1p(200 * sp), axis=1)).sum(0)
t = (np.arange(len(fl)) * hop + 256 + hop) / sr; pk = signal.find_peaks(fl, height=np.quantile(fl, .97), distance=int(.05 * sr / hop))[0]
beat = 60 / bpm; ph = ((t[pk] / beat + .5) % 1 - .5) * beat * 1000; on = np.abs(ph) < 30
print(f"onsets near a beat: {on.sum()}, median {np.median(ph[on]):+.1f} ms, spread {np.std(ph[on]):.1f} ms; first half {np.median(ph[on & (t[pk]<exact/2)]):+.1f}, second half {np.median(ph[on & (t[pk]>=exact/2)]):+.1f}")
bar = 4 * beat; print("bar loudness", " ".join(f"{L(x[int(i*bar*sr):int((i+1)*bar*sr)]):.0f}" for i in range(beats // 4)))
if len(sys.argv) > 5:
    M = 0
    st = {os.path.basename(p)[:-4]: sf.read(p, dtype="float32")[0] for p in sorted(glob.glob(sys.argv[5] + "/*.wav"))}
    g = np.sqrt(sum((v ** 2).mean() for v in st.values()))
    print("stem levels:", ", ".join(f"{k} {L(v)-20*np.log10(g):.0f}" for k, v in st.items()))
