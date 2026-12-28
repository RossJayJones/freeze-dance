# Letter sounds

A small desktop tool for recording the 26 phonics letter sounds in a parent's
own voice. The TV's text-to-speech says "em" where the games want "mmm".

```
python3 letter-sounds/serve.py
```

Then open <http://127.0.0.1:8124/> in a desktop browser and allow the
microphone. It needs only Python 3. Press Ctrl+C to stop it; `--port` picks
another port.

Start with **m, u and d**: they are all the Monster Truck prototype needs. You
can stop there and come back later. The page shows which letters are saved.

## The files

Each letter is saved as `recordings/<letter>.wav`: 16-bit mono WAV at the
microphone's own sample rate, untrimmed, with about 0.3 s of room sound before
and after. Recording a letter again keeps one earlier take, as
`<letter>.previous.wav`. To go back to it, rename it to `<letter>.wav`.

`recordings/` is ignored by git, because this repo is public. Don't force-add
it. No game uses the recordings yet, and they have no other backup.

The server listens on this computer only, and accepts clips only from its own
page.
