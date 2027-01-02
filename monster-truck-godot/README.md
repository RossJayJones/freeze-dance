# Monster truck

A spelling game, made with Godot 4.7. Drive a monster truck round a 3D arena,
jump the ramps, crush the old cars, and collect the letters of a word in order.
Three words make a show, and a show wins the trophy. There's no timer, score or
way to lose. In the stunt jobs, the player reads a short sentence and does what it says
with the truck.

It began as a web page. That version is in git history, in `monster-truck/`, up to
commit da54010.

## Run it

```
cd ~/Work/freeze-dance/monster-truck-godot
tools/bake.sh            # once, and after changing a shape or a sound
tools/voice.sh           # once, and after recording something
~/.local/opt/godot/Godot_v4.7.2-stable_linux.x86_64 --path .
```

It opens full screen. Add `--windowed --resolution 1280x720` for a window. That
Godot is the official download, checked against its published SHA-512 sum. It
isn't on the PATH.

## Controls

| | Remote or keyboard | Controller | Mouse or finger |
| --- | --- | --- | --- |
| Drive, choose | Arrows | Stick or D-pad | Hold a finger where to go, or tap there |
| OK: play, buy, the big jump; while driving, the horn and the word again | OK, Enter | ✕, Start | Tap; while driving, tap the truck or the stands |
| In a stunt job: hear a word's sounds | OK, then left and right | ✕, then left and right | Tap the word |
| Back; on the title it quits | Back, Escape | □ | The arrow |
| Donut, wheelie or backflip, taking turns | | | The round button at the bottom right, with a finger |
| Donut | C or D | ○, L1, L2 | |
| Wheelie: tap for a second, hold for up to three | T | △ | |
| Backflip off a ramp | T | △ | |
| Backflip, from the ground too | F | R1, R2 | |

- The arrows drive while held, in the direction pressed. Two together go
  diagonally, but one at a time is enough.
- For a flip off a ramp, press △ from just before the truck leaves the ramp until
  about halfway through the jump. Holding it over a ramp doesn't flip.
- Outside driving, ○ and △ are OK too. Small pictures at the top right show the
  buttons while a controller is used.
- The tricks are extras. The remote doesn't have them, and no letter
  needs them.

## How a round goes

- The game says the word. The scoreboard shows its picture and an empty slot for each
  letter, but not the spelling. "the", "is", "his", "puts" and "in" can't be drawn, so
  for those it shows the word itself, on lines like writing paper.
- Every letter is in plain view from the start: one on the ground, one floating
  over a ramp (jump to catch it), and one on top of an old car. A word of two letters
  leaves one of those places out, and a fourth letter goes on a second car. The other
  cars are just for crushing.
- The next letter of the word flies to its slot and says its sound. Any other
  letter hops, says its sound and stays put.
- Crushing the car with a letter on it collects the letter if it's the next one.
  If not, the letter stays on the flattened car, and driving over it again later
  collects it.
- About one ramp jump in three, never two running, the truck does a backflip.
- A letter never hides the truck: it shrinks, hops up or moves back out of the way.
- If nobody drives for a while, the game repeats the word, then says its sounds
  slowly, and only then points to the next letter.
- At the end the letters line up on the ground. OK, an arrow or a tap starts one
  big jump over them (it goes by itself after a while). Each letter says its sound
  as the truck passes, then the game says the word.
- The next word follows by itself after about five seconds, or on OK. A star
  lights up under the scoreboard for each word.
- After the third word there's a trophy, with the three pictures and words.
- No show has two words without a picture, or two that start with the same letter, if
  that can be helped.
- There are three layouts, and the letters can go in any order, so a letter's
  place says nothing about its turn.
- The first show starts with "mud". After that the words are shuffled, and none
  comes back until all have been used. Back, or closing the app, carries on later
  from the same word.

## The quicksand and the wall

Both are in the arena in spelling and in the stunt jobs, just for fun. Neither takes
anything away.

- **Quicksand:** a pale, swirling pool. The truck sinks until only its hood, cab and eyes
  show. A crane truck beeps out of the gate in the far wall, hooks it, pulls it out with a pop
  and sets it down on firm ground, pointing away. It takes eight seconds, or about three and
  a half with OK held or pressed. The player drives while the crane toots and backs away.
  A jump goes over the pool, and landing in it makes a bigger splash.
- **Mud:** the truck comes out covered in it, hat and all. It stays muddy for the rest of the
  word, big jump and all, and is clean for the next word or stunt job.
- While the truck is stuck, arrows and tricks only make it wobble. OK goes on doing nothing
  until it has been left alone for a moment, so pressing on doesn't open the help or sound the
  horn. The pool lets the truck be while the crane is still about.
- **The wall:** red and blue blocks that burst at any speed, further when it's hit faster.
  The truck hardly slows. Hitting one end knocks out that end. The blocks sink away, and
  after about nine seconds the wall builds itself again, but only while the truck is well
  away from it.
- "Uh oh! Stuck in the sand!", "Here comes the crane!", "All muddy!" and "Smash!" are said at
  most twice each time the game is opened, and never over something else.

Each layout, and the stunt jobs, has its own place for them: `PLACES` in `scripts/sand.gd`
and `scripts/wall.gd`. They're clear of every letter, thing, car and landing, and of the
straight way between any two. If any of those move, `test/arena.tscn` says whether they're
still clear.
`DOWN` in `sand.gd` is where the crane sets the truck down, and the test checks that and the
crane's way too. The rescue runs by one clock, with its moments listed at the top of `sand.gd`,
and nothing that's pressed can stop it.

## The stunt jobs

The third button on the title. A sentence such as "Get the frog in the mud." stays at the
top of the screen, and the player drives and does it. There are eight, from three words to
six, and the last is an easy one.

- **The game never reads the sentence out before it's done**, and nothing points to the
  answer: reading it is the game. This is on purpose, and unlike the rest of the game. All
  it says is "Read the job, then do it!", again if nobody drives for a while.
- Something wrong usually stands nearby, such as a frog on a box. Driving into it sends
  it up in the air, turning over, and it comes back. Nothing else happens.
- The things stand in different places each time.
- When it's done, the truck does a high backflip and the game says the whole sentence.
  What it had to get rides along on the truck. Ten seconds of free driving follow, and
  OK goes on sooner.
- **Help:** OK stops the truck and picks out a word, and each letter lights up as it says
  its sound. The word isn't said. Left and right move along the words, and OK sounds the
  word again. Up, down or Back drives on.
- "the" doesn't sound out, so help says the whole word.
- Each job earns 5 coins, and the last 5 more. Back, or closing the app, carries on later
  from the same job. Spelling has its own place.

### Adding a job

Edit the list in `scripts/jobs.gd`. The notes there say how a line is made. The shapes are
in `scripts/stuff.gd`: drum, tub, ham, hat, nut, nuts, red van, blue van, red bus, green
bus, box, mud, frog, pig, hen, pins and tins. Something new needs a shape there, in
`ALL` and in `make`, and then `tools/bake.sh`.

Use at most four things in a job. Leave out words with sh, ch, th, ck, ng and the like,
because their letters don't sound alone. To have the praise in the parent's voice, add the
sentence and " You did it!" to `letter-sounds/phrases.json` as one line, and record it.

## Coins and the garage

Each finished word or stunt job earns 5 coins, and the trophy 5 more. Only buying takes them
away. The garage is the second button on the title and the trophy screen.

- There are five rows: bodywork, paint, wheels, the roof, and the trail behind the truck.
  Three show at a time, and an arrow at the side says there are more above or below. Up and
  down change the row, left and right the item, and OK buys it or puts it on. With a
  mouse, click once to try and again to buy. In the hand it's different: see "Phones and tablets".
- The truck on the turntable wears whatever is in focus, so you can try before
  buying. Owned things have a tick and are free to swap.
- If there aren't enough coins, it says "Spell more words to get this one!" and
  shows how many more it takes.
- A bar under the price fills up with the player's coins. Full and green means there are
  enough.
- The first things are cheap: colours and wheels 5, stripes and stars 10, flames and
  lightning 15. Then there's a ladder to save up for:

| | |
| --- | --- |
| Pink paint | 10 |
| Bubbles | 20 |
| Pirate flag | 30 |
| Siren, with its own horn | 50 |
| Red and blue blocks | 70 |
| Spiky wheels | 100 |
| Star trail | 120 |
| Glowing wheels | 150 |
| Gold paint | 200 |
| Shark | 250 |
| Rainbow smoke | 400 |
| Crown, which floats and turns | 500 |
| Dragon, with wings that flap | 800 |

- A show earns 20 coins and a round of stunt jobs 45, so ten minutes of play is worth
  about 60. Keep prices to three digits.
- Everything is only for looks and sounds. Nothing changes how the truck drives or what it
  can hit, and nothing stands in the bed, where a stunt job's prize rides.
- With flames, lightning or the dragon on, the exhausts flick a little during tricks and
  jumps. The dragon also breathes fire with the horn.

Items, prices and colours are in `scripts/looks.gd`. The patterns are shapes on
the truck's body, in `_paintwork` in `scripts/models.gd`. The shark, dragon, wings and
roof things are in `scripts/extras.gd`, and the trails are in `_trail` in `scripts/game.gd`.
A new item also needs a picture, `art/icons/<row>_<id>.svg`, named in `ICONS` in
`scripts/pictures.gd`, its name in `letter-sounds/phrases.json`, and its shape in `warm()`.
Never change or reuse an `id`: saves remember what was bought by it.

The show, the next stunt job, coins and garage are saved in `monster-truck.json` in Godot's user
folder. On the TV that's the app's own storage. Missing or broken data falls back
to a plain red truck, keeping whatever still makes sense.

## Adding a word

Use a word of two, three or four letters, all different. Add it to `WORDS` in
`scripts/pictures.gd`, but not to `FIRST`, and its picture as `art/words/<word>.svg`:
150 by 118, with no writing in it. If it can't be drawn, add it to `PLAIN` there
instead of making a picture. Then run `tools/bake.sh`. The files in `art/words` and
`art/icons` are the originals, so edit them directly.

A saved game gets the new words straight away: they're mixed in with those still to
come.

To have it in the parent's voice, add its `word-`, `spell-` and `spelled-` lines to
`letter-sounds/phrases.json` and record them.

## Speech

A parent's own recordings say the letter sounds and the lines. They come from
[`letter-sounds/`](../letter-sounds/README.md). After recording something, run:

```
tools/voice.sh
```

It puts whatever is recorded into `baked/voice.res`. Everything else is said by the
machine's voice, line by line, and the two are never mixed within a line. If there
are no recordings, as in a fresh clone, the machine says it all.

**An APK with the recordings in it mustn't be published.** They're private, and this
repo is public: git ignores `baked/` and `build/`. For an app without them, use
`android-tv/build.sh no-voice`.

- `scripts/speech.gd` says one thing at a time. A line is looked up by its words, so
  they must match the text in `letter-sounds/phrases.json`.
- On Linux the machine's voice needs `speech-dispatcher` and a voice such as
  `espeak-ng`. Without them, a line that isn't recorded is silent.
- On the TV it uses Android's speech directly, through `android-tv/GodotApp.java`.
  Godot's own version fetches the whole voice list again before every line, on the
  thread that draws, and that list takes about a second on our TV.

## Phones and tablets

The same app runs on them, in landscape either way up. `scripts/screen.gd` knows the shape
of the screen and which part is safe from the camera, rounded corners and edge swipes. None
of this changes anything on a TV.

- **Driving:** the truck comes to a finger and follows it until it's let go. A quick tap sends
  it there. Near a letter, a stunt job's thing or a ramp, the finger needn't be exact, and right
  and wrong ones are alike. If the truck is too close to a ramp to jump, it backs off first for a run at it.
- A finger that lands on the truck, or just under it, takes hold of it there, so it can be led
  without hiding it. A tap on the truck is the horn.
- With several fingers down, the last one that went down or slid is the one that drives. A
  resting palm does nothing, and lifting the driving finger always stops the truck.
- In the quicksand, any tap hurries the crane. A finger that led the truck in doesn't lead
  it back in afterwards, unless it moves.
- **Tricks:** the round button at the bottom right does a donut, then a wheelie, then a
  backflip, and always a backflip in the air.
- **Garage:** a tap only tries a thing on, or puts on one that's owned. Buying has its own
  button beside the picture. Slide the shelf up and down, or tap the arrows, to see more; a
  finger that has slid never picks anything.
- **Layout:** the arena fills the screen. A wider one shows more of the stands, and a squarer
  one more above them. The extra crowd, field and trees are only made in the hand. On a phone
  or a little tablet, under 112 mm high, the buttons are at least 9 mm, the letters and
  sentences are bigger, and the garage shows two rows.
- Once a finger is used, it speaks of tapping. If nobody drives at first it says "Tap where
  you want to drive!", once.
- Put away, the game pauses and goes quiet, and lets go of whatever was pressed. It goes on from
  there. If Android closes it meanwhile, it starts again from the same word.
- A strong phone starts on the `full` picture, and others on `medium`. Either goes down a
  level between words if it's too slow. The TV never changes by itself.

To see one on a computer, give the dots to an inch, and the dots the camera takes from the
left, top, right and bottom:

```
godot --path . --windowed --resolution 2400x1080 -- phone=450 cut=90,0,0,0
```

Other shapes worth trying: `1280x720 phone=294`, `1280x800 phone=189` and `2048x1536 phone=264`.

**Without the recordings**, `android-tv/build.sh no-voice` makes `build/monster-truck-3d-no-voice.apk`.
Use it for any phone but the family's own. The phone's own voice says everything, and each letter
is a little word from `SOUNDS` in `scripts/speech.gd`, such as "suh" for s.

## On the TV

```
android-tv/build.sh      # makes build/monster-truck-3d.apk, a debug build
adb install -r build/monster-truck-3d.apk
```

Ask before touching the family TV. The app is "Monster truck"
(`com.monstertruck3d.tv`). Raise `version/code` in `export_presets.cfg` for each
build that goes on the TV. The APK has both 32-bit and 64-bit code.

The build needs, once:

- Godot 4.7.2's export templates in `~/.local/share/godot/export_templates/4.7.2.stable/`.
  They're `android_source.zip`, `android_debug.apk` and `version.txt` from the
  official `Godot_v4.7.2-stable_export_templates.tpz`. Check it with `SHA512-SUMS.txt`.
- `platforms;android-36` and `build-tools;36.1.0` in the Android SDK. No NDK.
- The Java 17 and SDK paths in Godot's editor settings
  (`~/.config/godot/editor_settings-4.7.tres`, under `export/android/`).

`build.sh` unpacks Godot's Android project into `android/` afresh each time and
puts the files from `android-tv/` over it. Don't edit `android/` itself. The
preset is marked not runnable on purpose: otherwise Godot calls `adb` by itself.

### Starting up

The first start after an install is the slow one: the TV has to compile the
shaders, and Godot keeps the result for later starts. The Funny Monkey's picture
shows meanwhile, with three hopping dots that Android draws itself, so they move
even while the game can't. The game builds everything and draws it once behind
that picture, then the intro plays. Add new effects, materials and sounds to
`warm()` in `game.gd`, or their first use will freeze the picture. The camera shows the
title's view then, so put them near the middle: something off to the side isn't drawn.

### Picture quality

The TV starts on medium, a computer on full. Words and buttons are always sharp.

| | full | medium | low |
| --- | --- | --- | --- |
| 3D picture | 1920×1080, smoothed edges | 1280×720 | 960×540 |
| Shadows | real, 2048 | real, 1024, hard edges | soft blobs |
| Crowd | all | half | a third |
| Outlines | all | all | truck and letters |

```
C=com.monstertruck3d.tv/com.godot.game.GodotAppLauncher
adb shell am start -n $C --es level low                       # also while it's running
adb shell am start -n $C --es level medium --es tweak shadow=0,msaa=2
adb logcat -s godot MT3D
```

`tweak` changes one part of a level: any name in `LEVELS` in `scripts/quality.gd`,
or `gpu=1` to time the graphics chip. Leave it out to clear it. On a computer:
`-- level=low tweak=crowd=1 log`.

The log has a line a second: frame rate, then average, middle, 95th-percentile and
longest frame in ms, and how many took over 25 ms. `MT3D start-up ms` and `cover
off` say where a start went. The app always writes it.

## How it's made

No models, textures or sound files are downloaded. The word pictures, buttons,
fonts and Funny Monkey come from this repo.

- `scripts/start.gd`: the order things start in. `intro.gd` is the Funny Monkey.
- `scripts/game.gd`: the rules, the driving, the cameras. `VMAX` is the top speed:
  at 700 the truck crosses the arena in 4 seconds. Cars, ramps and letter places are
  `CARS`, `RAMPS` and `PLANS`. Don't put a ground letter straight behind a ramp: the
  truck jumps over it.
- `scripts/stunts.gd`: the stunt jobs. `jobs.gd` lists them, `stuff.gd` has the shapes, and
  `sentence.gd` is the board with the words.
- `scripts/sand.gd`, `crane.gd`, `wall.gd`: the quicksand and its rescue, the crane truck's shapes
  and boom, and the wall to bash through. The mud is an amount in `shaders/solid.gdshader`. The blocks' paths
  are worked out there, with no physics engine.
- `scripts/truck.gd`: the suspension and body lean. It only affects looks.
- `scripts/models.gd`, `kit.gd`: every shape, in code. `looks.gd`: what the garage sells. `extras.gd`: its dearer shapes.
- `scripts/store.gd`: hands out the shapes and sounds that `tools/bake.sh` saved in
  `baked/`, which git ignores. If the code has changed since, it makes them afresh.
- `scripts/hud.gd`, `shelf.gd`, `pictures.gd`: the scoreboard, menus, garage shelf.
- `scripts/ground.gd`: the dirt, and the tyre tracks printed into it.
- `scripts/fx.gd`, `sound.gd`, `speech.gd`, `save.gd`, `quality.gd`, `screen.gd`.
- `tools/art.mjs`: copies the intro's pictures from `shared/funny-monkey/` into
  `art/intro/`. Run it with `node` after changing them there, then `tools/bake.sh`.
- `bake/dirt.tscn`: draws the dirt picture. Run it by hand after changing its shader.
- `android-tv/`: the Android side, the icon and banner, and the build script.

`test/` has scripts that play the game with real key presses, each with a save of
its own. The game never loads them, and they aren't in the APK.

```
godot --path . res://test/show.tscn -- level=low out=/tmp       # a whole show, to the trophy
godot --path . --fixed-fps 60 res://test/rounds.tscn -- out=/tmp    # every word, layout and order
```

Also `busy` (frame times with everything happening at once), `cost` (what the quicksand and
the wall take to work out), `arena` (the quicksand, the crane and the wall, and whether any is in the way; `part=` runs one part), `crane` (pictures of the rescue), `stunts` (every stunt job, with the wrong things and the help), `things` (pictures of
the stunt jobs' things), `words` (pictures of each added word, and how words are dealt
out), `voice` (what is said for every word, and when), `spoken` (a show and the garage,
listed line by line), `garage`, `touch` (a phone or tablet, with fingers only), `shapes` (a picture of every screen; both take the options in "Phones and tablets"), `shop` (pictures of everything the garage sells, worn in the arena), `intro`, `look` (pictures of screens), `start` (start-up times),
`first` (does anything freeze on a first run) and
`levels` (frame times).

`test/pack.sh first level=medium` runs a test on what's really in the APK, away from this
folder, so that nothing missing can be found here by accident. Put `APK=monster-truck-3d-no-voice.apk`
in front for the other one.
