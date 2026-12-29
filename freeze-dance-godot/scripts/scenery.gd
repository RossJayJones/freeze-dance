extends RefCounted
## The shapes of the stage, made in code with form.gd. stage.gd puts them up and moves them.

const Form := preload("res://scripts/form.gd")
const GOLD := Color("eeb73c")
const DARK := Color("2e2a40")
const LAMPS := [-3.4, -1.75, 0.0, 1.75, 3.4]


## The wall, ring, curtains, loudspeakers and lamps, all in one
static func scenery() -> Form:
	var f := Form.new()
	f.detail = 0.8
	f.shade = false
	# the back wall, curving round, in flat bands that darken upwards
	f.bones = 1
	f.glow = 1.0
	var bands := [[-0.2, 0.62], [0.9, 0.54], [2.0, 0.46], [3.2, 0.38], [4.6, 0.30], [7.5, 0.30]]
	for i in bands.size() - 1:
		var g: float = bands[i][1]
		f.ink(Color(g, g, g), 0)
		var rows := []
		for y in [bands[i][0], bands[i + 1][0]]:
			var row := []
			for s in 25:
				var a := lerpf(-1.25, 1.25, s / 24.0)
				row.append(Vector3(sin(a) * 9.0, y + 0.12 * sin(a * 9.0 + y * 5.0) * float(y > 0.0 and y < 7.0), 3.0 - cos(a) * 9.0))
			rows.append(row)
		f.skin(rows, [Vector3(0, 0, -20), Vector3(0, 0, -20)], false)
	f.bones = 0
	# the ring round the sunburst
	f.glow = 0.0
	f.ink(GOLD, 0.026)
	_ring(f, 2.12, 0.15, 0.12, Vector3(0, 1.75, -4.30), 40)
	f.glow = 1.0
	f.bones = 2
	f.ink(Color("fff0b8"), 0.016)
	for i in 28:
		var a := TAU * (i + 0.5) / 28
		var at := Vector3(cos(a) * 2.12, 1.75 + sin(a) * 2.12, -4.17)
		if at.y > 0.1:
			f.ball(at, Vector3(0.062, 0.062, 0.05), Vector3.ZERO, 8, 5)
	f.bones = 0
	f.glow = 0.0
	# curtains, in folds
	for s: float in [-1.0, 1.0]:
		for i in 5:
			var x := s * (4.15 + i * 0.40)
			var g := 0.36 if i % 2 else 0.29
			f.bones = 1
			f.ink(Color(g, g, g), 0.020)
			f.tube([Vector3(x + s * 0.02, -0.05, -2.35 + i * 0.28), Vector3(x - s * 0.03, 1.6, -2.35 + i * 0.28), Vector3(x + s * 0.06, 3.2, -2.35 + i * 0.28), Vector3(x + s * 0.02, 5.6, -2.35 + i * 0.28)], 0.27, 8, 1)
		f.bones = 0
	# loudspeakers
	for s: float in [-1.0, 1.0]:
		var t := Transform3D(Basis(Vector3.UP, -0.32 * s), Vector3(3.18 * s, 0, -2.55))
		f.place = t
		f.ink(DARK, 0.020)
		f.box(Vector3(0, 0.62, 0), Vector3(1.02, 1.24, 0.72), 0.06)
		f.box(Vector3(0.04 * s, 1.60, 0), Vector3(0.86, 0.70, 0.62), 0.06)
		f.ink(GOLD, 0.012)
		_cone_rim(f, Vector3(0, 0.62, 0.36), 0.42)
		_cone_rim(f, Vector3(0.04 * s, 1.60, 0.31), 0.27)
		f.bones = 3
		for c in [[Vector3(0, 0.62, 0.36), 0.36], [Vector3(0.04 * s, 1.60, 0.31), 0.22]]:
			f.ink(Color("5b566f"), 0)
			_dish(f, c[0], c[1])
			f.ink(Color("8a83a0"), 0.010)
			f.ball(c[0] + Vector3(0, 0, 0.0), Vector3(c[1] * 0.36, c[1] * 0.36, 0.06), Vector3.ZERO, 14, 7)
		f.bones = 0
		f.place = Transform3D.IDENTITY
	# the bar across the top, with its lamps
	f.ink(Color("4a4660"), 0.016)
	for y in [3.62, 3.90]:
		f.tube([Vector3(-5.2, y, -1.9), Vector3(5.2, y, -1.9)], 0.045, 7)
	for i in 17:
		var x := -4.8 + i * 0.6
		f.tube([Vector3(x, 3.62, -1.9), Vector3(x + 0.3, 3.90, -1.9)], 0.024, 5)
	for x in LAMPS:
		f.ink(DARK, 0.014)
		f.place = Transform3D(Basis(Vector3.BACK, -x * 0.13) * Basis(Vector3.RIGHT, -0.5), Vector3(x, 3.42, -1.8))
		f.loft([[-0.24, 0.17, 0.17], [-0.20, 0.18, 0.18], [0.10, 0.12, 0.12], [0.16, 0.07, 0.07]], 14, 6)
		f.ink(Color("ffeeb0"), 0)
		f.glow = 1.0
		f.ball(Vector3(0, -0.235, 0), Vector3(0.145, 0.03, 0.145), Vector3.ZERO, 14, 5)
		f.glow = 0.0
		f.place = Transform3D.IDENTITY
	# stars for the night
	f.bones = 4
	f.glow = 1.0
	f.ink(Color("fff3c4"), 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 46:
		var a := rng.randf_range(-0.85, 0.85)
		var y := rng.randf_range(1.4, 4.4)
		if absf(sin(a) * 8.6) < 2.6 and y < 4.1:
			continue
		f.plate(Form.star(rng.randf_range(0.035, 0.085), 0.4, 4), 0.01, Transform3D(Basis(Vector3.UP, -a), Vector3(sin(a) * 8.8, y, 3.0 - cos(a) * 8.8)))
	return f

## A hoop
static func _ring(f: Form, r: float, wide: float, deep: float, at: Vector3, seg: int):
	var ids := []
	for s in seg:
		var b := TAU * s / seg
		var out := Vector3(cos(b), sin(b), 0)
		var row := []
		for k in 8:
			var a := TAU * k / 8
			row.append(f._p(at + out * (r + wide * cos(a)) + Vector3(0, 0, deep * sin(a)), out * cos(a) + Vector3(0, 0, sin(a))))
		ids.append(row)
	for s in seg:
		var s2 := (s + 1) % seg
		for k in 8:
			var k2 := (k + 1) % 8
			f._t(ids[s][k], ids[s2][k], ids[s2][k2])
			f._t(ids[s][k], ids[s2][k2], ids[s][k2])


static func _cone_rim(f: Form, at: Vector3, r: float):
	_ring(f, r, 0.035, 0.035, at, 18)


static func _dish(f: Form, at: Vector3, r: float):
	f.paint_on(func(x: float, y: float) -> Vector3: return at + Vector3(x, y, 0.02 - 0.10 * (1.0 - (x * x + y * y) / (r * r))), 0, 0, r, r, 20, 3)


## The sunburst inside the ring, which turns slowly
static func sunburst() -> Form:
	var f := Form.new()
	f.bones = 1
	f.glow = 1.0
	f.shade = false
	for i in 24:
		var g := 0.88 if i % 2 else 0.64
		f.ink(Color(g, g, g), 0)
		var a := TAU * i / 24
		var pts := [Vector2.ZERO]
		for k in 4:
			pts.append(Vector2.from_angle(a + TAU / 24 * k / 3) * 2.08)
		var ids := []
		for p in pts:
			ids.append(f._p(Vector3(p.x, p.y, 0), Vector3.BACK))
		for k in 3:
			f._t(ids[0], ids[k + 1], ids[k + 2])
	return f


## A mirror ball: flat little mirrors, no two next to each other alike
static func mirror_ball() -> Form:
	var f := Form.new()
	f.shade = false
	f.ink(Color("8f8aa8"), 0.014)
	f.ball(Vector3.ZERO, 0.33, Vector3.ZERO, 18, 11)
	f.glow = 1.0
	for i in range(1, 10):
		var t := PI * i / 10
		var n := maxi(5, roundi(sin(t) * 18))
		for s in n:
			var a := TAU * (s + 0.5 * (i % 2)) / n
			var d := Vector3(sin(t) * cos(a), cos(t), sin(t) * sin(a))
			var shine := fposmod(sin(i * 12.9 + s * 78.2) * 43.7, 1.0)
			f.ink(Color("8fa6c8").lerp(Color("fffdf2"), shine * shine), 0)
			var x := Vector3(-sin(a), 0, cos(a)) * sin(t) * PI / n * 0.33 * 0.86
			var y := d.cross(x.normalized()) * PI / 20 * 0.33 * 0.86
			var ids := []
			for q in [-x - y, x - y, x + y, -x + y]:
				ids.append(f._p(d * 0.336 + q, d))
			f._t(ids[0], ids[1], ids[2])
			f._t(ids[0], ids[2], ids[3])
	f.glow = 0.0
	f.ink(DARK, 0.010)
	f.tube([Vector3(0, 0.33, 0), Vector3(0, 1.6, 0)], 0.018, 6)
	f.loft([[0.31, 0.09, 0.09], [0.36, 0.09, 0.09], [0.39, 0.04, 0.04]], 12, 4)
	return f


static func moon_shape() -> Form:
	var f := Form.new()
	f.shade = false
	f.bones = 4
	f.glow = 1.0
	f.ink(Color("ffe9a8"), 0.02)
	f.ball(Vector3.ZERO, Vector3(0.95, 0.95, 0.10), Vector3.ZERO, 30, 8)
	f.ink(Color("f0d284"), 0)
	for c in [[-0.30, 0.28, 0.20], [0.34, 0.10, 0.13], [0.02, -0.36, 0.24], [-0.48, -0.18, 0.10], [0.36, 0.48, 0.09]]:
		f.ball(Vector3(c[0], c[1], 0.075), Vector3(c[2], c[2], 0.03), Vector3.ZERO, 16, 4)
	return f


static func beam_shape() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := [[0.0, 0.12, 0.50], [2.0, 0.42, 0.26], [4.4, 0.80, 0.0]]
	for i in 2:
		for q in [-1.0, 0.0]:
			var c := []
			for e in [[i, q], [i, q + 1], [i + 1, q + 1], [i + 1, q]]:
				var r: Array = rows[e[0]]
				c.append([Vector3(e[1] * r[1], -r[0], 0), r[2] if e[1] == 0.0 else 0.0])
			for j in [0, 1, 2, 0, 2, 3]:
				st.set_color(Color(1, 1, 1, c[j][1]))
				st.add_vertex(c[j][0])
	return st.commit()
