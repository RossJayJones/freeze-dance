extends RefCounted
## What the game needs to know about the four places while it runs. The painting is in scenery.gd, which only the baking
## needs.

const EYE := Vector3(0, 7.6, 30)        # where the camera is in the middle of its sweep
const U := 0.02                         # metres in one pixel of the old picture, at the depth where the game is played
const KEYS := ["forest", "winter", "desert", "christmas"]
## the sun and the shade on the characters, and the shadow on the ground
const LIGHT := {
	forest = [Vector3(1.0, 0.985, 0.93), Vector3(0.75, 0.70, 0.72), Vector4(0.24, 0.20, 0.08, 0.40)],
	winter = [Vector3(1.0, 1.0, 1.0), Vector3(0.74, 0.78, 0.88), Vector4(0.30, 0.42, 0.55, 0.40)],
	desert = [Vector3(1.0, 0.97, 0.90), Vector3(0.80, 0.68, 0.66), Vector4(0.45, 0.24, 0.10, 0.38)],
	christmas = [Vector3(1.0, 0.95, 0.93), Vector3(0.68, 0.67, 0.86), Vector4(0.28, 0.28, 0.52, 0.42)]}

## the shelter: where it stands in the old picture, and the parts of it that move, in its own drawing
const HOME := Vector2(1498, 760)
const DOOR := 46.0                      # half the barn's doorway
const PALMS := [Vector2(-126, -190), Vector2(108, -210)]
const CHIMNEY := Vector3(61, -268, -60)

static func home_at() -> Transform3D:
	var d := deep(HOME.y)
	var k := (EYE.z + d) / EYE.z
	return Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3((HOME.x - 800) * U * k, 0, -d))


## A spot in the old picture, put at some depth behind the plane the game is played on
static func place(px: float, py: float, d: float) -> Vector3:
	var k := (EYE.z + d) / EYE.z * U
	return Vector3((px - 800) * k, EYE.y + (450 - py) * k, -d)


## How deep the flat ground is where it's painted at height py
static func deep(py: float) -> float:
	return EYE.y * EYE.z / ((py - 450) * U) - EYE.z


static func ground(px: float, py: float, up := 0.0) -> Vector3:
	var p := place(px, py, deep(py))
	p.y = up
	return p
