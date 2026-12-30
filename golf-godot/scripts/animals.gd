extends RefCounted
## Every animal: the four golfers, the mole, the frog and the duck. Each is a few big plain blocks on a grid of a tenth of
## a square, the same as the trees, in two to four flat colours. An animal is told by its outline and one or two things
## about it (ears, tail, beak), so keep it that way: no mouths, no whites to the eyes, nothing rounded off in steps.
## They face +z, towards the camera. A golfer is one mesh whose parts (tail, head, arms ...) are moved by rig.gd.

const Vox := preload("res://scripts/vox.gd")
const Shape := preload("res://scripts/shape.gd")
const S := 0.1

enum {BODY, HEAD, GRIP, PUTTER, IRON, DRIVER, WEDGE, ARM_L, ARM_R, TAIL, FOOT_L, FOOT_R, EYES, PARTS}

const CAP := Color(0.85, 0.28, 0.23, 0.75)       # alpha .75 and .5 are swapped for the player's own colours
const BRIM := Color(0.56, 0.16, 0.13, 0.5)
const DARK := Color("3b2723")
const INK := Color("2b1d16")
const WHITE := Color("fffaf0")
const PINK := Color("f0a197")
const STEEL := Color("c3cad2")
const GOLD := Color("dcae5a")
const WOOD := Color("8b4a2e")

const KINDS := ["fox", "bear", "rabbit", "penguin"]
const NAMES := {fox = "Fox", bear = "Bear", rabbit = "Rabbit", penguin = "Penguin"}
## Where each part turns, in blocks. side: where the body stops and the arms start. club: how far out the club's head is
const PIVOT := {
	fox = {head = Vector3(0, 6, 0), arm = Vector3(0, 6, 0), side = 3.0, club = 5.2, tail = Vector3(0, 3, -2), eyes = 9.1},
	bear = {head = Vector3(0, 6, 0), arm = Vector3(0, 6, 0), side = 4.0, club = 6.2, tail = Vector3(0, 3, -2), eyes = 9.1},
	rabbit = {head = Vector3(0, 6, 0), arm = Vector3(0, 6, 0), side = 3.0, club = 5.2, tail = Vector3(0, 3, -2), eyes = 9.1},
	penguin = {head = Vector3(0, 6, 0), arm = Vector3(0, 6, 0), side = 4.0, club = 5.7, tail = Vector3(0, 2, -2), eyes = 9.1}}


## A plain block between two corners, turned about a place if need be. Positions are in blocks, and needn't be whole.
static func _block(s: Shape, part: int, a: Vector3, b: Vector3, col: Color, about := Vector3.ZERO, turn := Basis.IDENTITY):
	var from := s.v.size()
	s.box(a * S, b * S, col, 1.0, part)
	for i in range(from, s.v.size()):          # the sun is off to one side, so the front gets a little extra light: faces matter most
		if s.n[i].z > 0.5:
			s.uv[i].x = 1.3
	if turn != Basis.IDENTITY:
		for i in range(from, s.v.size()):
			s.v[i] = turn * (s.v[i] - about * S) + about * S
			s.n[i] = turn * s.n[i]


## The same on both sides of the middle
static func _pair(s: Shape, part: int, a: Vector3, b: Vector3, col: Color):
	_block(s, part, a, b, col)
	_block(s, part, Vector3(-b.x, a.y, a.z), Vector3(-a.x, b.y, b.z), col)


## Two dark squares, just proud of the face so that they can be squashed shut
static func _eyes(s: Shape, x: float, y: float, z: float, part := EYES):
	_pair(s, part, Vector3(x, y - 0.65, z - 0.5), Vector3(x + 1.2, y + 0.65, z + 0.12), INK)


## A cap is one block on top of the head, in the player's colour, and one for the brim. It's smaller than the head: the
## camera looks down on them, and has to see the animal round it.
static func _cap(s: Shape, part: int, wide: float, y: float, back: float, front: float):
	_block(s, part, Vector3(-wide, y, back), Vector3(wide, y + 1.6, front), CAP)
	_block(s, part, Vector3(-wide, y, front), Vector3(wide, y + 0.6, front + 1.8), BRIM)


## The arm that holds the club, the four clubs, and the arms by themselves. The club is held out in front on the right.
static func _arms(s: Shape, k: Dictionary, fur: Color, paw: Color, thick := 2.0):
	var side: float = k.side + 0.05
	var mid := -side - thick / 2.0
	var top := Vector3(mid, 5.6, 0)
	var fore := Basis(Vector3.RIGHT, deg_to_rad(-42.0))
	_block(s, GRIP, Vector3(-side - thick, 2.6, -1), Vector3(-side, 6.0, 1), fur, top, fore)
	_block(s, GRIP, Vector3(-side - thick, 1.6, -1), Vector3(-side, 2.6, 1), paw, top, fore)
	var hand := top + fore * Vector3(0, -3.4, 0)
	var foot := Vector3(mid, 0.4, 4.4)
	var way := (hand - foot).normalized()
	var turn := Basis(Quaternion(Vector3.UP, way))
	var long := (hand - foot).length()
	for i in 4:
		var part := PUTTER + i
		_block(s, part, foot + Vector3(-0.3, 0, -0.3), foot + Vector3(0.3, long + 2.0, 0.3), STEEL, foot, turn)
		_block(s, part, foot + Vector3(-0.4, long - 0.4, -0.4), foot + Vector3(0.4, long + 2.6, 0.4), DARK, foot, turn)
		var x: float = -k.club
		match i:
			0: _block(s, part, Vector3(x - 1.6, 0, 3.9), Vector3(x + 1.6, 0.9, 4.9), STEEL)
			1: _block(s, part, Vector3(x - 1.3, 0, 4.0), Vector3(x + 1.3, 2.0, 4.8), STEEL)
			2: _block(s, part, Vector3(x - 1.7, 0, 3.2), Vector3(x + 1.7, 2.1, 5.2), WOOD)
			3: _block(s, part, Vector3(x - 1.5, 0, 4.0), Vector3(x + 1.5, 2.8, 4.8), GOLD)
	for j in 2:
		var a := side if j == 0 else -side - thick
		_block(s, ARM_L + j, Vector3(a, 2.6, -1), Vector3(a + thick, 6.0, 1), fur)
		_block(s, ARM_L + j, Vector3(a, 1.6, -1), Vector3(a + thick, 2.6, 1), paw)


static func _feet(s: Shape, x: float, col: Color, high := 2.0, front := 1.5):
	_block(s, FOOT_L, Vector3(x, 0, -1), Vector3(x + 2, high, front), col)
	_block(s, FOOT_R, Vector3(-x - 2, 0, -1), Vector3(-x, high, front), col)


static func fox() -> Shape:
	var s := Shape.new()
	var F := Color("e67c32")
	var L := Color("fff3dc")
	_feet(s, 0.7, DARK)
	_block(s, BODY, Vector3(-3, 2, -2), Vector3(3, 6, 2), F)
	_block(s, BODY, Vector3(-1.5, 2.6, 1), Vector3(1.5, 5.9, 2.12), L)
	_block(s, HEAD, Vector3(-4, 6, -3), Vector3(4, 11.5, 3), F)
	_block(s, HEAD, Vector3(-4.12, 5.9, 0.5), Vector3(4.12, 7.6, 3.12), L)      # white cheeks
	_block(s, HEAD, Vector3(-1.3, 5.9, 3), Vector3(1.3, 7.8, 5.4), L)
	_block(s, HEAD, Vector3(-0.7, 7.1, 4.6), Vector3(0.7, 8.1, 5.7), INK)
	_cap(s, HEAD, 2.4, 11.5, -2, 2.6)
	_pair(s, HEAD, Vector3(2.5, 11.5, -1.5), Vector3(4.5, 14, 0), F)
	_pair(s, HEAD, Vector3(3, 14, -1.5), Vector3(4.5, 15.2, 0), DARK)
	_eyes(s, 1.9, 9.1, 3)
	var up := Basis(Vector3.BACK, deg_to_rad(-38.0)) * Basis(Vector3.RIGHT, deg_to_rad(-20.0))
	var root := Vector3(1, 3, -3)
	_block(s, TAIL, Vector3(-0.5, 2.5, -4.5), Vector3(2.5, 8.0, -1.5), F, root, up)
	_block(s, TAIL, Vector3(-0.5, 8.0, -4.5), Vector3(2.5, 10.5, -1.5), L, root, up)
	_arms(s, PIVOT.fox, F, DARK)
	return s


static func bear() -> Shape:
	var s := Shape.new()
	var F := Color("9a623a")
	var L := Color("dcae80")
	_feet(s, 1.2, F.darkened(0.25))
	_block(s, BODY, Vector3(-4, 2, -2.5), Vector3(4, 6, 2.5), F)
	_block(s, BODY, Vector3(-2, 2.6, 1), Vector3(2, 5.9, 2.62), L)
	_block(s, HEAD, Vector3(-4.5, 6, -3), Vector3(4.5, 11.5, 3), F)
	_block(s, HEAD, Vector3(-1.7, 6.4, 2), Vector3(1.7, 8.6, 4.2), L)
	_block(s, HEAD, Vector3(-0.8, 7.7, 3), Vector3(0.8, 8.7, 4.5), INK)
	_cap(s, HEAD, 2.6, 11.5, -2, 2.6)
	_pair(s, HEAD, Vector3(3.2, 10.5, -1.5), Vector3(5.4, 12.9, 0), F)
	_eyes(s, 2.1, 9.1, 3)
	_block(s, TAIL, Vector3(-1, 2.6, -3.5), Vector3(1, 4.4, -2.4), F)
	_arms(s, PIVOT.bear, F, F.darkened(0.25))
	return s


static func rabbit() -> Shape:
	var s := Shape.new()
	var F := Color("ecdcc0")
	_feet(s, 0.7, WHITE)
	_block(s, BODY, Vector3(-3, 2, -2), Vector3(3, 6, 2), F)
	_block(s, HEAD, Vector3(-3.5, 6, -3), Vector3(3.5, 11.5, 3), F)
	_block(s, HEAD, Vector3(-0.7, 7.3, 2), Vector3(0.7, 8.3, 3.7), PINK)
	_cap(s, HEAD, 2.4, 11.5, -1, 2.6)
	_pair(s, HEAD, Vector3(0.8, 11.5, -2.8), Vector3(2.8, 18.5, -1.3), F)      # tall ears, behind the cap
	_pair(s, HEAD, Vector3(1.3, 12.5, -2), Vector3(2.3, 17.7, -1.18), PINK)
	_eyes(s, 1.7, 9.1, 3)
	_block(s, TAIL, Vector3(-1.2, 2.2, -4), Vector3(1.2, 4.6, -1.9), WHITE)
	_arms(s, PIVOT.rabbit, F, WHITE)
	return s


static func penguin() -> Shape:
	var s := Shape.new()
	var K := Color("3f4c6b")
	var O := Color("f59a35")
	_feet(s, 0.8, O, 1.0, 3.0)
	_block(s, BODY, Vector3(-4, 1, -2.5), Vector3(4, 6, 2.5), K)
	_block(s, BODY, Vector3(-3, 1.4, 1), Vector3(3, 5.9, 2.62), WHITE)
	_block(s, HEAD, Vector3(-4, 6, -3), Vector3(4, 11.5, 3), K)
	_block(s, HEAD, Vector3(-3, 5.9, 1), Vector3(3, 10.1, 3.12), WHITE)
	_block(s, HEAD, Vector3(-1, 7, 3), Vector3(1, 8.3, 5.2), O)
	_cap(s, HEAD, 2.6, 11.5, -2, 2.6)
	_eyes(s, 1.4, 9.1, 3.12)
	_block(s, TAIL, Vector3(-1.5, 1, -4), Vector3(1.5, 2.4, -2.4), K)
	_arms(s, PIVOT.penguin, K, K, 1.0)
	return s


# ---------------------------------------------------------------- the others

const MOLE := Color("7f6b6e")


## The mole caddie from the waist up, in a golf cap. His waving paw is a shape of its own.
static func mole() -> Shape:
	var s := Shape.new()
	_block(s, 0, Vector3(-4, -1, -3), Vector3(4, 9.4, 3), MOLE)
	_block(s, 0, Vector3(-1.5, 4, 2), Vector3(1.5, 6, 5), PINK)                      # a big pink nose
	_eyes(s, 2, 7.2, 3, 0)
	_cap(s, 0, 2.6, 9.4, -3, 1.2)            # well back, or the brim hides his eyes from the camera
	_block(s, 0, Vector3(-6.4, 1.6, 1), Vector3(-4.1, 3.6, 4), PINK)
	return s


static func mole_paw() -> Shape:           # turns at its own (0, 0, 0)
	var s := Shape.new()
	_block(s, 0, Vector3(-1, 0, -1), Vector3(1, 2.6, 1), MOLE)
	_block(s, 0, Vector3(-1.2, 2.6, -1.2), Vector3(1.2, 5, 1.2), PINK)
	return s


static func mound() -> Shape:
	var s := Shape.new()
	_block(s, 0, Vector3(-8, 0, -6), Vector3(8, 1.3, 7), Color("83532f"))
	_block(s, 0, Vector3(-6.5, 1.3, -5), Vector3(6.5, 2.6, 5.5), Color("9a673f"))
	return s


static func frog() -> Shape:
	var s := Shape.new()
	var G := Color("7fbf45")
	var D := Color("5c9a3c")
	_block(s, 0, Vector3(-3.5, 0.6, -3), Vector3(3.5, 5, 3), G)
	_block(s, 0, Vector3(-3.62, 0.5, 2), Vector3(3.62, 2.6, 3.12), Color("e4efa8"))
	_pair(s, 0, Vector3(3, 0, -3.12), Vector3(5, 2.6, 1), D)
	_pair(s, 0, Vector3(2.4, 0, 1), Vector3(4.6, 0.9, 4), D)
	_pair(s, 0, Vector3(1, 4.6, 0.8), Vector3(3.6, 7.6, 3.4), Color("9fdc62"))
	_pair(s, 0, Vector3(2.3, 5.7, 2.2), Vector3(3.72, 7, 3.52), INK)              # round the corner, like the duck's
	return s


static func duck() -> Shape:               # it turns to face the way it goes
	var s := Shape.new()
	var W := Color("fffaf0")
	var B := Color("e9dcc0")                    # the body is a shade darker, so that the head stands out from above
	var O := Color("f59a35")
	_block(s, 0, Vector3(-3, 0, -4.5), Vector3(3, 4, 3), B)
	_block(s, 0, Vector3(-1.5, 3, -6), Vector3(1.5, 5, -4), W)
	_pair(s, 0, Vector3(3, 1.2, -3), Vector3(3.6, 3.4, 1.4), W)
	_block(s, 0, Vector3(-2.2, 4, -0.4), Vector3(2.2, 9, 4), W)
	_block(s, 0, Vector3(-1.7, 5.2, 4), Vector3(1.7, 6.4, 6.6), O)
	_pair(s, 0, Vector3(1.2, 7, 2.9), Vector3(2.32, 8.2, 4.12), INK)         # round the corner, to be seen from the front and the side
	return s


static func golfer(kind: String) -> ArrayMesh:
	match kind:
		"fox": return fox().mesh()
		"bear": return bear().mesh()
		"rabbit": return rabbit().mesh()
	return penguin().mesh()
