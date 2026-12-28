# Monster truck

A spelling game. Drive a monster truck round an arena, jump the ramps, crush
the old cars, and collect the letters of a word in order. Three words make a
show, and a show wins the trophy.

The page is `web/index.html`, and `android/` wraps it as a TV app. It has no
place on the website yet.

## Play in a browser

Run this from this folder (`monster-truck/`):

```
python -m http.server 8000 --directory web
```

Then open <http://localhost:8000>.

- **Arrows** drive while held, in the direction pressed. Two together go
  diagonally, but one at a time is enough. With one arrow held, the truck
  drifts slightly to line up with a car, ramp or letter ahead.
- **OK** (Enter) honks the horn and repeats the word.
- **Back** (Escape) returns to the title screen. On the title it leaves.
- **Controller**: the stick or D-pad drives, and □ is Back. The other buttons:

  | Button | While driving | Everywhere else |
  | --- | --- | --- |
  | ✕, Start | OK: horn, and the word again | OK |
  | ○ | Donut | OK |
  | △ | Wheelie: tap for a second, hold for up to three | OK |
  | △ in the air | Backflip | |
  | L1, L2 | Donut | |
  | R1, R2 | Backflip, from the ground too | |

  For a flip off a ramp, press △ from just before the truck leaves the ramp
  until about halfway through the jump. Holding it over a ramp doesn't flip.
  Small pictures at the top right show the buttons while a controller is used.
- **On a keyboard**, C is ○, T is △, D is L1 and F is R1. The tricks are
  extras: the remote and touch don't have them, and no letter needs them.
- **Mouse and touch**: press where the truck should go, or hold to lead it.
  Tap the truck or the scoreboard for OK.

## How a round goes

- The game says the word. The scoreboard shows its picture and three empty
  slots, but never the spelling.
- Every letter is in plain view from the start: one on the ground, one
  floating over a ramp (jump to catch it), and one standing on top of an old
  car. The other cars are just for crushing.
- The next letter of the word flies to its slot and says its sound. Any other
  letter hops, says its sound and stays put.
- About one ramp jump in three, never two running, the truck does a backflip.
  The jump itself is the same. The big jump at the end has no flip.
- A letter that's in front of the truck goes see-through.
- Crushing the car with a letter on it collects the letter if it's the next
  one. If not, the letter stays on the flattened car, and driving over it
  again later collects it.
- If nobody drives for a while, the game repeats the word, then says its
  sounds slowly, and only then points to the next letter.
- At the end the letters line up on the ground. OK, an arrow or a tap starts
  one big jump over them (it goes by itself after about 9 seconds). Each
  letter says its sound as the truck passes, then the game says the word.
- The next word follows by itself after about five seconds, or on OK. A star
  lights up under the scoreboard for each word.
- After the third word there's a trophy, with the three pictures and words.
- There are three layouts, and the letters can go in any order, so a letter's
  place says nothing about its turn.
- The first show starts with "mud". After that the words are shuffled, and
  none comes back until all have been used. The game remembers its place, so
  Back, or closing the app, carries on from the same word.

There's no timer, score or way to lose.

## Coins and the garage

Each finished word earns 5 coins, and the trophy 5 more. Only buying takes them
away. The garage is the second button on the title and the trophy screen.

- There are three rows: pattern, paint and wheels. Up and down change the row,
  left and right the item, and OK buys it or puts it on. With touch, tap once to
  try and again to buy.
- The truck on the turntable wears whatever is in focus, so he can try before
  buying. Owned things have a tick and are free to swap.
- If there aren't enough coins, it says "Spell more words to get this one!" and
  shows how many more it takes.
- Colours and wheels cost 5, stripes and stars 10, flames and lightning 15.
- With flames or lightning on, the exhausts flick a little during tricks and
  jumps.

Items and prices are in `SHOP`, and their colours in `PAINT` and `RIM`. Patterns
are shapes on the truck's own surfaces (see `patternOf`), so they're right from
every side and upside down.

Coins, owned items and the look are kept in localStorage. Missing or broken data
falls back to a plain red truck, keeping whatever still makes sense.

A new look means drawing the truck again: 32 pictures for driving, then 60 for
the tricks. Play waits for the first lot, so the truck is never half painted.
Until the second is done, which happens only while nothing is moving, there are
no flips or wheelies. Only the chosen look is kept in memory. The turntable's 16
large pictures (about 23 MB) are let go on leaving the garage.

## Adding a word

The words are in one list, `WORDS`, near the middle of `web/index.html`. Add an
entry with a word of three different letters, and its picture: 150 by 118, with
no writing in it. Nothing else needs changing.

Letter sounds come from `SND` and are all spoken by `letterSound()`. That's the
one place to change when recordings replace the voice.

## Drawing on the slow TV

Don't put SVG straight into the page. Each time anything moves, the browser
goes over every shape of every SVG again, and the TV drops to about 6-15 fps.
The helpers in `web/index.html` turn each drawing into a picture first:

- `pic()` for things that stay put (arena, crowd, ramps, scoreboard);
- `bmp()` for things that pop up during play (wrecks, dust, bits, sparkles),
  made at the start while the intro plays;
- `canvas()` only for the truck, which copies in one of its ready-made
  drawings when it turns. Each canvas on screen costs a little every frame.

The wrecks, ramps and effects are made once and hidden or shown, not rebuilt.
The backflip's 55 drawings and the wheelie's 5 (about 7 MB together) are made
last, while nothing is moving. The truck doesn't do either until they're ready.

## Build the TV app

Needs JDK 17 (via `mise.toml`) and the Android SDK (platform 35, build-tools).

```
cd android
mise exec -- ./gradlew assembleDebug
adb connect <tv-ip>:5555
adb install -r app/build/outputs/apk/debug/app-debug.apk
```

The app id is `com.monstertruck.tv`, and it shows up in the TV's Apps row as
**Monster Truck**. See [the freeze dance README](../freeze-dance/README.md#install-on-the-tv)
for turning on developer options and adb on the TV.

`MainActivity.kt` handles keys differently from the other games, because the
truck drives while an arrow is held:

- **Arrows are held, and two can be held at once.** The stick, the D-pad and
  the remote's arrows each give a key-down when pushed, a repeat every 200 ms
  while held, and a key-up when let go. The stick works in eight directions.
  The app sends these to the page as script-made key events, so that repeats
  are always marked as repeats.
- **Holding OK is one press.** Repeats are dropped, so the horn honks once.
- **Circle, triangle and the shoulder buttons go to the page as keys of their
  own**: C, T, D and F, each with a down and an up. The page decides what they
  do. Pads send a trigger as a key, as an axis or as both, and the app counts
  one press per pull.
- **The app tells the page when a controller is in use**, for the button
  pictures.
- **Everything is let go** if the app is left or a controller disconnects.

The banner (320×180) and launcher icon are drawn by `art/make.mjs`, using the
truck from `web/index.html`. Redraw them with `node art/make.mjs`, run from
`android/` (needs node, chromium and ImageMagick).

## How it's made

It's all in `web/index.html`. The truck, cars and ramps are described as solid
shapes, and the page draws each one as an inked SVG when it loads. The truck
gets 16 facings that way, so nothing is rotated on screen to turn it. In play,
only transforms and opacity change (and the truck's small canvases). The fonts are Lilita One and Andika, with
their licences in `web/fonts/`.

`K` near the top of the script sets how big the truck, wrecks and ramps are
drawn (now 0.55). All the driving is counted in the truck's own units, so a
smaller `K` makes a roomier arena and the truck feels the same. The walls
follow by themselves, but `CARS`, `RAMPS` and `PLANS` need re-spacing. Don't put
a ground letter straight behind a ramp: the truck jumps over it. `LK` is the
letters' own size (now 0.82). `VMAX` is the top speed: at 700 the truck crosses the
arena in 4 seconds.
