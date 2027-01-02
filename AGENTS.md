# AGENTS.md

This repo holds party games for young children, played on a Google TV with
the remote or a game controller. Each game is a Godot 4.7 project, built into a
small Android TV app. They also run on a computer.

## Layout

Each game has its own top-level folder:

```
<game>-godot/
  README.md            how to play, run, build and change this game
  scripts/  shaders/   the game; start.gd runs first, game.gd has the rules
  art/  fonts/         original drawings, and fonts with their licences
  bake/  tools/        make the baked files, sounds and pictures ahead of time
  android-tv/          build.sh, the Android side (GodotApp.java), icon and banner
  test/                scripts that play the game with real key presses
  baked/ build/ android/   made by the tools, ignored by git
```

- `freeze-dance-godot/`: musical statues with its own music, the family's own
  songs, and an exercise mode.
- `road-builder-godot/`: drive a bulldozer to a house, laying road round rocks,
  water and holes.
- `helicopter-rescue-godot/`: fly a helicopter, lift animals who need help on a
  rescue line, and carry them to a shelter.
- `golf-godot/`: counting golf. Count the squares to the flag and pick a club.
- `monster-truck-godot/`: spell words by driving a monster truck to the letters, or read a
  sentence and do what it says.
- `pirate-treasure-godot/`: a reading game. Sail to the island each clue
  describes, collecting treasure on the way to the X.
- `emergency-dispatch-godot/`: answer the phone, pick who can help, and hold OK to clear the
  traffic with the siren. In flat 2D, unlike the others. Only its first stage is built.
- `letter-sounds/`: records a parent's voice for all the games. See "Privacy".
- `shared/funny-monkey/`: the drawings of the splash and intro every game opens with.

Golf's courses are in `golf-godot/levels.md` and Pirate Treasure's voyages in
`pirate-treasure-godot/levels.md`. **The games read both live from this repo's
`main` branch**, so a push there reaches the TV at the next start. If one of these
files moves, change `LIVE` in that game's `scripts/game.gd`.

## Who plays

The players are small children, most of whom can't read yet, and a parent often
holds the remote.

- Every instruction is spoken as well as shown. There are two exceptions, where reading is
  the game: Pirate Treasure's clues are never read out, and the sentences in Monster
  truck's stunt jobs only once they've been done.
- Text on screen is short and large.
- There's no failure state, scoring against the child, or time pressure. Praise
  freely.
- Content is gentle: no scary themes, ads, links out, or chat. Nothing flashes.

## How the games work

**Controls.** Every screen must work with the arrows, OK and Back alone, and the
focused thing must be obvious. The family also plays with a controller: the stick and
D-pad are the arrows, ✕ and Start are OK, and □ is Back. Other buttons may do
extras, but nothing may need them. Mouse and touch work too, but are never required.
`GodotApp.java` makes odd remotes send plain keys, and drops the repeats of a held OK
or Back.

**Back** goes up one screen, and on the title it quits. It arrives as a key, or as
`NOTIFICATION_WM_GO_BACK_REQUEST`, so handle both.

**Start-up.** `start.gd` shows the Funny Monkey's picture, builds the game, draws
everything once behind it in `warm()`, and only then plays the intro. On the TV,
Android shows the same picture on top until the game calls `app.ready()`. OK or Back
skips the intro.

**Baked files.** Shapes, sounds and flat pictures are made in code or from `art/`.
`tools/bake.sh` works them out ahead of time into `baked/`, and `store.gd` hands them
out. Run it after changing anything they're made from. Without it the game still runs
from its folder, but starts slowly. The APK has no `art/` or `tools/`, so there
everything must be baked: "not baked:" in the log is a bug. Don't `preload` a drawing
script from the game, because the TV would have to compile it: use `Store`. If you add
a drawing script, add it to the list in `store.gd` that tells when a bake is out of date.

**Speech.** Everything spoken goes through `speech.gd`.

- A line is looked up by its words. If all of it is recorded, the recordings play.
  Otherwise the machine's voice says the whole line. Never mix two voices in one line,
  except for a letter's own sound.
- Changing a line's words loses its recording. The lines to record are in
  `letter-sounds/phrases.json`, under the game's folder name, and must match.
- With no recording and no machine voice, the game carries on without long waits.
- On the TV, call `app.say(text)` rather than Godot's own speech, which fetches the slow
  list of voices before every line. `say()` returns nothing, so never write
  `return app.say(text)`: that's a script error, and the game thinks nobody is speaking.

**Picture quality.** `quality.gd` has three levels: `full` on a computer, `medium` on
the TV, and `low`. The 3D is drawn smaller and stretched, while words and buttons stay
sharp. On a computer use `-- level=low log`. On the TV use launch extras, which also
work while the game runs:

```
C=<package id>/com.godot.game.GodotAppLauncher
adb shell am start -n $C --es level medium --es tweak shadow=0
adb logcat -s godot <tag>
```

`tweak` changes one setting of a level. The log has a line a second with the frame rate
and frame times. The tags are `FD3D`, `RB3D`, `HR3D`, `GOLF3D`, `MT3D`, `PT3D` and `ED2D`.

**Saves** are one small JSON file in Godot's user folder. Check everything read from it,
and ignore what makes no sense. Write to a new file and rename it, so that a power cut
never leaves half a file. On a computer the folder is named after `config/name` in
`project.godot`, so changing that loses sight of the save.

**Art and sound** are made in code or kept in the repo, with the licence of anything
that came from elsewhere. The games never download any.

**Outside content.** The two `levels.md` files are the only things fetched. They're plain
text, checked before use, with the last good copy or the one in the app as the fallback.
Never fetch code, pages or video, and never ask the user to paste a link.

## Performance: the TV is slow

The test TV is low-powered (MStar M7332, 1.8 GB RAM, Android 11), and a computer hides
its problems. These are what stopped or slowed the picture:

- **Anything first drawn during play.** A new shader can stop the TV for a second. So can
  an old one drawn in a new way: alone instead of in a MultiMesh, or with another mesh
  format. Draw everything once in `warm()`, in front of the camera and the same way as in
  the game. `test/first.tscn`, where a game has it, looks for what was missed. Run it with
  empty caches:
  `XDG_DATA_HOME=$(mktemp -d) MESA_SHADER_CACHE_DISABLE=true godot --path . res://test/first.tscn -- level=medium`
- **Saving.** The TV's storage can take half a second. Write on a spare thread, as
  `golf-godot/scripts/save.gd` does.
- **Web requests.** Set `use_threads = false` on `HTTPRequest`. With a thread, giving up
  waits for it, and a silent server freezes the game.
- **Slow work during play.** Bake it, or use `WorkerThreadPool` while a menu shows.
- **Many draw calls and lights.** Draw each character as one mesh, repeat things with a
  MultiMesh, and prefer light worked out in the shader.

Measure on the TV, from the log. Check the first start after an install as well as a
later one: it's slower, because the TV compiles the shaders and keeps them. `adb
screenrecord` tops out at about 15 fps, so it can't judge smoothness.

## Build, run and test

Godot is the official 4.7.2 download. It isn't on the PATH: the scripts look for
`~/.local/opt/godot/Godot_v4.7.2-stable_linux.x86_64`, or whatever `GODOT` says. From a
game's folder, with `godot` standing for that file:

```
godot --headless --path . --import      # once, in a fresh clone
tools/bake.sh                           # once, and after changing what it bakes
python3 ../letter-sounds/prepare.py     # after recording something
tools/voice.sh                          # then this; "none" leaves the recordings out
godot --path .                          # play; --windowed --resolution 1280x720 for a window
godot --path . res://test/<name>.tscn   # a test; the game's README lists them
android-tv/build.sh                     # makes build/<name>.apk; "no-voice" leaves the recordings out
adb connect <tv-ip>:5555
adb install -r build/<name>.apk
```

- Each README says what the build needs once: Godot's export templates, the Android SDK
  and Java 17.
- Raise `version/code` in `export_presets.cfg` for each build that goes on the TV.
- Always install with `-r`. Uninstalling a game, or changing its package id, loses the
  child's progress.
- `build.sh` unpacks a fresh `android/` each time, so don't edit that folder.
- Keep the export preset not runnable. Otherwise Godot calls `adb` itself and drops the TV.
- **A full `/tmp` makes Godot cut files short in the APK and still report success.** Compare
  the baked files inside the APK with the originals. `golf-godot/android-tv/build.sh` does
  this by itself: copy that into any build script that doesn't.
- After changing what a game loads, run what's really in the APK, away from the project,
  where nothing missing can be found by accident. `golf-godot/test/pack.sh` does this.
- Tests use a save file of their own. Never touch the real one.
- Games stop drawing when the computer's screens sleep, and then tests fail or never end. This
  runs them anyway, and faster: `vblank_mode=0 godot --display-driver x11 --windowed
  --resolution 1280x720 --disable-vsync --fixed-fps 60 --path . res://test/<name>.tscn`. Don't
  measure speed that way.

## Starting a new game

Copy `golf-godot/`, which has the most of the above, without `baked/`, `build/`, `android/`
and `.godot/`. Then:

- In `project.godot`, set `config/name`.
- In `export_presets.cfg`, set `export_path`, `package/unique_name` and `package/name`, and
  put `version/code` back to 1.
- Search for `GOLF3D`, `counting-golf` and `golf-godot`, and replace them all: the log tag,
  the save file, the APK's name in `build.sh` and `pack.sh`, and the name that
  `bake/voice.gd` looks for in `phrases.json`.
- Replace the rules, drawings, lines and tests. Keep `start.gd`, `intro.gd`, `speech.gd`,
  `quality.gd`, `store.gd`, the way `save.gd` writes, and `GodotApp.java`.
- If it has no levels file, take out `levels.md`, its `include_filter`, the fetching in
  `game.gd`, and its line in the build's check.
- Draw a new icon and banner.
- Add the game to the lists in this file and in the root `README.md`.

## Icons

The TV's home row crops the icon to a circle and doesn't show the banner there. Use one big
hero, seen from low down at a three-quarter angle, with strong light. It should fill the
circle, with everything that matters inside it. Monster truck's is the one to match. Android
shows only about the middle two thirds of the large icon pictures. The banner is 320×180,
with the game's name; larger copies keep it sharp.

## Privacy

This repo is public, and the recordings in `letter-sounds/` are a parent's own voice.

- Never commit or publish the recordings, anything made from them (clips, changed voices,
  `baked/voice.res`), or an APK with them in it. Git ignores them all: never force-add one.
- For an app that others will get, use `android-tv/build.sh no-voice`.
- The family's own songs stay on their device.
- Keep names, addresses and the TV's address out of the repo.

`letter-sounds/README.md` says how to record, and where the backup is.

## The family TV

The test device is the household's TV, and people may be using it.

- Don't install, launch, force-stop, or send key events to it unless the user
  has just said it's free.
- Look at what's on the screen first, and again before each launch. If somebody has
  started playing, stop and only watch.
- Prefer testing on a computer first.

## Conventions

- Commit messages describe what changed for the player, for example
  "Add exercise mode".
- Before committing, run the game's tests for what changed, and check that the log has no
  `SCRIPT ERROR`.
