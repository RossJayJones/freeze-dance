extends RefCounted
## Things that stand on the stage: the DJ's button, the stopwatch, a pillow, icicles and so on. In metres, standing on y = 0.

const Form := preload("res://scripts/form.gd")
const CREAM := Color("fbf0d6")
const GOLD := Color("eeb73c")
const RED := Color("d8392f")
const STEEL := Color("5a5670")
const DARK := Color("34304a")


## The big red button, without its top
static func desk() -> Form:
	var f := Form.new()
	f.ink(DARK, 0.018)
	f.loft([[0.0, 0.40, 0.40], [0.05, 0.42, 0.42], [0.42, 0.30, 0.30], [0.66, 0.34, 0.34], [0.72, 0.34, 0.34]], 24, 9)
	f.ink(GOLD, 0.014)
	f.loft([[0.70, 0.49, 0.49], [0.72, 0.52, 0.52], [0.82, 0.52, 0.52], [0.85, 0.48, 0.48]], 28, 5)
	f.ink(STEEL, 0.010)
	f.loft([[0.845, 0.42, 0.42], [0.865, 0.42, 0.42], [0.87, 0.36, 0.36]], 26, 3)
	f.ink(CREAM, 0.010)
	f.plate(Form.star(0.13), 0.03, Transform3D(Basis(Vector3.RIGHT, -0.03), Vector3(0, 0.46, 0.312)))
	f.glow = 1.0
	f.bones = 2
	f.ink(Color("ffe9a0"), 0.007)
	for i in 14:
		var a := TAU * i / 14
		f.ball(Vector3(sin(a) * 0.52, 0.77, cos(a) * 0.52), 0.030, Vector3.ZERO, 8, 5)
	return f


static func knob() -> Form:
	var f := Form.new()
	f.bones = 5
	f.ink(RED, 0.018)
	f.loft([[0.80, 0.355, 0.355], [0.96, 0.355, 0.355], [1.01, 0.345, 0.345], [1.05, 0.30, 0.30], [1.075, 0.19, 0.19], [1.085, 0.0, 0.0]], 28, 14)
	f.ink(Color("ff9a86"), 0)
	f.glow = 1.0
	f.paint_on(func(a: float, r: float) -> Vector3:
		var q := clampf(r, 0.0, 0.30)
		return Vector3(sin(a) * q, 1.085 - 0.42 * q * q + 0.004, cos(a) * q), -0.55, 0.22, 0.50, 0.035, 14, 2)
	return f


## A big stopwatch, for the exercises
static func watch() -> Form:
	var f := Form.new()
	var up := Transform3D(Basis(Vector3.RIGHT, -0.10), Vector3(0, 0.80, 0))
	var disc := func(r: float, z0: float, z1: float, col, pen: float):
		f.ink(col, pen)
		var c := up * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO)
		f.place = c
		f.loft([[z0, r - 0.02, r - 0.02], [z0 + 0.02, r, r], [z1 - 0.02, r, r], [z1, r - 0.02, r - 0.02]], 32, 6)
		f.place = Transform3D.IDENTITY
	disc.call(0.66, -0.12, 0.10, GOLD, 0.018)
	disc.call(0.56, 0.08, 0.115, Color("26a892"), 0.010)
	disc.call(0.48, 0.10, 0.125, CREAM, 0.010)
	f.place = up
	f.ink(DARK, 0.014)
	f.box(Vector3(0, 0.745, 0), Vector3(0.17, 0.14, 0.13), 0.035)
	f.ink(RED, 0.014)
	f.box(Vector3(0, 0.855, 0), Vector3(0.25, 0.10, 0.17), 0.04)
	f.tube([Vector3(0.46, 0.46, 0), Vector3(0.545, 0.545, 0)], 0.055, 10)
	f.ink(DARK, 0)
	for i in 12:
		var a := TAU * i / 12
		f.box(Vector3(sin(a) * 0.405, cos(a) * 0.405, 0.127), Vector3(0.022 if i % 3 else 0.036, 0.055 if i % 3 else 0.085, 0.008), 0.004, Vector3(0, 0, -rad_to_deg(a)), 2)
	f.place = Transform3D.IDENTITY
	f.ink(DARK, 0.016)                   # two feet
	for s: float in [-1.0, 1.0]:
		f.tube([Vector3(0.34 * s, 0.24, -0.02), Vector3(0.46 * s, 0.045, 0.02)], [0.05, 0.06], 10)
	return f


## Its hand, round (0, 0, 0)
static func hand() -> Form:
	var f := Form.new()
	f.ink(RED, 0.008)
	f.plate([Vector2(-0.030, -0.10), Vector2(0.030, -0.10), Vector2(0.018, 0.30), Vector2(0, 0.36), Vector2(-0.018, 0.30)], 0.022)
	f.ink(DARK, 0.008)
	f.ball(Vector3.ZERO, Vector3(0.05, 0.05, 0.03), Vector3.ZERO, 14, 8)
	return f


static func pillow() -> Form:
	var f := Form.new()
	f.bones = 5
	f.ink(CREAM, 0.016)
	f.loft([[0.0, 0.26, 0.19], [0.03, 0.32, 0.23], [0.09, 0.33, 0.24], [0.15, 0.27, 0.19], [0.18, 0.12, 0.09]], 22, 9, 3.2)
	f.ink(Color("7fb7c9"), 0)
	for i in 3:
		var x := (i - 1) * 0.13
		f.line([Vector3(x, 0.170, 0.10), Vector3(x, 0.182, 0.0), Vector3(x, 0.170, -0.10)], 0.030, Vector3.UP, 3)
	return f


## A row of icicles, hanging from y = 0
static func icicles() -> Form:
	var f := Form.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	f.glow = 0.55
	f.bones = 5
	f.ink(Color("e4f7ff"), 0.012)
	f.tube([Vector3(-4.2, 0.12, 0), Vector3(-2, 0.10, 0), Vector3(0, 0.13, 0), Vector3(2, 0.10, 0), Vector3(4.2, 0.12, 0)], 0.13, 8, 4)
	for i in 30:
		var x := -3.9 + i * 0.27 + rng.randf_range(-0.05, 0.05)
		var long := rng.randf_range(0.14, 0.34) + (0.18 if i % 5 == 2 else 0.0)
		f.ink(Color("cfeefb") if i % 2 else Color("eefaff"), 0.011)
		f.tube([Vector3(x, 0.08, 0), Vector3(x, -long * 0.35, 0.01), Vector3(x + 0.01, -long, 0.0)], [0.10, 0.062, 0.0], 7, 0, 1.0, Vector3.RIGHT, false)
	return f


## The block of ice, 1 across and 1 high, standing on the floor. It's stretched to fit the statue
static func block() -> ArrayMesh:
	var f := Form.new()
	f.box(Vector3(0, 0.5, 0), Vector3.ONE, 0.07, Vector3.ZERO, 4)
	f.pen = 0.0
	f.ink_ix.clear()
	f.dark_ix.clear()
	return f.meshes()[0]


static func make(id: String) -> Form:
	match id:
		"desk": return desk()
		"knob": return knob()
		"watch": return watch()
		"hand": return hand()
		"pillow": return pillow()
		"icicles": return icicles()
	return null

const ALL := ["desk", "knob", "watch", "hand", "pillow", "icicles"]
