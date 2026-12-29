extends RefCounted
## What the game needs to know about the machines while it runs. The drawing is in machines.gd, which only the baking needs.

## bones: 1 main rotor, 2 tail rotor, 3 pilot, 4 tail, 5 speed lines, 6 smear
const MAST := Vector2(151, 34)
const TAIL_HUB := Vector2(16, 56)
const PILOT := Vector2(195, 90)
## where the five geese are, in their drawing
const GEESE := [[152, 53], [106, 27], [106, 79], [60, 1], [60, 105]]
