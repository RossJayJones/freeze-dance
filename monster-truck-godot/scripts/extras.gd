extends RefCounted
## The garage's dearer things: what turns the truck into a shark or a dragon, what goes on its roof, and the dragon's wings.
## They only change how it looks. x is forward, y is up, and nothing stands in the bed, where a stunt job's prize rides.

const Kit := preload("res://scripts/kit.gd")
const CREATURES := ["shark", "dragon"]
const HATS := ["flag", "siren", "crown"]
const X := Vector3.RIGHT
const Z := Vector3.BACK


## Where a hat goes: on the cab, or on the nose of a creature, which has a fin or horns up there
static func seat(pattern: String) -> Vector3:
	return Vector3(1.24, 2.36, 0) if pattern in CREATURES else Vector3(-0.19, 2.60, 0)


static func make(id: String) -> Kit:
	match id:
		"hat_flag": return _flag()
		"hat_siren": return _siren()
		"hat_crown": return _crown()
		"wing_l": return _wing(-1.0)
	return _wing(1.0)


static func all() -> Array:
	return HATS.map(func(h): return "hat_" + h) + ["wing_l", "wing_r"]


# ---------------------------------------------------------------- bodywork

static func bodywork(k, pattern: String):
	if pattern == "blocks":
		_battlements(k)
	elif pattern in CREATURES:
		_jaws(k, pattern == "dragon")
		if pattern == "shark":
			_shark(k)
		else:
			_dragon(k)


## Blocks along the top of the bed, like the wall's
static func _battlements(k):
	for s in [-1.0, 1.0]:
		for i in 4:
			k.tint(3 if (i + int(s > 0)) % 2 else 4, 0.5)
			k.box(Vector3(-2.14 + i * 0.36, 1.92, s * 0.80 - 0.13), Vector3(-1.80 + i * 0.36, 2.20, s * 0.80 + 0.13), 0.04)


## A big grin where the grille would be, and eyes on the hood, where they show from high up
static func _jaws(k, fierce: bool):
	k.paint("8a2630", 0.2)
	k.box(Vector3(2.0, 1.28, -0.64), Vector3(2.32, 1.70, 0.64), 0.03)
	k.tint(1, 0.75)
	k.taper(Vector3(1.95, 1.66, -0.82), Vector3(2.64, 1.66, 0.82), Vector3(1.90, 1.66, -0.70), Vector3(2.38, 2.00, 0.70), 0.07)
	k.tint(3, 0.5)
	k.taper(Vector3(1.95, 1.06, -0.66), Vector3(2.40, 1.06, 0.66), Vector3(1.95, 1.06, -0.78), Vector3(2.56, 1.32, 0.78), 0.06)
	k.paint("fffaf0", 0.6, 0.0, 0.1)
	for i in 7:
		var z := -0.66 + i * 0.22
		var long := 0.30 if fierce and i in [1, 5] else 0.21
		k.tube(Vector3(2.52, 1.68, z), Vector3(2.50, 1.68 - long, z), 0.095, 6, 0.008)
		if i < 6:
			k.tube(Vector3(2.45, 1.30, z + 0.11), Vector3(2.45, 1.47, z + 0.11), 0.085, 6, 0.008)
	for s in [-1.0, 1.0]:
		for x in [2.12, 2.32]:
			k.tube(Vector3(x, 1.68, s * 0.74), Vector3(x, 1.50, s * 0.74), 0.085, 6, 0.008)
		k.paint("2b1d16", 0.3)
		k.ball(Vector3(2.44, 1.94, s * 0.24), Vector3(0.07, 0.05, 0.06), 6, 4)
		k.paint("ffe14a" if fierce else "ffffff", 0.9, 0.0, 0.25)
		k.ball(Vector3(1.78, 2.14, s * 0.56), Vector3(0.26, 0.27, 0.26), 12, 8)
		k.paint("1a1414", 0.9)
		k.ball(Vector3(1.91, 2.24, s * 0.62), Vector3(0.155, 0.165, 0.155), 10, 6)
		k.paint("ffffff", 0.9, 0.0, 0.6)
		k.ball(Vector3(1.99, 2.35, s * 0.60), Vector3(0.05, 0.05, 0.05), 6, 4)
		if fierce:
			k.tint(2, 0.4)
			k.hexa(_bar(Vector3(1.50, 2.44, s * 0.74), Vector3(2.04, 2.36, s * 0.42), 0.07), 0.02)
		k.paint("fffaf0", 0.6, 0.0, 0.1)


static func _bar(a: Vector3, b: Vector3, w: float) -> Array:
	var P := []
	for i in 8:
		P.append((b if i & 1 else a) + Vector3(0, w if i & 2 else -w, w if i & 4 else -w))
	return P


static func _shark(k):
	k.tint(1, 0.75)
	k.extrude([Vector2(0.06, 2.54), Vector2(-0.22, 3.10), Vector2(-0.52, 3.46), Vector2(-0.90, 3.64), Vector2(-0.74, 3.20), Vector2(-0.66, 2.86), Vector2(-0.50, 2.54)], 0.10, 0.04, 0.6)
	k.extrude([Vector2(-2.10, 1.42), Vector2(-2.10, 1.80), Vector2(-2.46, 2.02), Vector2(-2.74, 2.60), Vector2(-3.16, 3.02), Vector2(-3.02, 2.30), Vector2(-2.84, 1.76), Vector2(-3.10, 1.06), Vector2(-2.70, 1.16), Vector2(-2.42, 1.40)], 0.10, 0.04)
	for s in [-1.0, 1.0]:
		var P := []
		for i in 8:
			var out := (i & 4) != 0
			var fore := (i & 1) != 0
			P.append(Vector3((-0.42 if fore else -0.70) if out else (0.42 if fore else -0.36), (1.30 if out else 1.42) + (0.10 if i & 2 else 0.0), s * (1.90 if out else 0.88)))
		k.hexa(P, 0.03)


static func _dragon(k):
	# horns, and a ridge of spikes over the cab
	k.tint(4, 0.6)
	for s in [-1.0, 1.0]:
		k.tube(Vector3(-0.28, 2.54, s * 0.46), Vector3(-0.62, 2.92, s * 0.66), 0.15, 8, 0.11)
		k.tube(Vector3(-0.60, 2.90, s * 0.65), Vector3(-0.72, 3.44, s * 0.66), 0.115, 8, 0.01)
	for i in 2:
		var x := -0.02 - i * 0.28
		k.extrude([Vector2(x + 0.02, 2.56), Vector2(x - 0.22, 3.06 - i * 0.10), Vector2(x - 0.26, 2.56)], 0.06, 0.02)
	# a tail that curls up behind
	var at := [Vector3(-2.05, 1.52, 0), Vector3(-2.52, 1.48, 0), Vector3(-2.92, 1.74, 0), Vector3(-3.12, 2.18, 0), Vector3(-3.04, 2.62, 0)]
	var r := [0.26, 0.21, 0.15, 0.10, 0.07]
	for i in 4:
		k.tint(1, 0.75)
		k.tube(at[i], at[i + 1], r[i], 10, r[i + 1])
		if i:
			k.ball(at[i], Vector3.ONE * r[i], 10, 6)
	k.tint(4, 0.6)
	k.extrude([Vector2(-2.30, 1.70), Vector2(-2.62, 2.02), Vector2(-2.58, 1.66)], 0.05, 0.02)
	k.extrude([Vector2(-2.96, 1.88), Vector2(-2.72, 2.28), Vector2(-3.00, 2.18)], 0.05, 0.02)
	k.extrude([Vector2(-3.04, 2.52), Vector2(-3.38, 2.62), Vector2(-2.94, 3.14), Vector2(-2.72, 2.52)], 0.06, 0.02)


## A wing, hinged along x at its root, reaching out to one side. The truck flaps it.
static func _wing(s: float) -> Kit:
	var k := Kit.new()
	var flat := Transform3D(Basis(X, s * PI / 2), Vector3.ZERO)
	var tips := [Vector2(0.10, 1.66), Vector2(-0.56, 1.46), Vector2(-1.06, 0.96)]
	k.tint(3, 0.3, 0.0, 0.12)
	k.xf = flat
	k.extrude([Vector2(0.46, 0), Vector2(0.44, 0.74), tips[0], Vector2(-0.16, 1.20), tips[1], Vector2(-0.60, 0.94), tips[2], Vector2(-0.84, 0.46), Vector2(-1.04, 0)], 0.035, 0.015)
	k.xf = Transform3D.IDENTITY
	k.tint(1, 0.75)
	var elbow := Vector3(0.44, 0, s * 0.74)
	k.tube(Vector3(0.44, 0, 0), elbow, 0.10, 8, 0.08)
	for t in tips:
		k.tube(elbow, Vector3(t.x, 0, s * t.y), 0.07, 6, 0.03)
	k.tint(4, 0.6)
	k.tube(elbow, elbow + Vector3(0.26, 0.02, s * 0.08), 0.07, 6, 0.005)
	return k


# ---------------------------------------------------------------- on the roof

## A pirate's flag, with a smiling skull
static func _flag() -> Kit:
	var k := Kit.new()
	k.paint("8a5a34", 0.3)
	k.tube(Vector3(0, -0.04, 0), Vector3(0, 1.36, 0), 0.045, 8)
	k.paint("efa827", 0.8)
	k.ball(Vector3(0, 1.40, 0), Vector3.ONE * 0.085, 8, 6)
	k.paint("29242c", 0.1)
	# it billows a little: three panels, each at a slant
	var xs := [-0.03, -0.45, -0.86, -1.24]
	var zs := [0.0, 0.07, -0.05, 0.04]
	for i in 3:
		var P := []
		for j in 8:
			var n: int = i if j & 1 else i + 1
			P.append(Vector3(xs[n], 1.32 if j & 2 else 0.52, zs[n] + (0.022 if j & 4 else -0.022)))
		k.hexa(P, 0.004)
	for s in [-1.0, 1.0]:
		var o := Vector3(-0.64, 0.95, s * 0.10)
		var ring := func(x: float, y: float, rx: float, ry: float) -> Array:
			return range(14).map(func(i): return Vector2(x + cos(TAU * i / 14) * rx, y + sin(TAU * i / 14) * ry))
		for bone in [[Vector2(-0.34, -0.30), Vector2(0.34, 0.02)], [Vector2(0.34, -0.30), Vector2(-0.34, 0.02)]]:
			var d: Vector2 = (bone[1] - bone[0]).normalized().orthogonal() * 0.045
			k.paint("fffaf0", 0.1, 0.0, 0.15)
			k.decal([bone[0] - d, bone[1] - d, bone[1] + d, bone[0] + d], o, X, Vector3.UP, Vector3(0, 0, s))
		k.decal(ring.call(0.0, 0.05, 0.24, 0.22), o + Vector3(0, 0, s * 0.006), X, Vector3.UP, Vector3(0, 0, s))
		k.paint("29242c")
		for e in [-0.09, 0.09]:
			k.decal(ring.call(e, 0.08, 0.055, 0.07), o + Vector3(0, 0, s * 0.012), X, Vector3.UP, Vector3(0, 0, s))
		k.decal([Vector2(-0.14, -0.03), Vector2(-0.07, -0.09), Vector2(0.07, -0.09), Vector2(0.14, -0.03), Vector2(0.06, -0.13), Vector2(-0.06, -0.13)], o + Vector3(0, 0, s * 0.012), X, Vector3.UP, Vector3(0, 0, s))
	return k


## One big lamp, red one side and blue the other. It turns slowly, so nothing flashes.
static func _siren() -> Kit:
	var k := Kit.new()
	k.paint("2c2829", 0.5)
	k.lathe([Vector2(0, -0.02), Vector2(0.44, -0.02), Vector2(0.44, 0.10), Vector2(0, 0.10)], 18)
	var prof := [Vector2(0.37, 0.10), Vector2(0.37, 0.34), Vector2(0.32, 0.48), Vector2(0.20, 0.57), Vector2(0.0, 0.60)]
	for s in 18:
		k.paint("ff3b2e" if s < 9 else "2f7dff", 0.9, 0.0, 0.55)
		for i in prof.size() - 1:
			var id := []
			for c in [[i, s], [i, s + 1], [i + 1, s + 1], [i + 1, s]]:
				var a: float = TAU * c[1] / 18.0
				var p: Vector2 = prof[c[0]]
				id.append(k._p(Vector3(cos(a) * p.x, p.y, sin(a) * p.x), Vector3(cos(a) * p.x, maxf(0.0, p.y - 0.30) * 1.3, sin(a) * p.x).normalized()))
			k._q(id[0], id[1], id[2], id[3])
	k.paint("fff3c4", 0.9, 0.0, 0.8)
	for a in [0.0, PI]:
		k.tube(Vector3(cos(a) * 0.35, 0.26, sin(a) * 0.35), Vector3(cos(a) * 0.40, 0.26, sin(a) * 0.40), 0.075, 8)
	return k


## It hangs a little above the truck, clear of the lamps
static func _crown() -> Kit:
	var k := Kit.new()
	var gold := "ffc62e"
	var n := 7
	k.paint("b3263a", 0.3)
	k.ball(Vector3(0, 0.50, 0), Vector3(0.46, 0.26, 0.46), 14, 6)
	k.paint(gold, 0.9, 0.35, 0.18)
	k.lathe([Vector2(0.50, 0.30), Vector2(0.56, 0.30), Vector2(0.56, 0.46), Vector2(0.50, 0.46)], 21, Transform3D.IDENTITY)
	for i in n:
		var a := TAU * i / n
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		var P := []
		for j in 8:
			var top := (j & 2) != 0
			P.append(out * (0.50 if j & 1 else 0.56) * (1.14 if top else 1.0) + Vector3(0, 0.92 if top else 0.42, 0) + side * (0.02 if top else 0.235) * (1.0 if j & 4 else -1.0))
		k.paint(gold, 0.9, 0.35, 0.18)
		k.hexa(P, 0.012)
		k.paint(["ff5a4a", "57c8ff", "7fe06a"][i % 3], 0.9, 0.0, 0.5)
		k.ball(out * 0.605 + Vector3(0, 0.96, 0), Vector3.ONE * 0.085, 8, 5)
		k.ball(out * 0.56 + Vector3(0, 0.38, 0), Vector3.ONE * 0.055, 6, 4)
	return k
