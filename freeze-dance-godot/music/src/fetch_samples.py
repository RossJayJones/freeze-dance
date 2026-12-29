#!/usr/bin/env python3
"""Fetch the CC0 samples the tracks use (and nothing else) into a cache folder.

    python3 -I fetch_samples.py CACHE_DIR [set ...]

Every file is pinned to one commit and checked against its git blob hash.
Each set lands in its own folder, CACHE_DIR/samples/<set>/, with its licence.
"""
import concurrent.futures as cf, hashlib, json, os, re, sys, urllib.parse, urllib.request

# set: (repo, commit, licence file, [patterns for the paths to fetch])
SETS = {
    "drums": ("sfzinstruments/virtuosity_drums", "9f04cf9a734527edfbb0a4eee1f674e45bbf71bc", "LICENSE", [
        r"Samples/(kickmic|oh)/kick/.*snoff",
        r"Samples/(snaremic|oh|room)/snare/[a-z]+_snare_(center|rimshot|offcenter)_",
        r"Samples/(mid|oh)/hh/",
        r"Samples/(mid|oh)/crash/",
        r"Samples/(mid|oh)/(htom|ltom)/.*_center_",
        r"Samples/perc/(close|mid)/(conga|cowbell|shaker|tambourine|bongoh|bongol|tumba)/",
    ]),
    "bass": ("sfzinstruments/karoryfer.black-and-blue-basses", "6e7d674cdb41be7a54dbccb15472401ad01099b9", "license", [
        r"Samples/darkblack/(reg|ghost|stac)/darkblack_(e2|f2|gb2|g2|ab2|a2|bb2|b2|c3|db3|d3|eb3|e3|f3|gb3|g3|ab3|a3|bb3|b3|c4|db4|d4)_",
    ]),
    "guitar": ("freepats/electric-guitar-FSBS-clean", "192cf0d9bf2c4ba6ead8e3524ba3f78818e4fe91", "LICENSE.txt", [
        r"samples/bridge/[A-G]#?[2345]_s\d_(soft_)?0[1-4]\.flac",
    ]),
    "guitar_muted": ("sfzinstruments/karoryfer.black-and-green-guitars", "b3b3249d37dc977a1a297bd2dc053e6d9b6b805c", "LICENSE", [
        r"Samples/black/stac/",
    ]),
    "orchestra": ("sgossner/VSCO-2-CE", "52ceb8232052f43e60090dbdccc6eff7d0252ac2", "LICENSE", [
        r"Brass/Trumpet/(stac|sus)/",
        r"Brass/Tenor Trombone/(stac|sus)/",
        r"Brass/Tuba/(stac|sus)/",
        r"Brass/F Horn/(stac|sus)/",
        r"Strings/Violin Section/(Spic|susVib)/",
        r"Strings/Viola Section/(spic|susvib)/",
        r"Woodwinds/Flute/(stac|susvib)/",
        r"VSCO 1 Percussion/drums/snare/drum3_marching/",
    ]),
    "vcsl": ("sgossner/VCSL", "7f9e4b50cf48d03092cbcb8091c77bc67cd81409", "LICENSE", [
        r"Idiophones/Struck Idiophones/Claps/",
        r"Idiophones/Struck Idiophones/Glockenspiel/",
        r"Idiophones/Struck Idiophones/Xylophone/Medium Mallets/",
        r"Idiophones/Struck Idiophones/Marimba/",
        r"Idiophones/Struck Idiophones/Vibraphone/Hard Mallets/",
        r"Membranophones/Struck Membranophones/Bass Drum 2/bassdrum_hit_",
        r"Chordophones/Zithers/Upright Piano, Yamaha/Sustains/Upright1_Sus_[CG][2-5]_",
        r"Electrophones/TX81Z/FM Piano/FMPiano_[A-G]#?[1-6]_",
        r"Aerophones/Reed Aerophones/Tenor Saxophone/(Staccato|Non-Vibrato)/",
    ]),
}


def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "sample-fetch"})
    for attempt in range(4):
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                return r.read()
        except Exception:
            if attempt == 3:
                raise


def tree(cache, name, repo, sha):
    path = f"{cache}/trees/{name}.json"
    if not os.path.exists(path):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        data = get(f"https://api.github.com/repos/{repo}/git/trees/{sha}?recursive=1")
        open(path, "wb").write(data)
    return [t for t in json.load(open(path))["tree"] if t["type"] == "blob"]


def main():
    cache = os.path.abspath(sys.argv[1])
    for name in sys.argv[2:] or SETS:
        repo, sha, lic, pats = SETS[name]
        want = [t for t in tree(cache, name, repo, sha)
                if t["path"] == lic or any(re.match(p, t["path"]) for p in pats)]
        root = f"{cache}/samples/{name}"

        def one(t):
            dest = os.path.normpath(os.path.join(root, t["path"]))
            if not dest.startswith(root + "/"):
                raise SystemExit(f"unsafe path {t['path']!r}")
            if os.path.exists(dest) and os.path.getsize(dest) == t["size"]:
                return 0
            data = get(f"https://raw.githubusercontent.com/{repo}/{sha}/" + urllib.parse.quote(t["path"]))
            if hashlib.sha1(b"blob %d\0" % len(data) + data).hexdigest() != t["sha"]:
                raise SystemExit(f"hash mismatch: {t['path']}")
            os.makedirs(os.path.dirname(dest), exist_ok=True)
            open(dest, "wb").write(data)
            return len(data)

        with cf.ThreadPoolExecutor(8) as ex:
            got = sum(ex.map(one, want))
        print(f"{name}: {len(want)} files, {sum(t['size'] for t in want)/1e6:.0f} MB ({got/1e6:.0f} MB new)", flush=True)


main()
