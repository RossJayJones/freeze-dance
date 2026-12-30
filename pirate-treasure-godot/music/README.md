# The shanties

`src/shanty.py` plays the first version's three tunes with recorded instruments and writes one
seamless loop for each. The melodies, second parts and chords are copied note for note from
`tools/sounds.html`. Each goes round twice: the squeezebox has the tune first, then the
fiddle, with the whistle joining in.

| | Tempo | Key |
| --- | --- | --- |
| Jolly Parrot | 100 | D dorian |
| Sleepy Lagoon | 84 | E dorian |
| Treasure Hop | 108 | G mixolydian |

The samples (about 410 MB) aren't in the repo. The first script fetches them from GitHub,
each set pinned to a commit and every file checked by its hash. From this folder:

    C=~/.cache/pirate-treasure-music
    uv venv --python 3.12 $C/venv
    uv pip install --python $C/venv/bin/python -r src/requirements.txt
    python3 -I src/fetch_samples.py $C
    $C/venv/bin/python -I src/index_samples.py $C    # measures pitch and level
    $C/venv/bin/python src/shanty.py $C $C/out       # about a minute each
    $C/venv/bin/python src/check.py $C               # is every note of the tune there?
    $C/venv/bin/python src/install.py $C/out         # into art/sounds, then tools/bake.sh

`engine.py`, `fetch_samples.py` and `index_samples.py` came from
`freeze-dance-godot/music/src/`. See `CREDITS.md` for where the instruments are from.
