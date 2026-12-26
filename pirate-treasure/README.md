# Pirate treasure

A reading game for a child who is learning to read, made for a TV remote:
arrow keys and one OK button. Sail a little ship across a sea of islands. A
parrot brings each clue on an old map ("The pot is in the tub."), and the
child reads it and sails to the island it describes. Each island hides a
piece of treasure, and the last clue always leads to the X on the hill.

The clues are never read out. Everything else is spoken: how to play, the
praise, and what's on an island the ship stops at by mistake.

It's drawn in the same classic cartoon style as Helicopter rescue.

- **Title screen**: a big **Play** button, a **My ship** button under it,
  a small gear for grown-ups, and the coins he has, top right. The arrows
  move between them, OK presses. "Press OK to sail!" is spoken. Play opens
  the sea chart with the next island already picked, so OK, OK sets off.
- **The sea chart**: an old parchment map with every voyage as an island,
  grouped into seas (Pig Bay, Mud Sea), each with its name on top. A dotted
  line joins the islands in order. Each island shows a little picture of
  its voyage's first island, and gets a red flag once that voyage is
  finished. The next one (the first unfinished one after the voyage played
  last) has a dashed gold ring and a star, and his ship waits beside it.
  The arrows move a big gold ring and a bouncing arrow to the nearest island
  that way; the voyage's number and name show along the bottom, and the
  sea's name is spoken when the ring crosses into another sea. OK sails
  that voyage, finished or not: nothing is locked.
- **Sailing**: the arrows sail the ship one square at a time; hold an arrow
  to keep going. The ship turns to face where it's going, bumps gently off
  land, and steers round an island if one side step gets past it.
- **Clues**: the parrot flies in with a rolled map, which unrolls along the
  bottom. Special words (the, is, was, has, and, are) have a yellow bar under
  them, as on reading.com. Two-sentence clues go on two lines.
- **Help with a word**: OK lifts the first word; Left and Right pick a word;
  OK asks the parrot to sound it out letter by letter (pairs like "ck" and
  double letters such as "ll" stay together) and then say the whole word.
  Special words and X are said whole. Back, or Up/Down, goes back to sailing.
- **Finding the island**: stop on any square next to it. The treasure word
  in the clue (pot, cup, bag or box) pops up and flies to the tray at the
  top right, which has one slot per clue. Stopping next to the wrong island
  just says what it is ("That is the hen. Read the clue again!").
- **Clouds**: three identical clouds hide three islands at the start of
  each voyage. One covers the X on its hill; the other two cover plain
  islands (palms or rocks). Sailing up to a cloud early does nothing but
  make it wobble. When the last clue comes, the parrot flies over, all three
  clouds part at once, the X appears with a sparkle ("Look! The treasure
  island!"), and then the clue unrolls. So the child can't head straight
  for the X, and can't guess which cloud it's under.
- **The X**: the chest opens, stars burst, "You found the treasure!", and
  then the sea chart opens. A flag pops up on the island just finished
  ("Hooray! A flag for your island!"), the ship sails along the dotted line
  to the next one, and "Press OK to sail to the next island!" is spoken.
  When every voyage is finished, the next one is simply the one after.
- **Coins**: 1 for each treasure found on the way, 5 for the chest at the
  X, and 1 for each different word he asks the parrot about (2 a clue at
  most, so pressing OK over and over doesn't pay). Replays earn coins too.
  A coin pops up and flies to a little purse at the top left, with a soft
  chime; the purse fades away again after a few seconds. Coins only go down
  when he spends them.
- **My ship**: a big picture of his ship and three rows to shop from:
  sails, flags (at the bow) and hull paint. Up and Down pick a row (its name
  is spoken), Left and Right an item; the big ship tries on the one in
  focus, and its name and price are spoken. OK buys it if he has the coins
  (then it's his for good), or puts on one he already has; if he hasn't
  enough, it says how many it needs, kindly. A tick marks what's on the
  ship; a coin and a number mark what's for sale. His look is used on the
  sea, the chart and the title.

  | Sails | Flags | Paint |
  | --- | --- | --- |
  | Star sail (free) | Little flag (free) | Red (free) |
  | Red stripes 8 | Heart flag 5 | Blue 8 |
  | Sun sail 10 | Star flag 6 | Green 8 |
  | Blue sail 12 | Check flag 8 | Purple 10 |
  | Green stripes 12 | Rainbow flag 10 | Gold 15 |
  | Rainbow sail 20 | | |

- **Sharks, the croc and the kraken**: they're grumpy but harmless. Bumping
  one makes a splash and nudges the ship back a square, and the game says
  "Whoa! Watch out for the shark!". Nothing is ever lost. They never sit
  next to a clue's island or a cloud, and never cut an island off. The
  kraken is a big friendly purple octopus that fills a 2×2 patch of sea; its
  tentacles rise and sink, but the whole patch always blocks the way.
  Without a `Hazards:` line, voyage 1 has one shark, voyage 2 a shark and
  the croc, voyages 3–5 two sharks and the croc, and voyage 6 on adds the
  kraken.
- **Music**: three sea shanties (Jolly Parrot, Sleepy Lagoon, Treasure Hop)
  take turns by voyage, unless a voyage names one. It dips while the game
  talks, and is off on the title, chart, ship and grown-ups' screens.
- **Back**: leaves word help first, then goes up a screen: from a voyage to
  the sea chart, and from the chart, My ship or the grown-ups' screen to the
  title. On the title it leaves the app.
- A game controller works too: the stick or D-pad sails, ✕/A, ○/B and Start
  are OK, and □/X is Back (○ isn't Back because it was too easy to hit by
  mistake).
- **The cannon** (game controller only): △/Y fires the ship's cannon the way
  the ship is facing. The ball flies up to 5 squares and splashes down at
  land or the edge of the sea. A shark it hits jumps with a fright and swims
  off the sea; the croc gets soaked and sinks out of sight; the kraken puffs
  a little ink and dives. Each comes back 20–30 seconds later, never right
  next to the ship. One shot a second, no ammo, no score, nothing said. It
  doesn't fire while a word is being sounded out, while the parrot brings a
  clue, or off the sea. In a browser, F fires too. The TV remote has no
  cannon: its OK button stays the word-help button.

## The grown-ups' screen

Press the gear on the title screen. Left and Right switch columns, Up and
Down move, OK chooses, Back returns to the title.

- How many voyages are finished, and how many coins he has.
- **Voyages**: every voyage that can be played, under its sea, with its
  first clue, a ✓ when it's finished and "next up" on the next one. OK
  starts that voyage.
- Where the levels came from (GitHub, the saved copy of the GitHub file, or
  the file built into the app) and when they were fetched.
- **Problems in levels.md**: anything wrong with the file, in plain words.
  The gear on the title screen gets a red dot when there are problems.
- **Check for new levels**: fetch the file from GitHub now.
- **Music**: Off, Quiet or Normal.
- **Sharks**: Fin (the default: just a fin cutting through the water) or Top-down (the whole shark under the water).
- **Start again**: clears finished voyages, coins and everything bought
  for the ship. It needs two presses: the first turns the row red and asks
  "Sure? Press OK again"; the second (not straight after, and within 8
  seconds) clears. Moving away cancels. Settings and levels stay.

### What the game remembers

All in the TV's local storage, for one player:

| Key | What |
| --- | --- |
| `pt.done` | finished voyages, by name (a JSON list), so editing levels.md doesn't mix them up |
| `pt.coins` | coins to spend |
| `pt.owned` | ship items bought, as `sail:stripes`, `flag:heart`, `hull:blue` (a JSON list) |
| `pt.look` | what the ship has on: `{"sail":…,"flag":…,"hull":…}` |
| `pt.voyage`, `pt.voyageTitle` | the voyage played last |
| `pt.music`, `pt.shark` | settings |
| `pt.levels`, `pt.levelsAt` | the last good copy of levels.md from GitHub |

Renaming a voyage in levels.md makes it count as not finished.

## Adding words and voyages

The voyages are in [`web/levels.md`](web/levels.md). Edit it on github.com
(the pencil button works on a phone) and commit to `main`. The game fetches
the file from GitHub every time it starts, so there's no need to rebuild or
reinstall the app.

- The new file reaches the TV the next time the game starts after it's on
  `main`. GitHub caches the file for up to about 5 minutes, so a change can
  take that long to show. **Check for new levels** on the grown-ups' screen
  fetches it again without restarting.
- The game keeps the last good copy it fetched, so it works without the
  internet. With no copy at all, it uses the file built into the app.
- If something in the file is wrong, that voyage is left out, the others
  still play, and the grown-ups' screen says what's wrong. A file the game
  can't read at all is ignored, and the saved copy is used instead.
- **The repository is public.** Never put names, ages, schools, addresses
  or other personal details in `levels.md`.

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
- **Words** are the words the child can read. Every word in a clue must be
  in one of the two lists (capitals don't matter, numbers are allowed). Add
  a word here when the child learns it.
- **## Sea:** starts a sea on the sea chart, followed by its name (up to
  18 letters; it's shown and spoken, so any words are fine). Every voyage
  below it is in that sea, until the next `## Sea:`. Voyages above the
  first one go in a sea called "Open Sea". Naming a sea twice puts its
  voyages together. Seas are only areas of the chart; none is locked.
  (Older copies of the app skip these lines, so they're safe to add.)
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

For testing in a browser, `?sq=44`, `?sq=50` (the default) or `?sq=56`
sets the size of a square in TV pixels. Smaller squares give a bigger sea
(21×9, 18×8 or 16×7 squares); everything else scales to match. Also,
`?levels=local` uses `web/levels.md` from the
folder being served instead of GitHub or the saved copy, and
`?shark=a` / `?shark=b` picks the shark look.

`web/index.html` is the whole game: one self-contained page, plus
`web/levels.md`. Old prototypes are in `prototypes/` (not shipped).

## Play in a browser

Run this from this folder (`pirate-treasure/`):

```
python -m http.server 8000 --directory web
```

Then open http://localhost:8000 (or http://localhost:8000/?levels=local to
try changes to `web/levels.md` before pushing them).

## Build the TV app

Needs JDK 17 (via `mise.toml`) and the Android SDK (platform 35, build-tools).

```
cd android
mise exec -- ./gradlew assembleDebug
adb connect <tv-ip>:5555
adb install -r app/build/outputs/apk/debug/app-debug.apk
```

The app bundles `web/` (including `levels.md`) as its assets, and needs the
internet only to fetch new levels. See
[the freeze dance README](../freeze-dance/README.md#install-on-the-tv) for
turning on developer options and adb on the TV.

## Performance notes

The test TV (MStar M7332) manages about 15 fps if the page asks too much of it.
In December 2026 this game ran at 13–17 fps on it. After the fixes below it
draws at 45–60 fps. Measure on the TV over CDP, not by eye on a desktop (see
`AGENTS.md`).

- **Don't animate scale on small things in a loop.** The TV re-rasterises a
  small layer every frame while its scale animates. The wave glints did this,
  and on their own they held the game to 15 fps. Loops move and fade instead.
  Short bursts (sparkles, splashes) are fine.
- **Never leave a loop running on something hidden.** An animation on
  something with `display:none` or `visibility:hidden` runs on the main
  thread, so the page works every frame. The sea's loops pause while the
  title or grown-ups' screen covers it (`nap()`). The X starts pulsing only
  once its cloud has gone. A scared hazard pauses its loops until it comes
  back. The sea is `display:none` under the menus, so its layers aren't drawn.
- **Sailing has no per-frame script.** Each glide from one square to the next,
  and each turn, is a Web Animation (`glide()`, `turnTo()`). A held arrow books
  the next glide to start the moment this one ends, so there's no gap. `S.x`
  and `S.y` read the ship's place from the running glide. Don't add a
  `requestAnimationFrame` loop or set `style.transform` every frame.
- **Fewer, bigger moving layers beat many small ones.** Each cloud breathes as
  one layer, and its puffs get layers of their own only when they part. Gull
  wings are their own small layers, because animating `<g>` inside an SVG
  repaints the whole bird on the main thread.
- **Every page frame costs about 20–30 ms here,** mostly style for each running
  animation and layerizing. The WebView asks for page frames even on a still
  page, so keep the number of running loops down. About 45 run in a voyage.
