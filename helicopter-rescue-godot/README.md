# Helicopter Rescue 3D

Fly a rescue helicopter over a forest, a snowy winter, a desert and, in December, a
Christmas village. Animals wave and call for help. Fly over one, press OK to let the
line down, and carry it to the shelter. Five animals make a party, and then the next
place comes round. There's no score, no timer and no way to lose. For young children
who can't read yet: everything is spoken as well as shown.

It's the web game in [`helicopter-rescue/`](../helicopter-rescue/) made again in 3D with
Godot 4.7. The rules, the numbers behind the flying and the spoken words are the same.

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
| Fly, choose | Arrows | Stick or D-pad | Press or drag where to go |
| Play; let the line down | OK, Enter | ✕, ○, △, Start | Tap the button; tap the helicopter, or an animal below it |
| Back; on the title it quits | Back, Escape | □ | The arrow |

## How a round goes

- One or two animals need help at a time, five in a round. Each says so when it
  arrives, and calls again every ten seconds or so.
- When the helicopter is near enough, the animal gets an arrow and a glow. Near enough
  is generous: 2.8 m each way, where an animal is about 2 m tall. OK then slides the
  helicopter right over it and lets the line down.
- OK anywhere else lets the line down and up again, and the game says which way the
  nearest animal is. An arrow by the helicopter shows it too.
- A carried animal swings on the line. At the shelter it's lowered by itself, hops off
  to join the others, and sends a heart up to the row at the top.
- After the first rescue of a round, things fly past: a thunder cloud, an eagle, geese,
  a snow cloud, a snowflake flurry, a dust devil, a buzzard, a tumbleweed, runaway
  presents, and Santa. A "!" shows where one will come from two seconds before. A bump
  spins the helicopter round for a second, and that's all: a carried animal holds on.
  If Santa is bumped he drops a present.
- After 15 seconds without flying there's a spoken hint, three at most until somebody
  presses something.
- At the party the friends dance, then go into the shelter, and the next place appears.
- The order is forest, winter, desert. In December Christmas comes first.
- Music can be turned off on the title. That's all the game saves.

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

- Every line is in `scripts/lines.gd`. A recording is found by its words, so they must
  match `phrases.json`. `tools/voice.sh` says if any don't.
- **An app with the recordings in it mustn't be published.** They're private and this
  repo is public: git ignores `baked/` and `build/`. To leave them out, use
  `tools/voice.sh none`, or `android-tv/build.sh no-voice` for the app.
- On Linux the machine's voice needs `speech-dispatcher` and a voice such as
  `espeak-ng`. On the TV it's Android's own.

## On the TV

```
android-tv/build.sh      # makes build/helicopter-rescue-3d.apk, a debug build
adb install -r build/helicopter-rescue-3d.apk
```

Ask before touching the family TV. The app is "Helicopter Rescue 3D"
(`com.helicopterrescue3d.tv`), so it sits beside the web version (`com.helicopterrescue.tv`).
Raise `version/code` in `export_presets.cfg` for each build that goes on the TV. The APK
has both 32-bit and 64-bit code.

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

`android-tv/art.tscn` draws the banner and the icons from the game.

### Starting up

The Funny Monkey's picture shows at once. The game builds everything and draws it once
behind that picture, then the intro plays. Add new effects, materials and sounds to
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
  counted in the web version's pixels, 50 to a metre. The camera sees exactly the web
  version's stage at the depth of the game, so sliding it sideways shows the depth
  without moving anything the player aims at. It comes closer only while the helicopter
  is held still, and at the party.
- `scripts/animals.gd`, `machines.gd`, `scenery.gd`: every shape, in code, made with
  `kit.gd`. `actor.gd` draws one: a single mesh with its outline in it, moved by up to 16
  bones, so it's one draw call and one more for its shadow.
- `scripts/creature.gd`, `helicopter.gd`, `hazard.gd`, `place.gd`: how those move.
- `scripts/store.gd`: hands out the shapes and sounds that `tools/bake.sh` saved in
  `baked/`, which git ignores. If the code has changed since, it makes them afresh.
- `scripts/hud.gd`, `pictures.gd`, `fx.gd`, `sound.gd`, `speech.gd`, `lines.gd`,
  `save.gd`, `quality.gd`.
- `shaders/`: there are no Godot lights. `toon` works out two flat steps of light, and
  `shade` flattens the same mesh onto the ground for its shadow.
- `tools/sounds.mjs`: records the web version's sounds and songs into `art/sounds/`. Run
  it with `node` (it needs Chromium), then `tools/bake.sh`.
- `tools/art.mjs`: copies the intro's pictures from `shared/funny-monkey/`.

To add an animal: draw it in `animals.gd`, add it to `WHO` there and to `THEMES` in
`game.gd`, add its lines to `letter-sounds/phrases.json`, and run `tools/bake.sh`.

`test/` has scripts that play the game with real key presses, with a save of their own.
The game never loads them, and they aren't in the app.

```
godot --path . res://test/rounds.tscn -- level=low        # every place, until every animal is safe
godot --path . res://test/controls.tscn -- theme=forest out=/tmp
```

Also `sky` (everything that flies past, bumped and dodged), `voice` (with recordings; make
beeps to stand in for them with `clips.py`), `look` (pictures of a round), `levels` (frame
times), and `zoo`, `fleet` and `place` (the animals, machines and places on show).
