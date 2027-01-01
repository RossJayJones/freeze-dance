extends RefCounted
## Where things are. The game is laid out on the first version's stage, 1600 x 900, and one square of the sea is one metre.
##
## The camera looks straight down through a shifted lens. That keeps the sea an exact, undistorted grid, so that the
## squares and the arrows match the screen, while anything tall leans up the screen as in a pop-up book. Animals, huts and
## so on are also tipped back to face the camera (LEAN).

const Levels := preload("res://scripts/levels.gd")
const T := 83.0
const HIGH := 40.0                       # how far up the camera is
const SOUTH := 21.0                      # and how far down the page from the middle: more shows more of the fronts of things
const LEAN := -0.80                      # radians that upright things are tipped back
const UNIT := 1.0 / 128.0                # the drawings are 128 to a square
const LAND := 26.0 * UNIT                # how high the islands are


## The middle of the stage is the middle of the world, but squares keep to whole metres so that the sea's shader finds them
static func at(sx: float, sy: float, up := 0.0) -> Vector3:
	return Vector3((sx - Levels.OX) / T, up, (sy - Levels.OY) / T)


## The middle of square (i, j)
static func sq(i: float, j: float, up := 0.0) -> Vector3:
	return Vector3(i + 0.5, up, j + 0.5)


static func stage(p: Vector3) -> Vector2:
	var c := at(800, 450)
	var k := HIGH / (HIGH - p.y)
	var foot := Vector2(c.x, c.z + SOUTH)
	var f := foot + (Vector2(p.x, p.z) - foot) * k
	return Vector2(f.x * T + Levels.OX, f.y * T + Levels.OY)


## The spot at height up that shows at a place on the stage
static func under(s: Vector2, up: float) -> Vector3:
	var c := at(800, 450)
	var k := (HIGH - up) / HIGH
	var foot := Vector2(c.x, c.z + SOUTH)
	var g := at(s.x, s.y)
	var f := foot + (Vector2(g.x, g.z) - foot) * k
	return Vector3(f.x, up, f.y)


static func camera() -> Camera3D:
	var c := Camera3D.new()
	c.rotation.x = -PI / 2
	c.position = at(800, 450) + Vector3(0, HIGH, SOUTH)
	c.keep_aspect = Camera3D.KEEP_HEIGHT
	look(c, Vector2(800, 450), 900.0)
	return c


## Show this much of the stage, top to bottom, with this spot in the middle. The camera stays where it is and only its lens
## shifts, so things lean just the same on every screen.
static func look(c: Camera3D, mid: Vector2, high: float):
	var near := 20.0
	c.set_frustum(high / T * near / HIGH, Vector2(mid.x - 800.0, SOUTH * T - (mid.y - 450.0)) / T * near / HIGH, near, 60.0)


static func lean() -> Basis:
	return Basis(Vector3.RIGHT, LEAN)


static func flat() -> Basis:
	return Basis(Vector3.RIGHT, -PI / 2)
