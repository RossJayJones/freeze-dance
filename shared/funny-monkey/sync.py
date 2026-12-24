#!/usr/bin/env python3
"""Paste the Funny Monkey intro (intro.html) into every game page that asks for it.

A page asks for it by holding the two marker lines, right after <body>:
    <!-- funny-monkey:begin -->
    <!-- funny-monkey:end -->
Everything between them is replaced. Pages without markers are skipped and listed, so a game
opts in by adding them and nothing is ever inserted in a place you didn't choose.

    python3 shared/funny-monkey/sync.py           update the pages, and say which had drifted
    python3 shared/funny-monkey/sync.py --check   change nothing; exit 1 if any page has drifted
    python3 shared/funny-monkey/sync.py --only freeze-dance --only road-builder
                                                  touch only those games (works with --check too)
"""
import glob, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
BLOCK = re.compile(r"<!-- funny-monkey:begin.*?<!-- funny-monkey:end -->\n?", re.S)


def main():
    args = sys.argv[1:]
    check = "--check" in args
    only = {args[i + 1].strip("/") for i, a in enumerate(args) if a == "--only" and i + 1 < len(args)}
    if "--only" in args and not only:
        sys.exit("--only needs a game folder name, for example --only freeze-dance")
    with open(os.path.join(HERE, "intro.html")) as f:
        snippet = f.read()
    drift = 0
    for page in sorted(glob.glob(os.path.join(ROOT, "*", "web", "index.html"))):
        name = os.path.relpath(page, ROOT)
        if only and name.split(os.sep)[0] not in only:
            print(f"skip     {name} (not in --only)")
            continue
        with open(page) as f:
            text = f.read()
        found = BLOCK.findall(text)
        if not found:
            print(f"skip     {name} (no funny-monkey markers)")
            continue
        if len(found) > 1:
            print(f"ERROR    {name} has the markers more than once")
            drift += 1
            continue
        if found[0] == snippet:
            print(f"ok       {name}")
            continue
        drift += 1
        if check:
            print(f"DRIFTED  {name}")
        else:
            with open(page, "w") as f:
                f.write(BLOCK.sub(lambda m: snippet, text))
            print(f"updated  {name}")
    return 1 if check and drift else 0


if __name__ == "__main__":
    sys.exit(main())
