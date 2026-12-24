# Helicopter rescue

Fly a rescue helicopter over the forest and lift animals who need help to
the cosy shelter. Made for a TV remote: arrow keys and one OK button.

It's drawn like an old classic cartoon: inked characters with thick-and-thin
outlines, flat painted scenery in warm, muted colours, and bouncy squash and
stretch, dust puffs and speed lines.

- Left and Right fly the helicopter along the top of the screen while you
  hold them. It speeds up and slows down gently, and tilts as it goes.
- One or two animals at a time need help: a bunny, fox cub, baby deer,
  hedgehog, duckling, bear cub or baby owl. Each one waves, has a "Help!"
  bubble, makes a little cry, and the game says its name ("The bunny needs
  help!"). The cry comes back every so often until the animal is rescued.
- Fly over an animal and it glows, with a big yellow arrow bouncing above
  it. The game says "Press OK!" the first few times. Over counts generously.
- OK (or Down) drops the rescue line. Close enough, and the helicopter slides
  right over the animal, the line goes down, the animal grabs on, and it's
  reeled up to dangle and sway under the helicopter. Too far, and the line
  just goes down and back up, and the game says which way to go.
- An arrow points at the landing pad by the shelter on the right. Fly over it
  with an animal and it's lowered by itself. The animal hops off to join its
  rescued friends by the shelter, with sparkles, a happy tune and "You saved
  the bunny! Hooray!". A heart fills in at the top for each one.
- Save 5 animals for a big party with confetti. Then the friends go inside
  the shelter, and a new round starts with new animals and the next song.
- No timer, no score, nothing to lose. If nobody flies for a while, the game
  gently says what to do next.
- A game controller works too: the stick or D-pad flies (hold to keep going),
  ✕/A, ○/B, △/Y and Start are OK, and □/X is Back. In the TV app the stick
  acts like a held remote key: the app sends a key down when it's pushed,
  repeats while it's held, and a key up when it's let go.
- Mouse and touch work too: tap where to fly, and tap the helicopter to drop
  the line.
- Back during the game goes to the title screen. Back on the title screen
  leaves the app.

The title screen has a big **Play** button and a **Music** button (arrows
choose, OK presses). The music is a jaunty little synthesised cartoon band,
plucked bass and chords with a reedy tune, and it takes turns between two
songs, "Woodland stroll" and "Hop along". It goes quiet while the game talks. The helicopter hums quietly while you play. The music choice is
remembered.

`web/index.html` is the whole game: one self-contained page.

## Play in a browser

Run this from this folder (`helicopter-rescue/`):

```
python -m http.server 8000 --directory web
```

Then open http://localhost:8000.

## Build the TV app

Needs JDK 17 (via `mise.toml`) and the Android SDK (platform 35, build-tools).

```
cd android
mise exec -- ./gradlew assembleDebug
adb connect <tv-ip>:5555
adb install -r app/build/outputs/apk/debug/app-debug.apk
```

The app shows up in the TV's Apps row as **Helicopter rescue**. See
[the freeze dance README](../freeze-dance/README.md#install-on-the-tv) for
turning on developer options and adb on the TV.
