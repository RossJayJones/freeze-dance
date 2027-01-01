# Road Builder

Drive a bulldozer to the house, and a real road is laid behind it. Then the family
drives home along it. Made with Godot 4.7, as a model on a workbench: earth with real
holes in it, resin water, sponge trees, and a chunky bulldozer. It replaces an
earlier version made as a web page, which is in git's history, in `road-builder/` (last
changed in commit b672f0f).

## Run it

```
cd ~/Work/freeze-dance/road-builder-godot
tools/bake.sh            # once, and after changing a shape, a sound or a picture
~/.local/opt/godot/Godot_v4.7.2-stable_linux.x86_64 --path .
```

It opens full screen. Add `--windowed --resolution 1280x720` for a window. That Godot
is the official download, and isn't on the PATH.

## Controls

| | Remote or keyboard | Controller | Mouse or finger |
| --- | --- | --- | --- |
| Drive, choose | Arrows | Stick or D-pad | Press on the side you want to go, and slide to turn |
| Keep driving | Hold the arrow | Hold it | Hold |
| Honk | OK, Enter, Space | ✕, ○, △, Start | Tap the bulldozer |
| Back; on the title it quits | Back, Escape | □ | The arrow, top left |

Once a controller has been used, a □ beside the back arrow shows how to go back.

With a finger, the latest one to go down counts, so a palm resting on the screen does no
harm. A phone's own Back, by gesture or button, works too. What's shown and said about
OK and arrows becomes "tap" as soon as a finger is used, and starts that way on a phone.

One press while it's still moving is remembered. After a fall, a held arrow does nothing
until it's let go, so one mistake never costs more than one hat.

## How to play

- **Little road** is 9 squares by 5, and **Big road** is 12 by 6. Every map is random, always
  has a way through, and is a little harder than the last, up to a limit. Boulders arrive on
  Little road's second map, sheep, rabbit holes, dragons and lions on its third, and gates on
  its fourth. Big road starts with some of them.
- Each builder has 5 hard hats, or 3 in Hard.
- Rocks, hedges and the edge of the map only bump you. Water and holes swallow the
  bulldozer, and a sleeping dragon or lion blows it back: each costs a hard hat. When the
  hats run out, it's "Great try!", and the next builder has a go at the same map, with all its
  power-ups and gems back. No power-up helps with a dragon or a lion: go round.
- Golden bubbles are power-ups, used by themselves when you drive at the right thing:
  the bridge crosses water, the hammer smashes a rock, dirt fills a hole, the key opens a
  gate, and a hat is one more try. The counter at the bottom right shows what you have, and
  unused ones carry on to the next road. Little road has two or three bubbles, and Big road three.
- Push a boulder onto open ground, or into water or a hole to fill it. A push that would
  block the way to the house is refused.
- Sheep wander about. Honk to shoo them, or bump into them. A boxed-in sheep leaps clear,
  so it can never leave you stuck.
- Rabbit holes come in pairs: drive into one and out of the other.
- **Easy** always has a way without power-ups. In **Hard** a river, rock wall, ditch or hedge
  runs right across the map, with a power-up for it, and later maps have two. A power-up
  spent in the wrong place comes back.
- Gems are kept for good: three on Little road, five on Big road, and two for reaching the
  house. Every tenth wins the next gift, put on straight away: red paint, crown, quack horn,
  rainbow road, blue paint, cowboy hat, moo horn, brick road, pink paint, party hat, trumpet,
  candy road, green paint, pirate hat, siren, purple paint and rainbow paint (170 gems).
- The **Garage** shows all the gifts, and moving onto one puts it on. Its last row, **Voice**,
  picks the machine's voice from the English ones on the TV, and each says hello.
- The three songs take turns, one for each new map, and make way while the game talks. The
  **Music** button turns them off.

The game speaks what to do on each map, what a new power-up is for, and the menus. What
happens while driving is a sound and a big word instead, so it doesn't talk all the time.

Gems, gifts, the voice, Easy or Hard and the music setting are in `road-builder.json` in
Godot's user folder. Anything broken in it is ignored, and it's written on a spare thread,
so a slow disk can't hold up the picture.

## Speech

A parent's own recordings say the lines. They're made with
[`letter-sounds/`](../letter-sounds/README.md), under the game name
`road-builder-godot` in its `phrases.json`. After recording something, run:

```
tools/voice.sh           # and "tools/voice.sh none" leaves them all out
```

It puts whatever is recorded into `baked/voice.res`, and writes every line there is to
`bake/lines.txt`, the most heard first. The lines themselves are in `scripts/lines.gd`.

- A line is found by its words, so the text in `phrases.json` must match.
- The start of a map is several recordings, one after another. If one is missing, the
  machine's voice says the whole line, so the two are never mixed.
- The last lines, from "Wow! So many gems!", only say how many gems there are. Without
  them that's left out, as it's on the screen too.
- On Linux the machine's voice needs `speech-dispatcher` and a voice such as `espeak-ng`.
  On the TV it's Android's own, through `android-tv/GodotApp.java`.

**An APK with the recordings in it mustn't be published.** They're private, and this repo
is public: git ignores `baked/` and `build/`. For an app without them, use
`android-tv/build.sh no-voice`.

## Phones and tablets

The same app runs on them, in landscape either way up. `scripts/screen.gd` knows the shape
of the screen and which part is safe from the camera, rounded corners and edge swipes.

- Everything is laid out for 1920 x 1080. A wider screen shows more to the sides, and a
  squarer one more above and below. Menus stay in the middle, and counters go to the corners.
- On a phone or a little tablet, under 112 mm high, buttons are bigger and further apart: at
  least 9 mm. The hats move beside the gems, clear of the map.
- Put away, the game pauses and goes quiet, and lets go of whatever was pressed.
- A strong phone starts on the `full` picture, and others on `medium`. Either goes down a
  level between maps if it's too slow. The TV never changes by itself.

To see one on a computer, give the dots to an inch, and the dots the camera takes from the
left, top, right and bottom:

```
godot --path . --windowed --resolution 2400x1080 -- phone=450 cut=90,0,0,0
```

Other shapes worth trying: `1280x720 phone=294`, `1280x800 phone=189` and `2048x1536 phone=264`.

## On the TV

```
android-tv/build.sh      # makes build/road-builder-3d.apk, a debug build
adb install -r build/road-builder-3d.apk
```

Ask before touching the family TV. [Freeze dance's README](../freeze-dance-godot/README.md#install-on-the-tv)
says how to turn on adb there. The app is "Road Builder" (`com.roadbuilder3d.tv`). Raise
`version/code` in `export_presets.cfg` for each build that goes on the TV. The APK has both
32-bit and 64-bit code. Godot packs only part of a file when `/tmp` is full, so `build.sh`
compares what's in the APK with what was baked, and stops if they differ.

The build needs, once:

- Godot 4.7.2's export templates in `~/.local/share/godot/export_templates/4.7.2.stable/`.
- `platforms;android-36` and `build-tools;36.1.0` in the Android SDK. No NDK.
- The Java 17 and SDK paths in Godot's editor settings (`export/android/`).

## For the Play Store

```
STORE_ID=<package id> STORE_CODE=2 STORE_VERSION=1.1 android-tv/build.sh store
```

This makes `build/road-builder-store.aab`, a release bundle without recordings, from the
second preset in `export_presets.cfg`. It targets API 36, which the store asks of phone apps.
Without settings it uses a stand-in id, `com.example.roadbuilder`, which the store refuses.

- To sign it, also set `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER`
  and `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`. Keep the key outside this repo, which is public,
  and back it up. Without them the bundle isn't signed.
- The id can never change after the first upload. It must not be the family TV's
  `com.roadbuilder3d.tv`: the two are separate apps, each with its own progress.
- Raise `STORE_CODE` for every upload.
- The app asks for no permissions, not even the internet.

The draft of the store's words is in [`store/listing.md`](store/listing.md).

## How the Android build works

`build.sh` unpacks Godot's Android project into `android/` afresh each time and puts the
files from `android-tv/` over it. Don't edit `android/` itself. The preset is marked not
runnable on purpose: otherwise Godot runs `adb` by itself, and stops its server.

The icon and banner are photographs of the game's own models:
`godot --path . res://android-tv/art.tscn`. The TV cuts icons to a circle, so the
bulldozer stands inside one.

The Play Store's icon, feature graphic and TV banner, in `store/`, are made the same way:
`godot --path . --windowed --resolution 1920x1080 res://store/art.tscn`. The screenshots come
from `test/store.tscn`.

## How much the picture costs

Three levels, in `scripts/quality.gd`: `full` on a computer, `medium` on the TV, and
`low`. They set how sharp the 3D is, the edge smoothing, the bulldozer's crisp shadow,
the tufts of grass and the confetti.

```
godot --path . -- level=low log                       # on a computer
adb shell am start -n com.roadbuilder3d.tv/com.godot.game.GodotApp --es level low
adb logcat -s godot | grep RB3D                       # a line a second: frames, draws, triangles
```

A frame over 150 ms gets a line of its own, `RB3D freeze`, with where the time went, the
scene and the time since the start. Starting the app again with another level changes it while it runs. `tweak=shadow=0,cap=30`
changes one thing at a time. `play=1h4` goes straight to a map (big road, Hard, level 4),
and `seed=anything` makes the same maps each time.

What keeps it cheap: one lamp worked out in the shaders, soft shadows drawn once onto a
sheet, no textures but one of grain, and everything that repeats drawn in one go. Shapes,
pictures and sounds are worked out ahead by `tools/bake.sh`, and everything is drawn once
behind the intro, so nothing stops the picture later.

## What's where

- `scripts/board.gd`: the rules and the making of maps.
- `scripts/game.gd`: everything that happens. `lines.gd` and `looks.gd`: words and gifts.
- `scripts/kit.gd`, `models.gd`, `land.gd`: the shapes. `stage.gd` sets out a map and draws it.
- `scripts/dozer.gd`, `folk.gd`, `fx.gd`: what moves. `hud.gd`: words and buttons.
- `music/`: the three songs, and how they're made. `tools/sounds.mjs` makes the effects.
- `tools/pics.sh` photographs the models for the buttons, and `tools/art.mjs` copies the
  Funny Monkey from [`shared/funny-monkey/`](../shared/funny-monkey/).

## Tests

```
node test/rules.mjs 1000                              # maps and rules, against test/reference.mjs, written apart
godot --path . res://test/rounds.tscn -- speed=4      # every size and mode, level after level, with real keys
```

`controls` tries the remote, a controller, a mouse and a finger, every obstacle, and Back
from everywhere. `android` plays with a stand-in for the TV's app, and `voice` with made-up
recordings from `test/clips.py`. `maps` sets out hundreds of maps to see that everything
fits, `levels` times a frame at each level, `look` takes pictures of every screen, and
`zoo` shows the models. All run as `res://test/<name>.tscn`, and none touches the real save
file.

`touch` is for phones: the size and place of every button, sliding, two fingers, a resting
palm, the back gesture, and being interrupted. Give it a screen as in "Phones and tablets".
`controls` and `look` take the same options.

`first` goes through everything there is, and fails if a shader is compiled, or a thing is
drawn in a new way, after the start-up: on the TV either stops the picture. Add new things to
`warm()` in `game.gd` or `hud.gd` if it does. Give it empty caches:

```
XDG_DATA_HOME=$(mktemp -d) MESA_SHADER_CACHE_DISABLE=true godot --path . res://test/first.tscn -- level=medium
```

`test/pack.sh road level=medium` runs a test on what's inside the APK, away from this folder.
`road` plays one road and photographs every screen. Some faults only show there, such as a
missing font.
