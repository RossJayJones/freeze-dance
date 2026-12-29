extends RefCounted
## The four dancers' shapes, made in code with form.gd. Each stands straight, arms and legs hanging down, facing +z, in
## metres. dancer.gd moves them.

const Form := preload("res://scripts/form.gd")

## The moving parts. Sides are as seen from the front: L is on the left of the screen.
enum {HIPS, CHEST, HEAD, UAL, LAL, HAL, UAR, LAR, HAR, ULL, LLL, FL, ULR, LLR, FR, EARL, EARR, T1, T2, T3, EYES, PUPILS, SHUT, GRIN, OH, SMILE,
	BROWL, BROWR, EXTRA, EXTRA2, JAW, SPARE}

const CREAM := Color("fbf0d6")
const LIP := Color("7a2320")
const TONGUE := Color("e8746c")
const WHITE := Color("fffaf0")
const ORDER := ["biscuit", "stomper", "beep", "pip"]

## stage: the colour of everything behind them. Joints: where each part turns, in the resting shape: the arm's and leg's are
## the right-hand one's. eye: where the eyes look from. leg: how far a step or a jump goes, 1 for long legs.
## style: how they dance (dancer.gd): bounce, how deep; snap, how sudden; lag, how much ears and tails trail; sway.
const WHO := {
	biscuit = {name = "Biscuit", stage = "2f6fae", hips = Vector3(0, 0.66, 0), spine = Vector3(0, 0.74, 0), neck = Vector3(0, 1.12, 0.0),
		arm = [Vector3(0.175, 1.05, 0), 0.24, 0.225], leg = [Vector3(0.085, 0.62, 0), 0.27, 0.25], eye = Vector3(0.080, 1.372, 0.152), head = 1.30, size = 1.72, wide = 0.42, leg_k = 1.0,
		style = {bounce = 1.0, snap = 0.0, sway = 1.0, lag = 1.0}},
	stomper = {name = "Stomper", stage = "c8612c", hips = Vector3(0, 0.56, 0), spine = Vector3(0, 0.66, 0), neck = Vector3(0, 1.03, 0.0),
		arm = [Vector3(0.225, 0.92, 0.03), 0.20, 0.19], leg = [Vector3(0.145, 0.50, 0), 0.20, 0.19], eye = Vector3(0.088, 1.325, 0.112), head = 1.22, size = 1.62, wide = 0.56, leg_k = 0.78,
		style = {bounce = 1.25, snap = 0.15, sway = 0.8, lag = 0.7}},
	beep = {name = "Beep", stage = "b03a68", hips = Vector3(0, 0.62, 0), spine = Vector3(0, 0.70, 0), neck = Vector3(0, 1.12, 0.0),
		arm = [Vector3(0.262, 1.03, 0), 0.22, 0.22], leg = [Vector3(0.10, 0.58, 0), 0.25, 0.23], eye = Vector3(0.085, 1.365, 0.187), head = 1.10, size = 1.66, wide = 0.50, leg_k = 0.92,
		style = {bounce = 0.8, snap = 1.0, sway = 0.9, lag = 0.5}},
	pip = {name = "Pip", stage = "6a51a8", hips = Vector3(0, 0.42, 0), spine = Vector3(0, 0.50, 0), neck = Vector3(0, 0.90, 0.0),
		arm = [Vector3(0.205, 0.80, 0), 0.21, 0.20], leg = [Vector3(0.105, 0.36, 0), 0.155, 0.145], eye = Vector3(0.070, 1.125, 0.168), head = 1.24, size = 1.46, wide = 0.44, leg_k = 0.66,
		style = {bounce = 0.9, snap = 0.0, sway = 1.45, lag = 1.15}}}


## Heads are drawn small and made bigger, about the top of the neck
static func _head(id: String) -> Transform3D:
	var w: Dictionary = WHO[id]
	var h: float = w.head
	return Transform3D(Basis.from_scale(Vector3.ONE * h), w.neck - w.neck * h + w.get("up", Vector3.ZERO))


static func make(id: String) -> Form:
	var f := Form.new()
	f.detail = 0.8
	match id:
		"biscuit": _biscuit(f)
		"stomper": _stomper(f)
		"beep": _beep(f)
		"pip": _pip(f)
	return f


# ---------------------------------------------------------------- shared parts

static func _ease(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


## Follows the hips below y0, the chest above y1, and both between
static func _torso(f: Form, y0: float, y1: float):
	f.bones = func(p: Vector3) -> Array: return [HIPS, CHEST, _ease(y0, y1, p.y)]


## Upper and lower part of an arm or leg, bending smoothly at y
static func _bend(f: Form, up: int, low: int, y: float, soft := 0.07):
	f.bones = func(p: Vector3) -> Array: return [up, low, 1.0 - _ease(y - soft, y + soft, p.y)]


## An arm or a leg, straight down from `top`, thick as r at even steps
static func _limb(f: Form, top: Vector3, long: float, r: Array, up: int, low: int, bend: float, seg := 11, flat := 1.0, side := Vector3.RIGHT):
	_bend(f, up, low, top.y - bend)
	var pts := []
	var rs := []
	var m := 10
	for i in m + 1:
		var t := float(i) / m
		pts.append(top - Vector3(0, long * t, 0))
		var q := t * (r.size() - 1)
		rs.append(lerpf(r[int(q)], r[mini(int(q) + 1, r.size() - 1)], q - int(q)))
	f.tube(pts, rs, seg, 0, flat, side)


## A cartoon hand, hanging from the wrist: a palm, three fingers and a thumb towards the front. s: which side
static func _hand(f: Form, at: Vector3, s: float, k := 1.0):
	f.ball(at + Vector3(0, -0.055, 0) * k, Vector3(0.056, 0.060, 0.038) * k, Vector3.ZERO, 12, 7)
	for i in 3:
		var x := (i - 1) * 0.034 * k
		f.tube([at + Vector3(x, -0.085 * k, 0), at + Vector3(x * 1.35, -0.128 * k, 0.006), at + Vector3(x * 1.55, (-0.158 if i == 1 else -0.150) * k, 0.012)], [0.021 * k, 0.021 * k, 0.019 * k], 7)
	f.tube([at + Vector3(-s * 0.035 * k, -0.04 * k, 0.012), at + Vector3(-s * 0.080 * k, -0.066 * k, 0.026), at + Vector3(-s * 0.092 * k, -0.094 * k, 0.030)], [0.022 * k, 0.021 * k, 0.018 * k], 7)


## Open eyes, happily shut ones and brows. `out` is how far the whites bulge
static func _eyes(f: Form, e: Vector3, r: Vector3, brow: Color, up := 0.0, whites := true, pupil := 0.56):
	f.shade = false
	for s: float in [-1.0, 1.0]:
		var at := Vector3(e.x * s, e.y, e.z)
		var turn := Vector3(-6, 14 * s, 0)
		f.bones = EYES
		if whites:
			f.ink(WHITE, 0.0085)
			f.ball(at, r, turn, 14, 8)
		f.bones = PUPILS
		f.ink(Form.INK, 0)
		var fr := at + Basis.from_euler(turn * PI / 180) * Vector3(-0.007 * s, -0.004, r.z * (0.60 if whites else 0.3))
		f.ball(fr, Vector3(r.x * pupil, r.y * pupil, r.z * 0.52), turn, 12, 7)
		f.ink(WHITE, 0)
		f.glow = 1.0
		f.ball(fr + Vector3(0.010, r.y * 0.24, r.z * 0.44), Vector3(0.0105, 0.0125, 0.006), turn, 8, 5)
		f.glow = 0.0
		f.bones = SHUT
		f.ink(Form.INK, 0)
		var w := r.x * 0.95
		f.line([at + Vector3(-w, -0.012, r.z * 0.80), at + Vector3(-w * 0.5, 0.022, r.z * 1.10), at + Vector3(0, 0.032, r.z * 1.22), at + Vector3(w * 0.5, 0.022, r.z * 1.10), at + Vector3(w, -0.012, r.z * 0.80)], 0.022)
		f.bones = BROWL if s < 0 else BROWR
		f.ink(brow, 0)
		var b := at + Vector3(0, r.y + 0.026 + up, r.z * 0.45)
		f.tube([b + Vector3(-0.040, -0.006, 0), b + Vector3(0, 0.007, 0.008), b + Vector3(0.040, -0.006, 0)], [0.007, 0.0125, 0.007], 7, 3)
	f.shade = true


## Three mouths, only one of them ever seen: a big open grin, a little "oh!", and a closed smile. face(x, y) gives z.
static func _mouths(f: Form, at: Vector3, wide: float, face: Callable):
	f.shade = false
	f.bones = GRIN
	f.ink(LIP, 0.009)
	var rows := []
	var inside := []
	# a half-moon: flat along the top, round below
	var top := []
	var m := 12
	for r in 4:
		var k: float = [1.0, 0.92, 0.6, 0.0][r]
		var row := []
		if r == 3:
			row = [Vector3(at.x, at.y - wide * 0.30, face.call(at.x, at.y - wide * 0.30) + 0.010)]
		else:
			for i in m * 2:
				var a := PI * i / (m - 1) if i < m else 0.0
				var p: Vector2
				if i < m:
					p = Vector2(cos(a), -sin(a) * 0.92)
				else:
					var u := float(i - m + 0.5) / m
					p = Vector2(-1 + 2 * u, -0.16 * sin(PI * u))
				p = (p - Vector2(0, -0.3)) * k + Vector2(0, -0.3)
				var x := at.x + p.x * wide
				var y := at.y + p.y * wide
				row.append(Vector3(x, y, face.call(x, y) + [-0.004, 0.006, 0.010][r]))
		rows.append(row)
		inside.append(Vector3(at.x, at.y - wide * 0.3, at.z - 0.2))
	f.skin(rows, inside)
	f.ink(TONGUE, 0)
	f.paint_on(func(x: float, y: float) -> Vector3: return Vector3(x, y, face.call(x, y) + 0.013), at.x, at.y - wide * 0.64, wide * 0.50, wide * 0.24, 14, 2)
	f.bones = OH
	f.ink(LIP, 0.009)
	f.ball(Vector3(at.x, at.y - wide * 0.25, face.call(at.x, at.y - wide * 0.25)), Vector3(wide * 0.34, wide * 0.42, 0.014), Vector3.ZERO, 12, 6)
	f.bones = SMILE
	f.ink(Form.INK, 0)
	var pts := []
	for i in 7:
		var u := i / 3.0 - 1.0
		var x := at.x + u * wide * 0.85
		var y := at.y - wide * 0.22 * (1.0 - u * u) + 0.004
		pts.append(Vector3(x, y, face.call(x, y) + 0.006))
	f.line(pts, 0.016, Vector3.BACK, 3)
	f.shade = true


## The front of an egg at (x, y)
static func _egg(c: Vector3, r: Vector3) -> Callable:
	return func(x: float, y: float) -> float:
		var k := 1.0 - pow((x - c.x) / r.x, 2) - pow((y - c.y) / r.y, 2)
		return c.z + r.z * sqrt(maxf(k, 0.0))


## A tail's three parts, by how far along it from z0 (at the body) to z1 a corner is
static func _tail(f: Form, z0: float, z1: float):
	f.bones = func(p: Vector3) -> Array:
		var t := clampf((p.z - z0) / (z1 - z0), 0.0, 1.0) * 3.0
		if t < 1.25:
			return [T1, T2, _ease(0.75, 1.25, t)]
		return [T2, T3, _ease(1.75, 2.25, t)]


# ---------------------------------------------------------------- Biscuit: a lanky golden dog in a red bandana and trainers

static func _biscuit(f: Form):
	var fur := Color("f3b52c")
	var dark := Color("d08f1e")
	var ear := Color("8d4f24")
	var red := Color("d2382f")
	var w: Dictionary = WHO.biscuit
	# body
	var body := [[0.545, 0.070, 0.065], [0.575, 0.140, 0.120], [0.65, 0.172, 0.148], [0.76, 0.160, 0.140, 0.006], [0.88, 0.152, 0.130, 0.006], [1.0, 0.172, 0.132], [1.08, 0.150, 0.115], [1.16, 0.070, 0.070]]
	_torso(f, 0.64, 0.92)
	f.ink(fur)
	f.loft(body, 18, 14)
	f.ink(CREAM, 0)
	f.paint(body, 0.0, 0.46, 0.80, 0.27)
	# tail
	_tail(f, -0.12, -0.42)
	f.ink(fur)
	f.tube([Vector3(0, 0.655, -0.10), Vector3(0, 0.68, -0.20), Vector3(0, 0.76, -0.30), Vector3(0, 0.88, -0.36)], [0.040, 0.037, 0.034, 0.030], 9, 4)
	f.bones = T3
	f.ink(CREAM)
	f.tube([Vector3(0, 0.875, -0.358), Vector3(0, 0.94, -0.375), Vector3(0, 1.0, -0.372)], [0.031, 0.028, 0.012], 9, 2)
	# legs and trainers
	for s: float in [-1.0, 1.0]:
		var hip := Vector3(w.leg[0].x * s, w.leg[0].y, 0)
		f.ink(fur)
		_limb(f, hip, w.leg[1] + w.leg[2], [0.082, 0.076, 0.062, 0.056, 0.050], ULL if s < 0 else ULR, LLL if s < 0 else LLR, w.leg[1])
		f.bones = FL if s < 0 else FR
		var a := hip - Vector3(0, w.leg[1] + w.leg[2], 0)
		f.ink(CREAM)
		f.loft([[0.004, 0.066, 0.128, 0.052], [0.012, 0.074, 0.138, 0.052], [0.036, 0.074, 0.138, 0.052], [0.044, 0.066, 0.130, 0.052]].map(func(r): return r + [a.x]), 16, 4)
		f.ink(red)
		f.loft([[0.036, 0.066, 0.128, 0.052], [0.062, 0.064, 0.122, 0.046], [0.092, 0.057, 0.088, 0.018], [0.125, 0.056, 0.064, 0.0], [0.150, 0.058, 0.062, -0.004]].map(func(r): return r + [a.x]), 16, 7)
		f.ink(CREAM, 0)
		f.ball(Vector3(a.x, 0.050, 0.128), Vector3(0.056, 0.036, 0.054), Vector3.ZERO, 12, 7)
		for i in 2:
			f.box(Vector3(a.x, 0.094 + i * 0.022, 0.086 - i * 0.022), Vector3(0.062, 0.009, 0.014), 0.004, Vector3(35, 0, 0), 2)
	# arms
	for s: float in [-1.0, 1.0]:
		var sh := Vector3(w.arm[0].x * s, w.arm[0].y, 0)
		f.ink(fur)
		_limb(f, sh, w.arm[1] + w.arm[2], [0.050, 0.053, 0.046, 0.045, 0.038], UAL if s < 0 else UAR, LAL if s < 0 else LAR, w.arm[1])
		f.bones = HAL if s < 0 else HAR
		f.ink(CREAM)
		_hand(f, sh - Vector3(0, w.arm[1] + w.arm[2] - 0.012, 0), s, 1.08)
	# bandana
	f.bones = CHEST
	f.ink(red)
	f.loft([[1.065, 0.142, 0.118, 0.004], [1.080, 0.158, 0.134, 0.006], [1.105, 0.146, 0.126, 0.006], [1.135, 0.112, 0.100, 0.004], [1.145, 0.090, 0.082]], 18, 7)
	var tri := []
	for p in [Vector2(-0.125, 0.012), Vector2(-0.05, 0.0), Vector2(0.05, 0.0), Vector2(0.125, 0.012), Vector2(0.075, -0.075), Vector2(0.0, -0.165), Vector2(-0.075, -0.075)]:
		tri.append(p)
	f.plate(tri, 0.016, Transform3D(Basis(Vector3.RIGHT, -0.20), Vector3(0, 1.082, 0.143)))
	f.ink(CREAM, 0)
	for p in [Vector2(-0.045, 1.048), Vector2(0.045, 1.048), Vector2(0.0, 0.995)]:
		f.ball(Vector3(p.x, p.y, 0.143 + (1.082 - p.y) * 0.20 + 0.008), Vector3(0.011, 0.011, 0.003), Vector3(-11, 0, 0), 8, 4)
	f.bones = EXTRA
	f.ink(red)
	for s: float in [-1.0, 1.0]:
		f.tube([Vector3(0, 1.095, -0.125), Vector3(0.035 * s, 1.05, -0.155), Vector3(0.055 * s, 0.97, -0.165)], [0.016, 0.028, 0.010], 7, 3, 0.4)
	# head
	f.place = _head("biscuit")
	f.bones = HEAD
	f.ink(fur)
	var sc := Vector3(0, 1.335, 0)
	var sr := Vector3(0.215, 0.180, 0.180)
	f.ball(sc, sr, Vector3.ZERO, 20, 12)
	for t in [[0.0, 0.055, 0.0], [-0.03, 0.04, -0.045], [0.03, 0.045, 0.04]]:
		f.tube([Vector3(t[0] * 0.5, 1.50, 0.02), Vector3(t[0] + t[2] * 0.4, 1.53 + t[1] * 0.5, 0.035), Vector3(t[0] + t[2] * 1.2, 1.53 + t[1], 0.015)], [0.024, 0.018, 0.0], 7, 3)
	f.ink(dark, 0)
	f.paint_on(func(x: float, y: float) -> Vector3: return sc + Vector3(sin(x) * cos(y), sin(y), cos(x) * cos(y)) * (sr + Vector3.ONE * 0.004), 0.42, 0.30, 0.40, 0.44, 20, 4)
	var mc := Vector3(0, 1.262, 0.165)
	var mr := Vector3(0.126, 0.086, 0.120)
	f.ink(CREAM)
	f.ball(mc, mr, Vector3.ZERO, 18, 10)
	f.ink(Form.INK, 0)
	f.ball(Vector3(0, 1.316, 0.262), Vector3(0.044, 0.030, 0.030), Vector3(-18, 0, 0), 12, 8)
	f.ink(WHITE, 0)
	f.ball(Vector3(-0.012, 1.332, 0.284), Vector3(0.011, 0.006, 0.006), Vector3(-18, 0, 0), 8, 4)
	_mouths(f, Vector3(0, 1.262, 0.27), 0.072, _egg(mc, mr))
	_eyes(f, w.eye, Vector3(0.054, 0.068, 0.036), ear)
	# ears
	for s: float in [-1.0, 1.0]:
		f.bones = EARL if s < 0 else EARR
		f.ink(ear)
		f.tube([Vector3(0.135 * s, 1.470, -0.01), Vector3(0.205 * s, 1.462, -0.01), Vector3(0.250 * s, 1.375, 0.0), Vector3(0.258 * s, 1.265, 0.01), Vector3(0.246 * s, 1.180, 0.02)], [0.040, 0.058, 0.080, 0.086, 0.045], 12, 3, 0.34, Vector3.BACK)


# ---------------------------------------------------------------- Stomper: a hefty green dinosaur with a yellow crest

static func _spike(f: Form, at: Vector3, tip: Vector3, r: float, flat := 0.5, side := Vector3.BACK):
	f.tube([at, at.lerp(tip, 0.55), tip], [r, r * 0.55, 0.0], 8, 0, flat, side, false)


static func _stomper(f: Form):
	var skin := Color("4aa552")
	var dark := Color("2f7f45")
	var pale := Color("7cc466")
	var belly := Color("e3eaa4")
	var yellow := Color("f4c436")
	var w: Dictionary = WHO.stomper
	var body := [[0.375, 0.090, 0.085], [0.41, 0.200, 0.175], [0.50, 0.268, 0.235], [0.62, 0.285, 0.262, 0.012], [0.75, 0.262, 0.240, 0.012], [0.88, 0.222, 0.192], [0.99, 0.172, 0.150], [1.08, 0.120, 0.110]]
	_torso(f, 0.54, 0.84)
	f.ink(skin)
	f.loft(body, 20, 14)
	f.ink(belly, 0)
	f.paint(body, 0.0, 0.46, 0.86, 0.36, 0.004, 22, 5)
	f.ink(Color("bcd077"), 0)
	for i in 4:
		var y := 0.26 + i * 0.125
		var half := 0.86 * sqrt(1.0 - pow((y - 0.46) / 0.36, 2)) * 0.86
		var pts := []
		for k in 7:
			var u := k / 3.0 - 1.0
			pts.append(Form.on(body, u * half, y + 0.018 * u * u, 0.007))
		f.line(pts, 0.017, Vector3.BACK, 3)
	# tail
	_tail(f, -0.17, -0.72)
	f.ink(skin)
	f.tube([Vector3(0, 0.56, -0.10), Vector3(0, 0.49, -0.27), Vector3(0, 0.36, -0.46), Vector3(0, 0.27, -0.62), Vector3(0, 0.29, -0.78)], [0.185, 0.150, 0.100, 0.060, 0.012], 12, 3)
	f.ink(yellow)
	for t in [[0.655, -0.28, 0.065], [0.505, -0.44, 0.055], [0.375, -0.58, 0.042]]:
		_spike(f, Vector3(0, t[0] - 0.05, t[1]), Vector3(0, t[0] + t[2] * 0.9, t[1] - 0.05), t[2], 0.35)
	_torso(f, 0.54, 0.84)
	for t in [[0.80, -0.215, 0.066], [0.95, -0.160, 0.066]]:
		_spike(f, Vector3(0, t[0], t[1] + 0.02), Vector3(0, t[0] + 0.055, t[1] - 0.105), t[2], 0.35, Vector3.UP)
	# legs and feet
	for s: float in [-1.0, 1.0]:
		var hip := Vector3(w.leg[0].x * s, w.leg[0].y, 0)
		f.ink(skin)
		_limb(f, hip, w.leg[1] + w.leg[2], [0.140, 0.130, 0.108, 0.096, 0.092], ULL if s < 0 else ULR, LLL if s < 0 else LLR, w.leg[1], 13)
		f.bones = FL if s < 0 else FR
		f.ink(dark)
		f.loft([[0.004, 0.105, 0.145, 0.045], [0.020, 0.122, 0.165, 0.048], [0.060, 0.118, 0.158, 0.042], [0.105, 0.102, 0.120, 0.015], [0.140, 0.092, 0.095, 0.0]].map(func(r): return r + [hip.x]), 16, 7)
		f.ink(CREAM)
		for i in 3:
			var x := hip.x + (i - 1) * 0.068
			f.tube([Vector3(x, 0.036, 0.165 - absf(i - 1) * 0.022), Vector3(x * 1.0, 0.034, 0.215 - absf(i - 1) * 0.026), Vector3(x, 0.014, 0.252 - absf(i - 1) * 0.028)], [0.030, 0.025, 0.004], 8)
	# arms
	for s: float in [-1.0, 1.0]:
		var sh := Vector3(w.arm[0].x * s, w.arm[0].y, w.arm[0].z)
		f.ink(skin)
		_limb(f, sh, w.arm[1] + w.arm[2], [0.070, 0.074, 0.064, 0.060, 0.054], UAL if s < 0 else UAR, LAL if s < 0 else LAR, w.arm[1], 12)
		f.bones = HAL if s < 0 else HAR
		f.ink(dark)
		var h := sh - Vector3(0, w.arm[1] + w.arm[2] - 0.01, 0)
		f.ball(h - Vector3(0, 0.045, 0), Vector3(0.066, 0.062, 0.052), Vector3.ZERO, 13, 8)
		f.ink(CREAM)
		for i in 3:
			var x := (i - 1) * 0.040
			_spike(f, h + Vector3(x, -0.082, 0.01), h + Vector3(x * 1.5, -0.160, 0.026), 0.024, 0.9)
	# head
	f.place = _head("stomper")
	f.bones = HEAD
	var sc := Vector3(0, 1.205, -0.01)
	var sr := Vector3(0.215, 0.185, 0.185)
	f.ink(skin)
	f.ball(sc, sr, Vector3.ZERO, 20, 12)
	for s: float in [-1.0, 1.0]:                       # the eyes sit on two bumps
		f.ball(Vector3(0.088 * s, 1.318, 0.070), Vector3(0.074, 0.086, 0.074), Vector3.ZERO, 14, 8)
	var mc := Vector3(0, 1.165, 0.165)
	var mr := Vector3(0.212, 0.104, 0.180)
	f.ink(pale)
	f.ball(mc, mr, Vector3.ZERO, 20, 10)
	f.ink(dark, 0)
	for s: float in [-1.0, 1.0]:
		f.ball(Vector3(0.050 * s, 1.222, 0.296), Vector3(0.015, 0.011, 0.012), Vector3(-35, 0, 20 * s), 8, 5)
	f.bones = GRIN
	f.ink(LIP, 0)
	f.ball(Vector3(0, 1.112, 0.150), Vector3(0.174, 0.064, 0.146), Vector3.ZERO, 16, 8)
	f.bones = JAW
	f.ink(pale)
	f.ball(Vector3(0, 1.102, 0.140), Vector3(0.182, 0.056, 0.156), Vector3.ZERO, 18, 9)
	f.ink(TONGUE, 0)
	f.ball(Vector3(0, 1.136, 0.160), Vector3(0.090, 0.026, 0.110), Vector3.ZERO, 12, 6)
	f.bones = HEAD
	f.ink(WHITE)
	for s: float in [-1.0, 1.0]:
		_spike(f, Vector3(0.098 * s, 1.120, 0.286), Vector3(0.102 * s, 1.052, 0.294), 0.023, 0.9)
		_spike(f, Vector3(0.146 * s, 1.120, 0.238), Vector3(0.150 * s, 1.072, 0.244), 0.018, 0.9)
	_eyes(f, w.eye, Vector3(0.058, 0.070, 0.040), dark, -0.004)
	f.bones = OH
	f.shade = false
	f.ink(LIP, 0.009)
	f.ball(Vector3(0, 1.112, 0.314), Vector3(0.030, 0.034, 0.018), Vector3.ZERO, 12, 6)
	f.shade = true
	# crest and frill
	f.bones = HEAD
	f.ink(yellow)
	_spike(f, Vector3(0, 1.345, 0.055), Vector3(0, 1.480, 0.045), 0.058, 0.9)
	_spike(f, Vector3(0, 1.345, -0.055), Vector3(0, 1.505, -0.115), 0.068, 0.7)
	_spike(f, Vector3(0, 1.270, -0.155), Vector3(0, 1.375, -0.275), 0.060, 0.42)
	for s: float in [-1.0, 1.0]:
		f.bones = EARL if s < 0 else EARR
		_spike(f, Vector3(0.150 * s, 1.300, -0.035), Vector3(0.300 * s, 1.425, -0.080), 0.070, 0.4, Vector3.UP)
		_spike(f, Vector3(0.180 * s, 1.205, -0.030), Vector3(0.355 * s, 1.245, -0.080), 0.072, 0.4, Vector3.UP)
		_spike(f, Vector3(0.165 * s, 1.110, -0.020), Vector3(0.310 * s, 1.060, -0.060), 0.062, 0.4, Vector3.UP)


# ---------------------------------------------------------------- Beep: a steel robot with a screen for a face

static func _drum(f: Form, a: Vector3, b: Vector3, r: float, seg := 14):
	var d := (b - a).normalized()
	var e := minf(0.010, a.distance_to(b) * 0.3)
	f.tube([a, a + d * 0.0005, a + d * e, b - d * e, b - d * 0.0005, b], [0.0, r - e * 0.8, r, r, r - e * 0.8, 0.0], seg, 0, 1.0, Vector3.ZERO, false)


static func _beep(f: Form):
	var steel := Color("c6d2dc")
	var mid := Color("93a6ba")
	var dark := Color("4a5a73")
	var red := Color("db4238")
	var yellow := Color("f6c637")
	var w: Dictionary = WHO.beep
	# body
	f.bones = HIPS
	f.ink(dark)
	f.box(Vector3(0, 0.615, 0), Vector3(0.300, 0.110, 0.220), 0.045)
	f.ink(mid)
	_drum(f, Vector3(0, 0.655, 0), Vector3(0, 0.735, 0), 0.105, 16)
	f.bones = CHEST
	f.ink(steel)
	f.box(Vector3(0, 0.905, 0), Vector3(0.420, 0.370, 0.290), 0.065, Vector3.ZERO, 4)
	f.ink(mid, 0)
	for s: float in [-1.0, 1.0]:
		for y in [0.775, 1.035]:
			f.ball(Vector3(0.172 * s, y, 0.143), Vector3(0.011, 0.011, 0.006), Vector3.ZERO, 8, 4)
	f.ink(dark)
	f.box(Vector3(0, 0.950, 0.140), Vector3(0.290, 0.160, 0.030), 0.014)
	f.ink(Color("16262f"), 0)
	f.box(Vector3(0, 0.950, 0.150), Vector3(0.262, 0.134, 0.020), 0.008)
	f.glow = 1.0
	for i in 6:                                         # the bars on its chest jump to the music
		f.bones = [T1, T2, T3][i % 3]
		f.ink(["5cf0c0", "f6c637", "5cf0c0", "ff7a5c", "5cf0c0", "f6c637"][i], 0)
		f.box(Vector3((i - 2.5) * 0.040, 0.950, 0.160), Vector3(0.026, 0.100, 0.008), 0.003, Vector3.ZERO, 2)
	f.glow = 0.0
	f.bones = CHEST
	for i in 3:
		f.ink([yellow, red, Color("3f9fdc")][i], 0.007)
		f.ball(Vector3((i - 1) * 0.070, 0.812, 0.143), Vector3(0.022, 0.022, 0.016), Vector3.ZERO, 12, 6)
	f.ink(dark)
	f.box(Vector3(0, 0.92, -0.165), Vector3(0.26, 0.24, 0.09), 0.03)
	f.ink(mid)
	_drum(f, Vector3(0, 1.075, 0), Vector3(0, 1.165, 0), 0.062)
	# legs and boots
	for s: float in [-1.0, 1.0]:
		var hip := Vector3(w.leg[0].x * s, w.leg[0].y, 0)
		var knee := hip - Vector3(0, w.leg[1], 0)
		var ankle := knee - Vector3(0, w.leg[2], 0)
		f.bones = ULL if s < 0 else ULR
		f.ink(mid)
		f.ball(hip, 0.062, Vector3.ZERO, 12, 8)
		f.tube([hip, knee], 0.040, 11)
		f.bones = LLL if s < 0 else LLR
		f.ink(dark)
		_drum(f, knee - Vector3(0.058, 0, 0), knee + Vector3(0.058, 0, 0), 0.054, 13)
		f.ink(steel)
		f.tube([knee - Vector3(0, 0.05, 0), knee - Vector3(0, 0.11, 0), ankle - Vector3(0, -0.02, 0)], [0.046, 0.062, 0.070], 13)
		f.bones = FL if s < 0 else FR
		f.ink(dark)
		f.box(Vector3(hip.x, 0.030, 0.045), Vector3(0.170, 0.055, 0.285), 0.024)
		f.ink(red)
		f.loft([[0.050, 0.076, 0.128, 0.045], [0.085, 0.076, 0.122, 0.040], [0.120, 0.066, 0.085, 0.012], [0.140, 0.050, 0.055, 0.0]].map(func(r): return r + [hip.x]), 14, 6, 3.4)
	# arms
	for s: float in [-1.0, 1.0]:
		var sh := Vector3(w.arm[0].x * s, w.arm[0].y, 0)
		var el := sh - Vector3(0, w.arm[1], 0)
		var wr := el - Vector3(0, w.arm[2], 0)
		f.bones = UAL if s < 0 else UAR
		f.ink(red)
		f.ball(sh, Vector3(0.074, 0.074, 0.078), Vector3.ZERO, 14, 9)
		f.ink(mid)
		f.tube([sh, el], 0.036, 11)
		f.bones = LAL if s < 0 else LAR
		f.ink(dark)
		_drum(f, el - Vector3(0, 0, 0.050), el + Vector3(0, 0, 0.050), 0.048, 13)
		f.ink(steel)
		f.tube([el - Vector3(0, 0.045, 0), el - Vector3(0, 0.10, 0), wr + Vector3(0, 0.005, 0)], [0.042, 0.056, 0.062], 13)
		f.bones = HAL if s < 0 else HAR
		f.ink(dark)
		_hand(f, wr, s, 1.16)
	# head
	f.place = _head("beep")
	f.bones = HEAD
	var hc := Vector3(0, 1.345, 0)
	f.ink(steel)
	f.box(hc, Vector3(0.480, 0.375, 0.330), 0.085, Vector3.ZERO, 5)
	f.ink(dark)
	f.box(hc + Vector3(0, 0, 0.152), Vector3(0.408, 0.300, 0.040), 0.019, Vector3.ZERO, 3)
	f.ink(Color("dff5f1"), 0)
	f.glow = 0.7
	f.box(hc + Vector3(0, 0, 0.166), Vector3(0.366, 0.258, 0.026), 0.012, Vector3.ZERO, 3)
	f.glow = 0.0
	f.ink(red)
	for s: float in [-1.0, 1.0]:
		_drum(f, Vector3(0.235 * s, 1.345, 0), Vector3(0.285 * s, 1.345, 0), 0.072, 16)
		f.ink(yellow if s < 0 else yellow)
		_drum(f, Vector3(0.280 * s, 1.345, 0), Vector3(0.302 * s, 1.345, 0), 0.034, 12)
		f.ink(red)
	f.bones = EARL                                      # the aerial
	f.ink(dark)
	f.tube([Vector3(0, 1.525, 0), Vector3(0, 1.545, 0)], [0.040, 0.030], 10)
	f.tube([Vector3(0, 1.54, 0), Vector3(0, 1.655, 0)], 0.011, 7)
	f.ink(yellow)
	f.ball(Vector3(0, 1.680, 0), 0.040, Vector3.ZERO, 13, 8)
	# the face is drawn on the screen
	var flat := func(_x: float, _y: float) -> float: return 0.181
	f.shade = false
	for s: float in [-1.0, 1.0]:
		var at := Vector3(w.eye.x * s, w.eye.y, 0.181)
		f.bones = EYES
		f.ink(Form.INK, 0)
		f.ball(at, Vector3(0.033, 0.048, 0.006), Vector3.ZERO, 14, 6)
		f.bones = PUPILS
		f.ink(WHITE, 0)
		f.glow = 1.0
		f.ball(at + Vector3(0.010, 0.018, 0.006), Vector3(0.010, 0.013, 0.003), Vector3.ZERO, 8, 4)
		f.glow = 0.0
		f.bones = SHUT
		f.ink(Form.INK, 0)
		f.line([at + Vector3(-0.045, -0.014, 0.003), at + Vector3(0, 0.030, 0.003), at + Vector3(0.045, -0.014, 0.003)], 0.022)
		f.bones = BROWL if s < 0 else BROWR
		f.ink(dark, 0)
		f.line([at + Vector3(-0.036, 0.066, 0.002), at + Vector3(0, 0.074, 0.002), at + Vector3(0.036, 0.066, 0.002)], 0.015)
	f.shade = true
	_mouths(f, Vector3(0, 1.292, 0.18), 0.064, flat)


# ---------------------------------------------------------------- Pip: a round penguin in a teal scarf

static func _pip(f: Form):
	var navy := Color("2c3a70")
	var teal := Color("26a892")
	var orange := Color("f08c28")
	var w: Dictionary = WHO.pip
	var body := [[0.245, 0.080, 0.080], [0.265, 0.150, 0.140], [0.34, 0.218, 0.200], [0.46, 0.245, 0.228, 0.010], [0.59, 0.232, 0.215, 0.010], [0.72, 0.202, 0.182], [0.84, 0.172, 0.152], [0.95, 0.140, 0.130]]
	_torso(f, 0.42, 0.72)
	f.ink(navy)
	f.loft(body, 20, 14)
	f.ink(WHITE, 0)
	f.paint(body, 0.0, 0.44, 0.92, 0.38, 0.004, 24, 5)
	# tail
	f.bones = T1
	f.ink(navy)
	f.tube([Vector3(0, 0.36, -0.14), Vector3(0, 0.315, -0.25), Vector3(0, 0.33, -0.33)], [0.085, 0.055, 0.012], 10, 3, 0.45, Vector3.RIGHT)
	# feet
	for s: float in [-1.0, 1.0]:
		var hip := Vector3(w.leg[0].x * s, w.leg[0].y, 0)
		f.ink(orange)
		_limb(f, hip, w.leg[1] + w.leg[2], [0.050, 0.044, 0.040, 0.036, 0.036], ULL if s < 0 else ULR, LLL if s < 0 else LLR, w.leg[1], 10)
		f.bones = FL if s < 0 else FR
		f.loft([[0.004, 0.050, 0.060, 0.01], [0.016, 0.062, 0.085, 0.02], [0.042, 0.056, 0.076, 0.012], [0.070, 0.036, 0.040, 0.0]].map(func(r): return r + [hip.x]), 14, 5)
		for i in 3:
			var x := (i - 1) * 0.056
			f.tube([Vector3(hip.x + x * 0.4, 0.024, 0.05), Vector3(hip.x + x, 0.024, 0.115), Vector3(hip.x + x * 1.25, 0.022, 0.158 - absf(i - 1) * 0.018)], [0.026, 0.028, 0.022], 9, 0, 0.75, Vector3.RIGHT)
	# flippers
	for s: float in [-1.0, 1.0]:
		var sh := Vector3(w.arm[0].x * s, w.arm[0].y, 0)
		f.ink(navy)
		_limb(f, sh, w.arm[1] + w.arm[2], [0.046, 0.068, 0.078, 0.072, 0.058], UAL if s < 0 else UAR, LAL if s < 0 else LAR, w.arm[1], 12, 0.46, Vector3.RIGHT)
		f.bones = HAL if s < 0 else HAR
		var h := sh - Vector3(0, w.arm[1] + w.arm[2], 0)
		f.tube([h + Vector3(0, 0.02, 0), h - Vector3(0.0, 0.05, 0), h - Vector3(s * 0.012, 0.110, 0)], [0.058, 0.050, 0.020], 12, 2, 0.46, Vector3.RIGHT)
	# scarf
	f.bones = CHEST
	f.ink(teal)
	f.loft([[0.835, 0.178, 0.160, 0.004], [0.850, 0.202, 0.184, 0.006], [0.885, 0.206, 0.188, 0.006], [0.925, 0.190, 0.176, 0.004], [0.940, 0.160, 0.150]], 20, 8)
	f.ball(Vector3(0.105, 0.872, 0.168), Vector3(0.046, 0.044, 0.034), Vector3(0, 30, 0), 11, 7)
	f.bones = func(p: Vector3) -> Array: return [EXTRA, EXTRA2, 1.0 - _ease(0.69, 0.77, p.y)]
	f.tube([Vector3(0.115, 0.862, 0.176), Vector3(0.130, 0.790, 0.215), Vector3(0.138, 0.700, 0.232), Vector3(0.140, 0.605, 0.236)], [0.030, 0.043, 0.050, 0.052], 11, 3, 0.30, Vector3.RIGHT)
	f.ink(WHITE, 0)
	for y in [0.648, 0.692]:
		f.line([Vector3(0.093, y, 0.256), Vector3(0.140, y, 0.262), Vector3(0.186, y, 0.256)], 0.018, Vector3.BACK, 2)
	# head
	f.place = _head("pip")
	f.bones = HEAD
	var sc := Vector3(0, 1.095, 0)
	var sr := Vector3(0.212, 0.200, 0.190)
	f.ink(navy)
	f.ball(sc, sr, Vector3.ZERO, 20, 12)
	for t in [[0.0, 0.105, 0.03], [-0.045, 0.075, 0.02], [0.05, 0.080, 0.01]]:
		f.tube([Vector3(t[0] * 0.3, 1.270, 0.0), Vector3(t[0] * 0.8, 1.29 + t[1] * 0.5, -0.01), Vector3(t[0] * 1.5 + 0.02, 1.285 + t[1], -0.045)], [0.026, 0.021, 0.0], 7, 3)
	var egg := func(x: float, y: float) -> Vector3: return sc + Vector3(sin(x) * cos(y), sin(y), cos(x) * cos(y)) * (sr + Vector3.ONE * 0.0045)
	f.ink(WHITE, 0)
	for s: float in [-1.0, 1.0]:
		f.paint_on(egg, 0.37 * s, 0.13, 0.44, 0.50, 20, 4)
	f.paint_on(egg, 0.0, -0.22, 0.66, 0.44, 22, 4)
	f.ink(Color("f2a7a4"), 0)
	for s: float in [-1.0, 1.0]:
		f.paint_on(func(x: float, y: float) -> Vector3: return egg.call(x, y) + (egg.call(x, y) - sc).normalized() * 0.003, 0.62 * s, -0.24, 0.13, 0.11, 12, 2)
	# beak
	f.ink(orange)
	f.ball(Vector3(0, 1.066, 0.205), Vector3(0.076, 0.034, 0.082), Vector3(14, 0, 0), 14, 8)
	f.bones = GRIN
	f.ink(LIP, 0)
	f.ball(Vector3(0, 1.040, 0.195), Vector3(0.058, 0.026, 0.060), Vector3(14, 0, 0), 12, 6)
	f.bones = JAW
	f.ink(Color("d97318"))
	f.ball(Vector3(0, 1.036, 0.190), Vector3(0.060, 0.022, 0.066), Vector3(14, 0, 0), 12, 7)
	f.ink(TONGUE, 0)
	f.ball(Vector3(0, 1.050, 0.200), Vector3(0.034, 0.013, 0.046), Vector3(14, 0, 0), 10, 5)
	_eyes(f, w.eye, Vector3(0.050, 0.064, 0.030), navy, 0.004)


## Where a part's own turning point is, in the resting shape
static func pivots(id: String) -> PackedVector3Array:
	var w: Dictionary = WHO[id]
	var p := PackedVector3Array()
	p.resize(32)
	p[HIPS] = w.hips
	p[CHEST] = w.spine
	for i in [HEAD, GRIN, OH, SMILE, JAW, SPARE]:
		p[i] = w.neck
	for s in 2:
		var x := -1.0 if s == 0 else 1.0
		var a: Vector3 = w.arm[0] * Vector3(x, 1, 1)
		p[UAL + s * 3] = a
		p[LAL + s * 3] = a - Vector3(0, w.arm[1], 0)
		p[HAL + s * 3] = a - Vector3(0, w.arm[1] + w.arm[2], 0)
		var l: Vector3 = w.leg[0] * Vector3(x, 1, 1)
		p[ULL + s * 3] = l
		p[LLL + s * 3] = l - Vector3(0, w.leg[1], 0)
		p[FL + s * 3] = l - Vector3(0, w.leg[1] + w.leg[2], 0)
		p[BROWL + s] = Vector3(w.eye.x * x, w.eye.y, w.eye.z)
	for i in [EYES, PUPILS, SHUT]:
		p[i] = Vector3(0, w.eye.y, w.eye.z)
	match id:
		"biscuit":
			p[EARL] = Vector3(-0.165, 1.470, -0.01)
			p[EARR] = Vector3(0.165, 1.470, -0.01)
			p[T1] = Vector3(0, 0.655, -0.10)
			p[T2] = Vector3(0, 0.685, -0.21)
			p[T3] = Vector3(0, 0.785, -0.315)
			p[EXTRA] = Vector3(0, 1.095, -0.125)
			p[GRIN] = Vector3(0, 1.250, 0.24)
			p[OH] = Vector3(0, 1.245, 0.27)
			p[SMILE] = Vector3(0, 1.250, 0.27)
		"stomper":
			p[EARL] = Vector3(-0.170, 1.215, -0.04)
			p[EARR] = Vector3(0.170, 1.215, -0.04)
			p[T1] = Vector3(0, 0.56, -0.12)
			p[T2] = Vector3(0, 0.44, -0.355)
			p[T3] = Vector3(0, 0.32, -0.535)
			p[JAW] = Vector3(0, 1.130, 0.02)
			p[GRIN] = p[JAW]
			p[OH] = Vector3(0, 1.112, 0.30)
		"beep":
			p[EARL] = Vector3(0, 1.535, 0)
			for i in [T1, T2, T3]:
				p[i] = Vector3(0, 0.900, 0.16)
			p[GRIN] = Vector3(0, 1.280, 0.18)
			p[OH] = Vector3(0, 1.276, 0.18)
			p[SMILE] = Vector3(0, 1.285, 0.18)
		"pip":
			p[T1] = Vector3(0, 0.36, -0.15)
			p[EXTRA] = Vector3(0.115, 0.862, 0.176)
			p[EXTRA2] = Vector3(0.135, 0.735, 0.228)
			p[JAW] = Vector3(0, 1.050, 0.130)
			p[GRIN] = p[JAW]
	for i in [EARL, EARR, EYES, PUPILS, SHUT, GRIN, OH, SMILE, JAW, BROWL, BROWR]:
		p[i] = _head(id) * p[i]
	return p
