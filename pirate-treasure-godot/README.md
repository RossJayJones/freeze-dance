# Pirate Treasure

A reading game for a child who is learning to sound out short words. A parrot brings a
clue, such as "The pot is in the tub." The child reads it and sails a ship, square by
square, to the island it tells of. Treasure pops up there, and the next clue comes. At
the last clue the clouds part, and the chest is on the hill with the X.

The clue is never read out. The child can ask the parrot for help with one word at a
time. There's no way to lose and no timer.

It looks like a hand-painted pop-up book: paper and paint made in code, inked animals,
chunky little islands, and a sea chart whose islands stand up off the page. The sea is
seen from above, because an angled view was tried and confused the child. It's made with
Godot 4.7, all in code. It began as a web page, which is in git history, in `pirate-treasure/`.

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
| Sail, choose | Arrows; hold to keep going | Stick or D-pad | Tap an island or the sea, and the ship sails there. Or slide, and it follows |
| Help with a word | OK, then left and right, then OK | ✕, ○ or Start | Tap the word; tap the parrot to hear "Read the clue!" |
| Ring the bell, when there's no clue to read | OK | ✕, ○ or Start | Tap the ship |
| Cannon | F on a keyboard | △ | none |
| Back; on the title it quits | Back, Escape | □ | The arrow |

## Adding words and voyages

The voyages are in [`levels.md`](levels.md). Edit it on github.com (the pencil button works
on a phone) and commit to `main`. The game fetches the file from GitHub every time it
starts, so there's no need to rebuild or reinstall the app.

- The change reaches the TV the next time the game starts. GitHub can take up to about 5
  minutes to pass a new file on. **Check for new levels** on the grown-ups' screen fetches it
  without restarting. New levels never arrive in the middle of a voyage.
- The game keeps the last good copy it fetched, so it works without the internet. With no
  copy at all, it uses the `levels.md` that was built into the app.
- If something in the file is wrong, that voyage is left out, the others still play, and the
  grown-ups' screen says what's wrong. The cog on the title then has a mark on it. A file the
  game can't read at all is ignored, and the saved copy is used.
- The file is only ever read as text, and that one request is all the game uses the network
  for.
- To try a change before it's on GitHub, start the game here with `levels=local`.
- New words and islands have new things to say. Run `tools/bake.sh` to list the lines that
  could be recorded; until then the machine says them.
- **The repository is public.** Never put names, ages, schools, addresses or other personal
  details in `levels.md`.

### The format

```
## Special words
the, is, was, has, and, are

## Words
pot, cup, bag, box, pig, dog, cat, hen, crab, frog, tub, mud, hut, rock, hill, sand, in, on, it, not, big, X

## Sea: Pig Bay

## Voyage: Pig in the tub
Tune: Jolly Parrot
Hazards: shark, croc
Islands: pig in tub, cat on hut, frog on rock, dog in mud, hen, crab
- The pot is in the tub. → pig
- The cup is on the cat. → cat
- The bag is on the frog. → frog
- The box is on the hill! → X
```

- **Special words** are the ones that can't be sounded out. They get the
  yellow bar and are said whole.
- **Words** are the ones the child can sound out. Every word in a clue must be
  in one of the two lists (capitals don't matter, numbers are allowed). Add
  a word here when the child learns it.
- **## Sea:** starts a sea on the sea chart, followed by its name (up to
  18 letters; it's shown and spoken, so any words are fine). Every voyage
  below it is in that sea, until the next `## Sea:`. Voyages above the
  first one go in a sea called "Open Sea". Naming a sea twice puts its
  voyages together. Seas are only areas of the chart; none is locked.
- **## Voyage:** starts a voyage, followed by its name. Names must be
  different. The game lays out the islands itself, the same way every time
  for the same name, so renaming a voyage rearranges its sea.
- **Tune:** is optional: Jolly Parrot, Sleepy Lagoon or Treasure Hop (or
  1, 2, 3). Without it, the tunes take turns.
- **Hazards:** is optional: `shark` (up to 3), `croc`, `kraken`, or `none`,
  split by commas, for example `Hazards: shark, croc, kraken`. Without it,
  the hazards build up from voyage to voyage. An unknown name is listed
  under problems and left out; the voyage still plays. If they don't all
  fit on the sea, the game drops a shark first, then the kraken.
- **Islands:** lists up to 7 islands, split by commas. The X on its hill is
  always added, so don't list it.
- **Clues** are lines starting with `- `: the sentence, then `→` (or `->`),
  then the island it leads to. Use 1 to 5 clues. The last one must lead to
  the X. Only `.` and `!` are allowed for punctuation, and a clue can have
  two sentences, up to 60 letters in all.
- **The answer** after the arrow can be the island's animal or its place
  ("pig", "tub"), or its whole name as written in Islands ("pig in tub").
  If two islands match, say which, for example `→ big pig`, or
  `→ dog in mud` when there's also a plain dog.
- **The treasure** for a clue is its first treasure word: pot, cup, bag or
  box. A clue without one finds a pile of gold coins. The box at the X opens
  as a treasure chest.

### What an island can be

| Kind | Words |
| --- | --- |
| Animals | pig, dog, cat, hen, frog, crab |
| Places | tub, mud, hut, rock, sand (a plain island), palm (palm trees) |
| In a place | `in tub`, `in mud`, for example "cat in tub", "pig in mud" |
| On a place | `on hut` (on the roof), `on rock`, for example "frog on rock" |
| Bigger | put `big` first: "big pig", "big cat on hut". It's drawn about a third bigger, on a bigger island, so "the big pig" and "the pig" can be told apart. |

An animal or a place on its own is fine too ("hen", "hut"). The crocodile
is only ever a hazard, never an island. Tips for good clues:

- Make the wrong islands differ by one word, so every word has to be read:
  "pig in mud" and "pig in tub"; "big cat" and "cat on hut".
- "not" works best in a second sentence: "The cup is on the dog. The dog is
  not in the mud!" with both "dog" and "dog in mud" on the sea.

## How it plays

- **Title**: Play, My ship under it, a cog for grown-ups, and the coins at the top right.
  Play opens the chart with the next island already picked, so OK, OK sets off.
- **Sea chart**: an old map with every voyage as an island, grouped into seas. A dotted line
  joins them in order, and a finished one has a red flag. The ship waits at the next one: the
  first unfinished one after the voyage played last. The arrows move to the nearest island
  that way, and OK sails there, finished or not: nothing is locked.
- **Sailing**: one square at a time, or on and on while an arrow is held. The ship bumps
  gently off land, and steers round an island if one side step gets it past.
- **Clues**: the parrot flies in with the map. Words with a yellow line are ones to know by
  sight. A clue of two sentences goes on two lines.
- **Help with a word**: OK picks the first word, left and right move, and OK sounds it out:
  *p, o, t, pot*. Pairs such as "ck" and "ll" are one sound. The words with a yellow line, and
  X, are said whole. Back, up or down goes back to sailing.
- **Finding the island**: stop on any square right beside it. The treasure pops up and flies
  to the tray. Any other island only gives "That is the cat. Read the clue again!", once.
- **The tray** sits at the top right. If an island is under it, it moves along to the nearest
  place where it covers none.
- **Clouds**: three of them, all alike, hide three islands: the X on its hill, and two with
  only trees or rocks. They part together when the last clue comes, so nobody can head
  straight for the X, or guess which cloud it's under.
- **The X**: the chest bursts open, the chart gets its flag, and the ship sails to the next
  island.
- **Coins**: one for each clue, five for the chest, and one for each different word asked
  about, two at most for a clue, so that pressing OK over and over doesn't pay. Replays earn
  coins too. They only go down when they're spent.
- **My ship**: sails, flags and paint to buy. The big ship tries on whatever is picked. OK
  buys it, and it's kept for good; or puts it on, if it's owned. Without enough coins, the game
  says kindly how many it takes.

  | Sails | Flags | Paint |
  | --- | --- | --- |
  | Star sail (free) | Little flag (free) | Red (free) |
  | Red stripes 8 | Heart flag 5 | Blue 8 |
  | Sun sail 10 | Star flag 6 | Green 8 |
  | Blue sail 12 | Check flag 8 | Purple 10 |
  | Green stripes 12 | Rainbow flag 10 | Gold 15 |
  | Rainbow sail 20 | | |

- **Sharks, the crocodile and the kraken** are grumpy but harmless. Sharks swim up and down,
  the crocodile lies still, and the kraken is a big friendly octopus that takes four squares.
  Bumping into one splashes the ship back a square: "Whoa! Watch out for the shark!" They're
  never right beside a clue's island or a cloud, and never cut an island off.
- **The cannon**, on a controller only, fires up to 5 squares the way the ship faces, once a
  second. What it hits gets a fright and goes away for 20 to 30 seconds, and never comes back
  right beside the ship. It doesn't fire while a word is being sounded out or the parrot is
  bringing a clue.
- **Touch and mouse**: tap an island, or near it, and the ship finds its own way and stops right
  beside it. A golden ring shows where it's going. Tapping the sea sends it to that spot. It keeps
  out of the sharks' lanes if it can, and a new tap changes its mind. Sliding a finger over the sea
  makes the ship follow it, until it's lifted. In My ship the first tap tries a thing on, and the
  second buys it. The game says "tap" instead of "press OK", and after 14 quiet seconds
  "Tap an island to sail!", twice at most in a voyage.

### The grown-ups' screen

Left and right change columns, up and down move, OK chooses. A finger can drag the voyages.

- How many voyages are finished, the coins, and where the levels came from and when.
- Problems in `levels.md`, in plain words, and **Check for new levels**.
- **Music** (Off, Quiet, Normal), **Tunes** (the band, or the first version) and **Sharks**
  (Fin, or Top-down for the whole shark).
- **Start again** clears the finished voyages, the coins and what was bought. The first press
  asks "Sure?", and the second clears. Moving away cancels. Settings and levels stay.
- Every voyage, with its first clue. OK starts it.

Finished voyages are remembered by name, so changing the file doesn't mix them up, but
renaming a voyage makes it count as not finished. Everything the game remembers is one small
file in its own user folder: the voyages, coins and ship, the settings above, and the last good
levels. It's written on a spare thread, so slow storage can't hold up the picture, and
anything in it that makes no sense is ignored.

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

Three sea shanties, Jolly Parrot, Sleepy Lagoon and Treasure Hop, take turns, unless a voyage
names one. They're played by a small band: squeezebox,
fiddle, whistle, plucked strings, plucked bass and hand drum. They're made in advance from
CC0 recordings of real instruments; see [`music/`](music/README.md). The first versions, all
synthesiser, are still here, with the same notes. "Tunes" on the grown-ups' screen changes between them.

## Phones and tablets

The same app runs on them, in landscape either way up. `scripts/screen.gd` knows the shape
of the screen and which part is safe from the camera, rounded corners and edge swipes.

- On a voyage the whole grid of the sea is kept clear. The way back and the treasure tray go beside
  it, and the map with the clue is taller, with bigger words. `arrange()` in `scripts/hud.gd` does that.
- The other screens are laid out for 1920 x 1080 and stay in the middle. The sea, the old map and
  the shop's page go on to the edges.
- On a phone or a little tablet, under 112 mm high, buttons are bigger: at least 9 mm.
- A square of the sea is only about 5 mm on a phone. That's why one tap sails the whole way, and a
  tap within about 5 mm of an island means the island.
- The newest finger counts. One that's resting, or at the very edge, or that the phone takes away for
  a gesture of its own, doesn't steer.
- Put away, the game pauses and goes quiet, and lets go of whatever was pressed.
- A strong phone starts on the `full` picture, and others on `medium`. Either goes down a level
  between voyages if it's too slow. The TV never changes by itself.

To see one on a computer, give the dots to an inch, and the dots the camera takes from the
left, top, right and bottom:

```
godot --path . --windowed --resolution 2400x1080 -- phone=450 cut=90,0,0,0
```

Other shapes worth trying: `1280x720 phone=294`, `1280x800 phone=189` and `2048x1536 phone=264`.
If the log says the window is smaller than that, the computer's screen is too small for it.

For somebody else's phone, leave the recordings out: `android-tv/build.sh no-voice` makes
`build/pirate-treasure-3d-no-voice.apk`, and stops if there are any in it.

## On the TV

```
android-tv/build.sh      # makes build/pirate-treasure-3d.apk, a debug build
adb install -r build/pirate-treasure-3d.apk
```

Ask before touching the family TV. The app is "Pirate Treasure"
(`com.piratetreasure3d.tv`). Raise `version/code` in `export_presets.cfg` for each build that goes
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

The TV starts on medium, a computer on full, a phone on either. Words and buttons are always sharp.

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
over 25 ms, draw calls and triangles. A frame over 150 ms also gets a line of its own,
`PT3D freeze`, with where the time went, the scene and the time since the start. The app always
writes the log.

## How it's made

No models or textures are downloaded, and no sounds other than the instruments. The fonts in
`fonts/` are Lilita One, for titles and buttons, and Andika, for the clues and small text. Both
are under the SIL Open Font License, and each licence is beside its font. They come from
[google/fonts](https://github.com/google/fonts), whole and unchanged, only packed as woff2.
Don't cut them down to fewer letters: both licences reserve the font's name, so a changed copy
would have to be renamed.

- `scripts/start.gd`: the order things start in. `intro.gd` is the Funny Monkey.
- `scripts/game.gd`: what happens and when, the controls, and fetching the levels. `screen.gd`: the
  screen's shape.
- `scripts/levels.gd`: reads and checks levels.md and lays out each sea. `sailing.gd`: how
  the ship moves. `chart_map.gd`: where things go on the chart. `clue_fit.gd`: where the
  words go. These four have no pictures in them, and `test/` checks them against the
  first version's.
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
- `tools/sounds.mjs`: works out the sounds and the first tunes with the
  synthesiser in `tools/sounds.html`. `tools/pics.sh` photographs the models for the tray and the shop.

To add an animal or a place: draw it in `art.gd`, put it in `facts.gd` and `isles.gd`, teach
`levels.gd` its name, look at it in `test/sheet.tscn`, and run `tools/bake.sh`. Change
`test/reference.mjs` to match, and the table of what an island can be, above.

`test/` has scripts that play the game with real key presses, with a save of their own. The
game never loads them, and they aren't in the app.

```
node test/levels.mjs 1000                          # reading levels.md and laying out the seas, against test/reference.mjs
godot --headless --path . --script res://test/page.gd  # the chart, clues and pushes, against the first version's answers
godot --path . res://test/play.tscn -- level=low   # every voyage, and help with every word
godot --path . res://test/odd.tscn                 # broken levels, no network, the shop, the settings
```

Also `events` (hazards, cannon, clouds), `hands` (controller, mouse, finger, Back), `voice`
(with made-up recordings), `android` (speech, with a stand-in for the Android app), `look` and
`seas` (pictures), `speed` (frame times), `count` (what the draw calls go on) and `sheet`
(the drawings side by side).

`touch` is for phones and tablets: the size of everything that's pressed, a whole voyage by finger,
fingers that slide or rest, the back gesture, and being put away. Give it a screen as in "Phones and
tablets". `look` takes the same options, and `v=7` is the voyage with the longest clue.

`first` goes through everything there is, and fails if a shader is compiled, or something is
drawn in a new way, after the start-up: on the TV either stops the picture. If it does, add the
thing to `warm()` in `game.gd`. Give it empty caches:

```
XDG_DATA_HOME=$(mktemp -d) MESA_SHADER_CACHE_DISABLE=true godot --path . res://test/first.tscn -- level=medium
```

`test/pack.sh play from=1 to=1` runs a test on what's inside the APK, away from this folder.
Some faults only show there, such as something that wasn't baked.
