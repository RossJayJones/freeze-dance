extends RefCounted
## Only for the bake: the animals, and small shapes like hearts. They face +z, with their feet at 0. Parts 5 and 6 are legs, which
## shaders/solid.gdshader swings in turn. They have no outline, because that stays where it is.

const Kit := preload("res://scripts/draw/kit.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK


static func make(who: String) -> Kit:
	match who:
		"cat": return cat()
		"dog": return dog()
		"duck": return duck()
	return frog()


static func star(r: float) -> Array:
	var o := []
	for i in 10:
		o.append(Vector2.from_angle(PI / 2 + i * PI / 5) * r * (1.0 if i % 2 == 0 else 0.45))
	return o


## As wide as it says, round its middle
static func heart(wide: float) -> Array:
	var o := []
	for i in 22:
		var t := TAU * (i + 0.5) / 22
		o.append(Vector2(16.0 * pow(sin(t), 3.0), 13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t) + 2.5) * wide / 32.0)
	return o


## One that floats, and turns to the camera. Its colour comes from fx.gd
static func hearts() -> Kit:
	var k := Kit.new()
	k.ink = false
	k.paint("ffffff", 0, 0, 1.0)
	k.decal(heart(1.0), Vector3.ZERO, X, Y, Z)
	return k


static func leg(k: Kit, a: Vector3, b: Vector3, r: float, part: int, colour: Color, paw: Color):
	k.ink = false
	k.paint(colour, 0.1)
	k.slot = part
	k.tube(b, a, r * 0.8, 7, r)
	k.paint(paw, 0.1)
	k.slot = part
	k.ball(b + Vector3(0, 0.02, r * 0.4), Vector3(r * 1.0, r * 0.75, r * 1.35), 7, 4)
	k.slot = 0
	k.ink = true


static func face(k: Kit, c: Vector3, apart: float, r: float):
	k.ink = false
	for s in [-1.0, 1.0]:
		k.paint("1f1719", 0.9)
		k.ball(c + Vector3(s * apart, 0, 0), Vector3(r, r * 1.2, r * 0.6), 8, 5)
		k.paint("ffffff", 0.2, 0.0, 0.5)
		k.ball(c + Vector3(s * apart + r * 0.3, r * 0.45, r * 0.5), Vector3(r, r, r) * 0.3, 5, 3)
	k.ink = true


## A ginger cat, about a metre long with its tail, so that it can be seen up there
static func cat() -> Kit:
	var k := Kit.new()
	var fur := Color("d9822b")
	var pale := Color("f4dcb8")
	for z in [0.24, -0.22]:
		for s in [-1.0, 1.0]:
			leg(k, Vector3(s * 0.10, 0.30, z), Vector3(s * 0.10, 0.05, z), 0.055, 5 if (s > 0) == (z > 0) else 6, fur, pale)
	k.paint(fur, 0.15)
	k.ball(Vector3(0, 0.38, 0), Vector3(0.17, 0.17, 0.36), 11, 7)
	k.pipe([Vector3(0, 0.44, -0.30), Vector3(0, 0.56, -0.46), Vector3(0, 0.76, -0.52), Vector3(0.0, 0.94, -0.46), Vector3(0, 1.02, -0.36)], 0.045, 6)
	k.ball(Vector3(0, 0.63, 0.34), Vector3(0.215, 0.19, 0.18), 12, 8)
	for s in [-1.0, 1.0]:
		k.taper(Vector3(s * 0.13 - 0.07, 0.74, 0.30), Vector3(s * 0.13 + 0.07, 0.74, 0.37), Vector3(s * 0.155 - 0.012, 0.74, 0.32), Vector3(s * 0.155 + 0.012, 0.91, 0.34), 0.01)
	k.ink = false
	k.paint("a85a18", 0.1)                   # stripes
	for z in [-0.18, -0.02, 0.14]:
		k.lathe([Vector2(0.176, 0), Vector2(0.176, 0.05)], 12, Transform3D(Basis(X, PI / 2) * Basis.from_scale(Vector3(1, 1, 1)), Vector3(0, 0.385, z - 0.02)))
	k.paint(pale, 0.1)
	k.ball(Vector3(0, 0.575, 0.47), Vector3(0.10, 0.075, 0.07), 9, 5)
	k.paint("d9566a", 0.3)
	k.ball(Vector3(0, 0.615, 0.535), Vector3(0.026, 0.02, 0.016), 6, 4)
	face(k, Vector3(0, 0.68, 0.495), 0.085, 0.032)
	return k


## A spotted dog with long ears. Its tongue is out: it thinks this is a game
static func dog() -> Kit:
	var k := Kit.new()
	var fur := Color("f0e6d4")
	var spot := Color("7a4a2a")
	for z in [0.34, -0.34]:
		for s in [-1.0, 1.0]:
			leg(k, Vector3(s * 0.14, 0.46, z), Vector3(s * 0.14, 0.06, z), 0.075, 5 if (s > 0) == (z > 0) else 6, fur, fur.darkened(0.12))
	k.paint(fur, 0.15)
	k.ball(Vector3(0, 0.56, 0), Vector3(0.23, 0.23, 0.52), 12, 8)
	k.tube(Vector3(0, 0.66, 0.34), Vector3(0, 0.92, 0.52), 0.15, 9, 0.12)
	k.ball(Vector3(0, 1.02, 0.56), Vector3(0.23, 0.215, 0.24), 12, 8)
	k.ball(Vector3(0, 0.95, 0.80), Vector3(0.125, 0.10, 0.16), 10, 6)
	k.paint(spot, 0.15)
	k.pipe([Vector3(0, 0.66, -0.46), Vector3(0, 0.84, -0.62), Vector3(0, 1.06, -0.66)], 0.05, 6)
	for s in [-1.0, 1.0]:
		k.ball(Vector3(s * 0.245, 0.93, 0.50), Vector3(0.06, 0.20, 0.11), 8, 6)
	k.paint("c8372c", 0.4)                   # a red collar with a tag
	k.lathe([Vector2(0.150, 0.0), Vector2(0.155, 0.07)], 10, Kit.along(Vector3(0, 0.76, 0.40), Vector3(0, 0.92, 0.50)))
	k.ink = false
	k.paint(spot, 0.15)
	for p in [[Vector3(0.09, 0.66, 0.05), Vector3(0.155, 0.135, 0.17)], [Vector3(-0.10, 0.62, -0.28), Vector3(0.14, 0.15, 0.15)], [Vector3(0.095, 1.06, 0.63), Vector3(0.115, 0.13, 0.14)]]:
		k.ball(p[0], p[1] * 1.03, 9, 6)
	k.paint("1f1719", 0.9)
	k.ball(Vector3(0, 1.005, 0.945), Vector3(0.05, 0.038, 0.035), 7, 4)
	k.paint("e8697a", 0.4)
	k.ball(Vector3(0.02, 0.855, 0.86), Vector3(0.045, 0.085, 0.03), 7, 5)
	face(k, Vector3(0, 1.085, 0.765), 0.095, 0.036)
	return k


## The first child's: a big yellow duck with a fire helmet
static func duck() -> Kit:
	var k := Kit.new()
	var gold := Color("f2b91f")
	k.paint("e8741c", 0.3)
	for s in [-1.0, 1.0]:
		k.ball(Vector3(s * 0.24, 0.05, 0.16), Vector3(0.20, 0.06, 0.28), 9, 5)
	k.paint(gold, 0.25)
	k.ball(Vector3(0, 0.50, -0.04), Vector3(0.52, 0.46, 0.58), 18, 11)
	k.taper(Vector3(-0.20, 0.52, -0.72), Vector3(0.20, 0.66, -0.42), Vector3(-0.15, 0.52, -0.84), Vector3(0.15, 0.86, -0.64), 0.05)
	for s in [-1.0, 1.0]:
		k.lathe([Vector2(0, -0.34), Vector2(0.16, -0.24), Vector2(0.22, 0.0), Vector2(0.15, 0.24), Vector2(0, 0.32)], 10, Transform3D(Basis(Z, s * 0.28) * Basis(X, 0.9) * Basis.from_scale(Vector3(0.42, 1, 1)), Vector3(s * 0.50, 0.54, -0.06)), -2.0)
	k.ball(Vector3(0, 1.10, 0.10), Vector3(0.38, 0.36, 0.37), 18, 11)
	k.paint("e8741c", 0.4)
	k.ball(Vector3(0, 1.045, 0.50), Vector3(0.19, 0.055, 0.19), 12, 6)
	k.ball(Vector3(0, 0.975, 0.46), Vector3(0.14, 0.04, 0.14), 10, 5)
	face(k, Vector3(0, 1.18, 0.43), 0.15, 0.056)
	k.paint("c8261c", 0.9)
	k.lathe([Vector2(0.45, 0.0), Vector2(0.46, 0.035), Vector2(0.33, 0.085), Vector2(0.31, 0.22), Vector2(0.20, 0.36), Vector2(0, 0.41)], 18, Transform3D(Basis(X, -0.16) * Basis.from_scale(Vector3(0.92, 1, 1.08)), Vector3(0, 1.30, 0.06)), 0.5)
	k.paint("f2c33a", 0.8, 0.0, 0.1)
	k.box(Vector3(-0.09, 1.42, 0.36), Vector3(0.09, 1.62, 0.42), 0.02)
	return k


## The other child's: a big green frog with a police cap
static func frog() -> Kit:
	var k := Kit.new()
	var green := Color("4f9a3c")
	var pale := Color("d9e08a")
	k.paint(green, 0.35)
	for s in [-1.0, 1.0]:
		k.ball(Vector3(s * 0.46, 0.22, -0.10), Vector3(0.20, 0.21, 0.36), 11, 7)
		k.ball(Vector3(s * 0.46, 0.05, 0.26), Vector3(0.19, 0.06, 0.24), 9, 5)
		k.tube(Vector3(s * 0.34, 0.52, 0.22), Vector3(s * 0.25, 0.07, 0.46), 0.085, 8, 0.07)
		k.ball(Vector3(s * 0.25, 0.05, 0.50), Vector3(0.13, 0.05, 0.14), 9, 5)
	k.ball(Vector3(0, 0.50, 0.0), Vector3(0.47, 0.44, 0.44), 18, 11)
	k.ball(Vector3(0, 0.98, 0.08), Vector3(0.50, 0.32, 0.40), 18, 11)
	for s in [-1.0, 1.0]:
		k.ball(Vector3(s * 0.26, 1.25, 0.20), Vector3(0.17, 0.17, 0.17), 11, 7)
	k.ink = false
	k.paint(pale, 0.2)
	k.ball(Vector3(0, 0.46, 0.10), Vector3(0.36, 0.37, 0.375), 14, 9)
	k.paint("7c2f35", 0.2)                   # a very wide smile
	var lip := []
	for i in 13:
		var a := lerpf(-0.95, 0.95, i / 12.0)
		lip.append(Vector3(0, 0.98, 0.08) + Vector3(sin(a) * 0.50, -0.055 - 0.085 * cos(a * 1.55), cos(a) * 0.395))
	for i in 12:
		k.tube(lip[i], lip[i + 1], 0.016, 5)
	for s in [-1.0, 1.0]:
		k.paint("fdf8ea", 0.4, 0.0, 0.15)
		k.ball(Vector3(s * 0.265, 1.27, 0.30), Vector3(0.115, 0.12, 0.085), 10, 6)
	face(k, Vector3(0, 1.27, 0.375), 0.262, 0.056)
	k.paint("23407c", 0.5)
	var on := Transform3D(Basis(X, -0.08), Vector3(0, 1.27, 0.02))
	k.lathe([Vector2(0.21, 0.0), Vector2(0.215, 0.10), Vector2(0.33, 0.21), Vector2(0.31, 0.27), Vector2(0, 0.33)], 16, on, 0.5)
	k.paint("17171d", 0.9)
	k.box(Vector3(-0.17, 1.375, 0.10), Vector3(0.17, 1.405, 0.36), 0.01)
	k.paint("f2c33a", 0.9, 0.0, 0.2)
	k.ball(Vector3(0, 1.445, 0.285), Vector3(0.065, 0.075, 0.035), 9, 5)
	return k


## The plain blocks that cast their shadows
static func shade(who: String) -> Kit:
	var k := Kit.new()
	k.ink = false
	match who:
		"cat":
			k.crate(Vector3(-0.13, 0.24, -0.30), Vector3(0.13, 0.50, 0.30), "xXyYzZ")
			k.crate(Vector3(-0.17, 0.48, 0.20), Vector3(0.17, 0.78, 0.48), "xXyYzZ")
			for z in [-0.22, 0.24]:
				k.crate(Vector3(-0.12, 0, z - 0.05), Vector3(0.12, 0.26, z + 0.05), "xXzZ")
		"dog":
			k.crate(Vector3(-0.18, 0.38, -0.45), Vector3(0.18, 0.74, 0.45), "xXyYzZ")
			k.crate(Vector3(-0.18, 0.74, 0.36), Vector3(0.18, 1.18, 0.86), "xXyYzZ")
			for z in [-0.34, 0.34]:
				k.crate(Vector3(-0.18, 0, z - 0.06), Vector3(0.18, 0.4, z + 0.06), "xXzZ")
		_:
			k.ball(Vector3(0, 0.48, 0), Vector3(0.42, 0.42, 0.42), 9, 6)
			k.ball(Vector3(0, 1.10, 0.08), Vector3(0.34, 0.36, 0.32), 9, 6)
	return k
