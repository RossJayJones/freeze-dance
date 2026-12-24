# Helicopter rescue

Fly a rescue helicopter over the forest, the snow or the desert, and lift
animals who need help to the cosy shelter. Made for a TV remote: arrow keys
and one OK button.

It's drawn like an old classic cartoon: inked characters with thick-and-thin
outlines, flat painted scenery in warm, muted colours, and bouncy squash and
stretch, dust puffs and speed lines.

- The arrows fly the helicopter while you hold them: Left and Right along
  the sky, Up and Down within a band of it. It speeds up and slows down
  gently, and tilts as it goes.
- One or two animals at a time need help (which ones depends on the scene,
  see below). Each one waves, has a "Help!"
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
  then (which ones depends on the scene, see below). About 2 seconds before one comes, a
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
  the shelter, the picture fades, and a new round starts in the next scene.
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

## Scenes

The scene changes by itself with each new round, after the party: forest,
then winter, then desert, then forest again. There's nothing to choose.
Each scene has its own background, shelter, animals, flying things, song
and a few sounds of its own; the game plays exactly the same in all of them.

- **Forest**: banded teal sky, mesas, spire trees and firs, and a red barn.
  Animals: bunny, fox cub, baby deer, hedgehog, duckling, bear cub, baby
  owl. In the sky: a grumpy thunder cloud that crackles, a goofy flapping
  eagle, a honking flock of geese. Birdsong now and then. Its song takes
  turns between "Woodland stroll" and "Hop along".
- **Winter**: a pale wintry sky, snowy mountains and firs, gently falling
  snow, and a log cabin with smoke curling from the chimney. Animals: arctic
  fox cub, polar bear cub, seal pup, penguin, snowy owlet, reindeer calf. In
  the sky: a grumpy snow cloud, a swirling snowflake flurry, the geese.
  Crunchy snow on landings, a soft wind. Song: "Snowball skate", on
  glockenspiel and flute.
- **Desert**: a warm sky, rosy mesas, dunes and cacti, and an oasis with a
  pool, swaying palms and a little mud hut. Animals: fennec fox cub,
  meerkat, baby camel, tortoise, jackrabbit, little lizard. In the sky: a
  spinning dust devil, a goofy buzzard, a bouncing tumbleweed. Sandy
  landings, wind and a dove. Song: "Cactus trot", with clip-clop hooves.
- **Christmas** (December only): a snowy evening sky with stars, firs strung
  with twinkling coloured lights, a snowman, presents, and a warm-lit
  cottage with a wreath. Animals: reindeer calf with a jingle bell, robin,
  penguin in a scarf, bunny in a bobble hat, polar bear cub holding a
  present. In the sky: a grumpy snow cloud, a snowflake flurry, a bunch of
  runaway presents on balloons, and Santa in his sleigh with two reindeer
  ("Look out! Here comes Santa!", sleigh bells and a "Ho ho ho!"). Santa
  comes less often than the others but at least once a round; if he bumps
  the helicopter, a present tumbles out of the sleigh as a treat. Sleigh
  bells, a jolly party, and Jingle Bells (a traditional tune) as the song.

In December, by the device's own date, Christmas joins the turns and the
first round after the app starts is Christmas: Christmas, forest, winter,
desert, and round again. Outside December it never appears.

For testing, add to the address: `?theme=winter` (or `forest`, `desert`,
`christmas`) to start in that scene, and `?month=12` to pretend it's
December. `?theme=christmas` also puts Christmas into the turns. Normal
play needs none of this.

The title screen has a big **Play** button and a **Music** button (arrows
choose, OK presses). The music is a jaunty little synthesised cartoon band,
plucked bass and chords with a tune on top, a song for each scene. It goes quiet while the game talks. The helicopter hums quietly while you play. The music choice is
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
