extends RefCounted
## Every animal, modelled in voxels a twentieth of a square across: the four golfers, the mole, the frog and the duck.
## They face +z, towards the camera. Each is one mesh whose parts (tail, head, arms ...) are moved by rig.gd.

const Vox := preload("res://scripts/vox.gd")
const Shape := preload("res://scripts/shape.gd")
const S := 0.05

enum {BODY, HEAD, GRIP, PUTTER, IRON, DRIVER, WEDGE, ARM_L, ARM_R, TAIL, FOOT_L, FOOT_R, LIDS, HAPPY, PARTS}

const CAP := Color(0.85, 0.28, 0.23, 0.75)       # alpha .75 and .5 are swapped for the player's own colours
const BRIM := Color(0.56, 0.16, 0.13, 0.5)
const MUST := Color("e8b33a")
const DARK := Color("3b2723")
const INK := Color("2b1d16")
const WHITE := Color("fffaf0")
const MOUTH := Color("7a2a20")
const TONGUE := Color("e0706a")
const STEEL := Color("c3cad2")
const STEEL2 := Color("98a2ad")

const KINDS := ["fox", "bear", "rabbit", "penguin"]
const NAMES := {fox = "Fox", bear = "Bear", rabbit = "Rabbit", penguin = "Penguin"}
## Where each part turns, in voxels
const PIVOT := {
	fox = {head = Vector3(0, 12, 0), arm = Vector3(0, 11, 1), side = 6.0, tail = Vector3(0, 5, -3)},
	bear = {head = Vector3(0, 12, 0), arm = Vector3(0, 11, 1), side = 8.0, tail = Vector3(0, 6, -5)},
	rabbit = {head = Vector3(0, 12, 0), arm = Vector3(0, 11, 1), side = 7.0, tail = Vector3(0, 5, -4)},
	penguin = {head = Vector3(0, 13, 0), arm = Vector3(0, 11, 1), side = 9.0, tail = Vector3(0, 3, -5)}}



static func _add(s: Shape, x: Vox, part: int, shift := Vector3.ZERO):
	x.into(s, S, shift * S, part)


## Big eyes, three voxels by five, with a glint
static func _eyes(h: Vox, x: int, y: int):
	h.fronts(x, y, x + 2, y + 4, WHITE)
	h.fronts(x, y, x + 1, y + 3, INK)
	h.front(x + 1, y + 3, WHITE)


## Eyelids and smiling eyes sit just in front of the face, and are shrunk to nothing until they're wanted
static func _lids(s: Shape, h: Vox, x: int, y: int, fur):
	for happy in [false, true]:
		var l := Vox.new(h.lo, h.lo + h.dim, true)
		for i in range(x, x + 3):
			for j in range(y, y + 5):
				for z in range(h.lo.z + h.dim.z - 1, h.lo.z - 1, -1):
					if h.at(i, j, z):
						var line: bool = j == y + 1 if not happy else (j in [y + 2, y + 3] if i == x + 1 else j in [y + 1, y + 2])
						l.dot(i, j, z, INK if line else fur)
						break
		_add(s, l, HAPPY if happy else LIDS, Vector3(0, 0, 0.45))


## A golf cap, worn well back with a short brim, because the camera looks down on them
static func _cap(h: Vox, y: int, wide: int, front: int, back: int, tall := 4):
	var dome := Vox.new(Vector3i(-wide, y - 2, back), Vector3i(wide - 1, y + tall - 1, front))
	dome.lump(dome.lo, dome.lo + dome.dim - Vector3i.ONE, CAP, 4.5)
	for j in range(y, y + tall):                  # only the top of the dome: the head goes on underneath
		for z in range(back, front + 1):
			for x in range(-wide, wide):
				if dome.at(x, j, z):
					h._one(x, j, z, h.ink(CAP))
	h.box(Vector3i(0, y, front), Vector3i(wide - 1, y, front + 1), BRIM)
	h.box(Vector3i(0, y, front + 2), Vector3i(wide - 2, y, front + 2), BRIM)
	h.box(Vector3i(0, y + tall, (front + back) / 2), Vector3i(0, y + tall, (front + back) / 2 + 1), MUST)


## Both arms, meeting on the club at the animal's right side, and the four clubs
static func _grip(s: Shape, fur, paw, side: int):
	var g := Vox.new(Vector3i(-14, 0, -4), Vector3i(9, 14, 12))
	g.line(Vector3(-side, 11, 1), Vector3(-side - 1, 6, 4), 3, fur)
	g.line(Vector3(side - 1, 11, 1), Vector3(1, 8, 5), 3, fur)
	g.line(Vector3(1, 8, 5), Vector3(-side, 6, 5), 3, fur)
	g.lump(Vector3i(-side - 3, 4, 3), Vector3i(-side + 1, 7, 7), paw, 3.5)
	_add(s, g, GRIP)
	for k in 4:
		var c := Vox.new(Vector3i(-18, -1, -2), Vector3i(0, 12, 16))
		var top := Vector3(-side - 1, 9, 4)
		var low := Vector3(-side - 3, 1, 7)
		c.line(top, low, 1, STEEL)
		c.line(top + Vector3(0, 1, 0), top.lerp(low, 0.3), 1, DARK)
		var x := -side - 3
		match k:
			0:
				c.box(Vector3i(x - 4, 0, 7), Vector3i(x + 1, 1, 8), STEEL2)
				c.box(Vector3i(x - 4, 0, 8), Vector3i(x + 1, 1, 8), STEEL)
			1:
				c.box(Vector3i(x - 3, 0, 7), Vector3i(x + 1, 2, 8), STEEL)
				c.box(Vector3i(x - 3, 3, 7), Vector3i(x - 1, 3, 7), STEEL)
				c.box(Vector3i(x - 3, 1, 8), Vector3i(x, 1, 8), STEEL2)
			2:
				c.lump(Vector3i(x - 4, 0, 5), Vector3i(x + 1, 3, 9), Color("8b4a2e"), 3.0)
				c.box(Vector3i(x - 2, 1, 9), Vector3i(x - 1, 2, 9), MUST)
				c.box(Vector3i(x - 3, 3, 6), Vector3i(x, 3, 7), Color("b56a3e"))
			3:
				c.box(Vector3i(x - 4, 0, 8), Vector3i(x + 1, 1, 9), STEEL)
				c.box(Vector3i(x - 4, 2, 7), Vector3i(x + 1, 3, 8), STEEL)
				c.box(Vector3i(x - 4, 4, 7), Vector3i(x - 1, 4, 7), STEEL)
				c.box(Vector3i(x - 3, 1, 9), Vector3i(x, 1, 9), STEEL2)
		_add(s, c, PUTTER + k)


static func _arms(s: Shape, fur, paw, side: int):
	for k in [ARM_L, ARM_R]:
		var a := Vox.new(Vector3i(-2, -8, -2), Vector3i(2, 2, 2))
		a.box(Vector3i(-1, -7, -1), Vector3i(1, 1, 1), fur)
		a.box(Vector3i(-1, -7, -1), Vector3i(1, -5, 1), paw)
		var x := side if k == ARM_L else -side - 1
		_add(s, a, k, Vector3(x, 11, 0))


static func _feet(s: Shape, shoe, leg, x0 := 1, x1 := 4):
	for k in [FOOT_L, FOOT_R]:
		var f := Vox.new(Vector3i(-7, 0, -3), Vector3i(6, 4, 5))
		var a := x0 if k == FOOT_L else -1 - x1
		var b := x1 if k == FOOT_L else -1 - x0
		f.box(Vector3i(a, 0, -2), Vector3i(b, 1, 3), shoe)
		f.box(Vector3i(a, 0, 4), Vector3i(b, 0, 4), shoe)
		if leg != null:
			f.box(Vector3i(a, 2, -2), Vector3i(b - 1 if k == FOOT_L else b, 4, 1), leg)
		_add(s, f, k)


static func _body(fur, belly, wide: int, deep: int, spot: Vector2, power := 4.0) -> Vox:
	var b := Vox.new(Vector3i(-10, 1, -8), Vector3i(9, 15, 8), true)
	b.lump(Vector3i(-wide, 2, -deep), Vector3i(wide - 1, 13, deep - 1), fur, power)
	b.paint(func(x, y, z): return belly if z >= 1 and absf(x + 0.5) < spot.x and y >= 4 and y < 4 + spot.y - (1 if absf(x + 0.5) > spot.x - 1.0 else 0) else null)
	return b


static func fox() -> Shape:
	var s := Shape.new()
	var F := Color("dc7430")
	var L := Color("fae9c8")
	_feet(s, DARK, DARK)
	_add(s, _body(F, L, 5, 4, Vector2(3, 8)), BODY)
	var h := Vox.new(Vector3i(-11, 11, -9), Vector3i(10, 34, 14), true)
	h.lump(Vector3i(-8, 12, -6), Vector3i(7, 24, 5), F, 5.0)
	h.box(Vector3i(8, 14, -1), Vector3i(8, 16, 3), L)                        # cheek tufts
	h.box(Vector3i(8, 17, 0), Vector3i(8, 17, 2), F)
	h.paint(func(x, y, z): return L if z >= -1 and y <= 13 + int(absf(x + 0.5) * 0.5) else null)
	_eyes(h, 2, 17)
	h.box(Vector3i(0, 13, 6), Vector3i(2, 15, 7), L)                         # muzzle
	h.box(Vector3i(0, 13, 8), Vector3i(1, 14, 8), L)
	h.box(Vector3i(0, 16, 6), Vector3i(1, 16, 7), F)
	h.box(Vector3i(0, 15, 8), Vector3i(0, 16, 9), DARK)
	h.box(Vector3i(0, 13, 8), Vector3i(0, 13, 8), MOUTH)
	h.box(Vector3i(0, 12, 6), Vector3i(1, 12, 7), MOUTH)
	_cap(h, 23, 6, 4, -7)
	for r in [[23, 3, 8], [24, 3, 8], [25, 4, 8], [26, 4, 8], [27, 5, 8], [28, 6, 8], [29, 7, 8]]:       # ears, up through the cap
		h.box(Vector3i(r[1], r[0], -3), Vector3i(r[2], r[0], -1), F if r[0] < 28 else DARK)
	h.box(Vector3i(5, 24, -1), Vector3i(6, 26, -1), DARK)
	_add(s, h, HEAD)
	_lids(s, h, 2, 17, F)
	var t := Vox.new(Vector3i(-16, 1, -18), Vector3i(6, 24, 0))
	var way := [Vector3(0, 5, -4), Vector3(-2, 5, -7), Vector3(-5, 6, -9), Vector3(-8, 9, -9), Vector3(-9, 13, -9), Vector3(-8, 17, -9)]
	var fat := [2, 4, 6, 7, 6, 3]
	for i in way.size() - 1:
		for k in 3:
			var p: Vector3 = way[i].lerp(way[i + 1], k / 3.0)
			var r: float = lerpf(fat[i], fat[i + 1], k / 3.0) / 2.0
			t.lump(Vector3i(roundi(p.x - r), roundi(p.y - r), roundi(p.z - r)), Vector3i(roundi(p.x + r), roundi(p.y + r), roundi(p.z + r)), F if p.y < 12.5 else L, 4.0)
	_add(s, t, TAIL)
	_grip(s, F, DARK, 6)
	_arms(s, F, DARK, 5)
	return s


static func bear() -> Shape:
	var s := Shape.new()
	var F := Color("97623a")
	var L := Color("e4bd94")
	var D := Color("7a4d2c")
	_feet(s, D, F, 1, 5)
	_add(s, _body(F, L, 7, 5, Vector2(4, 8), 4.5), BODY)
	var h := Vox.new(Vector3i(-12, 11, -9), Vector3i(11, 34, 14), true)
	h.lump(Vector3i(-9, 12, -7), Vector3i(8, 24, 5), F, 4.5)
	h.lump(Vector3i(6, 22, -4), Vector3i(10, 26, -1), F, 4.0)
	h.box(Vector3i(7, 23, -1), Vector3i(9, 24, -1), L)
	h.box(Vector3i(0, 13, 6), Vector3i(3, 16, 7), L)
	h.box(Vector3i(0, 13, 8), Vector3i(2, 16, 8), L)
	h.box(Vector3i(0, 16, 8), Vector3i(1, 17, 9), DARK)
	h.box(Vector3i(0, 14, 9), Vector3i(0, 15, 9), L.darkened(0.12))
	h.box(Vector3i(0, 13, 9), Vector3i(1, 13, 9), MOUTH)
	h.dot(2, 14, 8, MOUTH)
	_eyes(h, 3, 17)
	h.fronts(6, 14, 7, 15, Color("c97a55"))
	_cap(h, 23, 7, 4, -7)
	_add(s, h, HEAD)
	_lids(s, h, 3, 17, F)
	var t := Vox.new(Vector3i(-3, 3, -10), Vector3i(2, 9, -3), true)
	t.lump(Vector3i(-2, 4, -8), Vector3i(1, 7, -5), D, 4.0)
	_add(s, t, TAIL)
	_grip(s, F, D, 7)
	_arms(s, F, D, 7)
	return s


static func rabbit() -> Shape:
	var s := Shape.new()
	var F := Color("d9c8a8")
	var L := Color("fbf3e2")
	var P := Color("e39a8d")
	_feet(s, L, F, 1, 4)
	_add(s, _body(F, L, 6, 4, Vector2(3, 8)), BODY)
	var h := Vox.new(Vector3i(-10, 11, -9), Vector3i(9, 42, 12), true)
	h.lump(Vector3i(-8, 12, -6), Vector3i(7, 23, 5), F, 4.5)
	h.box(Vector3i(0, 13, 6), Vector3i(3, 15, 6), L)
	h.box(Vector3i(0, 16, 6), Vector3i(1, 16, 6), P)
	h.box(Vector3i(0, 15, 7), Vector3i(0, 16, 7), P)
	h.box(Vector3i(0, 13, 6), Vector3i(1, 13, 6), MOUTH)
	h.box(Vector3i(0, 12, 6), Vector3i(0, 13, 7), WHITE)                     # two front teeth
	_eyes(h, 2, 17)
	h.fronts(5, 14, 6, 15, Color("efb3a3"))
	h.box(Vector3i(0, 22, -7), Vector3i(8, 23, 5), CAP)                      # a visor, so the ears stand free
	h.box(Vector3i(0, 22, -6), Vector3i(7, 23, 4), F)
	h.box(Vector3i(8, 22, -7), Vector3i(8, 23, -7), null)
	h.box(Vector3i(8, 22, 5), Vector3i(8, 23, 5), null)
	h.box(Vector3i(0, 23, 6), Vector3i(6, 23, 6), BRIM)
	h.box(Vector3i(0, 23, 7), Vector3i(5, 23, 7), BRIM)
	h.box(Vector3i(2, 24, -4), Vector3i(5, 36, -2), F)                       # ears
	h.box(Vector3i(2, 37, -4), Vector3i(4, 37, -2), F)
	h.box(Vector3i(6, 27, -4), Vector3i(6, 34, -2), F)
	h.box(Vector3i(3, 25, -2), Vector3i(4, 35, -2), P)
	_add(s, h, HEAD)
	_lids(s, h, 2, 17, F)
	var t := Vox.new(Vector3i(-4, 2, -11), Vector3i(3, 10, -2), true)
	t.lump(Vector3i(-3, 3, -9), Vector3i(2, 8, -4), WHITE, 4.0)
	_add(s, t, TAIL)
	_grip(s, F, L, 6)
	_arms(s, F, L, 6)
	return s


static func penguin() -> Shape:
	var s := Shape.new()
	var K := Color("465370")
	var W := Color("fcf7ea")
	var O := Color("f08c30")
	_feet(s, O, null, 1, 5)
	_add(s, _body(K, W, 8, 5, Vector2(6, 9), 5.0), BODY)
	var h := Vox.new(Vector3i(-10, 12, -9), Vector3i(9, 32, 14), true)
	h.lump(Vector3i(-8, 13, -6), Vector3i(7, 25, 5), K, 5.0)
	h.paint(func(x, y, z): return W if z >= 2 and y <= 22 and y >= 14 and absf(x + 0.5) < 6.6 and not (absf(x + 0.5) < 1.0 and y > 20) else null)
	_eyes(h, 2, 17)
	h.box(Vector3i(0, 15, 6), Vector3i(2, 17, 6), O)
	h.box(Vector3i(0, 15, 7), Vector3i(1, 16, 8), O)
	h.box(Vector3i(0, 15, 9), Vector3i(0, 15, 9), O)
	h.box(Vector3i(0, 14, 6), Vector3i(1, 14, 7), Color("c05a24"))
	h.fronts(5, 15, 6, 16, Color("f4bca8"))
	_cap(h, 24, 7, 4, -7)
	_add(s, h, HEAD)
	_lids(s, h, 2, 17, W)
	var t := Vox.new(Vector3i(-4, 0, -11), Vector3i(3, 6, -3), true)
	t.box(Vector3i(0, 1, -7), Vector3i(3, 3, -5), K)
	t.box(Vector3i(0, 1, -9), Vector3i(1, 2, -8), K)
	_add(s, t, TAIL)
	_grip(s, K, K.lightened(0.15), 8)
	_arms(s, K, K.lightened(0.15), 8)
	return s


# ---------------------------------------------------------------- the others

static func _mole_colours() -> Array:
	return [Color("7d6a68"), Color("b59e95"), Color("f0a197")]


## The mole caddie from the waist up, in a golf cap. His waving paw is a shape of its own.
static func mole() -> Shape:
	var s := Shape.new()
	var c := _mole_colours()
	var h := Vox.new(Vector3i(-13, -2, -9), Vector3i(12, 28, 13), true)
	h.lump(Vector3i(-9, -2, -7), Vector3i(8, 20, 6), c[0], 4.0)
	h.paint(func(x, y, z): return c[1] if z >= 3 and absf(x + 0.5) < 5.6 and y < 8 else null)
	h.box(Vector3i(0, 10, 7), Vector3i(4, 13, 8), c[1])
	h.box(Vector3i(0, 12, 9), Vector3i(2, 14, 10), c[2])
	h.dot(1, 13, 10, DARK)
	h.box(Vector3i(0, 9, 7), Vector3i(2, 10, 7), MOUTH)
	h.box(Vector3i(0, 9, 7), Vector3i(1, 9, 7), TONGUE)
	h.fronts(3, 15, 4, 17, INK)
	h.front(4, 17, WHITE)
	h.fronts(6, 11, 7, 12, Color("c98878"))
	_cap(h, 19, 8, 5, -7, 4)
	h.into(s, S)
	var p := Vox.new(Vector3i(-14, 0, 0), Vector3i(-8, 9, 10))
	p.box(Vector3i(-13, 3, 5), Vector3i(-9, 6, 8), c[2])
	p.box(Vector3i(-13, 3, 9), Vector3i(-13, 3, 9), WHITE)
	p.box(Vector3i(-11, 3, 9), Vector3i(-11, 3, 9), WHITE)
	p.box(Vector3i(-9, 3, 9), Vector3i(-9, 3, 9), WHITE)
	p.into(s, S)
	return s


static func mole_paw() -> Shape:           # turns at its own (0, 0, 0)
	var s := Shape.new()
	var c := _mole_colours()
	var p := Vox.new(Vector3i(-3, 0, -2), Vector3i(3, 12, 3))
	p.box(Vector3i(-1, 0, -1), Vector3i(1, 5, 1), c[0])
	p.box(Vector3i(-2, 5, -1), Vector3i(2, 9, 1), c[2])
	for x in [-2, 0, 2]:
		p.box(Vector3i(x, 10, 0), Vector3i(x, 10, 0), WHITE)
	p.into(s, S)
	return s


static func mound() -> Shape:
	var s := Shape.new()
	var m := Vox.new(Vector3i(-16, 0, -13), Vector3i(15, 6, 14), true)
	m.lump(Vector3i(-15, -4, -12), Vector3i(14, 3, 13), Color("8b5a36"), 2.6)
	m.lump(Vector3i(-12, -4, -10), Vector3i(11, 5, 11), Color("9a673f"), 2.6)
	m.box(Vector3i(0, 0, -8), Vector3i(9, 6, 7), null)
	for d in [[-12, 3, 9], [-6, 4, 11], [5, 4, 11], [11, 2, 11], [1, 3, 13]]:
		m._one(d[0], d[1], d[2], m.ink(Color("6b4428")))
	m.into(s, S)
	return s


static func frog() -> Shape:
	var s := Shape.new()
	var G := Color("7fb548")
	var D := Color("5f9440")
	var L := Color("e6eeb0")
	var f := Vox.new(Vector3i(-12, 0, -9), Vector3i(11, 22, 10), true)
	f.lump(Vector3i(-7, 1, -6), Vector3i(6, 11, 6), G, 3.6)
	f.paint(func(x, y, z): return L if z >= 3 and absf(x + 0.5) < 4.6 and y < 7 else null)
	f.box(Vector3i(6, 0, -5), Vector3i(9, 4, 3), D)
	f.box(Vector3i(7, 0, 4), Vector3i(10, 0, 7), D)
	f.box(Vector3i(3, 0, 5), Vector3i(5, 0, 8), D)
	f.box(Vector3i(4, 1, 4), Vector3i(5, 3, 5), G)
	f.box(Vector3i(2, 11, -1), Vector3i(6, 16, 4), G)
	f.box(Vector3i(2, 12, 5), Vector3i(5, 15, 5), WHITE)
	f.box(Vector3i(2, 12, 6), Vector3i(3, 14, 6), INK)
	f.dot(3, 14, 6, WHITE)
	f.fronts(0, 8, 4, 8, MOUTH)
	f.front(5, 9, MOUTH)
	f.fronts(5, 7, 5, 7, Color("d99a62"))
	f.into(s, S)
	return s


static func duck() -> Shape:               # side on, swimming to the right: it turns to face the way it goes
	var s := Shape.new()
	var W := Color("fbf6e8")
	var B := Color("e6dcc6")
	var O := Color("f0a43a")
	var d := Vox.new(Vector3i(-9, 0, -14), Vector3i(8, 26, 16), true)
	d.lump(Vector3i(-7, 0, -10), Vector3i(6, 9, 7), W, 3.4)
	d.box(Vector3i(0, 8, -12), Vector3i(3, 11, -8), W)
	d.box(Vector3i(0, 11, -13), Vector3i(1, 12, -10), W)
	d.box(Vector3i(7, 3, -6), Vector3i(7, 7, 3), B)
	d.box(Vector3i(7, 4, -8), Vector3i(7, 6, -7), B)
	d.lump(Vector3i(-5, 9, 1), Vector3i(4, 20, 10), W, 4.0)
	d.box(Vector3i(0, 12, 11), Vector3i(3, 13, 14), O)
	d.box(Vector3i(0, 14, 11), Vector3i(2, 14, 12), O)
	d.fronts(2, 15, 3, 17, INK)
	d.front(3, 17, WHITE)
	d.fronts(4, 13, 4, 13, Color("efb3a3"))
	d.box(Vector3i(0, 20, 4), Vector3i(0, 22, 5), W)
	d.into(s, S)
	return s


static func golfer(kind: String) -> ArrayMesh:
	match kind:
		"fox": return fox().mesh()
		"bear": return bear().mesh()
		"rabbit": return rabbit().mesh()
	return penguin().mesh()
