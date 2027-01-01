extends RefCounted
## Every solid thing in the game, in code, made with kit.gd: a square of the board is 100 across, x is east, y up and z south.
## Vehicles face east. Animals that stay put face south, towards us. Each function gives back a Kit.

const Kit := preload("res://scripts/kit.gd")
const RED := "cf4a2f"
const CREAM := "fbf0d6"
const MUST := "e8b33a"
const TEAL := "2f7470"
const DARK := "3b2f2a"
const IRON := "5b4c42"
const STEEL := "b9b0a0"
const WOOD := "b5834f"
const WOODD := "8a5e38"
const SKIN := "f1c49a"
const SOIL := "8a5f3a"
const EYE := "fffaf0"
const LEAF := "5f7d45"
const V := Vector3.ZERO

# the bulldozer's bones
enum {BODY, BLADE, HEAP, DRIVER, HEAD, ARM_R, ARM_L, FLAP, EYES, TOP, BOTTOM, FRONT, REAR}
# a sleeper's
enum {S_STILL, S_BODY, S_HEAD, S_SHUT, S_OPEN, S_JAW, S_TAIL}
# the car's
enum {C_BODY, C_WHEEL_F, C_WHEEL_B, C_HAND}

const PITCH := 10.21                     # from one track plate to the next: a quarter of the way round a wheel's half turn
const TRACK_R := 13.0


## Something flat and round drawn on a sphere's surface isn't worth the sums: eyes are balls sunk into the face
static func _eyes(k: Kit, at: Vector3, gap: float, r: float, white: int, look := Vector3(0.35, 0.1, 0)):
	for s in [-1.0, 1.0]:
		k.bone = white
		k.ink(EYE, 1.6)
		k.ball(at + Vector3(0, 0, gap * s), Vector3(r * 0.55, r * 1.15, r), 10, 6)
		k.ink("2b1d16", 0.0)
		k.ball(at + Vector3(r * 0.36, look.y * r, gap * s * 0.92), Vector3(r * 0.34, r * 0.72, r * 0.62), 8, 5)
		k.lit = false
		k.ink("ffffff", 0.0)
		k.ball(at + Vector3(r * 0.66, r * 0.45, gap * s * 0.92 - r * 0.2), r * 0.18, 5, 4)
		k.lit = true


# ---------------------------------------------------------------- the bulldozer

static func dozer() -> Kit:
	var k := Kit.new()
	k.detail = 0.85
	k.floor_ = 0.0
	# ---- the tracks: a frame, wheels, and plates that run round it
	k.bone = BODY
	for s in [-1.0, 1.0]:
		var z: float = 28.0 * s
		k.ink(DARK, 3.4)
		k.extrude(_stadium(-25.5, 25.5, 14.0, 11.0), z - 7, z + 7, 1.0, Kit.SIDE)
		k.ink(IRON, 2.0)
		k.box(Vector3(0, 15, z + 8.0 * s), Vector3(44, 9, 4), 1.5)
		for x in [-25.5, 25.5]:
			k.ink("a89883", 2.0)
			k.lathe(Vector3(x, 14, z + 6.5 * s), [Vector2(8.5, 0), Vector2(8.5, 3), Vector2(6.5, 4.5), Vector2(0, 4.5)], 10, true, Vector3(0, 0, s))
			k.ink(MUST, 1.4)
			k.lathe(Vector3(x, 14, z + 10.6 * s), [Vector2(3.6, 0), Vector2(3.0, 2), Vector2(0, 2)], 8, true, Vector3(0, 0, s))
		for x in [-13.0, 0.0, 13.0]:
			k.ink("a89883", 1.4)
			k.lathe(Vector3(x, 8, z + 6.5 * s), [Vector2(4.6, 0), Vector2(4.6, 3), Vector2(0, 3.6)], 8, true, Vector3(0, 0, s))
		k.ink("6d5e52", 1.8)
		for i in 5:                      # along the top, going forwards, and along the bottom, going back
			k.bone = TOP
			_plate(k, Vector3(-25.5 + PITCH * i, 14 + TRACK_R, z), 0.0)
			k.bone = BOTTOM
			_plate(k, Vector3(25.5 - PITCH * i, 14 - TRACK_R, z), 180.0)
		for i in 4:
			var a := PI * i / 4
			k.bone = FRONT
			_plate(k, Vector3(25.5 + sin(a) * TRACK_R, 14 + cos(a) * TRACK_R, z), -rad_to_deg(a))
			k.bone = REAR
			_plate(k, Vector3(-25.5 - sin(a) * TRACK_R, 14 - cos(a) * TRACK_R, z), 180.0 - rad_to_deg(a))
	# ---- the hull
	k.bone = BODY
	k.ink("ffffff", 3.4, 2)
	k.box(Vector3(-6, 25, 0), Vector3(66, 18, 36), 2.5)
	k.ink("ffffff", 3.6, 1)              # the bonnet
	k.extrude([Vector2(3, 26), Vector2(37, 26), Vector2(38.5, 40), Vector2(36, 50), Vector2(29, 54), Vector2(3, 55)], -18, 18, 3.5, Kit.SIDE)
	k.ink(CREAM, 0.0)                    # a stripe along its sides, and louvres
	for s in [-1.0, 1.0]:
		var ax := Basis(Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, s))
		k.ink(CREAM, 0.0)
		k.decal([Vector2(4, 31), Vector2(37, 31), Vector2(38, 37), Vector2(4, 37)], ax, 18.3)
		k.ink(DARK, 0.0)
		for i in 4:
			k.decal(Kit.rect(11 + i * 5.2, 40.5, 13.4 + i * 5.2, 49), ax, 18.3)
	k.ink("ffffff", 0.0, 3)              # a shine along the top
	k.decal(Kit.rounded(7, -14, 26, -10.5, 1.6), Kit.UP, 55.35)
	k.ink("ffffff", 3.0, 2)              # mudguards
	for s in [-1.0, 1.0]:
		k.box(Vector3(-13, 32.5, 27.0 * s), Vector3(44, 4.5, 21), 1.8)
	k.ink(DARK, 2.2)                     # the grille and two lamps
	k.box(Vector3(38.2, 38, 0), Vector3(3, 17, 23), 1.0)
	k.ink("cfc4b0", 0.0)
	for i in 4:
		k.box(Vector3(39.9, 32.5 + i * 3.8, 0), Vector3(1.2, 1.5, 20), 0.2)
	for s in [-1.0, 1.0]:
		k.ink(IRON, 2.0)
		k.lathe(Vector3(28, 57, 13.0 * s), [Vector2(0, 0), Vector2(4.6, 0.5), Vector2(6, 4), Vector2(6, 9)], 10, false, Vector3(1, 0.12, 0).normalized())
		k.lit = false
		k.ink("fff3c4", 0.0)
		k.lathe(Vector3(28, 57, 13.0 * s), [Vector2(5.0, 9.2), Vector2(0, 9.6)], 10, false, Vector3(1, 0.12, 0).normalized())
		k.lit = true
	k.ink(IRON, 2.6)                     # the chimney, with a flap that rattles, and an air filter
	k.lathe(Vector3(20, 52, -9), [Vector2(4.6, 0), Vector2(4.6, 9), Vector2(3.2, 11), Vector2(3.2, 27), Vector2(0, 27)], 9, true)
	k.bone = FLAP
	k.ink("8c7f72", 2.0)
	k.box(Vector3(20, 80.4, -9), Vector3(9, 2, 8), 0.6)
	k.bone = BODY
	k.ink("ffffff", 2.4, 2)
	k.lathe(Vector3(12, 53, 9), [Vector2(3, 0), Vector2(3, 5), Vector2(6.4, 6), Vector2(6.4, 12), Vector2(4, 14), Vector2(0, 14)], 10, true)
	# ---- where he sits: a floor, low sides, a seat, a dashboard, levers, and a hoop behind with a lamp on it
	k.ink("ffffff", 3.0, 1)
	k.box(Vector3(-37, 40, 0), Vector3(8, 18, 40), 2.5)
	for s in [-1.0, 1.0]:
		k.extrude([Vector2(-36, 33), Vector2(4, 33), Vector2(4, 50), Vector2(-8, 44), Vector2(-26, 43), Vector2(-36, 49)], 17.0 * s, 21.5 * s, 1.4, Kit.SIDE)
	k.ink("7a4a2a", 2.6)
	k.box(Vector3(-21, 40, 0), Vector3(20, 9, 24), 3.0)
	k.box(Vector3(-30.5, 53, 0), Vector3(6.5, 26, 24), 2.8)
	k.ink(DARK, 2.4)
	k.box(Vector3(4.5, 55, 0), Vector3(5, 7, 26), 1.6)
	k.ink(IRON, 1.8)
	k.pipe([Vector3(-4, 40, 9), Vector3(0, 57, 11)], 1.5, 6)
	k.ink(RED, 1.8)
	k.ball(Vector3(0.4, 59, 11.2), 3.2, 8, 5)
	k.ink(IRON, 2.8)
	k.pipe([Vector3(-38, 46, -18), Vector3(-39, 84, -18), Vector3(-38.6, 89, -14), Vector3(-38.6, 90, 0), Vector3(-38.6, 89, 14), Vector3(-39, 84, 18), Vector3(-38, 46, 18)], 2.5, 7)
	k.ink("e0822e", 2.4)
	k.lathe(Vector3(-38.6, 92, 0), [Vector2(5.4, 0), Vector2(5.4, 5), Vector2(3.4, 8.4), Vector2(0, 9)], 10, false)
	# ---- the claw at the back
	k.ink(IRON, 2.6)
	k.box(Vector3(-45, 25, 0), Vector3(9, 7, 30), 1.6)
	for z in [-10.0, 10.0]:
		k.extrude([Vector2(-51, 27), Vector2(-45, 27), Vector2(-46, 12), Vector2(-50, 5), Vector2(-51, 14)], z - 2.4, z + 2.4, 0.6, Kit.SIDE)
	# ---- the blade on its arms
	k.bone = BLADE
	k.ink("ffffff", 2.6, 2)
	for s in [-1.0, 1.0]:
		k.extrude([Vector2(-4, 12), Vector2(44, 9), Vector2(44, 16), Vector2(-4, 19)], 38.6 * s, 43.0 * s, 1.2, Kit.SIDE)
	k.ink("ffffff", 3.6, 1)
	var back := [Vector2(51, 3), Vector2(46.5, 12), Vector2(45.5, 22), Vector2(47.5, 32), Vector2(52, 40)]
	var front := [Vector2(56, 40), Vector2(51.5, 32), Vector2(49.5, 22), Vector2(50.5, 12), Vector2(55.5, 2)]
	k.extrude(back + front, -45, 45, 1.2, Kit.SIDE)
	k.ink("d8d0c0", 0.0)                 # its worn steel face, and an edge that has scraped a lot of ground
	for i in 3:
		var a: Vector2 = front[i + 1]
		var b: Vector2 = front[i + 2] if i < 3 else front[-1]
		var nn := Vector3(b.y - a.y, 0, 0)
		nn = Vector3(absf(b.y - a.y), -(b.x - a.x) * signf(b.y - a.y) * -1.0, 0).normalized()
		k.face([Vector3(a.x + 0.5, a.y, -41), Vector3(a.x + 0.5, a.y, 41), Vector3(b.x + 0.5, b.y, 41), Vector3(b.x + 0.5, b.y, -41)], nn)
	k.ink(STEEL, 2.6)
	k.box(Vector3(54, 4.5, 0), Vector3(6, 7, 92), 1.4)
	k.bone = HEAP
	k.ink("8f6238", 2.6)
	k.rock(Vector3(62, 3, -4), Vector3(13, 19, 34), 4, 0.16, 11, 6, 0.0, 0.10)
	k.ink("a5733f", 2.2)
	for q in [[60, 14, -26, 8], [62, 16, 21, 9], [67, 9, 6, 7.5], [66, 6, -17, 6], [59, 19, 0, 7], [70, 4, 27, 5]]:
		k.rock(Vector3(q[0], q[1], q[2]), Vector3.ONE * q[3], int(q[3] * 7), 0.2, 6, 4, 0.0, 0.1)
	_driver(k)
	return k


static func _stadium(x0: float, x1: float, y: float, r: float) -> Array:
	var out := []
	for i in 7:
		var a := -PI / 2 + PI * i / 6
		out.append(Vector2(x1 + cos(a) * r, y + sin(a) * r))
	for i in 7:
		var a := PI / 2 + PI * i / 6
		out.append(Vector2(x0 + cos(a) * r, y + sin(a) * r))
	return out


static func _plate(k: Kit, at: Vector3, turn: float):
	k.xf = Transform3D(Basis(Vector3.BACK, deg_to_rad(turn)), at)
	k.box(Vector3(PITCH / 2, 0.4, 0), Vector3(PITCH * 0.80, 3.6, 19), 0.8)
	k.xf = Transform3D.IDENTITY


## The builder. Red cheeks, a proper moustache, and an orange jacket that can be seen from across the room.
static func _driver(k: Kit):
	k.bone = DRIVER
	var at := Vector3(-19, 45, 0)
	k.ink(TEAL, 2.4)
	k.box(at + Vector3(7, 1, 0), Vector3(16, 9, 20), 3.0)
	k.ink("e0782a", 3.0)
	k.lathe(at, [Vector2(0, 0), Vector2(11.5, 0), Vector2(12.6, 7), Vector2(11, 17), Vector2(6, 22), Vector2(0, 22)], 12, false)
	k.ink(CREAM, 0.0)
	k.lathe(at, [Vector2(12.9, 8), Vector2(12.4, 12)], 12, false)
	k.ink(SKIN, 1.8)
	k.bone = ARM_L
	_arm(k, at + Vector3(2, 17, 11), [Vector3(0, 0, 0), Vector3(7, -6, 5), Vector3(17, -3, 1)])
	k.bone = ARM_R
	_arm(k, at + Vector3(2, 17, -11), [Vector3(0, 0, 0), Vector3(7, -6, -5), Vector3(17, -3, -1)])
	# ---- his head, tipped back a little so that we see his face from up here
	k.bone = HEAD
	var h := at + Vector3(2, 31, 0)
	k.ink(SKIN, 3.0)
	k.ball(h, Vector3(12.5, 13, 13), 16, 10)
	k.ink("e9a987", 1.6)
	for s in [-1.0, 1.0]:                # ears
		k.ball(h + Vector3(-1, 0, 12.6 * s), Vector3(3, 4.2, 2.4), 8, 5)
	k.ink("f0a27c", 0.0)                 # rosy cheeks
	for s in [-1.0, 1.0]:
		k.ball(h + Vector3(9.6, -2.6, 7.2 * s), Vector3(2.4, 2.8, 3.2), 8, 5)
	k.ink("eaa680", 1.6)
	k.ball(h + Vector3(13.6, 1.2, 0), Vector3(3.8, 3.4, 4), 10, 6)
	k.ink("6e4226", 1.8)                 # moustache, eyebrows and the hair round the back
	for s in [-1.0, 1.0]:
		k.ball(h + Vector3(12.0, -3.6, 4.2 * s), Vector3(2.6, 2.5, 5.2), 10, 6, Vector3(18 * s, 0, 0))
		k.ball(h + Vector3(10.6, 9.6, 5.0 * s), Vector3(1.8, 1.5, 3.5), 8, 5, Vector3(16 * s, 0, 0))
	k.ball(h + Vector3(-3.4, 0.6, 0), Vector3(11.0, 9.0, 13.4), 14, 8)
	k.lit = true
	k.ink("a5402c", 0.0)                 # a grin under it
	k.ball(h + Vector3(10.4, -7.2, 0), Vector3(1.8, 2.0, 4.0), 8, 5)
	k.bone = EYES
	_eyes(k, h + Vector3(10.4, 4.0, 0), 4.7, 3.5, EYES)
	k.bone = BODY


static func _arm(k: Kit, at: Vector3, pts: Array):
	k.ink("e0782a", 2.2)
	k.pipe([at + pts[0], at + pts[1], at + pts[1].lerp(pts[2], 0.72)], [4.4, 4.2, 3.6], 8)
	k.ink(SKIN, 2.0)
	k.ball(at + pts[2], 3.9, 8, 6)


## Where the bones turn, for whoever moves them
const HEAD_AT := Vector3(-18, 66, 0)
const DRIVER_AT := Vector3(-19, 45, 0)
const ARM_R_AT := Vector3(-17, 62, -11)
const ARM_L_AT := Vector3(-17, 62, 11)
const EYES_AT := Vector3(-6.6, 80, 0)
const FLAP_AT := Vector3(16, 80, -9)
const BLADE_AT := Vector3(-2, 15, 0)
const HEAP_AT := Vector3(54, 0, 0)


## The five hats, sitting on his head
static func hat(i: int) -> Kit:
	var k := Kit.new()
	# the crown of his head, leaning back
	k.xf = Transform3D(Basis(Vector3.BACK, 0.20), Vector3(-19, 80.5, 0))
	match i:
		0:
			k.ink(MUST, 2.8)
			k.ball(Vector3(0, 3, 0), Vector3(14.6, 13, 14), 16, 10)
			k.lathe(V, [Vector2(0, 0.6), Vector2(17.4, 0.6), Vector2(17.4, 3.0), Vector2(13, 4)], 18, false)
			k.box(Vector3(13, 1.8, 0), Vector3(14, 2.2, 20), 1.0)
			k.ink("f8dc8c", 0.0)
			for z in [-5.5, 0.0, 5.5]:
				k.pipe([Vector3(11, 11, z * 0.8), Vector3(6, 14.6, z), Vector3(0, 16.0, z), Vector3(-7, 14.4, z)], 1.3, 5)
		1:
			k.ink(MUST, 2.6)
			var pts := []
			for s in 20:
				pts.append(1)
			for s in 10:
				var a := TAU * s / 10
				var b := TAU * (s + 1) / 10
				var m := (a + b) / 2
				var o := func(q: float, r: float, y: float) -> Vector3: return Vector3(cos(q) * r, y, sin(q) * r)
				k.face([o.call(a, 13.5, 1), o.call(b, 13.5, 1), o.call(b, 14.5, 9), o.call(m, 15.6, 19), o.call(a, 14.5, 9)], o.call(m, 1.0, 0.1))
				k.face([o.call(a, 12.0, 1), o.call(b, 12.0, 1), o.call(b, 13.0, 9), o.call(m, 14.6, 19), o.call(a, 13.0, 9)], -o.call(m, 1.0, -0.4))
			k.ink("f8dc8c", 1.6)
			k.lathe(V, [Vector2(14.6, 0), Vector2(15.4, 1.5), Vector2(14.8, 4)], 18, false)
			for s in 10:
				var m := TAU * (s + 0.5) / 10
				k.ink([RED, "3f7fa6", "3f9a86"][s % 3], 1.4)
				k.ball(Vector3(cos(m) * 15.7, 19.5, sin(m) * 15.7), 2.2, 6, 4)
				if s % 2 == 0:
					k.ball(Vector3(cos(m) * 14.6, 7.5, sin(m) * 14.6), 2.0, 6, 4)
			k.ink("8f2f45", 1.4)
			k.ball(Vector3(0, 3, 0), Vector3(12.4, 9, 12.4), 12, 7)
		2:
			k.ink("8b5a36", 2.8)
			k.lathe(V, [Vector2(0, 0.4), Vector2(14, 0), Vector2(23, 3.0), Vector2(26, 7.5), Vector2(25, 8.6), Vector2(21, 5.4), Vector2(13, 3.4)], 20, false)
			k.xf.basis = k.xf.basis * Basis.from_scale(Vector3(1.08, 1, 0.94))
			k.lathe(V, [Vector2(13.4, 2), Vector2(13.0, 10), Vector2(11, 18), Vector2(6, 19.5), Vector2(0, 16.0)], 14, false)
			k.ink(RED, 1.4)
			k.lathe(V, [Vector2(13.8, 3), Vector2(13.7, 7)], 14, false)
			k.ink(MUST, 1.2)
			k.box(Vector3(14, 5, 0), Vector3(1.6, 5, 6), 0.5)
		3:
			k.ink(TEAL, 2.6)
			k.lathe(V, [Vector2(13.4, 0.5), Vector2(0.6, 34)], 16, false)
			k.ink(CREAM, 0.0)
			for y in [6.0, 14.0, 22.0]:
				var r: float = 13.4 - (y - 0.5) * 12.8 / 33.5 + 0.4
				k.lathe(V, [Vector2(r, y), Vector2(r - 1.4, y + 3.6)], 16, false)
			k.ink(RED, 1.4)
			k.lathe(V, [Vector2(13.6, 0), Vector2(14.4, 1.4), Vector2(13.2, 2.8)], 16, false)
			k.ink(MUST, 2.0)
			k.rock(Vector3(0, 35, 0), Vector3.ONE * 5.6, 8, 0.25, 8, 5)
		4:
			k.ink("40342f", 2.8)
			k.ball(Vector3(-1, 3, 0), Vector3(14, 10, 14), 14, 8)
			k.xf = k.xf * Transform3D(Basis(Vector3.BACK, 0.5), Vector3(5, 0, 0))
			k.extrude([Vector2(-25, 5), Vector2(-15, 0.5), Vector2(0, -2), Vector2(15, 0.5), Vector2(25, 5), Vector2(18, 13), Vector2(9, 20), Vector2(0, 22), Vector2(-9, 20), Vector2(-18, 13)], 0.0, 6.0, 1.4, Kit.FRONT)
			k.ink(MUST, 0.0)
			k.line([Vector2(-22, 6), Vector2(-16.6, 12), Vector2(-8.4, 18.4), Vector2(0, 20.2), Vector2(8.4, 18.4), Vector2(16.6, 12), Vector2(22, 6)], 1.5, Kit.FRONT, 6.2)
			var ax := Kit.FRONT
			k.ink(CREAM, 0.0)
			k.decal(Kit.ring(0, 11.5, 4.4, 4.0, 12), ax, 6.6)
			k.decal(Kit.rect(-2.2, 6, 2.2, 9), ax, 6.6)
			k.line([Vector2(-8, 4), Vector2(8, 9)], 1.8, ax, 6.3)
			k.line([Vector2(-8, 9), Vector2(8, 4)], 1.8, ax, 6.3)
			k.ink("2b1d16", 0.0)
			k.decal(Kit.ring(-1.7, 11.6, 1.2, 1.4, 8), ax, 6.9)
			k.decal(Kit.ring(1.7, 11.6, 1.2, 1.4, 8), ax, 6.9)
	return k


# ---------------------------------------------------------------- the little car at the end

static func car() -> Kit:
	var k := Kit.new()
	k.detail = 0.8
	k.bone = C_BODY
	k.ink(TEAL, 3.2)
	k.extrude([Vector2(-40, 12), Vector2(41, 12), Vector2(43, 20), Vector2(41, 29), Vector2(20, 32), Vector2(-36, 32), Vector2(-42, 27)], -21, 21, 3.0, Kit.SIDE)
	k.ink(CREAM, 0.0)
	for s in [-1.0, 1.0]:
		k.decal(Kit.rect(-39, 14.5, 40, 18.5), Basis(Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, s)), 21.3)
	k.ink(CREAM, 2.8)                    # open at the top, so that we can see who's in it
	k.extrude([Vector2(12, 32), Vector2(16, 32), Vector2(10, 47), Vector2(7, 47)], -18, 18, 0.8, Kit.SIDE)
	k.ink("bcdcd5", 0.0)
	k.face([Vector3(16.3, 33.5, -16), Vector3(16.3, 33.5, 16), Vector3(11, 45.5, 16), Vector3(11, 45.5, -16)], Vector3(0.9, 0.4, 0).normalized())
	k.ink("7a4a2a", 2.2)
	k.box(Vector3(-4, 34, 0), Vector3(8, 14, 32), 2.4)
	k.box(Vector3(-25, 35, 0), Vector3(8, 14, 32), 2.4)
	k.ink(STEEL, 2.0)
	k.box(Vector3(43, 14.5, 0), Vector3(4, 5, 40), 1.4)
	k.box(Vector3(-42.5, 14.5, 0), Vector3(4, 5, 40), 1.4)
	for s in [-1.0, 1.0]:
		k.lit = false
		k.ink("fff3c4", 1.8)
		k.ball(Vector3(41.5, 24.5, 13.5 * s), Vector3(3, 4.4, 4.4), 8, 6)
		k.lit = true
		k.ink(RED, 1.4)
		k.box(Vector3(-41.6, 24, 14.0 * s), Vector3(2, 5, 7), 0.6)
	for ax in [[26.0, C_WHEEL_F], [-25.0, C_WHEEL_B]]:
		k.bone = ax[1]
		for s in [-1.0, 1.0]:
			k.ink("40342f", 2.6)
			k.lathe(Vector3(ax[0], 11, 16.0 * s), [Vector2(0, 0), Vector2(10.4, 0), Vector2(11, 2), Vector2(11, 7), Vector2(9, 8.6), Vector2(5.8, 8.6)], 12, false, Vector3(0, 0, s))
			k.ink(CREAM, 0.0)
			k.lathe(Vector3(ax[0], 11, 16.0 * s), [Vector2(6, 8.4), Vector2(0, 9.4)], 8, true, Vector3(0, 0, s))
			k.ink(RED, 0.0)
			k.box(Vector3(ax[0] + 3.4, 11, 25.4 * s), Vector3(3, 2.4, 1), 0.2)
	k.bone = C_BODY
	for q in [[Vector3(3, 36, 8), "86689f", "7a4a2a", 0], [Vector3(3, 36, -8), RED, "e0a04a", 1], [Vector3(-17, 35, 0), "e0782a", "40342f", 0]]:
		_person(k, q[0], q[1], q[2], 0.72, C_HAND if q[3] else C_BODY, C_BODY)
	return k


## A little figure facing east: a coat, a round head, hair
static func _person(k: Kit, at: Vector3, coat: String, hair: String, s: float, arm: int, rest: int, legs := false):
	var keep := k.xf
	k.xf = keep * Transform3D(Basis.from_scale(Vector3.ONE * s), at)
	k.bone = rest
	if legs:
		k.ink("4a4f63", 2.2)
		for z in [-4.5, 4.5]:
			k.pipe([Vector3(0, -14, z), Vector3(0, 0, z)], 3.6, 7)
			k.ink(DARK, 1.8)
			k.box(Vector3(1.6, -15.5, z), Vector3(10, 4.5, 6), 1.4)
			k.ink("4a4f63", 2.2)
	k.ink(coat, 2.6)
	k.lathe(V, [Vector2(0, 0), Vector2(9, 0), Vector2(9.6, 5), Vector2(8, 13), Vector2(4, 17), Vector2(0, 17)], 10, false)
	k.ink(SKIN, 2.6)
	k.ball(Vector3(1, 25, 0), Vector3(9.6, 10, 10), 12, 8)
	k.ink(hair, 2.2)
	k.ball(Vector3(-2.2, 28, 0), Vector3(10.4, 9.4, 11), 12, 8)
	k.ink("2b1d16", 0.0)
	for z in [-3.6, 3.6]:
		k.ball(Vector3(9.6, 26.4, z), Vector3(1.3, 2.0, 1.5), 6, 5)
	k.ink("a5402c", 0.0)
	k.ball(Vector3(9.6, 21.2, 0), Vector3(1.2, 1.7, 3.2), 6, 5)
	k.ink(coat, 2.0)
	if not legs:
		k.bone = arm
	k.pipe([Vector3(1, 13, -8), Vector3(3, 20, -14), Vector3(3, 29, -16)], 2.7, 6)
	k.ink(SKIN, 1.8)
	k.ball(Vector3(3, 32, -16.6), 3.4, 7, 5)
	k.bone = rest
	k.ink(coat, 2.0)
	k.pipe([Vector3(1, 13, 8), Vector3(4, 7, 13), Vector3(8, 4, 12)] if not legs else [Vector3(1, 13, 8), Vector3(3, 20, 14), Vector3(3, 29, 16)], 2.7, 6)
	if legs:
		k.ink(SKIN, 1.8)
		k.ball(Vector3(3, 32, 16.6), 3.4, 7, 5)
	k.xf = keep


## Who lives in the house, facing us
static func family(i: int) -> Kit:
	var k := Kit.new()
	k.detail = 0.8
	k.xf = Transform3D(Basis(Vector3.UP, -PI / 2) * Basis(Vector3.BACK, 0.16), Vector3.ZERO)
	_person(k, Vector3(0, 18, 0), ["86689f", MUST][i], ["40342f", "b5602c"][i], [1.0, 0.76][i], 0, 0, true)
	if i == 1:
		k.xf.origin.y = -4
	return k


# ---------------------------------------------------------------- things on squares

static func rock_a() -> Kit:
	var k := Kit.new()
	k.low = 22.0
	k.ink("9a91ae", 4.2)
	k.rock(Vector3(-5, 14, -3), Vector3(37, 40, 33), 12, 0.13, 8, 5, 0.0, 0.05)
	k.ink("a79fb9", 3.4)
	k.rock(Vector3(23, 8, 17), Vector3(20, 21, 18), 5, 0.14, 7, 4, 0.0, 0.05)
	k.rock(Vector3(-28, 5, 22), Vector3(15, 14, 13), 9, 0.14, 7, 4, 0.0, 0.05)
	return k


static func rock_b() -> Kit:
	var k := Kit.new()
	k.low = 22.0
	k.ink("958ca9", 4.2)
	k.rock(Vector3(9, 13, -6), Vector3(33, 44, 31), 31, 0.14, 8, 5, 0.0, 0.05)
	k.ink("a39ab6", 3.6)
	k.rock(Vector3(-21, 10, 8), Vector3(24, 27, 25), 22, 0.13, 7, 4, 0.0, 0.05)
	k.ink("aea6c0", 3.0)
	k.rock(Vector3(17, 4, 28), Vector3(16, 12, 11), 17, 0.14, 7, 4, 0.0, 0.05)
	return k


static func rubble() -> Kit:
	var k := Kit.new()
	k.ink("a79fb9", 2.6)
	for q in [[-38, -36, 9], [38, 36, 8], [36, -39, 8.5], [-39, 37, 7], [-24, -43, 5]]:
		k.rock(Vector3(q[0], 2, q[1]), Vector3(q[2], q[2] * 0.75, q[2]), int(q[2] * 11), 0.18, 6, 4, 0.0, 0.06)
	return k


const BOULDER_R := 36.0


## Perfectly round and sandy, so that it looks ready to roll. Its middle is at 0.
static func boulder() -> Kit:
	var k := Kit.new()
	k.detail = 0.75
	k.ink("d69a62", 4.4)
	k.ball(V, BOULDER_R, 20, 12)
	k.ink("b0743f", 0.0)                 # bands and cracks, which show that it's rolling
	for q in [[0.3, 0.1, 0.0], [1.4, -0.5, 1.2], [2.6, 0.6, 2.0], [4.0, -0.2, 0.6], [5.2, 0.4, 2.8]]:
		var pts := []
		for i in 6:
			var a: float = q[0] + i * 0.19
			var b: float = q[1] + sin(i * 2.1 + q[2]) * 0.16 + i * 0.07
			pts.append(Vector3(cos(a) * cos(b), sin(b), sin(a) * cos(b)) * (BOULDER_R - 0.6))
		k.pipe(pts, [0.8, 1.9, 2.3, 2.1, 1.6, 0.6], 5)
	k.ink("e8bb86", 0.0)
	for q in [[0.9, 0.8], [2.2, -0.2], [3.3, 0.9], [4.6, -0.8], [5.9, -0.4], [1.9, 1.3], [3.6, -1.1]]:
		var d := Vector3(cos(q[0]) * cos(q[1]), sin(q[1]), sin(q[0]) * cos(q[1]))
		k.ball(d * (BOULDER_R - 1.0), Vector3(4.5, 4.5, 4.5) - d.abs() * 2.4, 8, 5)
	return k


## A boulder that has sunk into the water: an island to drive over
static func island() -> Kit:
	var k := Kit.new()
	k.ink("d69a62", 3.4)
	k.lathe(Vector3(0, -8, 0), [Vector2(47, 0), Vector2(46, 5), Vector2(42, 8.4), Vector2(0, 8.8)], 16, false, Vector3.UP, [0.8, 1.0, 1.0])
	k.ink("b0743f", 0.0)
	for q in [[-38, -14, 5], [36, 20, 5], [-20, 38, 4], [22, -37, 4]]:
		k.ball(Vector3(q[0], 0.4, q[1]), Vector3(q[2], 0.8, q[2] * 0.6), 8, 4)
	return k


## A hole that has been filled in
static func filled() -> Kit:
	var k := Kit.new()
	k.ink("a5753f", 2.4)
	k.rng.seed = 2
	var prof := []
	for r in [[46.5, -2.0], [44.0, 1.0], [0.0, 1.8]]:
		prof.append(Vector2(r[0], r[1]))
	k.lathe(V, prof, 15, false)
	k.ink("8a5f3a", 0.0)
	for q in [[-40, -12, 3], [38, 14, 3.4], [-14, 40, 3], [24, -36, 3], [-30, 30, 2.4]]:
		k.rock(Vector3(q[0], 1.4, q[1]), Vector3(q[2], q[2] * 0.7, q[2]), int(q[2] * 9), 0.2, 6, 4)
	return k


## Planks over the water, for a road that runs east to west. rails: only where nothing turns off.
static func bridge(rails := true) -> Kit:
	var k := Kit.new()
	k.ink("8c8078", 2.6)                 # stone feet
	for x in [-34.0, 34.0]:
		for z in [-46.0, 46.0]:
			k.box(Vector3(x, -5, z), Vector3(15, 10, 9), 1.6)
	for i in 8:
		k.ink(WOOD if i % 2 else "c79a62", 2.2)
		k.box(Vector3(-43.75 + i * 12.5, -2.2, 0), Vector3(11.4, 5, 103), 1.0)
	if rails:
		for z in [-48.5, 48.5]:
			k.ink("9a6a3e", 2.6)
			for x in [-42.0, 0.0, 42.0]:
				k.box(Vector3(x, 9, z), Vector3(7, 21, 7), 1.4)
			k.ink("d0a068", 2.4)
			k.box(Vector3(0, 17, z), Vector3(98, 5.4, 4.4), 1.2)
	return k


## A square of hedge, clipped but leafy
static func hedge() -> Kit:
	var k := Kit.new()
	k.low = 24.0
	k.ink(LEAF, 3.6)
	k.box(Vector3(0, 20, 0), Vector3(82, 40, 62), 9.0)
	_leaves(k, -36, 36, 24.0)
	return k


static func _leaves(k: Kit, x0: float, x1: float, z: float):
	k.rng.seed = int(x1) + 5
	for i in 16:
		var at := Vector3(k.rng.randf_range(x0, x1), 40, k.rng.randf_range(-z, z))
		k.ink(["6d8d4f", "7b9b57", "56733f"][i % 3], 0.0)
		k.ball(at, Vector3(8, 3.4, 6.5), 6, 4, Vector3(0, i * 40, 0))
	for i in 7:
		var at := Vector3(k.rng.randf_range(x0, x1), k.rng.randf_range(14, 32), z + 7)
		k.ink(["6d8d4f", "7b9b57"][i % 2], 0.0)
		k.ball(at, Vector3(7, 6, 2.6), 6, 4)
	for i in 3:
		k.ink("fbf0d6", 0.0)
		k.ball(Vector3(lerpf(x0, x1, (i + 0.5) / 3.0), 43.4, k.rng.randf_range(-z * 0.8, z * 0.8)), Vector3(2.6, 1.6, 2.6), 6, 4)


## What fills the gap to the next square, going east from this one's middle
static func hedge_join() -> Kit:
	var k := Kit.new()
	k.low = 24.0
	k.ink(LEAF, 3.6)
	k.box(Vector3(50, 19.9, 0), Vector3(40, 39.8, 61), 9.0)
	return k


static func _posts(k: Kit):
	for x in [-40.0, 40.0]:
		k.ink(WOODD, 3.0)
		k.box(Vector3(x, 26, 0), Vector3(14, 52, 14), 2.0)
		k.ink(WOOD, 2.6)
		k.extrude(Kit.rect(x - 9.5, -9.5, x + 9.5, 9.5), 52, 61, 0.0, Kit.UP, 8.0, false)


static func _leaf_of_gate(k: Kit, wide: float):
	k.ink("d0a068", 2.4)
	var many := int(round(wide / 11.0))
	for i in many:
		k.box(Vector3(wide * (i + 0.5) / many, 22 + (3 if i % 2 else 0), 0), Vector3(wide / many - 1.4, 38, 4.5), 1.0)
	k.ink(WOOD, 2.2)
	for y in [12.0, 32.0]:
		k.box(Vector3(wide / 2, y, 3.4), Vector3(wide - 1, 6.5, 3.4), 0.8)


## The gate in the hedge, shut, with a big gold lock leaning back so that it shows
static func gate() -> Kit:
	var k := Kit.new()
	_posts(k)
	k.xf = Transform3D(Basis.IDENTITY, Vector3(-33, 0, 0))
	_leaf_of_gate(k, 66)
	k.xf = Transform3D(Basis(Vector3.RIGHT, -0.55), Vector3(0, 22, 11))
	k.ink(STEEL, 2.4)
	k.pipe([Vector3(-9, 8, 0), Vector3(-9, 17, 0), Vector3(-6.4, 23, 0), Vector3(0, 25.6, 0), Vector3(6.4, 23, 0), Vector3(9, 17, 0), Vector3(9, 8, 0)], 2.9, 7)
	k.ink(MUST, 3.4)
	k.extrude(Kit.rounded(-17, -15, 17, 11, 5), -5, 6, 2.0, Kit.SIDE)
	k.ink("2b1d16", 0.0)
	k.decal(Kit.ring(0, 1, 4.6, 4.6, 12), Kit.SIDE, 6.3)
	k.decal([Vector2(-2.4, 0), Vector2(2.4, 0), Vector2(4, -10), Vector2(-4, -10)], Kit.SIDE, 6.3)
	return k


static func gate_open() -> Kit:
	var k := Kit.new()
	_posts(k)
	for s in [-1.0, 1.0]:
		k.xf = Transform3D(Basis(Vector3.UP, 1.75 if s < 0 else PI - 1.75), Vector3(-33.0 * -s * -1.0, 0, 0))
		_leaf_of_gate(k, 33)
	return k


const FLAGS := ["e0782a", "86689f", "2f8a86"]


## A rabbit's hill, with the hole on our side and a flag that matches the other one's
static func mound(i: int) -> Kit:
	var k := Kit.new()
	k.low = 12.0
	k.ink("7f9a55", 3.4)
	k.lathe(V, [Vector2(46, 0), Vector2(43, 9), Vector2(35, 19), Vector2(27, 23), Vector2(0, 24)], 18, false)
	k.low = -INF
	k.xf = Transform3D(Basis(Vector3.RIGHT, 0.30), Vector3(0, 21.5, 7))
	k.ink("a87a4c", 2.6)
	k.lathe(V, [Vector2(30, -3), Vector2(29, 3), Vector2(23.5, 4.4), Vector2(22, 1.0)], 18, false)
	k.lit = false
	k.ink("1c120d", 0.0)
	k.decal(Kit.ring(0, 0, 23, 23, 18), Kit.UP, 1.6)
	k.lit = true
	k.xf = Transform3D.IDENTITY
	k.ink(WOOD, 2.2)
	k.pipe([Vector3(33, 8, -18), Vector3(33, 74, -18)], 2.4, 7)
	k.ink(FLAGS[i], 2.8)
	k.extrude([Vector2(34, 73), Vector2(64, 60), Vector2(34, 47)], -19.4, -16.6, 0.4, Kit.SIDE)
	k.ink(MUST, 1.8)
	k.ball(Vector3(33, 76, -18), 3.6, 8, 5)
	for q in [[-36, 10, 14], [-30, 13, -20], [20, 14, 30]]:
		k.ink("96b068", 0.0)
		k.rock(Vector3(q[0], q[1], q[2]), Vector3(4, 6, 4), int(q[1]), 0.3, 5, 3)
	return k


## Its rabbit, head and shoulders, facing us with its chin up. 0 is where its neck meets the hole.
static func rabbit() -> Kit:
	var k := Kit.new()
	k.detail = 0.8
	k.xf = Transform3D(Basis(Vector3.UP, -PI / 2) * Basis(Vector3.BACK, 0.42), V)
	var f := "d6c8ae"
	k.ink(f, 2.8)
	k.lathe(Vector3(0, -24, 0), [Vector2(13, 0), Vector2(13, 14), Vector2(9, 26), Vector2(0, 28)], 12, false)
	k.ball(Vector3(1, 10, 0), Vector3(14, 13.5, 15), 14, 9)
	for s in [-1.0, 1.0]:
		k.ink(f, 2.4)
		k.ball(Vector3(-5, 34, 8.0 * s), Vector3(4.2, 17, 6), 10, 8, Vector3(16 * s, 0, 8))
		k.ink("d68f84", 0.0)
		k.ball(Vector3(-2.4, 34.5, 8.2 * s), Vector3(2.6, 13, 3.4), 8, 6, Vector3(16 * s, 0, 8))
	k.ink("f5ecd8", 1.6)
	for s in [-1.0, 1.0]:
		k.ball(Vector3(12.4, 5.6, 4.0 * s), Vector3(5, 4.6, 5.4), 9, 6)
	k.ink(EYE, 1.2)
	k.box(Vector3(14.6, 0.6, 0), Vector3(2.4, 5, 5), 0.5)
	k.ink("d68f84", 1.4)
	k.ball(Vector3(17, 9, 0), Vector3(2.4, 2.0, 2.8), 8, 5)
	_eyes(k, Vector3(11.4, 14.2, 0), 6.4, 4.4, 0)
	return k


static func sheep() -> Kit:
	var k := Kit.new()
	k.detail = 0.8
	var dark := "5a463c"
	k.ink(dark, 2.2)
	for q in [[-15, -9], [-15, 9], [11, -9], [11, 9]]:
		k.pipe([Vector3(q[0], 2, q[1]), Vector3(q[0], 16, q[1])], 3.6, 6)
	k.ink("f7efdc", 3.0)
	k.ball(Vector3(-3, 28, 0), Vector3(26, 17, 19), 14, 8)
	k.rng.seed = 9
	for i in 10:                         # curls
		var a := i * 2.4
		var y := lerpf(0.95, -0.05, i / 9.0)
		var r := sqrt(1.0 - y * y)
		k.ink("fbf5e6" if i % 2 else "eee3c8", 2.2)
		k.ball(Vector3(-3, 28, 0) + Vector3(cos(a) * r * 23, y * 15, sin(a) * r * 16.5), Vector3(11, 9, 10), 7, 4)
	k.xf = Transform3D(Basis(Vector3.BACK, 0.30), Vector3(24, 34, 0))
	k.ink(dark, 2.8)
	k.ball(Vector3(3, 0, 0), Vector3(13, 11.5, 10.5), 12, 8)
	for s in [-1.0, 1.0]:
		k.ball(Vector3(-3, 3, 13.5 * s), Vector3(4, 2.6, 7), 8, 5, Vector3(18 * s, 0, 0))
	k.ink("8a7060", 0.0)
	k.ball(Vector3(12, -2.6, 0), Vector3(5, 4.6, 7), 9, 6)
	k.ink("2b1d16", 0.0)
	for s in [-1.0, 1.0]:
		k.ball(Vector3(16.6, -1.6, 2.4 * s), 1.1, 5, 4)
	k.ink("fbf5e6", 2.2)
	for q in [[-3, 11, 0, 7.5], [2.5, 10, 5, 5.5], [2.5, 10, -5, 5.5], [-6, 8.5, 6, 6], [-6, 8.5, -6, 6]]:
		k.ball(Vector3(q[0], q[1], q[2]), q[3], 8, 5)
	_eyes(k, Vector3(10.6, 4.4, 0), 5.2, 3.9, 0)
	return k


# ---------------------------------------------------------------- two sleepers to keep away from

## Curled up in a ring of rocks, chin on its paws
static func dragon() -> Kit:
	var k := Kit.new()
	k.detail = 0.72
	var g := "5f9a5a"
	var pale := "b3cf94"
	k.bone = S_STILL
	k.low = 16.0
	k.ink("8c7a68", 3.6)
	for q in [[-36, -25, 17, 24], [-14, -38, 18, 30], [15, -38, 17, 27], [37, -23, 16, 23], [-43, 6, 11, 14], [43, 8, 11, 15], [-39, 31, 8, 9], [40, 32, 8, 8]]:
		k.rock(Vector3(q[0], 3, q[1]), Vector3(q[2], q[3], q[2] * 0.85), int(q[0] * 3 + 200), 0.14, 7, 4, 0.0, 0.06)
	k.ink("7a5a3c", 0.0)
	k.lathe(V, [Vector2(44, 0.6), Vector2(0, 0.8)], 16, false)
	k.low = -INF
	k.bone = S_BODY
	k.ink(g, 3.2)
	k.ball(Vector3(0, 19, -10), Vector3(31, 21, 24), 16, 9)
	k.ink("e8b33a", 1.8)                 # spines down its back
	for i in 4:
		k.lathe(Vector3(-6 + i * 0.4, 0, 0) + Vector3(6, 36 - i * i * 1.6, -4 - i * 8), [Vector2(4.4, 0), Vector2(0, 9 - i)], 5, true, Vector3(0, 1, -0.3).normalized())
	for s in [-1.0, 1.0]:                # wings, folded
		k.ink("e0782a", 2.4)
		var wing := [Vector2(9, 2), Vector2(24, -16), Vector2(38, -18), Vector2(34, -6), Vector2(41, 2), Vector2(32, 7), Vector2(33, 17), Vector2(18, 14)]
		k.xf = Transform3D(Basis(Vector3.BACK, -0.35 * s), Vector3(0, 32, -8))
		k.extrude(wing.map(func(p): return Vector2(p.x * s, p.y)), -2, 2.4, 0.8, Kit.UP)
		k.ink("b85a1e", 0.0)
		for e in [Vector2(36, -16), Vector2(38, 1), Vector2(31, 14)]:
			k.line([Vector2(12 * s, 2), Vector2(e.x * s, e.y)], 2.2, Kit.UP, 2.8)
		k.xf = Transform3D.IDENTITY
	k.bone = S_TAIL
	k.ink(g, 2.8)
	k.pipe([Vector3(20, 10, -20), Vector3(36, 9, -4), Vector3(38, 8, 14), Vector3(28, 7, 27)], [9, 8, 6, 4], 8)
	k.ink("e8b33a", 2.0)
	k.xf = Transform3D(Basis(Vector3.UP, 0.7), Vector3(25, 8, 30))
	k.extrude([Vector2(0, -8), Vector2(9, 3), Vector2(0, 12), Vector2(-9, 3)], -2.5, 2.5, 0.8, Kit.UP)
	k.xf = Transform3D.IDENTITY
	k.bone = S_BODY
	for s in [-1.0, 1.0]:                # front paws
		k.ink(g, 2.4)
		k.ball(Vector3(15.0 * s, 6, 25), Vector3(9, 6.5, 10), 10, 6)
		k.ink(CREAM, 1.2)
		for q in [-4.0, 0.0, 4.0]:
			k.ball(Vector3(15.0 * s + q, 4.5, 34), Vector3(1.7, 1.9, 2.6), 6, 4)
	# ---- its head, facing us with its chin up
	k.xf = Transform3D(Basis(Vector3.UP, -PI / 2) * Basis(Vector3.BACK, 0.46), HEAD_S)
	k.bone = S_HEAD
	k.ink(g, 3.4)
	k.ball(V, Vector3(17, 15.5, 20), 16, 9)
	k.ink("6fae68", 2.6)
	k.ball(Vector3(14, -4.5, 0), Vector3(12, 8.4, 15), 14, 8)
	k.ink("2b1d16", 0.0)
	for s in [-1.0, 1.0]:
		k.ball(Vector3(24.4, -1.0, 4.6 * s), Vector3(1.6, 2.2, 2.0), 6, 5)
	for s in [-1.0, 1.0]:
		k.ink(CREAM, 2.0)
		k.pipe([Vector3(-6, 10, 12.0 * s), Vector3(-12, 19, 15.0 * s), Vector3(-13, 27, 12.0 * s)], [4.2, 3.0, 0.8], 7)
		k.ink(g, 2.0)
		k.lathe(Vector3(-4, 4, 18.0 * s), [Vector2(4, 0), Vector2(0, 11)], 6, true, Vector3(-0.3, 0.3, 1.0 * s).normalized())
	k.ink("e8b33a", 1.8)
	k.lathe(Vector3(0, 13, 0), [Vector2(4.4, 0), Vector2(0, 11)], 5, true, Vector3(-0.3, 1, 0).normalized())
	k.bone = S_JAW
	k.ink(pale, 2.4)
	k.ball(Vector3(11, -10.5, 0), Vector3(11, 4.4, 12), 12, 6)
	_lids(k, Vector3(12.6, 6.6, 0), 8.2, 6.2, g, "3f6b3c")
	_eyes(k, Vector3(12.0, 7.4, 0), 8.0, 5.8, S_OPEN)
	return k


const HEAD_S := Vector3(0, 27, 20)


## Shut eyes: a bulging lid with a dark curve under it
static func _lids(k: Kit, at: Vector3, gap: float, r: float, skin: String, dark: String):
	k.bone = S_SHUT
	for s in [-1.0, 1.0]:
		k.ink(skin, 0.0)
		k.ball(at + Vector3(-1, 0, gap * s), Vector3(r * 0.6, r * 0.9, r), 10, 6)
		k.ink("2b1d16", 0.0)
		var pts := []
		for i in 7:
			var a := lerpf(-1.0, 1.0, i / 6.0)
			pts.append(at + Vector3(r * 0.42 - absf(a) * 1.6, -r * 0.30 * (1.0 - a * a) - 0.6, gap * s + a * r * 0.95))
		k.pipe(pts, [0.6, 1.0, 1.25, 1.35, 1.25, 1.0, 0.6], 5)


## In a nest of long grass and leaves
static func lion() -> Kit:
	var k := Kit.new()
	k.detail = 0.72
	var fur := "dda24a"
	k.bone = S_STILL
	k.low = 16.0
	for q in [[-37, -22, 16, 26], [-17, -38, 17, 31], [12, -39, 17, 29], [36, -25, 16, 25], [-44, 4, 10, 15], [44, 6, 10, 15], [-40, 30, 7, 10], [41, 31, 7, 9]]:
		k.ink(["557457", "668a63", "4b6a4e"][absi(int(q[0])) % 3], 3.4)
		k.rock(Vector3(q[0], 5, q[1]), Vector3(q[2], q[3], q[2] * 0.9), int(q[0] * 5 + 300), 0.17, 8, 5, 0.0, 0.07)
	k.ink("b79a52", 0.0)
	k.lathe(V, [Vector2(44, 0.6), Vector2(0, 0.8)], 16, false)
	k.low = -INF
	k.bone = S_BODY
	k.ink(fur, 3.2)
	k.ball(Vector3(2, 17, -14), Vector3(30, 18, 20), 16, 9)
	k.bone = S_TAIL
	k.ink(fur, 2.6)
	k.pipe([Vector3(24, 10, -20), Vector3(37, 8, -6), Vector3(39, 7, 12)], [4.6, 4.0, 3.4], 7)
	k.ink("a4502a", 2.4)
	k.rock(Vector3(37, 7, 21), Vector3(7, 6, 10), 6, 0.16, 7, 5)
	k.bone = S_BODY
	for s in [-1.0, 1.0]:
		k.ink(fur, 2.4)
		k.ball(Vector3(15.0 * s, 6, 27), Vector3(9, 6.5, 11), 10, 6)
		k.ink("2b1d16", 0.0)
		for q in [-2.8, 2.8]:
			k.box(Vector3(15.0 * s + q, 6, 37.0), Vector3(1.3, 5, 1.6), 0.2)
	k.xf = Transform3D(Basis(Vector3.UP, -PI / 2) * Basis(Vector3.BACK, 0.46), HEAD_S)
	k.bone = S_HEAD
	k.ink("a4502a", 3.2)                 # the mane: two rings of locks
	for ringed in [[13, 22.0, 9.5, -7.0], [11, 16.5, 9.0, 0.0]]:
		for i in ringed[0]:
			var a: float = TAU * (i + 0.5) / ringed[0]
			var d := Vector3(0, cos(a), sin(a))
			k.ink("a4502a" if (i + ringed[0]) % 2 else "b9622f", 2.6)
			k.ball(Vector3(ringed[3], 0, 0) + d * ringed[1], Vector3(7, ringed[2] * 0.8, ringed[2] * 0.8), 6, 4)
	k.ink("a4502a", 0.0)
	k.ball(Vector3(-6, 0, 0), Vector3(13, 22, 22), 14, 7)
	k.ink(fur, 3.0)
	k.ball(Vector3(2, 0, 0), Vector3(14, 16, 17.5), 16, 9)
	for s in [-1.0, 1.0]:
		k.ink(fur, 2.2)
		k.ball(Vector3(0, 17, 14.0 * s), Vector3(3.6, 6, 6), 9, 6)
		k.ink("f3e2c0", 1.8)
		k.ball(Vector3(14.6, -6, 4.4 * s), Vector3(5.4, 5.0, 5.6), 10, 6)
	k.ink("3b2723", 1.4)
	k.ball(Vector3(19.4, -0.8, 0), Vector3(2.6, 2.4, 4), 8, 5)
	k.bone = S_JAW
	k.ink("f3e2c0", 1.8)
	k.ball(Vector3(12, -12.0, 0), Vector3(6, 3.6, 6.4), 10, 5)
	_lids(k, Vector3(13.4, 5.4, 0), 7.4, 5.4, fur, "8a5a24")
	_eyes(k, Vector3(13.0, 6.2, 0), 7.2, 5.2, S_OPEN)
	return k


# ---------------------------------------------------------------- treasure

const GEMS := ["cf4a2f", "3f7fa6", "3f9a86", "86689f", "e0782a"]


## A cut gem, big and leaning back towards us. White: its colour is put on top of it.
static func gem() -> Kit:
	var k := Kit.new()
	k.xf = Transform3D(Basis(Vector3.RIGHT, -0.50), Vector3(0, 27, 0))
	k.ink("ffffff", 3.6)
	var a := Kit.ring(0, 0, 15, 8, 8, PI / 8)
	var b := Kit.ring(0, 0, 24, 12, 8, PI / 8)
	var pt := func(p: Vector2, y: float) -> Vector3: return Vector3(p.x, y, p.y)
	for i in 8:
		var j := (i + 1) % 8
		var s: float = [1.0, 1.12, 0.86, 1.0, 0.74, 0.9, 0.8, 1.1][i]
		k.face([pt.call(a[i], 18), pt.call(a[j], 18), pt.call(b[j], 7), pt.call(b[i], 7)], Vector3.ZERO, s * 1.05)
		k.face([pt.call(b[i], 7), pt.call(b[j], 7), Vector3(0, -25, 0)], Vector3.ZERO, s * 0.9)
	k.face(a.map(func(p): return pt.call(p, 18)), Vector3.UP, 1.25)
	# faces that point the wrong way are turned by _t, but their light isn't: point it outwards
	for i in k.n.size():
		var out: Vector3 = k.xf.basis.inverse() * (k.v[i] - k.xf.origin)
		if (k.xf.basis.inverse() * k.n[i]).dot(Vector3(out.x, 0 if absf(out.y) < 17 else out.y, out.z)) < 0.0:
			k.n[i] = -k.n[i]
	var fix := k.ix.duplicate()
	k.ix.clear()
	k.ink_ix.clear()
	for i in range(0, fix.size(), 3):
		k._t(fix[i], fix[i + 1], fix[i + 2])
	k.lit = false
	k.ink("ffffff", 0.0)
	k.decal([Vector2(-10, 7), Vector2(-6.5, 5.5), Vector2(-4.4, -7), Vector2(-9, -2)], Kit.SIDE, 12.4)
	return k


## A gold medal, leaning back, with what it gives you standing on it
static func medal(kind: String) -> Kit:
	var k := Kit.new()
	k.detail = 0.72
	k.xf = Transform3D(Basis(Vector3.RIGHT, -PI / 2 + 1.04), Vector3(0, 32, 0))
	k.xf.basis = Basis(Vector3.RIGHT, 0.62)
	k.ink(MUST, 4.0)
	k.lathe(Vector3(0, -5, 0), [Vector2(0, 0), Vector2(33, 0), Vector2(35.5, 3), Vector2(35.5, 7), Vector2(33, 10), Vector2(29, 10), Vector2(28, 7.6)], 24, false)
	k.ink("fdf3d8", 0.0)
	k.lathe(Vector3(0, -5, 0), [Vector2(28.4, 7.8), Vector2(0, 7.8)], 24, false)
	k.lit = false
	k.ink("fff0b8", 0.0)
	for i in 5:
		var a := 3.5 + i * 0.16
		k.box(Vector3(cos(a) * 31.2, 5.2, sin(a) * 31.2), Vector3(4.6, 0.6, 3.2), 0.1)
	k.lit = true
	_prize(k, kind)
	return k


static func _prize(k: Kit, kind: String):
	var up := k.xf
	match kind:
		"bridge":
			k.ink("8a5e38", 2.2)
			for x in [-19.0, 19.0]:
				for z in [-8.0, 9.0]:
					k.box(Vector3(x, 8, z), Vector3(5, 13, 5), 1.0)
			for i in 7:
				var x := -21.0 + i * 7
				k.ink(WOOD if i % 2 else "d0a068", 2.0)
				k.box(Vector3(x, 9.0 + 5.0 * (1.0 - x * x / 441.0), 0), Vector3(6.6, 3, 22), 0.8)
			k.ink("8a5e38", 2.0)
			for z in [-10.0, 11.0]:
				k.pipe([Vector3(-22, 14, z), Vector3(-10, 18.6, z), Vector3(0, 20, z), Vector3(10, 18.6, z), Vector3(22, 14, z)], 1.8, 6)
		"dirt":
			# a heap with a spade stuck in it, as seen from the side
			k.ink(WOOD, 2.2)
			k.pipe([Vector3(3, 6, 6), Vector3(9, 9, -18)], 2.4, 7)
			k.ink(RED, 2.4)
			k.pipe([Vector3(2, 9.4, -20), Vector3(16, 9.4, -17)], 2.9, 7)
			k.ink(SOIL, 3.0)
			k.extrude([Vector2(-24, 17), Vector2(-19, 7), Vector2(-11, -1), Vector2(-3, -6), Vector2(5, -6), Vector2(13, 0), Vector2(19, 8), Vector2(24, 17)], 0.0, 12.0, 4.0, Kit.UP)
			k.ink("a9774a", 2.0)
			for q in [[-10, 11, 8, 4.6], [3, 12, 3, 4.0], [11, 11, 11, 4.4], [-2, 12, 13, 3.4]]:
				k.rock(Vector3(q[0], q[1], q[2]), Vector3.ONE * q[3], int(q[0] * 5 + 90), 0.2, 6, 4)
			k.ink("c99a6b", 1.6)
			k.rock(Vector3(-22, 4, 18), Vector3.ONE * 4.2, 4, 0.2, 6, 4)
			k.rock(Vector3(23, 4, 18), Vector3.ONE * 3.8, 6, 0.2, 6, 4)
		"hammer":
			k.xf = up * Transform3D(Basis(Vector3.UP, 0.62), Vector3(0, 9, 0))
			k.ink(WOOD, 2.6)
			k.pipe([Vector3(0, 0, 24), Vector3(0, 0, -12)], [3.8, 3.2], 8)
			k.ink("8c8f98", 3.0)
			k.lathe(Vector3(-20, 0, -14), [Vector2(0, 0), Vector2(9, 0), Vector2(9.6, 3), Vector2(9.6, 10), Vector2(7, 12), Vector2(7, 26), Vector2(9.6, 28), Vector2(9.6, 36), Vector2(9, 39), Vector2(0, 39)], 8, true, Vector3.RIGHT)
		"key":
			k.xf = up * Transform3D(Basis(Vector3.UP, 0.62), Vector3(0, 7, 0))
			k.ink("d99a22", 2.8)
			var hole := []
			for i in 15:
				var a := TAU * i / 14
				hole.append(Vector3(-13 + cos(a) * 8.6, 0, sin(a) * 8.6))
			k.pipe(hole, 3.6, 7)
			k.pipe([Vector3(-4, 0, 0), Vector3(24, 0, 0)], 3.4, 7)
			k.box(Vector3(14, 0, 6), Vector3(5, 5, 9), 1.0)
			k.box(Vector3(22, 0, 7), Vector3(5, 5, 12), 1.0)
		"hat":
			k.xf = up * Transform3D(Basis(Vector3.UP, 0.5) * Basis.from_scale(Vector3.ONE * 1.18), Vector3(-1, 4, 2))
			k.ink("f0bf45", 2.6)
			k.ball(Vector3(0, 3, 0), Vector3(14.6, 13, 14), 16, 10)
			k.lathe(V, [Vector2(0, 0.6), Vector2(17.4, 0.6), Vector2(17.4, 3.0), Vector2(13, 4)], 18, false)
			k.box(Vector3(13, 1.8, 0), Vector3(14, 2.2, 20), 1.0)
			k.ink("fbe6a4", 0.0)
			for z in [-5.5, 0.0, 5.5]:
				k.pipe([Vector3(11, 11, z * 0.8), Vector3(6, 14.6, z), Vector3(0, 16.0, z), Vector3(-7, 14.4, z)], 1.3, 5)
	k.xf = up


# ---------------------------------------------------------------- the house, and what stands round the edge

static func house() -> Kit:
	var k := Kit.new()
	k.low = 14.0
	k.ink("a89883", 2.6)
	k.box(Vector3(0, 3, 0), Vector3(100, 8, 78), 2.0)
	k.ink("ecd2a0", 3.6)
	k.box(Vector3(0, 27, 0), Vector3(88, 44, 64), 1.6)
	k.low = -INF
	# the gable end faces us, so that the heart on it shows from above
	k.extrude([Vector2(-44, 48), Vector2(44, 48), Vector2(0, 82)], -31, 32, 0.0, Kit.SIDE)
	k.ink(RED, 3.6)
	for s in [-1.0, 1.0]:                # the roof, in two leaning slabs, with rows of tiles
		var d := Vector2(44, 34).normalized()
		var axes := Basis(Vector3(d.x * s, -d.y, 0), Vector3(0, 0, 1), Vector3(d.y * s, d.x, 0))
		k.xf = Transform3D(axes, Vector3(0, 85, 0))
		k.ink(RED, 3.6)
		k.extrude(Kit.rect(-3 if s > 0 else -3, -41, 66, 43), -2, 5, 1.4, Basis.IDENTITY)
		k.ink("a93a23", 0.0)
		for i in 4:
			var u := 11.0 + i * 13.5
			k.decal(Kit.rect(u, -41, u + 2.2, 43), Basis.IDENTITY, 5.3)
			for j in 6:
				var t := -41.0 + (j + (0.5 if i % 2 else 0.0)) * 14.0
				if t > -40 and t < 42:
					k.decal(Kit.rect(u - 11.3, t, u, t + 2.0), Basis.IDENTITY, 5.3)
		k.ink(CREAM, 2.0)
		k.extrude(Kit.rect(-3, 43, 66.5, 47), -3, 6.4, 0.8, Basis.IDENTITY)
	k.xf = Transform3D.IDENTITY
	k.ink("8c7f72", 2.8)
	k.box(Vector3(24, 84, -16), Vector3(15, 34, 15), 1.4)
	k.ink("a89883", 2.2)
	k.box(Vector3(24, 102, -16), Vector3(19, 5, 19), 1.2)
	# the front
	k.ink(CREAM, 2.4)
	k.lathe(Vector3(0, 60, 32), [Vector2(12, 0), Vector2(12, 2.4), Vector2(0, 2.4)], 16, true, Vector3.BACK)
	k.ink(RED, 1.6)
	k.extrude(_heart(8.4).map(func(p): return p + Vector2(0, 60)), 34.2, 36.6, 0.6, Kit.SIDE)
	k.ink(CREAM, 2.2)
	k.box(Vector3(0, 21, 32.6), Vector3(26, 34, 3), 0.8)
	k.ink(TEAL, 2.2)
	k.box(Vector3(0, 20, 34.2), Vector3(20, 31, 3), 0.8)
	k.ink(MUST, 1.0)
	k.ball(Vector3(6.4, 20, 36.4), 1.8, 7, 5)
	for x in [-29.0, 29.0]:
		k.ink(CREAM, 2.0)
		k.box(Vector3(x, 29, 32.6), Vector3(21, 21, 3), 0.8)
		k.lit = false
		k.ink("ffdc84", 0.0)
		k.decal(Kit.rect(x - 8, 21, x + 8, 37), Kit.SIDE, 34.4)
		k.lit = true
		k.ink(CREAM, 0.0)
		k.decal(Kit.rect(x - 1.1, 21, x + 1.1, 37), Kit.SIDE, 34.7)
		k.decal(Kit.rect(x - 8, 28, x + 8, 30), Kit.SIDE, 34.7)
		k.ink(WOODD, 1.8)
		k.box(Vector3(x, 15.5, 36), Vector3(23, 6, 6), 1.0)
		for q in 4:
			k.ink(["e6a67a", RED, "f6d27a", CREAM][q], 0.0)
			k.ball(Vector3(x - 8 + q * 5.4, 20.4, 36.5), 3.1, 7, 5)
	k.ink("a89883", 2.2)
	k.box(Vector3(0, 3, 40), Vector3(30, 5, 12), 1.4)
	for s in [-1.0, 1.0]:
		k.ink("6d8d4f", 2.6)
		k.rock(Vector3(42.0 * s, 8, 37), Vector3(9, 10, 8), 8, 0.14, 8, 5)
	return k


static func _heart(r: float) -> Array:
	var out := []
	for i in 18:
		var t := TAU * i / 18
		out.append(Vector2(16 * pow(sin(t), 3), 13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t)) * r / 16.0)
	return out


## A fir made of leaning skirts, in the forest's own greens
static func fir() -> Kit:
	var k := Kit.new()
	k.ink("6b4630", 2.4)
	k.lathe(V, [Vector2(5.5, 0), Vector2(4.5, 20)], 7, false)
	var greens := ["46644c", "4f7058", "5a7d62", "688c6d"]
	for i in 4:
		var y := 16.0 + i * 19
		var r := 29.0 - i * 5.6
		k.ink(greens[i], 2.8)
		var pts := []
		for s in 9:
			var a := TAU * s / 9
			var b := TAU * (s + 1) / 9
			var m := (a + b) / 2
			var o := func(q: float, rr: float, yy: float) -> Vector3: return Vector3(cos(q) * rr, y + yy, sin(q) * rr)
			var tip := Vector3(0, y + 33, 0)
			var kk := 1.0 + (0.05 if s % 2 else -0.05)
			k.face([o.call(a, r * 0.9, 3), o.call(m, r * 1.04, -2), tip], (o.call(a * 0.5 + m * 0.5, 1.0, 0.0) - Vector3(0, y, 0) + Vector3(0, 0.7, 0)).normalized(), kk)
			k.face([o.call(m, r * 1.04, -2), o.call(b, r * 0.9, 3), tip], (o.call(b * 0.5 + m * 0.5, 1.0, 0.0) - Vector3(0, y, 0) + Vector3(0, 0.7, 0)).normalized(), kk)
			k.face([o.call(a, r * 0.9, 3), o.call(b, r * 0.9, 3), o.call(m, r * 1.04, -2)], Vector3.DOWN, 0.6)
	return k


## Like the ones from a model shop: clumps of green sponge on a wire trunk
static func oak() -> Kit:
	var k := Kit.new()
	k.ink("6b4630", 2.6)
	k.pipe([Vector3(0, 0, 0), Vector3(1, 14, 0), Vector3(-1, 30, 0)], [6, 4.6, 4], 7)
	for q in [[0, 46, 0, 24, "668a4c"], [-17, 38, 9, 15, "5b7d46"], [17, 40, 7, 16, "74985a"], [3, 60, -5, 18, "7fa562"]]:
		k.ink(q[4], 2.8)
		k.rock(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[3] * 0.86, q[3]), int(q[1] * 3), 0.12, 7, 4, -INF, 0.07)
	return k


static func bush() -> Kit:
	var k := Kit.new()
	k.low = 9.0
	for q in [[-9, 7, 0, 13, "5b7d46"], [9, 8, -3, 14, "668a4c"], [2, 6, 9, 11, "74985a"]]:
		k.ink(q[4], 2.6)
		k.rock(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[3] * 0.9, q[3]), int(q[3] * 5), 0.14, 7, 4, 0.0, 0.07)
	return k


## A metre of fence, going east from 0
static func fence() -> Kit:
	var k := Kit.new()
	k.edges = 0.0
	k.ink("e6d6b2", 2.0)
	for x in [0.0, 50.0]:
		k.box(Vector3(x, 11, 0), Vector3(6, 24, 6), 1.4)
	k.ink("d3bf94", 1.8)
	for y in [9.0, 18.0]:
		k.box(Vector3(50, y, 0), Vector3(101, 4.4, 3), 0.8)
	return k


static func cone() -> Kit:
	var k := Kit.new()
	k.ink("e0692a", 2.4)
	k.box(Vector3(0, 1.6, 0), Vector3(22, 3.4, 22), 1.0)
	k.lathe(V, [Vector2(8.6, 3), Vector2(2.4, 27), Vector2(0, 27.6)], 10, false)
	k.ink(CREAM, 0.0)
	k.lathe(V, [Vector2(7.0, 10.4), Vector2(5.2, 17.4)], 10, false)
	return k


## A yellow warning sign with a digging man's shovel and heap
static func sign_dig() -> Kit:
	var k := Kit.new()
	k.ink(STEEL, 2.0)
	k.pipe([Vector3(0, 0, 0), Vector3(0, 34, 0)], 2.0, 7)
	k.xf = Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0, 41, 1))
	k.ink(MUST, 2.8)
	k.extrude([Vector2(0, -20), Vector2(20, 0), Vector2(0, 20), Vector2(-20, 0)], -1.6, 1.6, 0.6, Kit.SIDE)
	k.ink("2b1d16", 0.0)
	k.decal([Vector2(1, -9), Vector2(12, -9), Vector2(9, -4), Vector2(5, -2.4)], Kit.SIDE, 2.0)
	k.decal(Kit.ring(-1, 9, 2.8, 2.8, 9), Kit.SIDE, 2.0)
	k.line([Vector2(-2, 5), Vector2(-5, -2), Vector2(-9, -9)], 2.6, Kit.SIDE, 2.0)
	k.line([Vector2(-4, -2), Vector2(-1, -9)], 2.4, Kit.SIDE, 2.0)
	k.line([Vector2(-1.5, 4), Vector2(5, 1), Vector2(8, -4)], 2.0, Kit.SIDE, 2.0)
	return k


static func barrier() -> Kit:
	var k := Kit.new()
	k.ink(IRON, 2.0)
	for x in [-20.0, 20.0]:
		k.pipe([Vector3(x, 0, -6), Vector3(x, 24, 0), Vector3(x, 0, 6)], 1.8, 6)
	k.ink(CREAM, 2.4)
	k.box(Vector3(0, 19, 1), Vector3(56, 11, 3.4), 0.8)
	k.ink(RED, 0.0)
	for i in 4:
		var x := -24.0 + i * 14
		k.decal([Vector2(x, 13.8), Vector2(x + 7, 13.8), Vector2(x + 11, 24.2), Vector2(x + 4, 24.2)], Kit.SIDE, 3.0)
	return k


## Tufts and daisies for a corner of a square
static func tuft() -> Kit:
	var k := Kit.new()
	for q in [[0, 0, 7], [4, 2, 5.5], [-4, 2, 5.5], [1, -3, 5]]:
		k.ink("8b9a4c", 0.0)
		k.face([Vector3(q[0] - 1.6, 0, q[1]), Vector3(q[0] + 1.6, 0, q[1]), Vector3(q[0] * 1.6, q[2], q[1] + 1)], Vector3(0, 1, 0.3).normalized())
	return k


static func daisy() -> Kit:
	var k := Kit.new()
	k.xf = Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0, 4.4, 0))
	k.ink("ffffff", 0.0)
	for i in 6:
		var a := TAU * i / 6
		k.decal(Kit.ring(cos(a) * 2.8, sin(a) * 2.8, 1.8, 1.8, 6), Kit.UP, 0.0)
	k.ink("8a6a10", 0.0)
	k.decal(Kit.ring(0, 0, 1.6, 1.6, 6), Kit.UP, 0.3)
	return k


## A pot of model paint, for the edge of the table
static func pot(colour := RED) -> Kit:
	var k := Kit.new()
	k.ink(STEEL, 3.0)
	k.lathe(V, [Vector2(0, 0), Vector2(24, 0), Vector2(24, 34), Vector2(26, 36), Vector2(26, 39), Vector2(22, 39), Vector2(21, 34)], 18, true)
	k.ink(colour, 0.0)
	k.lathe(V, [Vector2(21.4, 34.5), Vector2(0, 34.5)], 18, false)
	k.lathe(V, [Vector2(24.4, 8), Vector2(24.4, 24)], 18, false)
	k.ink(CREAM, 0.0)
	k.lathe(V, [Vector2(24.7, 13), Vector2(24.7, 18)], 18, false)
	return k


static func brush() -> Kit:
	var k := Kit.new()
	k.ink(TEAL, 2.4)
	k.pipe([Vector3(-70, 5, 0), Vector3(-30, 5, 0), Vector3(28, 5, 0)], [1.8, 4.6, 3.4], 8)
	k.ink(STEEL, 2.0)
	k.pipe([Vector3(28, 5, 0), Vector3(42, 5, 0)], 4.0, 8)
	k.ink("7a4a2a", 2.0)
	k.pipe([Vector3(43, 5, 0), Vector3(52, 5, 0), Vector3(63, 4, 0)], [4.6, 4.4, 0.8], 8)
	return k


static func pencil() -> Kit:
	var k := Kit.new()
	k.ink("e0922e", 2.4)
	k.lathe(Vector3(-75, 5, 0), [Vector2(0, 0), Vector2(5, 0), Vector2(5, 120)], 6, true, Vector3.RIGHT)
	k.ink("ecd2a0", 2.0)
	k.lathe(Vector3(45, 5, 0), [Vector2(5, 0), Vector2(1.6, 13)], 6, true, Vector3.RIGHT)
	k.ink("40342f", 1.6)
	k.lathe(Vector3(58, 5, 0), [Vector2(1.6, 0), Vector2(0, 6)], 6, true, Vector3.RIGHT)
	k.ink(RED, 2.0)
	k.lathe(Vector3(-86, 5, 0), [Vector2(0, 0), Vector2(5, 0), Vector2(5, 11)], 8, true, Vector3.RIGHT)
	return k


# ---------------------------------------------------------------- the workshop, for the garage

static func workshop() -> Kit:
	var k := Kit.new()
	for i in range(-6, 24):              # painted boards, more than a TV shows
		k.ink("5f8583" if i % 2 else "678e8a", 0.0)
		k.box(Vector3(-260 + i * 60, 120, -150), Vector3(58.5, 420, 6), 0.6)
	k.ink("a8845a", 0.0)                 # the bench
	k.box(Vector3(130, -10, 140), Vector3(2100, 18, 580), 1.0)
	k.ink("8c6a44", 0.0)
	for z in [-90.0, -20.0, 50.0, 120.0, 190.0, 260.0]:
		k.box(Vector3(130, -0.8, z), Vector3(2100, 0.6, 1.6), 0.1)
	k.ink(WOOD, 3.0)                     # a shelf, with pots of paint and a cone on it
	k.box(Vector3(-60, 168, -128), Vector3(330, 7, 44), 1.4)
	var x := -200.0
	for c in [RED, "3f7fa6", MUST, "6f9a4e"]:
		k.ink(STEEL, 2.6)
		k.lathe(Vector3(x, 171, -126), [Vector2(0, 0), Vector2(17, 0), Vector2(17, 30), Vector2(18.5, 32), Vector2(15, 32), Vector2(14, 29), Vector2(0, 29)], 14, true)
		k.ink(c, 0.0)
		k.lathe(Vector3(x, 171, -126), [Vector2(17.3, 6), Vector2(17.3, 22)], 14, false)
		x += 48
	k.xf = Transform3D(Basis.from_scale(Vector3.ONE * 1.3), Vector3(18, 171, -126))
	k.ink("e0692a", 2.4)
	k.box(Vector3(0, 1.6, 0), Vector3(22, 3.4, 22), 1.0)
	k.lathe(V, [Vector2(8.6, 3), Vector2(2.4, 27), Vector2(0, 27.6)], 10, false)
	k.ink(CREAM, 0.0)
	k.lathe(V, [Vector2(7.0, 10.4), Vector2(5.2, 17.4)], 10, false)
	k.xf = Transform3D(Basis(Vector3.BACK, 0.10), Vector3(-205, 100, -142))
	k.ink(WOOD, 2.8)                     # a hammer, a spanner and a saw on their hooks
	k.pipe([Vector3(0, -38, 0), Vector3(0, 22, 0)], [5.0, 4.0], 7)
	k.ink("8c8f98", 2.8)
	k.box(Vector3(0, 28, 0), Vector3(44, 15, 12), 2.4)
	k.xf = Transform3D(Basis(Vector3.BACK, -0.22), Vector3(-125, 96, -142))
	k.ink(STEEL, 2.8)
	k.pipe([Vector3(0, -34, 0), Vector3(0, 20, 0)], 4.6, 7)
	k.extrude([Vector2(-14, 40), Vector2(-15, 24), Vector2(-7, 15), Vector2(7, 15), Vector2(15, 24), Vector2(14, 40), Vector2(6, 42), Vector2(6, 30), Vector2(-6, 30), Vector2(-6, 42)], -4, 4, 1.0, Kit.SIDE)
	k.xf = Transform3D(Basis(Vector3.BACK, 0.35), Vector3(-30, 118, -142))
	k.ink(STEEL, 2.6)
	k.extrude([Vector2(-60, -8), Vector2(20, -16), Vector2(20, 14), Vector2(-60, 4)], -1.6, 1.6, 0.4, Kit.SIDE)
	k.ink(RED, 2.8)
	k.extrude(Kit.rounded(18, -20, 50, 20, 8), -4.5, 4.5, 1.6, Kit.SIDE)
	k.xf = Transform3D.IDENTITY
	k.ink("c99a62", 4.0)                 # the stand
	k.lathe(Vector3(0, 0, 0), [Vector2(0, 0), Vector2(84, 0), Vector2(84, 6), Vector2(79, 11), Vector2(0, 11)], 32, false)
	k.ink("8f6238", 2.0)
	k.lathe(Vector3(0, 11, 0), [Vector2(74, 0), Vector2(74, 6), Vector2(0, 6)], 32, true)
	k.ink("a3a95c", 0.0)
	k.lathe(Vector3(0, 17, 0), [Vector2(74.4, -2), Vector2(74, 0.6), Vector2(0, 0.6)], 32, false)
	return k


# ---------------------------------------------------------------- only for their pictures: what the horns sound like

static func sounder(i: int) -> Kit:
	var k := Kit.new()
	match i:
		0:                               # a bulb horn
			k.ink(MUST, 3.4)
			k.lathe(Vector3(-12, 0, 0), [Vector2(6, 0), Vector2(7, 24), Vector2(12, 38), Vector2(28, 52), Vector2(24, 52), Vector2(10, 38)], 18, false, Vector3(1, 0.22, 0.25).normalized())
			k.ink(RED, 3.4)
			k.ball(Vector3(-28, -4, -4), 18, 14, 9)
			k.ink(STEEL, 2.4)
			k.lathe(Vector3(-13, 0, 0), [Vector2(8.6, 0), Vector2(8.6, 5)], 12, true, Vector3(1, 0.22, 0.25).normalized())
		1:                               # a duck
			var y := "efc23e"
			k.ink(y, 3.2)
			k.ball(Vector3(-6, -8, 0), Vector3(30, 20, 20), 16, 9)
			k.lathe(Vector3(-28, -2, 0), [Vector2(10, 0), Vector2(0, 20)], 8, false, Vector3(-1, 0.7, 0).normalized())
			k.ball(Vector3(16, 18, 0), Vector3(17, 16, 16), 16, 9)
			k.ink("d9a52a", 2.4)
			k.ball(Vector3(-8, -5, 18), Vector3(16, 10, 5), 12, 6)
			k.ink("e0782a", 2.6)
			k.ball(Vector3(35, 14, 0), Vector3(11, 4.6, 9), 10, 6)
			_eyes(k, Vector3(28, 24, 0), 8, 5.0, 0)
		2:                               # a cow
			k.xf = Transform3D(Basis(Vector3.UP, -PI / 2), V)
			k.ink(CREAM, 3.2)
			k.ball(Vector3(0, 6, 0), Vector3(22, 26, 24), 16, 10)
			k.ink("5a463c", 0.0)
			k.ball(Vector3(8, 16, 11), Vector3(15, 14, 13), 12, 8)
			for s in [-1.0, 1.0]:
				k.ink(CREAM, 2.6)
				k.ball(Vector3(-2, 16, 32.0 * s), Vector3(6, 7, 13), 10, 6, Vector3(-14 * s, 0, 0))
				k.ink("e2c99c", 2.6)
				k.pipe([Vector3(0, 27, 13.0 * s), Vector3(2, 38, 20.0 * s), Vector3(4, 46, 17.0 * s)], [5, 3.8, 1.2], 7)
			k.ink("d9929a", 3.0)
			k.ball(Vector3(13, -12, 0), Vector3(16, 14, 22), 16, 9)
			k.ink("2b1d16", 0.0)
			for s in [-1.0, 1.0]:
				k.ball(Vector3(27.5, -9, 8.0 * s), Vector3(2, 4, 3), 7, 5)
			_eyes(k, Vector3(19, 13, 0), 9.5, 6.0, 0)
		3:                               # a trumpet
			k.xf = Transform3D(Basis(Vector3.BACK, 0.22) * Basis(Vector3.UP, -0.3), V)
			k.ink(MUST, 3.0)
			k.pipe([Vector3(-44, 6, 0), Vector3(16, 6, 0)], 3.4, 9)
			k.lathe(Vector3(14, 6, 0), [Vector2(3.6, 0), Vector2(6, 12), Vector2(11, 22), Vector2(23, 32), Vector2(20, 32), Vector2(8, 22)], 18, false, Vector3.RIGHT)
			k.pipe([Vector3(12, 6, 3), Vector3(16, -2, 4), Vector3(10, -11, 4), Vector3(-20, -11, 4), Vector3(-27, -4, 4), Vector3(-22, 5, 3)], 3.2, 8)
			k.ink(CREAM, 2.4)
			for x in [-13.0, -3.0, 7.0]:
				k.lathe(Vector3(x, -13, 1), [Vector2(4, 0), Vector2(4, 25), Vector2(0, 25)], 9, true)
				k.lathe(Vector3(x, 14, 1), [Vector2(1.6, 0), Vector2(1.6, 5), Vector2(4, 6), Vector2(4, 8), Vector2(0, 8)], 9, true)
			k.ink(MUST, 2.6)
			k.lathe(Vector3(-51, 6, 0), [Vector2(6.5, 0), Vector2(3.4, 9)], 10, true, Vector3.RIGHT)
		4:                               # a siren's lamp
			k.ink("8c7f72", 3.2)
			k.box(Vector3(0, -24, 0), Vector3(62, 13, 40), 3.0)
			k.ink(RED, 3.4)
			k.lathe(Vector3(0, -18, 0), [Vector2(22, 0), Vector2(22, 24), Vector2(16, 38), Vector2(0, 43)], 18, false)
			k.lit = false
			k.ink("ff9a78", 0.0)
			k.pipe([Vector3(-12, -10, 17.5), Vector3(-12, 8, 17.5), Vector3(-8, 17, 14)], 2.8, 7)
			k.ink(MUST, 2.0)
			for q in [[-32, 12, -52, 20], [32, 12, 52, 20], [-20, 28, -34, 46], [20, 28, 34, 46]]:
				k.pipe([Vector3(q[0], q[1], 6), Vector3(q[2], q[3], 6)], 2.6, 6)
	return k
