# Helicopter rescue

Fly a rescue helicopter over the forest and lift animals who need help to
the cosy shelter. Made for a TV remote: arrow keys and one OK button.

It's drawn like an old classic cartoon: inked characters with thick-and-thin
outlines, flat painted scenery in warm, muted colours, and bouncy squash and
stretch, dust puffs and speed lines.

- The arrows fly the helicopter while you hold them: Left and Right along
  the sky, Up and Down within a band of it. It speeds up and slows down
  gently, and tilts as it goes.
- One or two animals at a time need help: a bunny, fox cub, baby deer,
  hedgehog, duckling, bear cub or baby owl. Each one waves, has a "Help!"
  bubble, makes a little cry, and the game says its name ("The bunny needs
  help!"). The cry comes back every so often until the animal is rescued.
- Fly over an animal and it glows, with a big yellow arrow bouncing above
  it. The game says "Press OK!" the first few times. Over counts generously.
- OK drops the rescue line, from any height: it always reaches the ground. Close enough, and the helicopter slides
  right over the animal, the line goes down, the animal grabs on, and it's
  reeled up to dangle and sway under the helicopter. Too far, and the line
  just goes down and back up, and the game says which way to go.
- An arrow points at the landing pad by the shelter on the right. Fly over it
  with an animal and it's lowered by itself. The animal hops off to join its
  rescued friends by the shelter, with sparkles, a happy tune and "You saved
  the bunny! Hooray!". A heart fills in at the top for each one.
- After the first rescue of each round, things fly across the sky now and
  then: a grumpy little thunder cloud that crackles, a goofy flapping eagle,
  or a honking flock of geese in a V. About 2 seconds before one comes, a
  big pulsing "!" shows at the edge it will come from, at its height, with
  a warning toot and "Look out! A thunder cloud!" (just "Look out!" once
  you've met it). Fly up or down to dodge it, and the game sometimes cheers
  "Good dodging!".
- A bump is never a failure. The helicopter spins round, sees stars and goes
  "boing", and the controls go loose for about a second. A carried animal
  holds on tight with a "whoa" face and is never dropped, and nothing is
  lost. If something brushes past the animal hanging below, it just wobbles.
  Only one thing is in the sky at a time, every 10 to 15 seconds or so,
  never while the line is down or an animal is being lowered, and none
  during the party.
- Save 5 animals for a big party with confetti. Then the friends go inside
  the shelter, and a new round starts with new animals and the next song.
- No timer, no score, nothing to lose. If nobody flies for a while, the game
  gently says what to do next.
- A game controller works too: the stick or D-pad flies (hold to keep going),
  ✕/A, ○/B, △/Y and Start are OK, and □/X is Back. In the TV app the stick
  acts like a held remote key: the app sends a key down when it's pushed,
  repeats while it's held, and a key up when it's let go.
- Mouse and touch work too: tap where to fly (up and down too), and tap the
  helicopter to drop the line.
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
