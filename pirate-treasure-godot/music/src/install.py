"""Puts the band's three tunes into the game, as loud as the first versions of them.   python install.py OUT_DIR"""
import json, os, shutil, sys
import numpy as np, soundfile as sf, pyloudnorm as pyln

out = os.path.abspath(sys.argv[1]); art = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../art/sounds")
path = art + "/loud.json"; loud = json.load(open(path))


def lufs(p):
    x, sr = sf.read(p); return pyln.Meter(sr).integrated_loudness(x)


for t in ("jolly_parrot", "sleepy_lagoon", "treasure_hop"):
    shutil.copy(f"{out}/band_{t}.ogg", f"{art}/band_{t}.ogg")
    # real instruments have peaks that a synthesiser hasn't, so this is by loudness and not by peak
    gain = 20 * np.log10(loud[f"first_{t}"] / .9) + lufs(f"{art}/first_{t}.ogg") - lufs(f"{art}/band_{t}.ogg")
    loud[f"band_{t}"] = round(.9 * 10 ** (gain / 20), 4)
    print(t, "%.1f dB" % gain)
json.dump(loud, open(path, "w"), indent=1); open(path, "a").write("\n")
