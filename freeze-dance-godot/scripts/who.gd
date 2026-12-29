extends RefCounted
## Who the dancers are: their names, where they bend and how they move. dancers.gd draws them.

## The moving parts. Sides are as seen from the front: L is on the left of the screen.
enum {HIPS, CHEST, HEAD, UAL, LAL, HAL, UAR, LAR, HAR, ULL, LLL, FL, ULR, LLR, FR, EARL, EARR, T1, T2, T3, EYES, PUPILS, SHUT, GRIN, OH, SMILE,
	BROWL, BROWR, EXTRA, EXTRA2, JAW, SPARE}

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
