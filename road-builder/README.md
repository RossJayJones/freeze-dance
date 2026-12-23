# Road builder

Drive a bulldozer from the road on the left edge of the screen to the house
on another edge. The bulldozer lays road behind it as it goes. Made for a TV
remote: arrow keys and one OK button.

- Arrows drive one square at a time. OK honks the horn.
- Rocks block the way: the bulldozer bumps and stays put.
- Water and holes are traps: drive in and you lose a hard hat, then the
  bulldozer pops back to where it was.
- Each builder has 5 hard hats. When they run out, the turn ends with
  "Great try!" and the next builder starts the same map.
- Reach the house and a car drives along your new road. Then comes a new map.

Two sizes: **Little road** (9×5 squares, few obstacles, no traps at first) and
**Big road** (12×6 squares, with traps from the start). Every map is random,
always has a way through, and gets a little harder each time you finish one.

`web/index.html` is the whole game: one self-contained page.

## Play in a browser

Run this from this folder (`road-builder/`):

```
python -m http.server 8000 --directory web
```

Then open http://localhost:8000.

## TV app

Not made yet. When it is, it'll copy `../freeze-dance/android/` as described
in [AGENTS.md](../AGENTS.md).
