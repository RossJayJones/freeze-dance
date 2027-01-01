# Counting golf

A counting game made with Godot 4.7, in blocks. Hit a golf ball across a course of
squares, counting the squares to the flag to choose each shot. Four animal golfers
walk the course and swing the clubs, and a mole in a golf cap says what to do. It
replaces an earlier version made as a web page, which is in git's history, in `golf/`,
up to commit 4592fdc (it was last changed in 33baf76).

## Run it

```
cd ~/Work/freeze-dance/golf-godot
tools/bake.sh            # once, and after changing a shape, a sound or levels.md
~/.local/opt/godot/Godot_v4.7.2-stable_linux.x86_64 --path .
```

It opens full screen. Add `--windowed --resolution 1280x720` for a window. That Godot
is the official download, and isn't on the PATH.

## Controls

| | Remote or keyboard | Controller | Mouse |
| --- | --- | --- | --- |
| Choose, aim, count | Arrows | Stick or D-pad | Tap it |
| OK, hit | OK, Enter, Space | ✕, ○, Start | Tap it again |
| Look at the whole hole, while aiming | Hold OK, or L | △, or hold ✕ or ○ | The eye |
| Back; on the title it quits | Back, Escape | □ | The arrow, top left |
| Hear it again | | | The mole or his bubble |

With a finger there are buttons for everything: see [Phones and tablets](#phones-and-tablets).

## How to play

- Pick **1 player** or **2 players** (or **Carry on**), a golfer each, and a course.
  A round is 3 holes.
- The hole pops up block by block, and the camera flies to the flag and back. OK
  skips that.
- A shot has three steps, and Back goes back through them:
  1. **Aim** up, down, left or right.
  2. **Pick a club**: Putter 1–3 (rolls), Iron 3–6 and Driver 6–10 (both fly). It
     starts on the Iron. In sand, it's always the Sand wedge, 1–3 (flies), and this
     step is skipped.
  3. **Count the squares.** The arrow along the aim adds a square, and the opposite one
     takes one away. When aiming sideways, up and down work too. OK hits.
- Each square is counted aloud as the ball crosses it, and keeps its number.
- The ball has to stop on the hole. A flying ball goes over water, trees and sand, and
  only its landing matters. On a tree, it drops back to the square before. A putt stops
  before a tree or the edge, and on reaching sand.
- In water, a frog brings the ball back, and the next time a duck. The shot counts.
- After a hole done in 2 to 4 shots, the game adds them up: "4 and 2 makes 6!"
- After 10 shots the mole helps the ball in, so a hole never drags on.
- Two players take turns, skipping anyone whose ball is in. A tie gives two trophies.
- Shots are shown as little balls, never as bare numbers, and there's praise either way.
- With one player, finishing within par (the dashed places at the top left) wins a gold
  star. With two, the fewer shots wins the star, and at the end the trophy. The other
  player gets a medal.
- After 20 seconds without a press, the mole repeats what to do, twice at most.

Trees sink into the grass when they'd hide a ball, a golfer or a square being counted.
The trail still never says that a tree or sand is in the way: that's left as a surprise.

The golfers, the course and a round in progress are saved in `counting-golf.json` in
Godot's user folder. Anything broken in it is ignored.

## Phones and tablets

The same app plays on a phone or a tablet, lying on its side, either way up. The picture
fills the screen whatever its shape, and goes right under the camera. `scripts/screen.gd`
works out which part is safe for words and buttons: clear of the camera, 4 mm from the
sides, where a swipe means Back, and 2.5 mm from the top and bottom.

Sizes in the code are for a 1600×900 stage. A wider screen shows more to the sides, and a
squarer one more above and below. The menus and score sheets stay in the middle. In the
hand, the buttons of a turn are in a column on the right, and the camera moves so that
every square from the ball to the flag, or to the end of the trail, is clear of them and of
the score. On a screen less than 112 mm high the buttons are at least 9 mm. Two that do
different things are at least 3 mm apart, and nothing to press or count is within 4.5 mm of
the red one, as a hit can't be undone: see `gap()` in `screen.gd`.

| With a finger | |
| --- | --- |
| Aim | Tap anywhere that way from the ball, or swipe that way. The green button goes on, and so does a second tap the same way |
| Pick a club | All three are on show: tap one |
| Count | Tap a square, or slide along them. A tap above or below the row counts to the square level with it. **+** and **−** change it by one |
| Hit | Only the red button |
| See the whole hole | The eye, and a tap anywhere to come back |
| Hear it again | The mole, his bubble, or the ball |
| Back | The arrow at the top left, or the phone's own back gesture |

- A button works when the finger is lifted, so sliding off it is a way out.
- The latest finger counts. A resting palm does nothing, a second finger calls off the first
  one's press, and a thumb on the very edge is ignored.
- A near miss beside the red button, **+** or **−** does nothing.
- For half a second after the screen changes, taps are ignored, so an eager second tap
  can't press what has just appeared.
- On a phone, or once a finger is used, the words speak of tapping. Their lines are at the
  end of `bake/lines.txt`. A remote or a controller brings the others back.
- Put away, the game pauses, goes quiet and lets go of everything. Come back, and it carries
  on, even in the middle of a shot.
- With no internet it starts just the same: the courses are only fetched once the title shows.
- A strong phone or tablet (64-bit, OpenGL ES 3.2, more than 5 GB) starts on full, and any
  other on medium. After several slow seconds it goes down a level before the next hole. The
  TV never does.

To see it on a computer, give the screen's dots to an inch, and the dots the camera takes on
the left, top, right and bottom:

```
godot --path . --windowed --resolution 2400x1080 -- phone=450 cut=90,0,0,0
```

Other shapes: `1280x720 phone=294`, `1280x800 phone=189`, `2048x1536 phone=264`. A window
can't be bigger than the computer's own screen.

For somebody's own phone, use `android-tv/build.sh no-voice`, which makes
`build/counting-golf-3d-no-voice.apk`.

## Courses

The courses are in `levels.md`, a plain text file that anyone can edit, even on a phone on
github.com. **Edits on the `main` branch reach the TV by themselves**: while the title
shows, the game fetches the file from GitHub, for 4 seconds at most, and keeps the last
good copy. If it can't, it uses that copy, or the one inside the app. If the file moves,
change `LIVE` in `scripts/game.gd`.

```
## Course: Daisy Meadow

Hole: Hello hole
Par: 2
^..........^
............
..S.....H...
............
^....::....^
```

- `## Course:` starts a course. Its first 3 holes are a round. Order the courses from
  gentle to tricky.
- `Hole:` and a name, then `Par:`, then the map, one line per row: `.` grass, `S` tee,
  `H` hole, `^` tree, `:` sand, `~` water. Short rows are filled with grass. At most 30
  across and 20 down.
- The game checks each hole by trying every shot. One that can't be finished is left out,
  and a par below the fewest possible shots is raised. It also warns if the tee is more
  than 10 squares across or down from the hole, since counts should stay at 10 or below.
  Problems are printed in the log.

After changing `levels.md` here, run `tools/bake.sh`. Holes that weren't baked still
work: they're made on a spare thread while the menus show. Start with
`-- levels=local` to leave GitHub alone.

## Speech

A parent's own recordings say the lines. They're made with
[`letter-sounds/`](../letter-sounds/README.md), under the game name `golf-godot` in its
`phrases.json`. After recording something, run:

```
tools/voice.sh           # and "tools/voice.sh none" leaves them all out
```

It puts whatever is recorded into `baked/voice.res`, and lists what's still missing. The
lines to record are in `bake/lines.txt`, most heard first. Longer ones are joined up from
them: "Fox's turn! Point the arrow. Then press OK." is two recordings, and "4 and 2 makes
6!" is five. If a part is missing, the machine's voice says the whole line, so the two
are never mixed in one.

- Lines are looked up by their words, so the text in `phrases.json` must match.
- Keep the numbers short, under 0.4 s: the ball crosses a square about every half second.
- After changing what the game says, change `bake/lines.txt` too. The tests complain if
  something said isn't covered.
- A sum over 20 isn't in the list, because it's rare: the machine says it.
- A new course's name needs a recording of its own. Until then the machine says it.
- On Linux the machine's voice needs `speech-dispatcher` and a voice such as `espeak-ng`.
  On the TV it's Android's own, through `android-tv/GodotApp.java`.

**An APK with the recordings in it mustn't be published.** They're private, and this repo
is public: git ignores `baked/`, `build/` and every `.wav`. For an app without them, use
`android-tv/build.sh no-voice`.

## On the TV

```
android-tv/build.sh      # makes build/counting-golf-3d.apk, a debug build
adb install -r build/counting-golf-3d.apk
```

Ask before touching the family TV. The app is "Counting golf" (`com.countinggolf3d.tv`:
the old web version was `com.countinggolf.tv`). Raise `version/code` in
`export_presets.cfg` for each build that goes on the TV. The APK has both 32-bit and
64-bit code.

The build needs, once:

- Godot 4.7.2's export templates in `~/.local/share/godot/export_templates/4.7.2.stable/`.
- `platforms;android-36` and `build-tools;36.1.0` in the Android SDK. No NDK.
- The Java 17 and SDK paths in Godot's editor settings (`export/android/`).

`build.sh` unpacks Godot's Android project into `android/` afresh each time and puts the
files from `android-tv/` over it. Don't edit `android/` itself. The preset is marked not
runnable on purpose: otherwise Godot runs `adb` by itself, and stops its server.

[The freeze dance README](../freeze-dance-godot/README.md#install-on-the-tv) says how to turn on
developer options and adb on the TV.

The first start after an install is the slow one, while the TV compiles the shaders. The
Funny Monkey shows meanwhile, with three hopping dots. The game draws one of everything
behind that picture. Add new effects and materials to `warm()` in `game.gd`, or their
first use will freeze the picture. New sizes of writing and new letters go in `LETTERS` in
`hud.gd`: the tests complain about any that are missing.

`test/first.tscn` checks this. Run it with empty caches, as after an install. It fails if a
shader is compiled after the intro, or if anything is drawn in a way that nothing was
during the start-up, which makes the graphics driver stop to rebuild a shader:

```
XDG_DATA_HOME=$(mktemp -d) MESA_SHADER_CACHE_DISABLE=true godot --path . res://test/first.tscn -- level=medium
```

`test/net.tscn` checks that no server, however badly it behaves, can hold up the picture.

`test/pack.sh first` runs a test on what's really in the APK, away from this folder, which
finds anything the export left out. `APK=counting-golf-3d-no-voice.apk` before it tries the
other one. Use it after changing what the game loads.

The save file is written on a spare thread (`save.gd`), because the TV's storage can be slow.

### Picture quality

The TV starts on medium, a computer on full, and a phone or a tablet on one or the other. Words and buttons are always sharp.

| | full | medium | low |
| --- | --- | --- | --- |
| 3D picture | 1920×1080, smoothed edges | 1280×720 | 960×540 |
| Golfers' shadows | their own shape | their own shape | soft blobs |
| Clouds, flowers, tufts | yes | yes | no |

```
C=com.countinggolf3d.tv/com.godot.game.GodotAppLauncher
adb shell am start -n $C --es level low                       # also while it's running
adb shell am start -n $C --es level medium --es tweak shape=0,msaa=2
adb logcat -s godot GOLF3D
```

`tweak` changes one part of a level: any name in `LEVELS` in `scripts/quality.gd`, or
`gpu=1` to time the graphics chip. On a computer: `-- level=low tweak=trim=1 log`.

The log has a line a second: frame rate, then average, middle, 95th-percentile and
longest frame in ms, how many took over 25 ms, draw calls and triangles. A frame over
150 ms also gets a line of its own, starting `GOLF3D freeze`. It says whether a press, the
scripts, drawing, or the rest of the TV took the time, and what was going on.

## How it's made

No models, textures or sound files are downloaded. The fonts and the Funny Monkey come
from this repo. One square of the course is 1 unit, and square (x, y) of a map has its
middle at (x, 0, y).

- `scripts/start.gd`: the order things start in. `intro.gd` is the Funny Monkey.
- `scripts/game.gd`: the screens, a turn, the shot, the camera and the controls.
- `scripts/levels.gd`: the rules of a shot, and reading `levels.md`.
- `scripts/vox.gd`: a grid of voxels, turned into one mesh. Hidden faces are left out,
  equal ones joined, and corners shaded.
- `scripts/animals.gd`: the golfers, mole, frog and duck. Each is a few big plain blocks in
  two to four flat colours, known by its outline and one or two features. Keep them that
  simple: no mouths, no whites to the eyes, no rounding in small steps. `rig.gd` moves a
  golfer: each is one mesh, whose parts are moved in the shader.
- `scripts/things.gd`: trees, flag, clubs, prizes. `course.gd`: one hole, its trees and
  its shadows, which are worked out once into a small picture.
- `scripts/marks.gd`: the trail, numbers and soft shadows. `fx.gd`: every flying cube.
- `scripts/hud.gd`: everything flat, on a 1600×900 stage. `screen.gd`: the screen's shape,
  and what's safe.
- `scripts/sound.gd`, `speech.gd`, `save.gd`, `quality.gd`, `pictures.gd`.
- `scripts/store.gd`: hands out what `tools/bake.sh` saved in `baked/`, which git ignores.
  If the code has changed since, it makes everything afresh, and starts slowly.
- There are no lights: the shaders work out the daylight from each face's direction. The
  sun's direction is in both `shaders/day.gdshaderinc` and `course.gd`.

After changing how something looks, some pictures need taking again:

- `tools/pics.sh`: the faces, balls, clubs, star and club cards (`art/pics`).
- `tools/badge.sh`: the TV's banner and icons, from scenes of their own in `bake/badge.gd`.
- `node tools/icons.mjs`: the flat icons and the ground numbers (`art/flat`).
- `node tools/art.mjs`: the intro's pictures, from `shared/funny-monkey/`.

## Tests

`test/` plays the game with real key presses, with a save file of its own. The game never
loads it, and it isn't in the APK.

```
node test/rules.mjs                                            # is every shot's result right?
godot --path . res://test/play.tscn -- out=/tmp level=low fast=2    # every hole, to the end
```

`rules.mjs` tries every shot from every square, and compares the results with a second copy
of the rules, in `reference.mjs`. That one came from the web version, and was written apart
from the game's own. If you change a rule, change both.

`touch` plays with fingers only: a whole round, every button's size and the gaps between them, whether every square to
count is in view on every hole, fingers that slide off, rest or get in each other's way, the
back gesture, and being put away in the middle of a shot. It needs a phone's shape:

```
godot --path . --windowed --resolution 2400x1080 res://test/touch.tscn -- phone=450 cut=90,0,0,0
```

Also `events` (everything that can happen to a ball), `hands` (controller, mouse, a finger on a
computer, Look, Back, reminders), `odd` (damaged saves, new courses), `voice` (recordings, with beeps
for a voice), `look` and `shots` (pictures of the screens), `levels` (frame times), `first`
(does anything freeze on a first run), and `zoo` and `hole` (golfers and holes by
themselves).
