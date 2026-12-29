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
        r"Samples/perc/close/bongol/",
    ]),
    "orchestra": ("sgossner/VSCO-2-CE", "52ceb8232052f43e60090dbdccc6eff7d0252ac2", "LICENSE", [
        r"Strings/Solo Violin/(Arco Vib|spic)/",
        r"Strings/Cello Section/pizzT/",
    ]),
    "vcsl": ("sgossner/VCSL", "7f9e4b50cf48d03092cbcb8091c77bc67cd81409", "LICENSE", [
        r"Aerophones/Free Aerophones/Harmonica-Hohner-(Super64|Special20-F)/Sustains/",
        r"Aerophones/Edge-blown Aerophones/Baroque Soprano Recorder/",
        r"Membranophones/Struck Membranophones/Frame Drum/",
        r"Chordophones/Composite Chordophones/(Strumstick/Finger|Folk Harp)/",
        r"Idiophones/Struck Idiophones/Claps/",
        r"Idiophones/Struck Idiophones/Tambourine 1/",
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
