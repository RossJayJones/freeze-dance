extends RefCounted
## The things to hit and to get in the stunt jobs, built in code like everything in models.gd. Lengths are metres, x is
## forward and y is up. They're a little larger than life, because they're seen from high above.

const Kit := preload("res://scripts/kit.gd")
const Store := preload("res://scripts/store.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const DARK := "2c2425"
const CREAM := "fbf0d6"

## Every shape: how it's made, how far out it can be touched in x and z, and how high something sits on it
const ALL := {
	"drum": [1.6, 1.6, 0.0], "tub": [1.7, 1.4, 0.75], "ham": [1.7, 1.2, 0.0], "hat": [1.7, 1.5, 0.0], "nut": [1.5, 1.5, 0.0], "nuts": [2.8, 2.0, 0.0],
	"red van": [2.4, 1.4, 0.0], "blue van": [2.4, 1.4, 0.0], "red bus": [3.3, 1.5, 0.0], "green bus": [3.3, 1.5, 0.0],
	"box": [1.3, 1.3, 1.75], "mud": [2.2, 1.7, 0.02], "frog": [1.4, 1.2, 0.0], "pig": [1.7, 1.1, 0.0], "hen": [1.4, 1.0, 0.0], "pin": [1.9, 1.5, 0.0], "tin": [1.7, 1.2, 0.0]}


static func make(id: String) -> Kit:
	match id:
		"drum": return _drum()
		"tub": return _tub()
		"ham": return _ham()
		"hat": return _hat()
		"nut": return _nuts([[Vector3(0, 0, -0.2), 1.35]])
		"nuts": return _nuts([[Vector3(-1.85, 0, 0.7), 0.92], [Vector3(0, 0, 1.0), 0.92], [Vector3(1.85, 0, 0.7), 0.92], [Vector3(-0.95, 0.1, -1.0), 0.92], [Vector3(0.95, 0.1, -1.0), 0.92]])
		"red van": return _van("d0392a")
		"blue van": return _van("2f78c4")
		"red bus": return _bus("d0392a")
		"green bus": return _bus("4c9a4c")
		"box": return _box()
		"mud": return _mud()
		"frog": return _frog()
		"pig": return _pig()
		"hen": return _hen()
		"pin": return _pin()
	return _tin()


static func model(id: String, mat: Material = null) -> MeshInstance3D:
	return Store.model("stuff_" + id, make.bind(id), mat)


static func _round(prof: Array) -> Array:
	return prof.map(func(p): return Vector2(p[0], p[1]))


static func _drum() -> Kit:
	var k := Kit.new()
	k.paint("cf3f2c", 0.35)
	k.lathe(_round([[0, 0.1], [1.42, 0.1], [1.42, 1.7], [0, 1.7]]), 22)
	k.paint("f0b32e", 0.6)
	for y in [0.0, 1.5]:
		k.lathe(_round([[1.40, y], [1.56, y], [1.56, y + 0.28], [1.40, y + 0.28]]), 22)
	k.paint(CREAM, 0.2)
	k.lathe(_round([[1.42, 1.70], [1.30, 1.78], [0, 1.80]]), 22)
	k.ink = false
	k.paint(CREAM, 0.1)
	for i in 14:
		var a := TAU * i / 14
		var b := TAU * (i + 1) / 14
		var p := Vector3(cos(a) * 1.46, 0.3 if i % 2 else 1.48, sin(a) * 1.46)
		var q := Vector3(cos(b) * 1.46, 1.48 if i % 2 else 0.3, sin(b) * 1.46)
		k.tube(p, q, 0.06, 5)
	k.ink = true
	# a pair of sticks across the top
	k.paint("b98148", 0.3)
	for s in [-1.0, 1.0]:
		k.tube(Vector3(-1.1, 1.90, s * 0.75), Vector3(1.0, 1.90, -s * 0.35), 0.09, 6)
		k.ball(Vector3(1.05, 1.92, -s * 0.38), Vector3.ONE * 0.19, 8, 5)
	return k


static func _tub() -> Kit:
	var k := Kit.new()
	k.paint("8fb9c4", 0.7, 0.25)
	k.xf = Transform3D(Basis.from_scale(Vector3(1.16, 1, 0.92)), Vector3.ZERO)
	k.lathe(_round([[0, 0.05], [1.05, 0.05], [1.36, 1.25], [1.22, 1.25], [1.0, 0.45], [0, 0.45]]), 22)
	k.paint("d7e6e8", 0.8, 0.3)
	k.lathe(_round([[1.33, 1.16], [1.47, 1.18], [1.47, 1.32], [1.33, 1.34], [1.18, 1.26]]), 22)
	k.paint("6d98a5", 0.6, 0.25)
	for y in [0.4, 0.82]:
		k.lathe(_round([[1.06 + y * 0.25, y], [1.14 + y * 0.25, y + 0.03], [1.06 + y * 0.25, y + 0.1]]), 22)
	k.xf = Transform3D.IDENTITY
	k.paint("d7e6e8", 0.8, 0.3)
	for s in [-1.0, 1.0]:
		k.pipe([Vector3(s * 1.62, 1.1, -0.35), Vector3(s * 1.92, 1.2, -0.3), Vector3(s * 1.98, 1.2, 0), Vector3(s * 1.92, 1.2, 0.3), Vector3(s * 1.62, 1.1, 0.35)], 0.09, 6)
	return k


static func _ham() -> Kit:
	var k := Kit.new()
	k.xf = Transform3D(Basis(Z, 0.12), Vector3(0, 0.98, 0))
	k.paint("b3562f", 0.5)
	k.lathe([Vector2(0.86, -1.18), Vector2(1.02, -0.86), Vector2(1.06, -0.4), Vector2(0.96, 0.1), Vector2(0.72, 0.62), Vector2(0.44, 1.02), Vector2(0.24, 1.2), Vector2(0, 1.24)], 18, Transform3D(Basis(Z, -PI / 2), Vector3.ZERO), 0.3)
	k.paint("fbe3d2", 0.2)
	k.lathe([Vector2(0.86, -1.18), Vector2(0.80, -1.22), Vector2(0, -1.24)], 18, Transform3D(Basis(Z, -PI / 2), Vector3.ZERO))
	k.ink = false
	k.paint("e58079", 0.25)
	k.lathe([Vector2(0.70, -1.225), Vector2(0.66, -1.27), Vector2(0, -1.28)], 18, Transform3D(Basis(Z, -PI / 2), Vector3.ZERO))
	k.paint("fff3dc", 0.2)
	k.lathe([Vector2(0.24, -1.27), Vector2(0.20, -1.32), Vector2(0, -1.33)], 12, Transform3D(Basis(Z, -PI / 2), Vector3.ZERO))
	k.paint("7c3a1d", 0.3)
	for i in 4:
		var x := -0.55 + i * 0.36
		k.pipe(range(-3, 4).map(func(j): return Vector3(x + j * 0.09, cos(j * 0.32) * (1.07 - maxf(0.0, x) * 0.42), sin(j * 0.32) * (1.07 - maxf(0.0, x) * 0.42))), 0.045, 5)
	k.ink = true
	k.paint("fff3dc", 0.3)
	k.tube(Vector3(1.05, 0, 0), Vector3(1.85, 0, 0), 0.20, 10)
	k.ball(Vector3(1.95, 0.05, -0.19), Vector3.ONE * 0.29, 10, 6)
	k.ball(Vector3(1.95, 0.05, 0.19), Vector3.ONE * 0.29, 10, 6)
	return k


## A tall top hat, which nobody could take for a ham
static func _hat() -> Kit:
	var k := Kit.new()
	k.paint("4a3f58", 0.5)
	k.lathe(_round([[0, 0.05], [1.62, 0.05], [1.78, 0.16], [1.62, 0.24], [0.98, 0.24], [1.02, 0.9], [1.18, 1.95], [1.10, 2.05], [0, 2.02]]), 24)
	k.paint("e24a35", 0.4)
	k.lathe(_round([[0.98, 0.26], [1.08, 0.28], [1.12, 0.74], [1.0, 0.78]]), 24)
	return k


## Hazelnuts, as on the scoreboard: brown shells with pale ends. They lean back, because they're seen from above
static func _nuts(at: Array) -> Kit:
	var k := Kit.new()
	for one in at:
		var s: float = one[1]
		k.xf = Transform3D(Basis(X, -0.5) * Basis(Z, one[0].x * -0.12) * Basis.from_scale(Vector3.ONE * s), one[0] + Vector3(0, 0.35 * s, 0))
		k.paint("b06a34", 0.6)
		k.lathe(_round([[0.93, 0.62], [0.98, 0.95], [0.86, 1.38], [0.5, 1.78], [0.16, 1.98], [0, 2.12]]), 16, Transform3D.IDENTITY, 0.3)
		k.paint("ecd09a", 0.2)
		k.lathe(_round([[0, 0.02], [0.5, 0.06], [0.82, 0.3], [0.96, 0.62], [0.90, 0.68]]), 16, Transform3D.IDENTITY, 0.3)
		k.ink = false
		k.paint("8a4f26", 0.3)
		for i in 5:
			var a := TAU * i / 5 + 0.4
			k.pipe([[0.98, 0.95], [0.88, 1.36], [0.53, 1.77]].map(func(p): return Vector3(cos(a) * p[0], p[1], sin(a) * p[0])), 0.045, 5)
		k.ink = true
		# a leaf at the tip, so that it's plainly a nut and not a ball
		k.paint("5f9a48", 0.3)
		k.ball(Vector3(0.52, 2.12, 0.1), Vector3(0.62, 0.10, 0.34), 10, 5)
	k.xf = Transform3D.IDENTITY
	return k


static func _wheels(k: Kit, xs: Array, w: float, r: float):
	for x in xs:
		for s in [-1.0, 1.0]:
			var at := Transform3D(Basis(X, s * PI / 2), Vector3(x, r, s * w))
			k.paint("2a2425", 0.1)
			k.lathe([Vector2(0, -0.12), Vector2(r, -0.12), Vector2(r, 0.10), Vector2(r * 0.6, 0.14), Vector2(0, 0.10)], 14, at)
			k.paint("d9d2c0", 0.6, 0.3)
			k.lathe([Vector2(r * 0.5, 0.13), Vector2(r * 0.4, 0.18), Vector2(0, 0.18)], 10, at)


## A tall delivery van with a flat side, quite unlike the old cars
static func _van(colour: String) -> Kit:
	var k := Kit.new()
	_wheels(k, [-1.35, 1.35], 1.06, 0.48)
	k.paint(colour, 0.35)
	k.extrude([Vector2(-2.3, 0.42), Vector2(2.35, 0.42), Vector2(2.42, 1.15), Vector2(2.2, 1.38), Vector2(1.45, 2.42), Vector2(1.15, 2.6), Vector2(-2.15, 2.6), Vector2(-2.3, 2.45)], 1.12, 0.09)
	k.paint(CREAM, 0.3)
	k.box(Vector3(-2.36, 0.98, -1.17), Vector3(1.2, 1.22, 1.17), 0.03)
	k.box(Vector3(-1.9, 2.58, -0.8), Vector3(0.7, 2.70, 0.8), 0.05)
	k.paint("24424c", 0.9)
	k.hexa(_slab(Vector3(2.24, 1.42, 0), Vector3(1.52, 2.42, 0), 0.92, 0.05), 0.02)
	for s in [-1.0, 1.0]:
		k.decal([Vector2(0.72, 1.45), Vector2(1.95, 1.45), Vector2(1.36, 2.28), Vector2(0.72, 2.28)], Vector3(0, 0, s * 1.13), X, Y, Vector3(0, 0, s))
	k.paint("fff0b8", 0.7, 0.0, 0.2)
	for s in [-1.0, 1.0]:
		k.ball(Vector3(2.36, 0.86, s * 0.76), Vector3(0.12, 0.2, 0.2), 10, 5)
	k.paint("c8ccce", 0.8, 0.5)
	k.box(Vector3(2.28, 0.38, -1.1), Vector3(2.52, 0.60, 1.1), 0.04)
	k.box(Vector3(-2.46, 0.38, -1.1), Vector3(-2.24, 0.60, 1.1), 0.04)
	return k


## A thin sheet of glass leaning from a to b
static func _slab(a: Vector3, b: Vector3, w: float, t: float) -> Array:
	var n := Vector3(b.y - a.y, a.x - b.x, 0).normalized() * t
	var P := []
	for i in 8:
		P.append((b if i & 2 else a) + (n if i & 1 else -n * 0.5) + Vector3(0, 0, w if i & 4 else -w))
	return P


static func _bus(colour: String) -> Kit:
	var k := Kit.new()
	_wheels(k, [-2.05, 2.05], 1.10, 0.52)
	k.paint(colour, 0.35)
	k.extrude([Vector2(-3.2, 0.42), Vector2(3.2, 0.42), Vector2(3.3, 0.7), Vector2(3.22, 2.7), Vector2(2.95, 2.95), Vector2(-3.0, 2.95), Vector2(-3.25, 2.7)], 1.16, 0.10)
	k.paint(CREAM, 0.3)
	k.box(Vector3(-2.9, 2.90, -0.96), Vector3(2.85, 3.06, 0.96), 0.06)
	k.paint(colour, 0.35)
	for x in [-1.7, 0.0, 1.7]:
		k.box(Vector3(x - 0.42, 3.02, -0.42), Vector3(x + 0.42, 3.16, 0.42), 0.04)
	k.paint("24424c", 0.9)
	for s in [-1.0, 1.0]:
		for i in 5:
			var x := -2.95 + i * 1.08
			k.decal([Vector2(x, 1.55), Vector2(x + 0.92, 1.55), Vector2(x + 0.92, 2.5), Vector2(x, 2.5)], Vector3(0, 0, s * 1.17), X, Y, Vector3(0, 0, s))
		k.decal([Vector2(2.45, 0.62), Vector2(3.05, 0.62), Vector2(3.05, 2.5), Vector2(2.45, 2.5)], Vector3(0, 0, s * 1.17), X, Y, Vector3(0, 0, s))
	k.box(Vector3(3.2, 1.5, -0.98), Vector3(3.32, 2.55, 0.98), 0.03)
	k.paint(CREAM, 0.3)
	k.box(Vector3(-3.27, 1.05, -1.20), Vector3(2.35, 1.27, 1.20), 0.03)
	k.paint("fff0b8", 0.7, 0.0, 0.2)
	for s in [-1.0, 1.0]:
		k.ball(Vector3(3.3, 0.95, s * 0.8), Vector3(0.12, 0.2, 0.2), 10, 5)
	k.paint("c8ccce", 0.8, 0.5)
	k.box(Vector3(3.2, 0.38, -1.12), Vector3(3.44, 0.60, 1.12), 0.04)
	return k


static func _box() -> Kit:
	var k := Kit.new()
	k.paint("b57b43", 0.15)
	k.box(Vector3(-1.1, 0.05, -1.1), Vector3(1.1, 1.7, 1.1), 0.05)
	k.paint("dba565", 0.15)
	for s in [-1.0, 1.0]:
		for y in [0.0, 1.45]:
			k.box(Vector3(-1.22, y, s * 1.16 - 0.10), Vector3(1.22, y + 0.32, s * 1.16 + 0.10), 0.03)
			k.box(Vector3(s * 1.16 - 0.10, y, -1.22), Vector3(s * 1.16 + 0.10, y + 0.32, 1.22), 0.03)
		k.hexa(_plank(s), 0.02)
	return k


static func _plank(s: float) -> Array:
	var P := []
	for i in 8:
		var top := (i & 2) > 0
		P.append(Vector3((0.85 if top else -1.05) + (0.2 if i & 1 else 0.0), 1.45 if top else 0.3, s * (1.18 if i & 4 else 1.05)))
	return P


## A brown puddle with a lumpy rim
static func _mud() -> Kit:
	var k := Kit.new()
	var edge := func(r: float, wob: float) -> Array:
		return range(26).map(func(i: int):
			var a := TAU * i / 26.0
			var d := r * (1.0 + wob * (sin(a * 3 + 0.6) + 0.7 * sin(a * 5 + 2.0)))
			return Vector2(cos(a) * d * 1.28, sin(a) * d))
	k.ink = false
	for l in [[1.85, "5e3a22", 0.03], [1.62, "492b19", 0.045], [0.9, "5a3620", 0.055]]:
		k.paint(l[1], 0.9)
		k.decal(edge.call(l[0], 0.07), Vector3(0, l[2], 0), X, Z, Y)
	k.paint("8a6244", 0.9)
	k.decal(edge.call(0.3, 0.1), Vector3(-1.1, 0.06, -0.75), X, Z, Y)
	k.ink = true
	k.paint("5e3a22", 0.7)
	for p in [[1.9, 0.7, 0.28], [-1.8, 0.95, 0.24], [2.05, -0.55, 0.2], [-2.0, -0.6, 0.27], [0.3, 1.7, 0.22]]:
		k.ball(Vector3(p[0], 0.05, p[1]), Vector3(p[2] * 1.3, p[2] * 0.7, p[2]), 8, 5)
	return k


static func _eyes(k: Kit, at: Array, r: float, look := Vector3(0.75, 0.25, 0.6)):
	for p in at:
		k.paint("fffaf0", 0.6)
		k.ball(p, Vector3.ONE * r, 10, 6)
		k.ink = false
		k.paint("20140f", 0.9)
		k.ball(p + look.normalized() * r * 0.62, Vector3.ONE * r * 0.55, 8, 5)
		k.ink = true


## The animals look along x and a little towards the camera, which is towards z
static func _frog() -> Kit:
	var k := Kit.new()
	k.xf = Transform3D(Basis(Y, -0.9), Vector3.ZERO)
	k.paint("4f8f3e", 0.3)
	for s in [-1.0, 1.0]:
		k.ball(Vector3(-0.55, 0.48, s * 0.95), Vector3(0.72, 0.48, 0.38), 12, 7)
		k.ball(Vector3(-0.15, 0.12, s * 1.15), Vector3(0.62, 0.13, 0.28), 10, 5)
	k.paint("69ad4e", 0.35)
	k.ball(Vector3(-0.15, 0.80, 0), Vector3(1.1, 0.78, 0.92), 16, 9)
	k.ball(Vector3(0.42, 1.22, 0), Vector3(0.92, 0.62, 1.02), 16, 9)
	for s in [-1.0, 1.0]:
		k.ball(Vector3(0.40, 1.78, s * 0.56), Vector3.ONE * 0.38, 12, 7)
		k.tube(Vector3(0.65, 0.8, s * 0.55), Vector3(0.95, 0.1, s * 0.72), 0.17, 8)
		k.ball(Vector3(1.05, 0.1, s * 0.76), Vector3(0.36, 0.11, 0.28), 10, 5)
	k.paint("cfe3a6", 0.2)
	k.ball(Vector3(0.55, 0.72, 0), Vector3(0.62, 0.50, 0.70), 12, 7)
	_eyes(k, [Vector3(0.56, 1.88, -0.58), Vector3(0.56, 1.88, 0.58)], 0.30, Vector3(1, 0.35, 0))
	k.ink = false
	k.paint("2f4a22", 0.2)
	k.pipe(range(-5, 6).map(func(i): return Vector3(0.42 + cos(i * 0.22) * 0.94, 1.12 + absf(i) * 0.022, sin(i * 0.22) * 1.02)), 0.045, 5)
	return k


static func _pig() -> Kit:
	var k := Kit.new()
	k.xf = Transform3D(Basis(Y, -0.6), Vector3.ZERO)
	k.paint("d77f7f", 0.3)
	for x in [-0.75, 0.6]:
		for s in [-1.0, 1.0]:
			k.tube(Vector3(x, 0.02, s * 0.48), Vector3(x, 0.75, s * 0.48), 0.23, 10)
	k.paint("eda19d", 0.35)
	k.ball(Vector3(-0.15, 1.12, 0), Vector3(1.25, 0.82, 0.86), 16, 9)
	k.ball(Vector3(1.0, 1.52, 0), Vector3(0.72, 0.72, 0.76), 16, 9)
	k.paint("d77f7f", 0.3)
	for s in [-1.0, 1.0]:
		k.hexa(_ear(Vector3(0.82, 2.0, s * 0.48), s), 0.02)
	k.paint("dd8583", 0.4)
	k.lathe([Vector2(0.40, 0), Vector2(0.36, 0.30), Vector2(0, 0.32)], 14, Transform3D(Basis(Z, -PI / 2), Vector3(1.58, 1.42, 0)))
	k.pipe([Vector3(-1.35, 1.3, 0), Vector3(-1.6, 1.45, 0.05), Vector3(-1.62, 1.7, 0.1), Vector3(-1.45, 1.72, 0.1), Vector3(-1.5, 1.5, 0.12)], 0.08, 6)
	k.ink = false
	k.paint("5a2a2a", 0.2)
	for s in [-1.0, 1.0]:
		k.ball(Vector3(1.90, 1.43, s * 0.14), Vector3(0.05, 0.11, 0.07), 8, 5)
	k.ink = true
	_eyes(k, [Vector3(1.48, 1.86, -0.36), Vector3(1.48, 1.86, 0.36)], 0.19, Vector3(1, 0.3, 0))
	return k


static func _ear(at: Vector3, s: float) -> Array:
	var P := []
	for i in 8:
		var top := (i & 2) > 0
		var w := 0.05 if top else 0.24
		P.append(at + Vector3((0.10 if i & 1 else -0.06) + (0.18 if top else 0.0), 0.52 if top else 0.0, s * 0.12 * float(top) + (w if i & 4 else -w)))
	return P


static func _hen() -> Kit:
	var k := Kit.new()
	k.xf = Transform3D(Basis(Y, -0.6), Vector3.ZERO)
	k.paint("e39a2c", 0.3)
	for s in [-1.0, 1.0]:
		k.tube(Vector3(0, 0.03, s * 0.3), Vector3(0, 0.6, s * 0.3), 0.08, 6)
		k.box(Vector3(-0.12, 0, s * 0.3 - 0.2), Vector3(0.42, 0.1, s * 0.3 + 0.2), 0.03)
	k.paint("fbf3e2", 0.2)
	k.ball(Vector3(-0.1, 1.08, 0), Vector3(1.02, 0.72, 0.76), 16, 9)
	k.ball(Vector3(0.62, 1.62, 0), Vector3(0.50, 0.72, 0.48), 14, 8)
	k.ball(Vector3(-0.98, 1.55, 0), Vector3(0.42, 0.62, 0.34), 12, 7)
	k.paint("e6d3b0", 0.2)
	for s in [-1.0, 1.0]:
		k.ball(Vector3(-0.2, 1.12, s * 0.68), Vector3(0.62, 0.40, 0.18), 12, 7)
	k.paint("d8382a", 0.4)
	for i in 3:
		k.ball(Vector3(0.36 + i * 0.24, 2.36 - absf(i - 1) * 0.06, 0), Vector3(0.19, 0.25, 0.12), 8, 5)
	k.ball(Vector3(1.04, 1.42, 0), Vector3(0.12, 0.24, 0.12), 8, 5)
	k.paint("f0a52a", 0.4)
	k.lathe([Vector2(0.19, 0), Vector2(0, 0.48)], 8, Transform3D(Basis(Z, -PI / 2), Vector3(1.04, 1.78, 0)))
	_eyes(k, [Vector3(0.88, 2.0, -0.30), Vector3(0.88, 2.0, 0.30)], 0.15, Vector3(1, 0.2, 0))
	return k


static func _pin() -> Kit:
	var k := Kit.new()
	k.paint("fbf6e8", 0.8)
	k.lathe(_round([[0, 0], [0.30, 0.02], [0.44, 0.45], [0.46, 0.75], [0.36, 1.2], [0.21, 1.58], [0.20, 1.72], [0.30, 1.98], [0.28, 2.2], [0.16, 2.36], [0, 2.4]]), 14, Transform3D.IDENTITY, 0.2)
	k.paint("d8382a", 0.6)
	for y in [1.52, 1.70]:
		k.lathe(_round([[0.22, y], [0.255, y + 0.05], [0.22, y + 0.11]]), 14)
	return k


static func _tin() -> Kit:
	var k := Kit.new()
	k.paint("d3d9db", 0.9, 0.45)
	k.lathe(_round([[0, 0.01], [0.58, 0.01], [0.62, 0.08], [0.58, 0.14], [0.58, 1.06], [0.62, 1.12], [0.58, 1.2], [0.50, 1.14], [0, 1.14]]), 16)
	k.paint("3f9a93", 0.4)
	k.lathe(_round([[0.585, 0.22], [0.61, 0.24], [0.61, 0.96], [0.585, 0.98]]), 16)
	k.ink = false
	k.paint(CREAM, 0.3)
	k.lathe(_round([[0.615, 0.44], [0.63, 0.46], [0.63, 0.74], [0.615, 0.76]]), 16)
	return k
