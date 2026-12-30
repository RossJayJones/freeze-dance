# Road Builder's music

Road Builder's three tunes, played by a small band made of recorded CC0
instruments (see `CREDITS.md`). The melodies, chords, bass lines, keys and tempos
are those of the first version of the game, note for note. Each goes three times round its eight bars, with
the players joining in as it goes, and then loops.

| Song | Tempo | Key | Who has the tune, each time round |
|---|---|---|---|
| Bulldozer bounce | 116 | C | marimba and tenor sax; trumpet; everybody, over a tuba |
| Digger boogie | 128 | D | piano; tenor sax; sax, trumpet and trombone |
| Sunny stroll | 96 | A | whistling; flute; whistling with a flute below |

The game reads the three `.ogg` files through `tools/bake.sh`.

## Rebuilding

The samples (about 1.5 GB) aren't in the repo. The first script fetches them
from GitHub, pinned to a commit and checked by hash. From this folder:

    C=~/.cache/freeze-dance-music      # Freeze dance uses the same ones
    uv venv --python 3.12 $C/venv
    uv pip install --python $C/venv/bin/python -r src/requirements.txt
    python3 -I src/fetch_samples.py $C
    $C/venv/bin/python -I src/index_samples.py $C
    $C/venv/bin/python src/render.py $C .      # about a minute each
    ../tools/bake.sh

`src/songs.py` has the tunes and who plays them. `src/engine.py` and
`src/band.py` are copies of Freeze dance's studio, and `src/analyse.py` checks a
finished file for level, balance, timing and the join.
