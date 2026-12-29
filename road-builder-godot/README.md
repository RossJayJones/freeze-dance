# Road Builder

Drive a bulldozer to the house, and a real road is laid behind it. Then the family
drives home along it. Made with Godot 4.7, as a model on a workbench: earth with real
holes in it, resin water, sponge trees, and a chunky bulldozer. It has the same rules,
maps, words and tunes as the web version in [`road-builder/`](../road-builder/).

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
| Drive, choose | Arrows | Stick or D-pad | Press on the side you want to go |
| Keep driving | Hold the arrow | Hold it | Hold |
| Honk | OK, Enter, Space | ✕, ○, △, Start | Tap the bulldozer |
| Back; on the title it quits | Back, Escape | □ | The arrow, top left |

One press while it's still moving is remembered. After a fall, a held arrow does nothing
until it's let go, so one mistake never costs more than one hat.

## How to play

- **Little road** is 9 squares by 5 and has 5 hard hats. **Big road** is 12 by 6. Each new
  road is a little harder than the last, up to a limit.
- Rocks, hedges and the edge of the map only bump you. Water and holes swallow the
  bulldozer, and a sleeping dragon or lion blows it back: each costs a hard hat. When the
  hats run out, the next builder has a go at the same map.
- Golden bubbles are power-ups, used by themselves when you drive at the right thing:
  the bridge crosses water, the hammer smashes a rock, dirt fills a hole, the key opens a
  gate, and a hat is one more try. Unused ones carry on to the next road.
- Push a boulder onto open ground, or into water or a hole to fill it. A push that would
  block the way to the house is refused.
- Sheep wander about. Honk to shoo them, or bump into them. A boxed-in sheep leaps clear,
  so it can never leave you stuck.
- Rabbit holes come in pairs: drive into one and out of the other.
- **Easy** always has a way without power-ups. In **Hard** there are walls right across the
  map, 3 hats, and a power-up for each wall. One spent in the wrong place comes back.
- Gems are kept for good: those on the map, and two for reaching the house. Every tenth
  wins the next gift for the **Garage**: paints, hats, horns and roads.

Gems, gifts, the voice, Easy or Hard and the music setting are in `road-builder.json` in
Godot's user folder. Anything broken in it is ignored.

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

## On the TV

```
android-tv/build.sh      # makes build/road-builder-3d.apk, a debug build
adb install -r build/road-builder-3d.apk
```

Ask before touching the family TV. The app is "Road Builder 3D" (`com.roadbuilder3d.tv`),
beside the web version's `com.roadbuilder.tv`. To drop the "3D", change `package/name` in
`export_presets.cfg`. Raise `version/code` there for each build that goes
on the TV. The APK has both 32-bit and 64-bit code.

The build needs, once:

- Godot 4.7.2's export templates in `~/.local/share/godot/export_templates/4.7.2.stable/`.
- `platforms;android-36` and `build-tools;36.1.0` in the Android SDK. No NDK.
- The Java 17 and SDK paths in Godot's editor settings (`export/android/`).

`build.sh` unpacks Godot's Android project into `android/` afresh each time and puts the
files from `android-tv/` over it. Don't edit `android/` itself. The preset is marked not
runnable on purpose: otherwise Godot runs `adb` by itself, and stops its server.

The icon and banner are photographs of the game's own models:
`godot --path . res://android-tv/art.tscn`. The TV cuts icons to a circle, so the
bulldozer stands inside one.

## How much the picture costs

Three levels, in `scripts/quality.gd`: `full` on a computer, `medium` on the TV, and
`low`. They set how sharp the 3D is, the edge smoothing, the bulldozer's crisp shadow,
the tufts of grass and the confetti.

```
godot --path . -- level=low log                       # on a computer
adb shell am start -n com.roadbuilder3d.tv/com.godot.game.GodotApp --es level low
adb logcat -s godot | grep RB3D                       # a line a second: frames, draws, triangles
```

Starting it again with another level changes it while it runs. `tweak=shadow=0,cap=30`
changes one thing at a time. `play=1h4` goes straight to a map (big road, Hard, level 4),
and `seed=anything` makes the same maps each time.

What keeps it cheap: one lamp worked out in the shaders, soft shadows drawn once onto a
sheet, no textures but one of grain, and everything that repeats drawn in one go. Shapes,
pictures and sounds are worked out ahead by `tools/bake.sh`, and everything is drawn once
behind the intro, so nothing stops the picture later.

## What's where

- `scripts/board.gd`: the rules and the making of maps, the same as the web version's.
- `scripts/game.gd`: everything that happens. `lines.gd` and `looks.gd`: words and gifts.
- `scripts/kit.gd`, `models.gd`, `land.gd`: the shapes. `stage.gd` sets out a map and draws it.
- `scripts/dozer.gd`, `folk.gd`, `fx.gd`: what moves. `hud.gd`: words and buttons.
- `music/`: the three songs, and how they're made. `tools/sounds.mjs` makes the effects.
- `tools/pics.sh` photographs the models for the buttons, and `tools/art.mjs` copies the
  Funny Monkey from [`shared/funny-monkey/`](../shared/funny-monkey/).

## Tests

```
node test/rules.mjs 1000                              # maps and rules, against the web version's own code
godot --path . res://test/rounds.tscn -- speed=4      # every size and mode, level after level, with real keys
```

`controls` tries the remote, a controller, a mouse and a finger, every obstacle, and Back
from everywhere. `android` plays with a stand-in for the TV's app, and `voice` with made-up
recordings from `test/clips.py`. `maps` sets out hundreds of maps to see that everything
fits, `first` lists frames that take too long, `levels` times a frame at each level, `look`
takes pictures of every screen, and `zoo` shows the models. All run as
`res://test/<name>.tscn`, and none touches the real save file.
