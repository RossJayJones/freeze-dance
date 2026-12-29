# Letter sounds and phrases

A parent's own voice for the games: the 26 phonics letter sounds, and the lines
the games say. The TV's text-to-speech says "em" where the games want "mmm".

## Recording

```
python3 letter-sounds/serve.py
```

Then open <http://127.0.0.1:8124/> in a desktop browser and allow the
microphone. It needs only Python 3. Press Ctrl+C to stop it; `--port` picks
another port. The page shows what is saved. The lines to record are listed in
`phrases.json`, each with an id and the game it's for.

Each letter is saved as `recordings/<letter>.wav` and each line as
`recordings/phrases/<id>.wav`: 16-bit mono WAV at the microphone's own sample
rate, untrimmed. Recording one again keeps one earlier take, as
`<name>.previous.wav`. To go back to it, rename it to `<name>.wav`.

## The clips the games use

```
python3 letter-sounds/prepare.py
```

This makes `clips/<letter>.wav` and `clips/phrases/<id>.wav`, trimmed and about
equally loud, from the recordings. It only makes what's missing or has been
recorded again, and never changes a recording.

`prepare.py --try` makes `try/listen.html`, a page for comparing the natural voice
with four changed ones. `prepare.py --voice slightly-higher` changes the clips to
one of them, and `--voice natural` changes them back. The voices are in `voices.py`.

The family has heard the letter clips and likes them. Don't change how
`prepare.py` treats letters without asking.

## Using them in a game

- **A Godot game** can only pack files from inside its own folder. Its build runs
  `prepare.py`, then copies the clips into a folder that its `.gitignore` lists.
  `monster-truck-godot/tools/voice.sh` does this.
- **A web game** does the same into a folder under its `web/`, also ignored by git,
  and plays them with Web Audio. `site/build.py` copies all of `web/`, so it must be
  made to leave that folder out.
- **Any clip can be missing.** A fresh clone has none. Use text-to-speech for each one
  that isn't there.

## Keep them private

This repo is public, and the parent doesn't want their voice where anybody could
use it, for instance to train an AI. So git ignores `recordings/`, `clips/` and
`try/`, changed voices included. Don't force-add them. A website or app that has
them in it mustn't be published.

The recordings live in a separate private repo, cloned into `recordings/`. That's
their backup, so commit new ones there. `clips/` and `try/` can always be made again.

The server listens on this computer only, and accepts clips only from its own page.
