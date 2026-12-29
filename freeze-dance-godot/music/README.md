# Freeze Dance music

One loop per dancer, made offline by the scripts in `src/` from recorded CC0
instrument samples plus some synthesis. See `CREDITS.md` for the sources.

| Dancer | Tempo | Key | Band |
|---|---|---|---|
| Biscuit | 124 | C major | Funk-pop: whistle, horn section, bass guitar, scratchy guitar |
| Stomper | 120 | F sharp minor into A | Stomping brass band: tuba, trombones, big drum, drum line, xylophone |
| Beep | 128 | D major | Electro-pop: plucked synths, sliding lead, talking robot, real drums and claps |
| Pip | 122 | E major | Disco: marimba, flute, strings, clean guitar, piano, congas, bubbles |

## Using the tracks

`tunes.json` has the tempo, beats, exact loop length, sections and restart bars.

- Beat 1 is the first sample. The tempo never changes, so beat `n` is at
  `n * 60 / bpm` seconds.
- Loop the whole file. Notes that ring past the end are already mixed into the
  start.
- Restart after a freeze on any bar line. `restart_bars` lists the ones that
  start a phrase. A fade-in of about 5 ms hides the tail of the bar before.
- There is no silent gap anywhere, so a quiet moment is never a false "Freeze!".
- Turn the music down by 8 to 10 dB while the voice speaks.

## Rebuilding

The samples (about 1.5 GB) aren't in the repo. The first script fetches them
from GitHub, pinned to a commit and checked by hash. From this folder:

    C=~/.cache/freeze-dance-music
    uv venv --python 3.12 $C/venv
    uv pip install --python $C/venv/bin/python -r src/requirements.txt
    python3 -I src/fetch_samples.py $C
    $C/venv/bin/python -I src/index_samples.py $C       # measures pitch and level
    $C/venv/bin/python src/render.py $C . stomper beep pip   # about 90 s each

`ffmpeg` with `libvorbis` does the encoding. Each file is swapped in only when
it's complete, so it's safe to render while the game is running.

The family have approved `biscuit.ogg` as it is. To try a change to it, render
into another folder first.

## The scripts

- `engine.py`: sampler, synths, effects and mastering, all safe to loop.
- `synths.py`: the plucks, chords, lead, robot voice and bubbles.
- `band.py`: the players that Stomper, Beep and Pip share.
- `biscuit.py`, `stomper.py`, `beep.py`, `pip.py`: each arrangement and mix.
- `analyse.py`: loudness, balance, mono, timing and loop checks on a track.
- `check_stems.py`: checks each part against the chords and the beat.
- `old_tune.py`: renders the web game's old tune, for comparison.
