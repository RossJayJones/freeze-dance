# Pirate Treasure 3D

A reading game for a child who is learning to sound out short words. A parrot brings a
clue, such as "The pot is in the tub." The child reads it and sails a ship, square by
square, to the island it tells of. Treasure pops up there, and the next clue comes. At
the last clue the clouds part, and the chest is on the hill with the X.

The clue is never read out. The child can ask the parrot for help with one word at a
time. There's no way to lose and no timer.

It looks like a hand-painted pop-up book: paper and paint made in code, inked animals,
chunky little islands, and a sea chart whose islands stand up off the page. The sea is
seen from above, because an angled view was tried and confused the child. It's made with
Godot 4.7 and is a remake of the web game in [`pirate-treasure/`](../pirate-treasure/).

![Reading a clue](screenshots/clue.jpg)

## Run it

```
cd ~/Work/freeze-dance/pirate-treasure-godot
~/.local/opt/godot/Godot_v4.7.2-stable_linux.x86_64 --headless --path . --import   # once
tools/bake.sh            # once, and after changing a drawing, a sound or levels.md
tools/voice.sh           # once, and after recording something
~/.local/opt/godot/Godot_v4.7.2-stable_linux.x86_64 --path .
```

It opens full screen. Add `--windowed --resolution 1280x720` for a window. Options go
after `--`, for example `--path . -- level=medium log`:

| | |
| --- | --- |
| `level=full`, `medium` or `low` | picture quality |
| `levels=local` | use the levels file in the game, and don't ask GitHub |
| `log` | write a line about speed every second |

## Controls

| | Remote or keyboard | Controller | Mouse or finger |
| --- | --- | --- | --- |
| Sail, choose | Arrows; hold to keep going | Stick or D-pad | Tap the sea for one square, or hold |
| Help with a word | OK, then left and right, then OK | ✕, ○ or Start | Tap the word |
| Ring the bell, when there's no clue to read | OK | ✕, ○ or Start | Tap the ship |
| Cannon | F on a keyboard | △ | none |
| Back; on the title it quits | Back, Escape | □ | The arrow |

## The voyages

They're in `levels.md`, written as plain text, and [`pirate-treasure/README.md`](../pirate-treasure/README.md)
says how to write one. The game reads the same live file as the web version:
`pirate-treasure/web/levels.md` on this repo's `main` branch on GitHub. A change there
reaches the game the next time it starts, or with "Check for new levels" on the grown-ups'
screen.

- It starts with the last good copy it fetched, or failing that the `levels.md` in this
  folder, and asks GitHub while the title shows. New levels never arrive in the middle of a
  voyage.
- The file is only ever read as text, and is checked. A voyage with a mistake in it is left
  out, and the grown-ups' screen says what's wrong. The cog on the title then has a mark.
- That one request is all the game uses the network for.
- Copy the web version's file over this one now and then, before building the app, so that
  a first start without a network has the latest.

## How it plays

- A clue is found by stopping on a square right beside the island. Any other island gives
  "That is the cat. Read the clue again!", once.
- Words with a yellow line are ones to know by sight. The parrot says those whole. Others
  it sounds out: *p, o, t, pot*. Pairs such as "ck" and "ll" are one sound.
- A coin comes with each clue, five with the chest, and one with each different word asked
  about, two at most for a clue.
- Sharks swim up and down, the crocodile lies still, and the kraken takes four squares.
  Bumping into one splashes the ship back a square. The cannon gives them a fright, and they
  come back later.
- The treasure tray sits at the top right. If an island is under it, the tray moves along to
  the nearest place where it covers none.
- Coins buy sails, flags and paint on the My ship screen, which has the ship up close.
- The cog opens the grown-ups' screen: levels, music, which shark, starting again, every
  voyage, and problems with the levels file. "Start again" needs a second press.

## Speech

A parent's own recordings can say everything. They come from
[`letter-sounds/`](../letter-sounds/README.md):

- **The sounds of the letters** are its 26 clips. They play one after another with a gap.
- **Whole lines** are looked up in `phrases.json` under the game
  `pirate-treasure-godot`. `bake/lines.txt` has all of them, the most heard first.

`tools/voice.sh` puts both into `baked/voice.res`. A line that isn't recorded is said by
the machine's voice, and if there's none the game goes on without waiting. Words that the
levels file brings in later need recording too; run `tools/bake.sh` to list them.

Lines said together are always in one voice: if one of them isn't recorded, the machine says
them all. Two exceptions: "You have 3." is left out when it's the only one missing, and the
letters of a word stay the recorded ones even if the word itself isn't.

Every line is in `scripts/lines.gd`. A recording is found by its words, so changing a line
means recording it again.

**An app with the recordings in it mustn't be published.** They're private and this repo is
public: git ignores `baked/` and `build/`. To leave them out, use `tools/voice.sh none`, or
`android-tv/build.sh no-voice` for the app.

## Music

The web version's three shanties, note for note, played by a small band: squeezebox,
fiddle, whistle, plucked strings, plucked bass and hand drum. They're made in advance from
CC0 recordings of real instruments; see [`music/`](music/README.md). The first versions, all
synthesiser, are still here. "Tunes" on the grown-ups' screen changes between them.

## On the TV

```
android-tv/build.sh      # makes build/pirate-treasure-3d.apk, a debug build
adb install -r build/pirate-treasure-3d.apk
```

Ask before touching the family TV. The app is "Pirate Treasure 3D"
(`com.piratetreasure3d.tv`), so it can be there beside the web one. To rename it, change
`package/name` in `export_presets.cfg`. Raise `version/code` there for each build that goes
on the TV. The APK has both 32-bit and 64-bit code.

The build needs Godot 4.7.2's export templates, `platforms;android-36` and
`build-tools;36.1.0` in the Android SDK, and the Java 17 and SDK paths in Godot's editor
settings. `build.sh` unpacks Godot's Android project into `android/` afresh each time and
puts the files from `android-tv/` over it. The preset is marked not runnable on purpose:
otherwise Godot calls `adb` by itself, and stops its server.

`tools/icon.sh` paints the banner and the icons. The TV's home row shows the icon as a
circle, cut from the middle two thirds of `icon_wide.png`.

### Starting up

The Funny Monkey's picture shows at once. The game reads what was baked and draws
everything once behind that picture, and then the intro plays. Add new models and materials
to `warm()` in `game.gd`, or their first use will freeze the picture.

The app has neither `art/` nor `tools/` in it, so everything made from those must be baked.
A game that has to make something after all writes "not baked:" in the log, and the tests
fail on it.

### Picture quality

The TV starts on medium, a computer on full. Words and buttons are always sharp.

| | full | medium | low |
| --- | --- | --- | --- |
| 3D picture | 1920×1080, smoothed edges | 1280×720 | 960×540 |
| Shadows | crisp | crisp | soft ovals |
| Sparkles | all | most | about half |

```
C=com.piratetreasure3d.tv/com.godot.game.GodotAppLauncher
adb shell am start -n $C --es level low                       # also while it's running
adb shell am start -n $C --es level medium --es tweak msaa=2  # one part of a level
adb logcat -s godot PT3D
```

`tweak` takes any name in `LEVELS` in `scripts/quality.gd`. The log has a line a second:
frame rate, then average, middle, 95th-percentile and longest frame in ms, how many took
over 25 ms, draw calls and triangles. The app always writes it.

## How it's made

No models or textures are downloaded, and no sounds other than the instruments. The fonts
come from the web version (Andika and Lilita One, both OFL).

- `scripts/start.gd`: the order things start in. `intro.gd` is the Funny Monkey.
- `scripts/game.gd`: what happens and when, the controls, and fetching the levels.
- `scripts/levels.gd`: reads and checks levels.md and lays out each sea. `sailing.gd`: how
  the ship moves. `chart_map.gd`: where things go on the chart. `clue_fit.gd`: where the
  words go. These four have no pictures in them, and give the same answers as the web page.
- `scripts/voyage.gd`, `isles.gd`, `ship.gd`: what's on the sea. `world.gd` has the camera,
  which looks straight down with a shifted lens: the sea is an exact grid, and only things
  that stand up show their fronts.
- `scripts/hud.gd` and `clue.gd`, `parrot.gd`, `purse.gd`, `chart.gd`, `shop.gd`,
  `parents.gd`: everything flat.
- `scripts/art.gd`, `sea_art.gd`, `kit.gd`, `paper.gd`: the drawings, in code. A baked game
  never loads these. What it needs to know while it runs is in `facts.gd`.
- `scripts/thing.gd`: draws one: a single mesh with its ink outline in it, whose parts the
  graphics chip moves, and its shadow.
- `shaders/`: there are no Godot lights. `sea` is one cheap pass with a small paint picture
  made in code, and nothing is read back from the screen.
- `tools/sounds.mjs`: works out the sounds and the first tunes with the web version's own
  synthesiser. `tools/pics.sh` photographs the models for the tray and the shop.

To add an animal or a place: draw it in `art.gd`, put it in `facts.gd` and `isles.gd`, teach
`levels.gd` its name, look at it in `test/sheet.tscn`, and run `tools/bake.sh`. The web
version has to learn it too, as the levels file is shared.

`test/` has scripts that play the game with real key presses, with a save of their own. The
game never loads them, and they aren't in the app.

```
node test/levels.mjs 1000                          # the levels file: the same as the web page?
node test/web.mjs 40                               # and the chart, the clues and the pushes?
godot --path . res://test/play.tscn -- level=low   # every voyage, and help with every word
godot --path . res://test/odd.tscn                 # broken levels, no network, the shop, the settings
```

Also `events` (hazards, cannon, clouds), `hands` (controller, mouse, finger, Back), `voice`
(with made-up recordings), `android` (speech, with a stand-in for the Android app), `look` and
`seas` (pictures), `speed` (frame times), `count` (what the draw calls go on) and `sheet`
(the drawings side by side).
