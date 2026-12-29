"""Render tracks.   python render.py CACHE_DIR OUT_DIR hero [hero ...]"""
import importlib, json, os, subprocess, sys, time
import soundfile as sf
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from engine import SR

cache, out = map(os.path.abspath, sys.argv[1:3])
for hero in sys.argv[3:]:
    t = time.time(); s, stems, mix = importlib.import_module(hero).build(cache)
    os.makedirs(f"{cache}/work/stems/{hero}", exist_ok=True); os.makedirs(out, exist_ok=True)
    for k, x in stems.items(): sf.write(f"{cache}/work/stems/{hero}/{k}.wav", x, SR, subtype="FLOAT")
    wav = f"{cache}/work/{hero}.wav"; sf.write(wav, mix, SR, subtype="PCM_24")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-c:a", "libvorbis", "-q:a", str(getattr(sys.modules[hero], "QUALITY", 4.5)), "-map_metadata", "-1", f"{out}/.{hero}.part.ogg"], check=True)
    os.replace(f"{out}/.{hero}.part.ogg", f"{out}/{hero}.ogg")          # swap in whole: the game may be reading
    mod = importlib.import_module(hero); meta = f"{out}/tunes.json"
    tunes = json.load(open(meta)) if os.path.exists(meta) else {}
    tunes[hero] = {"name": mod.NAME, "file": f"{hero}.ogg", "bpm": mod.BPM, "beats": s.beats, "beats_per_bar": 4,
                   "loop_seconds": s.exact, "samples": s.n, "sample_rate": SR,
                   "sections": [{"name": n, "bar": b, "beat": b * 4} for n, b in mod.SECTIONS],
                   "restart_bars": mod.RESTART, "restart_beats": [b * 4 for b in mod.RESTART]}
    with open(meta + ".part", "w") as f: json.dump(tunes, f, indent=1)
    os.replace(meta + ".part", meta)
    print(hero, s.n, "samples", round(s.exact, 6), "s, rendered in", round(time.time() - t), "s")
