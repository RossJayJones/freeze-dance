# Freeze dance

Musical statues. Pick a dancer and copy the moves; when the music stops, everybody
freezes. Or be the DJ and stop the music yourself, or do ten exercises with the dancer
counting. There's no score and no way to lose. For young children who can't read yet:
everything is spoken as well as shown.

It's made with Godot 4.7, in 3D, all in code, and never uses the internet. It began as a
web page. That version is in git history, in `freeze-dance/`.

![Dancing](screenshots/dance.png)

## Run it

```
cd ~/Work/freeze-dance/freeze-dance-godot
tools/bake.sh            # once, and after changing a shape, a sound or a tune
tools/voice.sh           # once, and after recording something
~/.local/opt/godot/Godot_v4.7.2-stable_linux.x86_64 --path .
```

It opens full screen. Add `--windowed --resolution 1280x720` for a window. That Godot
is the official download and isn't on the PATH.

Options go after `--`, for example `--path . -- level=low`:

| | |
| --- | --- |
| `level=full`, `medium` or `low` | picture quality |
| `sync=40` | dance 40 ms later, or with `-40` sooner, if the picture and the sound don't agree |
| `log` | write a line about speed every second |
| `phone=450 cut=90,0,0,0` | pretend to be a phone: see "Phones and tablets" |

## Controls

| | Remote or keyboard | Controller | Mouse or finger |
| --- | --- | --- | --- |
| Choose | Arrows | Stick or D-pad | Tap |
| Play; stop and start the music; "somebody wobbled" | OK, Enter | ✕, ○, △, Start | Tap anywhere |
| Back to the dancers; from there it quits | Back, Escape | □ | The arrow |

## How to play

First choose who dances: Biscuit the puppy, Stomper the dinosaur, Beep the robot or Pip
the penguin. Each has a tune. Down goes to the music: the party tunes, or your own.
Then choose what to play.

- **Freeze dance.** The dancer calls the moves, and after 5 to 12 seconds the music
  stops by itself: "Freeze like a flamingo!" It starts again after 5 or 6 seconds. If a
  grown-up saw somebody move, OK makes the dancer wobble and fall over as well. From
  the third round the music sometimes nearly stops, and doesn't. Seven stars.
- **I am the DJ.** The same, but OK stops the music and OK starts it.
- **Exercise.** Ten of them, from marching to a big breath, counted aloud on the beat,
  with a little rest after each.

At the end everybody bows, and the dancer goes to sleep. The game remembers the dancer
and the choice of music, and nothing else.

The eight dances, seven statues and ten exercises are listed at the top of
`scripts/moves.gd`.

### Our music

OK on "Our music" opens the device's own file picker. With a finger, the first tap chooses
it and a second one opens the picker, so that a child doesn't land in it by accident. Until
there are songs, the party tunes play. The songs chosen are copied into
the game's own folder, in place of any before, and never leave it. They play in turn,
starting with any one of them, and carry on after a freeze from where they stopped.
Nobody knows their tempo, so the dancer keeps to the tempo of its own tune.

- On a TV any kind of file it can play will do. Many TVs have no file picker, and then
  the choice isn't there.
- On a phone or a tablet the picker is always there, and needs no permission.
- On a computer it's mp3, ogg and wav.
- A song that won't play is left out.

## Music and the beat

The tunes are in [`music/`](music/README.md). `tunes.json` there gives the tempo, the
length in beats and good beats to start from, and `tools/bake.sh` takes them in. While a
dancer has no tune there, a plain one from `art/standin/` is used.
`bake.sh` says which it took.

The dancing has no clock of its own: `beat()` in `scripts/sound.gd` works out which beat is
coming out of the loudspeaker, from where the sound card has got to and how late it says
it is. After a freeze the tune starts again at the next good place, so all of it is
heard.

## Speech

A parent's own recordings say the lines. They come from
[`letter-sounds/`](../letter-sounds/README.md), where this game's belong in
`phrases.json` under the game `freeze-dance-godot`. After recording some:

```
python3 ../letter-sounds/prepare.py      # makes the clips
tools/voice.sh                           # puts them into baked/voice.res
```

- Every line is in `scripts/lines.gd`, as a whole sentence. A recording is found by its
  words, so they must match `phrases.json`. `tools/voice.sh` says if any don't.
- Silence at the start of a clip is cut off, so that "Freeze!" lands at once.
- The machine's voice says whatever isn't recorded. The TV's takes a moment to start, so
  the app has it say the dances, the statues and the counting into files beforehand.
- **An app with the recordings in it mustn't be published.** They're private and this
  repo is public: git ignores `baked/` and `build/`. To leave them out, use
  `tools/voice.sh none`, or `android-tv/build.sh no-voice` for the app.
- On Linux the machine's voice needs `speech-dispatcher` and a voice such as
  `espeak-ng`.

## Phones and tablets

The same app runs on them, in landscape either way up. `scripts/screen.gd` knows the shape
of the screen and which part is safe from the camera, rounded corners and edge swipes.

- Everything is laid out for 1920 x 1080. A wider screen shows more to the sides, and a
  squarer one more above and below. The dancers and menus stay in the middle.
- On a phone or a little tablet, under 112 mm high, the words are bigger, to be read from a
  metre or two away, and so are the buttons: at least 9 mm. The screen stays on.
- With a finger, the words speak of tapping. A key or a controller brings back OK.
- Everything happens as a finger goes down, so one that slides off, a second one or a
  resting palm leaves nothing stuck.
- Put away, the game stands still and goes quiet, and carries on from the same place
  (`scripts/away.gd`). It does the same when a call or another app takes the loudspeaker,
  and a tap goes on. The TV goes back to the dancers instead.
- A strong phone starts on the `full` picture, and others on `medium`. Either goes down a
  level while everybody stands still, if it's too slow. The TV never changes by itself.

To see one on a computer, give the dots to an inch, and the dots the camera takes from the
left, top, right and bottom:

```
godot --path . --windowed --resolution 2400x1080 -- phone=450 cut=90,0,0,0
```

Other shapes worth trying: `1280x720 phone=294`, `1280x800 phone=189` and `2048x1536 phone=264`.

## On the TV

```
android-tv/build.sh              # makes build/freeze-dance-3d.apk, a debug build
android-tv/build.sh no-voice     # build/freeze-dance-3d-no-voice.apk, without the recordings
```

The app is "Freeze dance" (`com.freezedance3d.tv`). It asks for no permissions.
Raise `version/code` in `export_presets.cfg` for each build that goes on the TV. The APK
has both 32-bit and 64-bit code.

The build needs, once:

- Godot 4.7.2's export templates in `~/.local/share/godot/export_templates/4.7.2.stable/`:
  `android_source.zip`, `android_debug.apk` and `version.txt` from the official
  `Godot_v4.7.2-stable_export_templates.tpz`.
- `platforms;android-36` and `build-tools;36.1.0` in the Android SDK. No NDK.
- The Java 17 and SDK paths in Godot's editor settings
  (`~/.config/godot/editor_settings-4.7.tres`, under `export/android/`).

`build.sh` builds from a copy in `build/stage/`, with Godot's Android project unpacked
afresh and the files from `android-tv/` put over it. The preset is marked not runnable
on purpose: otherwise Godot calls `adb` by itself, and stops its server.

`android-tv/art.tscn` draws the banner and the icons from the game.

### Install on the TV

Ask before touching the family TV: somebody may be using it.

1. On the TV: Settings → System → About, then press OK on **Android TV OS build** seven
   times to turn on developer options.
2. Settings → System → Developer options: turn on **USB debugging** (and **Wireless
   debugging** on newer Google TVs).
3. Find the TV's IP address (Settings → Network & Internet), then:

```
adb connect <tv-ip>:5555      # accept the prompt on the TV
adb install -r build/freeze-dance-3d.apk
```

The app shows up in the TV's Apps row as **Freeze dance**.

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
| Reflections in the floor | everybody | the dancer | none |
| Beams of light | 5 | 3 | none |
| Confetti | all | most | half |

```
C=com.freezedance3d.tv/com.godot.game.GodotAppLauncher
adb shell am start -n $C --es level low                       # also while it's running
adb shell am start -n $C --es level medium --es tweak shadow=0,cap=30
adb shell am start -n $C --es sync 40                         # only when it starts
adb logcat -s godot FD3D
```

`tweak` changes one part of a level: any name in `LEVELS` in `scripts/quality.gd`, or
`gpu=1` to time the graphics chip. The log has a line a second: frame rate, then
average, middle, 95th-percentile and longest frame in ms, how many took over 25 ms, draw
calls, triangles, and how late the sound is taken to be. The app always writes it, and
also says `late frame` for any that took over 150 ms, with the screen and the time.

### Lights

Nothing flashes, and it must stay that way. Lamps take seconds to swell and fade, beams
swing slowly, and the change to ice and back takes a fifth to a third of a second, never
more than once in 0.7 seconds.

## How it's made

No models, textures or sounds are downloaded for this folder; `music/` has its own
credits. The font, icons, sounds and Funny Monkey come from this repo.

- `scripts/start.gd`: the order things start in. `intro.gd` is the Funny Monkey.
- `scripts/game.gd`: the rules, the screens, the controls and the camera.
- `scripts/moves.gd`: every dance, statue and exercise, each a function that sets a pose
  for a moment in the music. `dancer.gd` turns the pose into bones: feet stay planted and
  knees follow, and ears, tails and scarves swing behind.
- `scripts/who.gd`: who the dancers are and where they bend.
- `scripts/dancers.gd`: the four dancers' shapes, in code, made with `form.gd`. Each is a
  single mesh with its outline in it, moved by 32 bones, so it's one draw call, one for
  its shadow and one for its reflection.
- `scripts/stage.gd`: the stage. `scenery.gd`, `props.gd` and `bits.gd` draw it, what stands
  on it and what flies about. A baked game never loads any of the drawing scripts.
- `scripts/store.gd`: hands out the shapes and sounds that `tools/bake.sh` saved in
  `baked/`, which git ignores. If the code has changed since, it makes them afresh.
- `scripts/hud.gd`, `pictures.gd`, `fx.gd`, `sound.gd`, `songs.gd`, `speech.gd`,
  `lines.gd`, `save.gd`, `quality.gd`.
- `shaders/`: there are no Godot lights. `toon` works out two flat steps of light, and
  `shade` flattens the same mesh onto the floor for its shadow. The reflection is the
  dancer upside down under a floor that's a little see-through.
- `tools/sounds.mjs`: works out the sounds and stand-in tunes into `art/`. Run it
  with `node` (it needs Chromium), then `tools/bake.sh`.
- `tools/art.mjs`: copies the intro's pictures from `shared/funny-monkey/`.

`test/` has scripts that play the game with real key presses, with a save of their own.
The game never loads them, and they aren't in the app.

```
godot --path . res://test/rounds.tscn -- level=low speed=5     # every mode with every dancer, to the end
godot --path . res://test/controls.tscn
```

`first` checks that nothing is got ready in the middle of a game, where a new shader stops
the picture for a second on the TV. Anything new that's drawn has to be in `warm()` in
`game.gd`. Run it with empty caches, as after an install:

```
XDG_DATA_HOME=$(mktemp -d) MESA_SHADER_CACHE_DISABLE=true godot --path . res://test/first.tscn
```

`touch` plays every mode with fingers only, with a second one, one that slides off, a resting
palm, the back gesture, being put away and a call. Give it a screen as in "Phones and
tablets". `look` takes the same options.

`timing`, `songs`, `tv` and `levels` go by real time, so don't give those `--fixed-fps`. `controls` clicks on a
16:9 screen.

`test/pack.sh look level=medium` runs a test on what's inside the APK, away from this folder,
where nothing missing can be found by accident.

Also `timing` (how close the dancing is to the beat, and how fast the music stops), `songs`
("Our music"), `tv` (with a stand-in for the Android app), `voice` (with recordings;
`clips.gd` makes beeps to stand in for them), `look` (pictures of every screen), `levels`
(frame times), and `zoo` (the dancers and their moves on show).
