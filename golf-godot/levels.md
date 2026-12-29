# Golf courses

How to edit (it's fine on a phone, on github.com):
- "## Course:" and a name starts a course. A round plays its first 3 holes.
- Each hole starts with "Hole:" and a name, then "Par:" and a number.
- Then the map: one line per row of squares, using only these marks:
    .  grass
    S  the tee, where the ball starts (one per hole)
    H  the hole with its flag (one per hole)
    ^  a tree
    :  sand
    ~  water
- Rows can be different lengths: short rows are filled with grass.
- Keep the tee no more than 10 squares across and 10 squares up or down
  from the hole, so every count stays at 10 or below.
- Shots go up, down, left or right. Putter 1 to 3 (rolls), Iron 3 to 6
  and Driver 6 to 10 (both fly), Sand wedge 1 to 3 (flies, used in sand).
- The game checks every hole can be finished. A hole it can't finish is
  left out, and a par lower than the fewest shots possible is raised.
- Courses go from gentle to tricky, top to bottom.
- The game looks for the newest copy of this file on GitHub (the main branch)
  each time it starts, so a change made there reaches the TV by itself.
- This file is public: never put names, ages, addresses or other personal
  details in it.

## Course: Daisy Meadow

Hole: Hello hole
Par: 2
^..........^
............
..S.....H...
............
^....::....^

Hole: Over the sand
Par: 2
^.............^
...............
.S.......:H....
.........::....
^.............^

Hole: Round the corner
Par: 3
^.........^^
..........H.
...^^^^.....
...^^^^.....
...^^^^.....
.S..........
^..........^

## Course: Lily Pond

Hole: Frog pond
Par: 2
^..........^
.....~~.....
.S...~~...H.
.....~~.....
^..........^

Hole: Duck lake
Par: 2
^.......^
...H.....
.........
..:::....
.........
.........
.~~~~~~~.
.~~~~~~~.
.........
...S.....
^.......^

Hole: Lily corner
Par: 3
^............^
.S..........:.
............::
.^^^^^^^^.....
.^^^^^^^^.....
..........~~~.
..........~~~.
...........H..
^.............

## Course: Pine Woods

Hole: Zig zag
Par: 4
^^^^^^^^^^^^^^
^S......:..^.^
^.^^^^^^^^^..^
^.^~~~~~~~^..^
^.^^^^^^^^^..^
^~........:H.^
^^^^^^^^^^^^^^

Hole: Sandy bend
Par: 3
^.........^
.H........
.::.......
..........
.......^^.
.......^^.
..........
.:::......
..........
........S.
^.........^

Hole: Big finish
Par: 4
^^...............^
...S.........^....
..........~~~~....
....^^....~~~~....
....^^....~~~~....
..........~~~~....
..................
.::...........^...
.::.........::....
...~.........H....
^^...............^
