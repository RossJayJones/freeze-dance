# Helicopter Rescue

Fly a rescue helicopter over a forest, a snowy winter, a desert and, in December, a
Christmas village. Animals wave and call for help. Fly over one, press OK to let the
line down, and carry it to the shelter. Five animals make a party, and then the next
place comes round. There's no score, no timer and no way to lose.

It's for young children who can't read yet, with a TV remote, a game controller or a finger,
so everything is spoken as well as shown. It looks like an old classic cartoon made solid:
inked characters, painted scenery in warm, muted colours, squash and stretch, dust puffs
and speed lines. It's made with Godot 4.7, all in code.

It began as a web page. That version is in git history, in `helicopter-rescue/`.

![Over the forest](screenshots/forest.png)

## Run it

```
cd ~/Work/freeze-dance/helicopter-rescue-godot
~/.local/opt/godot/Godot_v4.7.2-stable_linux.x86_64 --headless --path . --import   # once
tools/bake.sh            # once, and after changing a shape or a sound
tools/voice.sh           # once, and after recording something
~/.local/opt/godot/Godot_v4.7.2-stable_linux.x86_64 --path .
```

It opens full screen. Add `--windowed --resolution 1280x720` for a window. That Godot
is the official download and isn't on the PATH.

Options go after `--`, for example `--path . -- theme=desert`:

| | |
| --- | --- |
| `theme=forest`, `winter`, `desert` or `christmas` | start there |
| `month=6` | pretend it's June; `month=12` brings Christmas |
| `level=full`, `medium` or `low` | picture quality |
| `log` | write a line about speed every second |

## Controls

| | Remote or keyboard | Controller | Mouse or finger |
| --- | --- | --- | --- |
| Fly, choose | Arrows | Stick or D-pad | Tap where to go, or hold and it follows |
| Play; let the line down | OK, Enter | ✕, ○, △, Start | Tap the button; tap the animal below it, or the helicopter |
| Back; on the title it quits | Back, Escape | □ | The arrow |

By touch there's nothing to aim at closely:

- Tap anywhere and the helicopter flies there. From low down it only goes sideways, so a
  tap on an animal flies over it.
- Hold a finger down and the helicopter comes to it and follows it. Let go, or slide off the
  screen, and it stops.
- Once it's over an animal, a tap on the animal lets the line down. So does a tap on the
  helicopter. One thumb can fly while the other taps.
- With several fingers down, the one that last did something flies: it went down, or slid
  6 mm. So a resting palm does no harm, and lifting one finger never puts another in charge.

## How a round goes

- The arrows fly the helicopter while they're held: left and right along the sky, up and
  down within a band of it. It speeds up and slows down gently, and tilts as it goes.
- One or two animals need help at a time, five in a round. Each waves under a "Help!"
  bubble, makes its own cry, and is named: "The bunny needs help!" It calls again every
  ten seconds or so.
- When the helicopter is near enough, the animal gets a big bouncing arrow and a glow, and
  the first few times the game says "Press OK!", or "Tap the animal!" to a finger. Near enough is generous: 2.8 m each way,
  where an animal is about 2 m tall.
- OK lets the rescue line down, from any height. The helicopter slides right over the
  animal, which grabs on and is reeled up to swing below it.
- OK anywhere else lets the line down and up again, and the game says which way the
  nearest animal is. An arrow by the helicopter shows it too.
- An arrow points at the landing pad by the shelter, on the right. Over it, the animal is
  lowered by itself, hops off to join its friends, and sends a heart up to the row at the
  top: "You saved the bunny! Hooray!"
- After the first rescue of a round, things fly across now and then, one at a time, and
  never while the line is down. Two seconds before, a "!" shows at the edge and height
  where one will come in, with "Look out! A thunder cloud!" Later it's just "Look out!"
- A bump is never a failure. The helicopter spins round, sees stars, and can't be steered
  for a second. A carried animal pulls a "whoa" face and holds on. If something only
  brushes past the animal, it wobbles. Dodging sometimes earns a "Good dodging!"
- After 15 seconds without flying there's a spoken hint, three at most until somebody
  presses something.
- Five animals make a party with confetti. The friends dance, go into the shelter, and the
  next place appears.
- The title has two buttons, Play and Music. Whether music is on is all the game saves.
  Music goes quiet while the game talks.

## The places

The place changes with each round: forest, winter, desert, and round again. They all play
the same.

| | Animals | In the sky | Shelter | Song |
| --- | --- | --- | --- | --- |
| **Forest** | bunny, fox cub, baby deer, hedgehog, duckling, bear cub, baby owl | thunder cloud, eagle, geese | a red barn | Woodland stroll and Hop along, in turn |
| **Winter** | arctic fox cub, polar bear cub, seal pup, penguin, snowy owlet, reindeer calf | snow cloud, snowflake flurry, geese | a log cabin with a smoking chimney | Snowball skate |
| **Desert** | fennec fox cub, meerkat, baby camel, tortoise, jackrabbit, little lizard | dust devil, buzzard, tumbleweed | a mud hut by a pool and palms | Cactus trot |
| **Christmas** | reindeer calf with a bell, robin, penguin in a scarf, bunny in a hat, polar bear cub with a present | snow cloud, snowflake flurry, runaway presents, Santa | a cottage with a wreath and lights | Jingle Bells (traditional) |

- Each has sounds of its own: birdsong, wind, a dove, sleigh bells, crunching snow,
  shuffling sand.
- **Christmas comes only in December**, by the device's own date. It's then the first round
  after the app starts, and takes its turn with the others.
- Santa comes at least once in each Christmas round. If he bumps the helicopter he drops a
  present.

## Speech

A parent's own recordings say the lines. They come from
[`letter-sounds/`](../letter-sounds/README.md), where this game's are listed in
`phrases.json` with ids that start `heli-`. After recording some:

```
python3 ../letter-sounds/prepare.py      # makes the clips
tools/voice.sh                           # puts them into baked/voice.res
```

For a line without a recording, the game plays one that says nearly the same: for
"You've got the bunny! Now fly to the shelter!" it's "Got the bunny! Fly to the
shelter!". That's how the lines marked optional can be left out without a second voice
turning up. The list is `stand_ins` in `scripts/lines.gd`. If that isn't recorded
either, the machine's voice says the line. If there's no such voice, the game goes on
without waiting.

- On a phone, or as soon as a finger is used, three lines speak of tapping instead of the
  arrows and OK. They're the `TAP` ones in `scripts/lines.gd`.
- Every line is in `scripts/lines.gd`. A recording is found by its words, so they must
  match `phrases.json`. `tools/voice.sh` says if any don't.
- **An app with the recordings in it mustn't be published.** They're private and this
  repo is public: git ignores `baked/` and `build/`. To leave them out, use
  `tools/voice.sh none`, or `android-tv/build.sh no-voice` for the app.
- On Linux the machine's voice needs `speech-dispatcher` and a voice such as
  `espeak-ng`. On the TV it's Android's own.

## Phones and tablets

The same app runs on them, in landscape either way up. `scripts/screen.gd` knows the shape
of the screen and which part is safe from the camera, rounded corners and edge swipes.

- The stage is the same 1600 by 900, in the middle. A wider screen shows more land and sky
  beside it, and a squarer one more above and below. What flies past comes in from the
  screen's own edge. The extra land is `wings()` in `scripts/scenery.gd`, a mesh that a TV
  never draws.
- Everything flat is laid out for 1920 x 1080. The title stays in the middle, and the way
  back and the hearts go to the corner.
- On a phone or a little tablet, under 112 mm high, the buttons are at least 9 mm, and the
  hearts and the "Help!" bubbles are bigger.
- Put away, the game pauses and goes quiet, and lets go of whatever was pressed. Coming back,
  the round goes on. It's lost only if Android closes the app meanwhile.
- A strong phone starts on the `full` picture, and others on `medium`. Either goes down a
  level between rounds if it's too slow. The TV never changes by itself.

To see one on a computer, give the dots to an inch, and the dots the camera takes from the
left, top, right and bottom:

```
godot --path . --windowed --resolution 2400x1080 -- phone=450 cut=90,0,0,0
```

Other shapes worth trying: `1280x720 phone=294`, `1280x800 phone=189` and `2048x1536 phone=264`.
For a real phone, build it with `no-voice` unless the phone is the family's own.

## On the TV

```
android-tv/build.sh      # makes build/helicopter-rescue-3d.apk, a debug build
adb install -r build/helicopter-rescue-3d.apk
```

Ask before touching the family TV. The app is "Helicopter Rescue"
(`com.helicopterrescue3d.tv`). Raise `version/code` in `export_presets.cfg` for each build
that goes on the TV. The APK has both 32-bit and 64-bit code.

The build needs, once:

- Godot 4.7.2's export templates in `~/.local/share/godot/export_templates/4.7.2.stable/`:
  `android_source.zip`, `android_debug.apk` and `version.txt` from the official
  `Godot_v4.7.2-stable_export_templates.tpz`.
- `platforms;android-36` and `build-tools;36.1.0` in the Android SDK. No NDK.
- The Java 17 and SDK paths in Godot's editor settings
  (`~/.config/godot/editor_settings-4.7.tres`, under `export/android/`).

`build.sh` unpacks Godot's Android project into `android/` afresh each time and puts the
files from `android-tv/` over it, so don't edit `android/` itself. The preset is marked
not runnable on purpose: otherwise Godot calls `adb` by itself, and stops its server.

`android-tv/art.tscn` draws the banner, in three sizes, and the icons. They're posed and lit
specially, with the game's own shapes. The TV's home row shows the icon as a circle, cut from
the middle two thirds of `icon_front.png` over `icon_back.png`, so keep what matters inside it.

### Starting up

The Funny Monkey's picture shows at once. The game builds everything and draws it once
behind that picture, then the intro plays, and until it fades the game isn't drawn. Add new effects, materials and sounds to
`warm()` in `game.gd`, or their first use will freeze the picture. The first start after
an install is the slow one, as the TV compiles the shaders and keeps the result.

### Picture quality

The TV starts on medium, a computer on full. Words and buttons are always sharp.

| | full | medium | low |
| --- | --- | --- | --- |
| 3D picture | 1920×1080, smoothed edges | 1280×720 | 960×540 |
| Shadows | crisp | crisp | soft ovals |
| Glow round the Christmas lights | yes | yes | no |
| Snowflakes, confetti | all | most | about half |

```
C=com.helicopterrescue3d.tv/com.godot.game.GodotAppLauncher
adb shell am start -n $C --es level low                       # also while it's running
adb shell am start -n $C --es level medium --es tweak shadow=0,cap=30
adb shell am start -n $C --es theme desert                    # only when it starts
adb logcat -s godot HR3D
```

`tweak` changes one part of a level: any name in `LEVELS` in `scripts/quality.gd`, or
`gpu=1` to time the graphics chip. The log has a line a second: frame rate, then
average, middle, 95th-percentile and longest frame in ms, how many took over 25 ms, draw
calls and triangles. The app always writes it.

## How it's made

No models, textures or sounds are downloaded. The font, icons, sounds and Funny Monkey
come from this repo.

- `scripts/start.gd`: the order things start in. `intro.gd` is the Funny Monkey.
- `scripts/game.gd`: the rules, the flying, the controls and the camera. The flying is
  counted in pixels of a flat stage, 1600 by 900 with y down, 50 to a metre. The camera
  sees exactly that stage at the depth of the game, so sliding it sideways shows the depth
  without moving anything the player aims at. It comes closer only while the helicopter
  is held still, and at the party.
- `scripts/animals.gd`, `machines.gd`, `scenery.gd`: every shape, in code, made with
  `kit.gd`. A baked game never loads these four, which saves the TV compiling them. What it
  needs to know while it runs is in `animal_facts.gd`, `machine_facts.gd` and
  `place_facts.gd`, so don't `preload` a drawing script from the game: use `Store.maker`.
  `actor.gd` draws one: a single mesh with its outline in it, moved by up to 16
  bones, so it's one draw call and one more for its shadow.
- `scripts/creature.gd`, `helicopter.gd`, `hazard.gd`, `place.gd`: how those move.
- `scripts/store.gd`: hands out the shapes and sounds that `tools/bake.sh` saved in
  `baked/`, which git ignores. If the code has changed since, it makes them afresh.
- `scripts/hud.gd`, `pictures.gd`, `fx.gd`, `sound.gd`, `speech.gd`, `lines.gd`,
  `save.gd`, `quality.gd`.
- `shaders/`: there are no Godot lights. `toon` works out two flat steps of light, and
  `shade` flattens the same mesh onto the ground for its shadow.
- `tools/sounds.mjs`: works out the sounds and songs into `art/sounds/`, with the
  synthesiser in `tools/sounds.html`. Run it with `node` after changing one there (it needs
  Chromium and ffmpeg), then `tools/bake.sh`.
- `tools/art.mjs`: copies the intro's pictures from `shared/funny-monkey/`.

Each animal is one smooth skin made by `skin.gd`, so there are no joins to see. It sits, stands or
perches as the real one does, and everything that moves is one of its 16 bones: head, neck, ears,
tail, legs and both arms, which go up on the hook. `MOVES` in `animal_facts.gd` says how each moves.
Animals of a kind share a drawing in other colours, and stay easy to tell apart. Look at them with
`test/zoo.tscn` (`only=fox,fennec turn=0.4` for a few, larger) and, in the game's own picture,
`test/animals.tscn`.

To add an animal: draw it in `animals.gd`, add it to `WHO` and `MOVES` in `animal_facts.gd` and to `THEMES` in
`game.gd`, add its lines to `letter-sounds/phrases.json`, and run `tools/bake.sh`.

`test/` has scripts that play the game with real key presses, with a save of their own.
The game never loads them, and they aren't in the app.

```
godot --path . res://test/rounds.tscn -- level=low        # every place, until every animal is safe
godot --path . res://test/controls.tscn -- theme=forest out=/tmp
godot --path . res://test/android.tscn -- log             # speech, with a stand-in for the Android app
godot --path . --windowed --resolution 2400x1080 res://test/touch.tscn -- phone=450 cut=90,0,0,0   # by touch alone
test/pack.sh first level=medium                           # a test on what's really in build/helicopter-rescue-3d.apk
APK=helicopter-rescue-3d-no-voice.apk test/pack.sh first level=medium
```

`touch` plays a whole round with fingers only. It checks the buttons' sizes, fingers that
slide off, rest or get in each other's way, the back gesture, and being put away in
mid-flight. Give it a screen as in "Phones and tablets". `look` takes the same options.

Also `sky` (everything that flies past, bumped and dodged), `voice` (with recordings; make
beeps to stand in for them with `clips.py`), `look` (pictures of a round), `levels` (frame
times), `first` (does anything freeze on a first run), `animals` (every animal
waiting, on the line and at the shelter, as played and close up), and `zoo`, `fleet` and
`place` (the animals, machines and places on show).
