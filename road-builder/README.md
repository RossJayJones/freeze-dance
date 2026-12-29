# Road builder

Drive a bulldozer from the road on the left edge of the screen to the house
on another edge. The bulldozer lays road behind it as it goes. Made for a TV
remote: arrow keys and one OK button.

- Arrows drive one square at a time. OK honks the horn.
- The game speaks its instructions (what to do on each map, what a new
  power-up is for, the menus and garage). Things that happen while driving
  are sound effects with a big word on screen instead: a boing for a rock,
  a splash, a fall, a sneeze or roar, and an "uh-oh" tune on the last hard
  hat.
- A game controller works too: the stick or D-pad drives (hold to keep going),
  ✕/A, ○/B, △/Y and Start are OK, and □/X is Back (○ was too easy to hit by
  mistake). Once the controller is used, a pink □ badge on the back button
  shows how to go back.
- Rocks block the way: the bulldozer bumps and stays put.
- Water and holes are traps: drive in and you lose a hard hat, then the
  bulldozer pops back to where it was.
- Round boulders can be pushed: drive into one and it rolls a square ahead
  if there's room. Roll it into a hole or the water and it fills it, so you
  can drive across. A push that would block the way to the house is refused
  (the bulldozer just bumps), so you can't get stuck.
- Sheep wander the field (never onto your road). Bump one and it baas and
  trots off; honk (OK) and the nearby sheep run away. A boxed-in sheep leaps
  to the nearest free spot, so a sheep can never block you for good.
- Rabbit holes come in pairs, with matching flags: drive into one and you pop
  out of the other. The car at the end goes through too.
- A green hedge can't be crossed, but its padlocked garden gate opens with a key
  bubble. In Hard mode a hedge with one gate can be one of the walls.
- New things arrive level by level (boulders from the second Little map;
  sheep and rabbit holes from the third; gates from the fourth). Big road
  starts with boulders and sheep.
- A dragon's lair or a lion's den is a trap no power-up helps with: drive in
  and the sleepy dragon sneezes ("Achoo!") or the lion roars, blowing the
  bulldozer back and costing a hard hat. Go round them. They appear from the
  third Little map, and from the start on Big; each one is a dragon or a lion
  at random.
- Each builder has 5 hard hats (3 in Hard mode). When they run out, the turn ends with
  "Great try!" and the next builder starts the same map.
- Reach the house and a car drives along your new road. Then comes a new map.
- Golden bubbles are power-ups. Drive over one to collect it. They stack,
  and the counter in the bottom right shows how many of each kind you have.
  They're used by themselves when you need them, and carry on to the next
  map. A new builder starts with none:
  - **Bridge**: drive into water and you build a bridge instead of splashing.
  - **Dirt pile**: drive into a hole and you fill it in.
  - **Big hammer**: bump a rock and you smash it, then drive through.
  - **Hard hat**: one more hat.

  Each map offers power-ups that suit its obstacles (two on Little, three on
  Big), always reachable without help. The next builder gets them all back.
- Gems sparkle on every map (three on Little, five on Big). Drive over them
  to add to the gem counter in the corner. The total is saved in
  `localStorage`, so it carries on across maps, turns and restarts. The game
  says the total when you finish a road. Gems come back for the next builder.
  Reaching the house earns 2 more gems, which fly from the house to the
  counter.
- Every 10 gems unlocks a gift for the bulldozer, put on straight away: new
  paint, a hat for the driver, a funny horn, or a new kind of road (rainbow,
  brick, candy). **Garage** on the title screen shows them all. Arrows
  choose, and moving onto a gift puts it on; locked ones show how many gems
  they need. The look is shared by the whole family and remembered. Gifts
  come in this order, one every 10 gems: red paint, crown, quack horn,
  rainbow road, blue paint, cowboy hat, moo horn, brick road, pink paint,
  party hat, trumpet, candy road, green paint, pirate hat, siren, purple
  paint, rainbow paint (170 gems).
- The garage's last row, **Voice**, picks the speaking voice from the
  English voices installed on the TV (free, no gems needed). Each one says
  hello as you move onto it. The app starts with the most natural installed
  voice, at a near-normal pitch.

Two sizes: **Little road** (9×5 squares, few obstacles, no traps at first) and
**Big road** (12×6 squares, with traps from the start). Every map is random,
always has a way through, and gets a little harder each time you finish one.

Two modes, chosen under the sizes:

- **Easy**: there's always a way round, so power-ups only help.
- **Hard**: a river, rock wall, ditch or hedge runs right across the board, and you
  need the bridge, hammer, dirt pile or key to get past. Later maps have two walls,
  with the second power-up waiting between them. A used power-up's bubble
  comes back, so spending it in the wrong place never leaves you stuck.

Music plays while you drive and goes quiet while the game talks. There are
three songs, and each new map plays the next: "Bulldozer bounce", "Digger
boogie" (faster, with a walking bass) and "Sunny stroll" (slower and gentler).
The next builder on the same map keeps its song.
The **Music** button on the title screen turns it off or on (press OK on it).
The Easy/Hard and music choices are remembered.

`web/index.html` is the whole game: one self-contained page.

## Play in a browser

Run this from this folder (`road-builder/`):

```
python -m http.server 8000 --directory web
```

Then open http://localhost:8000.

## Build the TV app

Needs JDK 17 (via `mise.toml`) and the Android SDK (platform 35, build-tools).

```
cd android
mise exec -- ./gradlew assembleDebug
adb connect <tv-ip>:5555
adb install -r app/build/outputs/apk/debug/app-debug.apk
```

The app shows up in the TV's Apps row as **Road builder**. See
[the freeze dance README](../freeze-dance-godot/README.md#install-on-the-tv) for
turning on developer options and adb on the TV.
