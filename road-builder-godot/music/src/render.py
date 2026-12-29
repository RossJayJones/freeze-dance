"""Render the songs.   python render.py CACHE_DIR OUT_DIR [song ...]      Then run tools/bake.sh."""
import os, subprocess, sys, time
import soundfile as sf
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import songs
from engine import SR, lufs

cache, out = map(os.path.abspath, sys.argv[1:3])
work = os.environ.get("WORK", cache + "/work/road-builder")
os.makedirs(work, exist_ok=True); os.makedirs(out, exist_ok=True)
for k in sys.argv[3:] or songs.SONGS:
    t = time.time(); s, stems, mix = getattr(songs, k)(cache)
    os.makedirs(f"{work}/{k}", exist_ok=True)
    for n, x in stems.items(): sf.write(f"{work}/{k}/{n}.wav", x, SR, subtype="FLOAT")
    wav = f"{work}/{k}.wav"; sf.write(wav, mix, SR, subtype="PCM_24")
    part = f"{out}/.{k}.part.ogg"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-c:a", "libvorbis", "-q:a", "3.5", "-map_metadata", "-1", part], check=True)
    os.replace(part, f"{out}/song_{k}.ogg")          # swapped in whole: the game may be reading
    print(k, s.n, "samples", round(s.exact, 3), "s", round(lufs(mix), 1), "LUFS, rendered in", round(time.time() - t), "s", flush=True)
