extends RefCounted
## Everything you see, built in code. Lengths are metres; x is forward for vehicles, y is up, z is to the right.

const Kit := preload("res://scripts/kit.gd")
const Store := preload("res://scripts/store.gd")
const Extras := preload("res://scripts/extras.gd")

const INK := Color("2b1d16")
const CREAM := Color("fbf0d6")
const RED := Color("c93a24")
const MUST := Color("efa827")
const TEAL := Color("2f7470")
const DARK := Color("2c2425")
const STEEL := Color("c4c8ca")
const FLAME := Color("ff7a1a")
const WHEEL_R := 0.74
const WHEELBASE := 1.22   # half of it
const TRACK := 1.04       # half of it

const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK


static func arc(cx: float, cy: float, r: float, a0: float, a1: float, k: int) -> Array:
	var o := []
	for i in k + 1:
		var a := deg_to_rad(lerpf(a0, a1, float(i) / k))
		o.append(Vector2(cx + cos(a) * r, cy + sin(a) * r))
	return o


static func star(r: float, inner := 0.45, points := 5) -> Array:
	var o := []
	for i in points * 2:
		var a := PI * i / points + PI / 2
		o.append(Vector2(cos(a), sin(a)) * r * (1.0 if i % 2 == 0 else inner))
	return o


# ---------------------------------------------------------------- what the game asks for

const PATTERNS := ["plain", "flames", "lightning", "stripes", "stars", "blocks", "shark", "dragon"]
const WHEELS := ["wheel", "wheel_spikes", "wheel_glow"]
const BIG := Vector3(3.5, 2.6, 3.0)      # the finishing jump's ramps: half the length, half the width, the height
const RAMP := [2.08, 2.12, 1.0, 1.0, 1.32]   # the arena's: half the base, half the top, and the height


## Every shape there is, for bake/bake.gd: a name, and how to make it
static func all(words: Array) -> Dictionary:
	var d := {wheel = _wheel, shock = _shock, axle = _axle, pennant = _pennant, ramp = _ramp.bindv(RAMP), big_ramp = _big_ramp.bind(BIG.x, BIG.y, BIG.z),
		stadium = _stadium, beyond = _beyond, sky = _sky, arrow = _arrow, room = _room, turntable = _turntable, cup = _cup, plinth = _plinth}
	d.wheel_spikes = _wheel.bind("spikes")
	d.wheel_glow = _wheel.bind("glow")
	for id in Extras.all():
		d[id] = Extras.make.bind(id)
	for p in PATTERNS:
		d["truck_" + p] = _truck_body.bind(p)
	for i in 5:
		d["wreck_%d" % i] = _wreck.bind(i)
	for w in words:
		for ch in w:
			for air in [false, true]:
				d["tile_%s_%d" % [ch, int(air)]] = _tile.bind(ch, air)
	return d


static func truck_body(pattern: String, mat: Material) -> MeshInstance3D:
	return Store.model("truck_" + pattern, _truck_body.bind(pattern), mat)


## Any of the plain ones above, by name
static func made(id: String, mat: Material = null) -> MeshInstance3D:
	return Store.model(id, func(): return all([])[id].call(), mat)


static func tile(ch: String, air := false) -> MeshInstance3D:
	return Store.model("tile_%s_%d" % [ch, int(air)], _tile.bind(ch, air))


## Each wreck has its own material, as each is flattened in its own time
static func wreck(kind: int) -> MeshInstance3D:
	Kit.mats()
	var o := Store.model("wreck_%d" % kind, _wreck.bind(kind), Kit.solid.duplicate())
	o.get_node("Ink").material_override = Kit.line.duplicate()
	return o


## The stands never move out of the light, so they have a cheaper shader
static func stadium(part := "stadium") -> MeshInstance3D:
	var own := ShaderMaterial.new()
	own.shader = load("res://shaders/stadium.gdshader")
	var o := made(part, own)
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return o


# ---------------------------------------------------------------- the truck

static func _truck_body(pattern: String) -> Kit:
	var k := Kit.new()
	# chassis: rails, cross members and the yellow links
	k.paint("3a3435", 0.3, 0.3)
	for s in [-1.0, 1.0]:
		k.box(Vector3(-1.95, 0.98, s * 0.46 - 0.07), Vector3(1.95, 1.16, s * 0.46 + 0.07), 0.02)
	for x in [-1.75, -0.7, 0.35, 1.75]:
		k.box(Vector3(x - 0.06, 1.0, -0.46), Vector3(x + 0.06, 1.12, 0.46), 0.02)
	k.paint("4b4344", 0.4, 0.4)
	k.box(Vector3(-0.45, 0.86, -0.27), Vector3(0.6, 1.2, 0.27), 0.08)
	# the tub, with real wheel arches cut out
	var side := [Vector2(-2.12, 1.30)]
	var ra := arc(-WHEELBASE, 1.0, 0.72, 155, 25, 8)
	var fa := arc(WHEELBASE, 1.0, 0.72, 155, 25, 8)
	side.append_array(ra)
	side.append_array([Vector2(-0.50, 1.20), Vector2(0.50, 1.20)])
	side.append_array(fa)
	side.append_array([Vector2(2.02, 1.26), Vector2(2.18, 1.34), Vector2(2.20, 1.66), Vector2(2.08, 1.80), Vector2(1.60, 1.88),
		Vector2(0.72, 1.96), Vector2(-0.60, 1.96), Vector2(-0.66, 1.92), Vector2(-2.12, 1.92), Vector2(-2.18, 1.84), Vector2(-2.18, 1.40)])
	k.tint(1, 0.75)
	k.extrude(side, 0.86, 0.07, 0.95)
	# hood bulge
	k.taper(Vector3(0.72, 1.88, -0.42), Vector3(2.02, 1.88, 0.42), Vector3(0.80, 1.88, -0.34), Vector3(1.86, 1.99, 0.34), 0.04)
	# wheel-arch flares
	k.tint(2, 0.55)
	for x in [-WHEELBASE, WHEELBASE]:
		var band := arc(x, 1.0, 0.70, 158, 22, 9)
		var outer := arc(x, 1.0, 0.80, 22, 158, 9)
		band.append_array(outer)
		for s in [-1.0, 1.0]:
			var keep: Transform3D = k.xf
			k.xf = k.xf.translated(Vector3(0, 0, s * 0.92))
			k.extrude(band, 0.16, 0.025)
			k.xf = keep
	# cab: pillars and roof in red over a dark glasshouse
	k.paint("14262b", 1.0)
	k.taper(Vector3(-0.62, 1.94, -0.75), Vector3(0.86, 1.94, 0.75), Vector3(-0.46, 1.94, -0.62), Vector3(0.36, 2.50, 0.62), 0.04)
	k.tint(1, 0.75)
	k.taper(Vector3(-0.56, 2.46, -0.66), Vector3(0.42, 2.46, 0.66), Vector3(-0.48, 2.46, -0.58), Vector3(0.28, 2.60, 0.58), 0.05)
	for s in [-1.0, 1.0]:
		k.hexa(_post(Vector3(0.86, 1.94, s * 0.73), Vector3(0.38, 2.50, s * 0.61), 0.055), 0.015)
		k.hexa(_post(Vector3(-0.60, 1.94, s * 0.73), Vector3(-0.46, 2.50, s * 0.61), 0.075), 0.015)
		k.hexa(_post(Vector3(0.02, 1.94, s * 0.745), Vector3(-0.02, 2.50, s * 0.625), 0.045), 0.015)
		k.box(Vector3(0.62, 2.02, s * 0.93 - 0.10), Vector3(0.74, 2.20, s * 0.93 + 0.10), 0.03)
	# glints across the glass
	var wn := Vector3(0.56, 0.5, 0).normalized()
	k.paint("9fc4c6", 0.6)
	k.decal([Vector2(-0.42, 0.05), Vector2(-0.24, 0.05), Vector2(0.04, 0.62), Vector2(-0.14, 0.62)], Vector3(0.868, 1.95, 0) + wn * 0.006, Z, Vector3(-0.5, 0.56, 0).normalized(), wn)
	k.decal([Vector2(-0.14, 0.05), Vector2(-0.09, 0.05), Vector2(0.19, 0.62), Vector2(0.14, 0.62)], Vector3(0.868, 1.95, 0) + wn * 0.006, Z, Vector3(-0.5, 0.56, 0).normalized(), wn)
	# bed: dark floor let into the top, rails and a roll bar with a spare wheel
	k.paint("221c1d", 0.1)
	k.decal([Vector2(-2.04, -0.66), Vector2(-0.76, -0.66), Vector2(-0.76, 0.66), Vector2(-2.04, 0.66)], Vector3(0, 1.926, 0), X, Z, Y)
	k.paint("4a4142", 0.2)
	for i in 5:
		k.decal([Vector2(-2.0, -0.56 + i * 0.26), Vector2(-0.8, -0.56 + i * 0.26), Vector2(-0.8, -0.50 + i * 0.26), Vector2(-2.0, -0.50 + i * 0.26)], Vector3(0, 1.93, 0), X, Z, Y)
	k.paint(STEEL, 1.0, 0.75)
	for s in [-1.0, 1.0]:
		k.tube(Vector3(-0.86, 1.9, s * 0.62), Vector3(-0.86, 2.62, s * 0.5), 0.05)
		k.tube(Vector3(-0.86, 2.58, s * 0.5), Vector3(-1.95, 1.94, s * 0.62), 0.045)
	k.tube(Vector3(-0.86, 2.62, -0.52), Vector3(-0.86, 2.62, 0.52), 0.05)
	k.paint("2a2526", 0.15)
	k.lathe([Vector2(0.16, 0), Vector2(0.40, 0), Vector2(0.46, 0.07), Vector2(0.46, 0.17), Vector2(0.40, 0.24), Vector2(0.22, 0.24), Vector2(0.2, 0.15), Vector2(0.0, 0.15)], 16, Transform3D(Basis(Z, -0.42), Vector3(-1.45, 1.96, 0)))
	# the engine: a blower through the hood
	k.paint(STEEL, 1.0, 0.8)
	k.box(Vector3(0.92, 1.92, -0.25), Vector3(1.52, 2.14, 0.25), 0.04)
	k.paint("e8e4da", 1.0, 0.5)
	for i in 4:
		k.box(Vector3(0.97 + i * 0.14, 2.10, -0.27), Vector3(1.05 + i * 0.14, 2.18, 0.27), 0.02)
	k.paint("2c2829", 0.6)
	k.taper(Vector3(0.98, 2.16, -0.22), Vector3(1.46, 2.16, 0.22), Vector3(1.02, 2.16, -0.25), Vector3(1.52, 2.36, 0.25), 0.04)
	k.paint(MUST, 0.8, 0.0, 0.1)
	for i in 3:
		k.lathe([Vector2(0, 0), Vector2(0.062, 0), Vector2(0.062, 0.03), Vector2(0, 0.03)], 10, Transform3D(Basis(Z, -PI / 2), Vector3(1.50, 2.27, -0.15 + i * 0.15)))
	# header pipes sweeping out over the front wheels
	k.paint("e9e4d8", 1.0, 0.7)
	for s in [-1.0, 1.0]:
		for i in 4:
			var a := Vector3(0.90 + i * 0.17, 1.95, s * 0.44)
			k.tube(a, a + Vector3(-0.10, 0.10, s * 0.24), 0.045, 7)
			k.tube(a + Vector3(-0.10, 0.10, s * 0.24), a + Vector3(-0.30, 0.38, s * 0.32), 0.048, 7, 0.06)
	# grille, lamps and bumper
	var face: bool = not pattern in Extras.CREATURES       # they have jaws there instead
	if face:
		_grille(k)
	k.paint(STEEL, 1.0, 0.7)
	for s in [-1.0, 1.0]:
		k.tube(Vector3(-2.10, 1.24, s * 0.50), Vector3(-2.34, 1.24, s * 0.50), 0.05)
	k.tube(Vector3(-2.34, 1.24, -0.72), Vector3(-2.34, 1.24, 0.72), 0.075, 10)
	for s in [-1.0, 1.0]:
		k.paint("e02818", 0.8, 0.0, 0.6)
		k.box(Vector3(-2.215, 1.52, s * 0.66 - 0.10), Vector3(-2.14, 1.74, s * 0.66 + 0.10), 0.02)
	# light bar on the roof
	k.paint("2c2829", 0.5)
	k.box(Vector3(0.10, 2.60, -0.50), Vector3(0.24, 2.68, 0.50), 0.02)
	for i in 4:
		var at := Transform3D(Basis(Z, -PI / 2), Vector3(0.12, 2.76, -0.39 + i * 0.26))
		k.paint("2c2829", 0.5)
		k.lathe([Vector2(0, 0), Vector2(0.08, 0.0), Vector2(0.115, 0.10), Vector2(0.115, 0.14), Vector2(0.09, 0.14)], 10, at)
		k.paint("ffe9a0", 0.9, 0.0, 1.0)
		k.lathe([Vector2(0.092, 0.12), Vector2(0, 0.15)], 10, at)
	_paintwork(k, pattern)
	Extras.bodywork(k, pattern)
	return k


static func _grille(k):
	k.paint("1d1718", 0.4)
	k.box(Vector3(2.12, 1.40, -0.56), Vector3(2.215, 1.74, 0.56), 0.02)
	k.paint(STEEL, 1.0, 0.7)
	for i in 7:
		k.box(Vector3(2.17, 1.42, -0.42 + i * 0.14 - 0.022), Vector3(2.24, 1.72, -0.42 + i * 0.14 + 0.022), 0.01)
	k.tube(Vector3(2.32, 1.22, -0.80), Vector3(2.32, 1.22, 0.80), 0.085, 10)
	k.tube(Vector3(2.30, 1.52, -0.36), Vector3(2.30, 1.52, 0.36), 0.05)
	for s in [-1.0, 1.0]:
		k.tube(Vector3(2.32, 1.22, s * 0.36), Vector3(2.30, 1.54, s * 0.36), 0.05)
		k.tube(Vector3(1.85, 1.10, s * 0.46), Vector3(2.32, 1.22, s * 0.46), 0.05)
	for s in [-1.0, 1.0]:
		k.paint(STEEL, 1.0, 0.7)
		k.lathe([Vector2(0, 0), Vector2(0.15, 0), Vector2(0.15, 0.05), Vector2(0.115, 0.05)], 14, Transform3D(Basis(Z, -PI / 2), Vector3(2.17, 1.58, s * 0.68)))
		k.paint("fff3c4", 0.9, 0.0, 1.0)
		k.lathe([Vector2(0.115, 0.03), Vector2(0.06, 0.07), Vector2(0, 0.08)], 14, Transform3D(Basis(Z, -PI / 2), Vector3(2.17, 1.58, s * 0.68)))


## A square bar between two points, for the cab's pillars
static func _post(a: Vector3, b: Vector3, w: float) -> Array:
	var P := []
	for i in 8:
		var e := b if i & 2 else a
		P.append(e + Vector3(w if i & 1 else -w, 0, w * 0.7 if i & 4 else -w * 0.7))
	return P


## The pattern. All are shapes lying on the truck's own panels, in two colours that the garage picks to suit the paint.
## Down the side there's the door, the strip above each wheel arch, and the ends.
static func _paintwork(k, pattern: String):
	var side := []                        # [shape, colour (3 and 4 are the pattern's own), how far out]
	var hood := []
	var arch := func(r: float, a0: float, a1: float) -> Array: return arc(WHEELBASE, 1.0, r, a0, a1, 8)
	match pattern:
		"flames":
			var big := [Vector2(2.06, 1.32), Vector2(2.10, 1.76), Vector2(1.50, 1.84), Vector2(0.95, 1.86), Vector2(-0.15, 1.88), Vector2(0.42, 1.74),
				Vector2(-0.52, 1.66), Vector2(0.34, 1.56), Vector2(-0.30, 1.36), Vector2(0.42, 1.36), Vector2(0.50, 1.26)]
			big.append_array(arch.call(0.82, 152, 32))
			var hot := [Vector2(2.07, 1.44), Vector2(2.08, 1.72), Vector2(1.50, 1.835), Vector2(0.98, 1.845), Vector2(0.36, 1.84), Vector2(0.62, 1.71),
				Vector2(0.02, 1.64), Vector2(0.56, 1.54), Vector2(0.10, 1.41)]
			hot.append_array(arch.call(0.80, 148, 38))
			side = [[big, 3, 0.004], [hot, 4, 0.008]]
			hood = [[[Vector2(2.02, 0.44), Vector2(2.02, 0.76), Vector2(1.55, 0.74), Vector2(0.80, 0.68), Vector2(1.42, 0.60), Vector2(1.08, 0.50), Vector2(1.6, 0.46)], 3, 0.0]]
		"lightning":
			side = [[[Vector2(2.12, 1.50), Vector2(2.10, 1.86), Vector2(0.20, 1.92), Vector2(0.30, 1.70), Vector2(-0.52, 1.74), Vector2(-0.10, 1.24), Vector2(-0.02, 1.50), Vector2(0.52, 1.46), Vector2(0.62, 1.78), Vector2(1.5, 1.82), Vector2(1.95, 1.70)], 3, 0.004],
				[[Vector2(2.09, 1.66), Vector2(2.07, 1.80), Vector2(0.30, 1.86), Vector2(0.40, 1.62), Vector2(-0.34, 1.66), Vector2(-0.09, 1.38), Vector2(-0.06, 1.57), Vector2(0.46, 1.54), Vector2(0.54, 1.82), Vector2(1.52, 1.795)], 4, 0.008],
				[[Vector2(-0.62, 1.90), Vector2(-1.50, 1.90), Vector2(-1.42, 1.84), Vector2(-2.12, 1.74), Vector2(-1.30, 1.81), Vector2(-1.36, 1.86)], 3, 0.004]]
			hood = [[[Vector2(2.02, 0.50), Vector2(2.02, 0.80), Vector2(1.38, 0.64), Vector2(1.46, 0.80), Vector2(0.76, 0.52), Vector2(1.30, 0.58), Vector2(1.22, 0.44)], 3, 0.0]]
		"stripes":
			side = [[[Vector2(-2.13, 1.80), Vector2(2.08, 1.80), Vector2(1.60, 1.875), Vector2(-2.13, 1.895)], 3, 0.004],
				[[Vector2(-0.44, 1.30), Vector2(0.44, 1.30), Vector2(0.36, 1.42), Vector2(-0.36, 1.42)], 3, 0.004]]
			hood = [[[Vector2(2.06, 0.46), Vector2(2.06, 0.58), Vector2(0.76, 0.58), Vector2(0.76, 0.46)], 3, 0.0], [[Vector2(2.06, 0.65), Vector2(2.06, 0.77), Vector2(0.76, 0.77), Vector2(0.76, 0.65)], 3, 0.0]]
		"stars":
			var at := func(x: float, y: float, r: float) -> Array: return star(r).map(func(p): return p + Vector2(x, y))
			side = [[at.call(-0.02, 1.54, 0.31), 3, 0.004], [at.call(-2.0, 1.60, 0.15), 3, 0.004], [at.call(2.0, 1.60, 0.12), 3, 0.004], [at.call(-0.40, 1.80, 0.09), 3, 0.004], [at.call(0.40, 1.80, 0.09), 3, 0.004]]
			var lying := func(x: float, y: float, r: float) -> Array: return star(r).map(func(p): return Vector2(p.y + x, p.x + y))
			hood = [[lying.call(1.72, 0.61, 0.17), 3, 0.0], [lying.call(1.05, 0.59, 0.13), 3, 0.0]]
		"blocks":
			# the wall's own blocks, fitted to the panels
			var panel := [Vector2(-2.10, 1.34), Vector2(-1.94, 1.36)] + arc(-WHEELBASE, 1.0, 0.81, 153, 27, 8) + [Vector2(-0.46, 1.24), Vector2(0.46, 1.24)] + arc(WHEELBASE, 1.0, 0.81, 153, 27, 8) + [Vector2(1.96, 1.34), Vector2(2.10, 1.40), Vector2(2.10, 1.76), Vector2(1.60, 1.845), Vector2(0.72, 1.92), Vector2(-2.10, 1.89)]
			for i in 8:
				for j in 3:
					var x := -2.12 + i * 0.53
					var y := 1.22 + j * 0.235
					for bit in Geometry2D.intersect_polygons(PackedVector2Array([Vector2(x, y), Vector2(x + 0.53, y), Vector2(x + 0.53, y + 0.235), Vector2(x, y + 0.235)]), PackedVector2Array(panel)):
						if absf(_area(bit)) > 0.002:
							side.append([Array(bit), 3 + (i + j) % 2, 0.004])
			for i in 4:
				var x := 0.76 + i * 0.32
				hood.append([[Vector2(x, 0.46), Vector2(x + 0.32, 0.46), Vector2(x + 0.32, 0.77), Vector2(x, 0.77)], 3 + i % 2, 0.0])
		"shark":
			side = [[[Vector2(-0.46, 1.25), Vector2(0.46, 1.25), Vector2(0.38, 1.47), Vector2(0.12, 1.42), Vector2(-0.12, 1.47), Vector2(-0.38, 1.44)], 3, 0.004]]
			for i in 3:
				var x := -0.22 + i * 0.20
				side.append([[Vector2(x, 1.56), Vector2(x + 0.06, 1.56), Vector2(x - 0.01, 1.72), Vector2(x + 0.06, 1.87), Vector2(x, 1.87), Vector2(x - 0.07, 1.72)], 2, 0.006])
		"dragon":
			for i in 3:
				side.append([[Vector2(-0.46, 1.25 + i * 0.10), Vector2(0.46, 1.25 + i * 0.10), Vector2(0.43, 1.32 + i * 0.10), Vector2(-0.43, 1.32 + i * 0.10)], 3, 0.004])
			for p in [Vector2(-0.30, 1.70), Vector2(0.0, 1.70), Vector2(0.30, 1.70), Vector2(-0.15, 1.82), Vector2(0.15, 1.82), Vector2(-2.0, 1.70), Vector2(-2.0, 1.52)]:
				side.append([[p + Vector2(-0.10, 0), p + Vector2(0, -0.065), p + Vector2(0.10, 0), p + Vector2(0, 0.065)], 4, 0.004])
			for i in 3:
				var x := 0.86 + i * 0.26
				hood.append([[Vector2(x, 0.62), Vector2(x + 0.10, 0.54), Vector2(x + 0.20, 0.62), Vector2(x + 0.10, 0.70)], 4, 0.0])
		_:
			# a cream flash along the side, with a mustard line under it
			side = [[[Vector2(2.09, 1.72), Vector2(2.06, 1.79), Vector2(1.5, 1.84), Vector2(0.55, 1.80), Vector2(-0.55, 1.70), Vector2(-2.14, 1.86), Vector2(-2.14, 1.74), Vector2(-1.7, 1.70), Vector2(-0.55, 1.52), Vector2(0.55, 1.62), Vector2(0.75, 1.72)], 3, 0.004],
				[[Vector2(0.50, 1.55), Vector2(-0.52, 1.44), Vector2(-0.52, 1.39), Vector2(0.50, 1.50)], 4, 0.004]]
	for s in [-1.0, 1.0]:
		var up := Vector3(0, 1, -s * 0.0566)
		for l in side:
			k.tint(l[1], 0.7, 0.0, 0.08)
			k.decal(l[0], Vector3(0, 0, s * (0.930 + l[2])), X, up, Vector3(0, 0, s))
		for l in hood:
			k.tint(l[1], 0.7, 0.0, 0.08)
			# the hood falls away gently to the front
			k.decal(l[0].map(func(p): return Vector2(p.x, p.y * s)), Vector3(0, 2.090 + l[2], 0), Vector3(1, -0.127, 0), Z, Y)
		# door line and handle
		k.tint(2, 0.3)
		k.decal([Vector2(-0.56, 1.30), Vector2(-0.535, 1.30), Vector2(-0.535, 1.9), Vector2(-0.56, 1.9)], Vector3(0, 0, s * 0.944), X, up, Vector3(0, 0, s))
	# the roof
	if pattern == "stripes":
		k.tint(3, 0.7, 0.0, 0.08)
		for s in [-1.0, 1.0]:
			k.decal([Vector2(0.09, 0.10 * s), Vector2(0.09, 0.34 * s), Vector2(-0.46, 0.34 * s), Vector2(-0.46, 0.10 * s)], Vector3(0, 2.606, 0), X, Z, Y)
	elif pattern == "blocks":
		for i in 9:
			k.tint(3 + i % 2, 0.5)
			var o := Vector2(-0.47 + (i % 3) * 0.185, -0.54 + (i / 3) * 0.36)
			k.decal([o, o + Vector2(0.185, 0), o + Vector2(0.185, 0.36), o + Vector2(0, 0.36)], Vector3(0, 2.606, 0), X, Z, Y)
	elif not pattern in Extras.CREATURES:
		if pattern == "stars":
			k.tint(3, 0.8, 0.0, 0.1)
		else:
			k.paint(MUST, 0.8, 0.0, 0.1)
		k.decal(star(0.34), Vector3(-0.17, 2.606, 0), Z, X, Y)



static func _wheel(kind := "") -> Kit:
	var k := Kit.new()
	var r := WHEEL_R
	var turn := Transform3D(Basis(X, PI / 2), Vector3.ZERO)   # the lathe's axis becomes z
	k.paint("2f2a2b", 0.12)
	k.lathe([Vector2(0.40, -0.27), Vector2(0.52, -0.33), Vector2(0.64, -0.32), Vector2(0.70, -0.24), Vector2(0.715, 0.0), Vector2(0.70, 0.24), Vector2(0.64, 0.32), Vector2(0.52, 0.33), Vector2(0.40, 0.27)], 22, turn, 0.6)
	# tread: two rows of big chevron lugs that wrap over the shoulder
	k.paint("423a39", 0.1)
	if kind == "glow":
		k.paint("8dff3c", 0.3, 0.0, 0.75)
	k.ink = false
	var N := 16 if kind != "spikes" else 0
	for i in N:
		for s in [-1.0, 1.0]:
			var a: float = TAU * (i + (0.5 if s > 0 else 0.0)) / N
			k.xf = Transform3D(Basis(Z, a), Vector3.ZERO)
			var P := []
			for q in 8:
				var out := r + 0.045 if q & 2 else r - 0.05
				var far := (q & 4) != 0
				var z: float = s * (0.335 if far else 0.015)
				var sk := 0.10 if far else -0.06
				if far:
					out -= 0.055
				P.append(Vector3((0.062 if q & 1 else -0.062) + sk, out, z))
			k.hexa(P, 0.018)
	k.xf = Transform3D.IDENTITY
	k.ink = true
	if kind == "spikes":
		# on the tread, and big ones on the outside, which is +z: truck.gd turns the left wheels round
		k.paint("e2e6e8", 1.0, 0.5)
		for i in 13:
			var a := TAU * i / 13.0
			var out := Vector3(cos(a), sin(a), 0)
			for s in [-1.0, 1.0]:
				var o := out if s > 0 else out.rotated(Z, PI / 13.0)
				k.tube(o * 0.69 + Z * s * 0.17, o * 0.88 + Z * s * 0.20, 0.085, 6, 0.008)
		for i in 7:
			var a := TAU * i / 7.0
			k.tube(Vector3(cos(a) * 0.53, sin(a) * 0.53, 0.30), Vector3(cos(a) * 0.60, sin(a) * 0.60, 0.62), 0.10, 7, 0.008)
		k.tube(Vector3(0, 0, 0.20), Vector3(0, 0, 0.74), 0.17, 9, 0.008)
	# rim: a deep dish with six spokes and a hub, the same both sides
	for s in [-1.0, 1.0]:
		var f := Transform3D(Basis(X, s * PI / 2), Vector3.ZERO)
		k.tint(5, 0.9)
		k.lathe([Vector2(0.43, 0.255), Vector2(0.43, 0.315), Vector2(0.38, 0.315), Vector2(0.35, 0.16)], 20, f)
		k.tint(6, 0.4)
		k.lathe([Vector2(0.35, 0.16), Vector2(0.0, 0.14)], 16, f)
		k.tint(5, 0.9)
		k.ink = false
		for i in 6:
			k.xf = Transform3D(Basis(Z, TAU * i / 6.0), Vector3.ZERO)
			k.taper(Vector3(-0.05, 0.08, min(s * 0.12, s * 0.25)), Vector3(0.05, 0.08, max(s * 0.12, s * 0.25)),
				Vector3(-0.075, 0.08, min(s * 0.14, s * 0.29)), Vector3(0.075, 0.385, max(s * 0.14, s * 0.29)), 0.02)
		k.xf = Transform3D.IDENTITY
		k.paint(STEEL, 1.0, 0.8)
		k.lathe([Vector2(0.13, 0.2), Vector2(0.13, 0.33), Vector2(0.09, 0.37), Vector2(0, 0.37)], 12, f)
		k.ink = true
	return k


## A coil-over, one metre long along y, to be stretched between axle and frame
static func _shock() -> Kit:
	var k := Kit.new()
	k.paint(STEEL, 1.0, 0.7)
	k.tube(Vector3.ZERO, Vector3(0, 1, 0), 0.032, 6)
	k.paint(MUST, 0.7)
	k.ink = false
	var prof := []
	for i in 13:
		prof.append(Vector2(0.095 if i % 2 else 0.055, 0.14 + 0.76 * i / 12.0))
	k.lathe(prof, 8, Transform3D.IDENTITY, 2.0)
	k.ink = true
	k.paint("3a3435", 0.3)
	k.tube(Vector3(0, 0.0, 0), Vector3(0, 0.14, 0), 0.075, 8)
	k.tube(Vector3(0, 0.9, 0), Vector3(0, 1.0, 0), 0.075, 8)
	k.outlined = false
	return k


static func _axle() -> Kit:
	var k := Kit.new()
	k.paint("5b5354", 0.5, 0.4)
	k.tube(Vector3(0, 0, -TRACK), Vector3(0, 0, TRACK), 0.09, 8)
	k.ball(Vector3.ZERO, Vector3(0.24, 0.22, 0.2), 10, 6)
	k.paint(MUST, 0.6)
	k.box(Vector3(-0.06, -0.15, -0.62), Vector3(0.06, -0.09, 0.62), 0.02)
	k.outlined = false
	return k


static func _pennant() -> Kit:
	var k := Kit.new()
	k.paint("1f1a1a", 0.4)
	k.tube(Vector3.ZERO, Vector3(0, 1.25, 0), 0.018, 5, 0.01)
	k.paint(MUST, 0.2)
	k.box(Vector3(-0.42, 0.95, -0.012), Vector3(0, 1.24, 0.012), 0.005)
	return k


# ---------------------------------------------------------------- wrecks

const CAR_PAINT := ["5f928c", "d7a33c", "8f6f9c", "bf5236", "83984f"]


static func _wreck(kind: int) -> Kit:
	var k := Kit.new()
	var colour := Color(CAR_PAINT[kind])
	var wagon := kind % 2 == 1
	k.paint("241f20", 0.1)
	for x in [-0.90, 0.92]:
		for s in [-1.0, 1.0]:
			if x < 0 and s > 0 and wagon:
				continue
			k.lathe([Vector2(0, -0.1), Vector2(0.27, -0.1), Vector2(0.31, -0.05), Vector2(0.31, 0.07), Vector2(0.27, 0.11), Vector2(0.17, 0.11), Vector2(0.15, 0.08), Vector2(0, 0.08)], 12, Transform3D(Basis(X, s * PI / 2), Vector3(x, 0.31, s * 0.60)))
	k.paint("9a9488", 0.5, 0.4)
	for x in [-0.90, 0.92]:
		for s in [-1.0, 1.0]:
			if not (x < 0 and s > 0 and wagon):
				k.lathe([Vector2(0.15, 0.085), Vector2(0, 0.12)], 8, Transform3D(Basis(X, s * PI / 2), Vector3(x, 0.31, s * 0.60)))
	var prof := [Vector2(-1.50, 0.34)]
	prof.append_array(arc(-0.90, 0.30, 0.37, 170, 10, 6))
	prof.append_array(arc(0.92, 0.30, 0.37, 170, 10, 6))
	prof.append_array([Vector2(1.52, 0.30), Vector2(1.58, 0.44), Vector2(1.54, 0.66), Vector2(1.40, 0.76), Vector2(0.70, 0.84), Vector2(-0.95, 0.86), Vector2(-1.48, 0.80), Vector2(-1.56, 0.62)])
	k.paint(colour, 0.08)
	k.extrude(prof, 0.70, 0.06, 0.93)
	var back := -1.30 if wagon else -0.98
	k.paint("22343a", 0.8)
	k.taper(Vector3(back, 0.84, -0.62), Vector3(0.62, 0.84, 0.62), Vector3(back + 0.26, 0.84, -0.50), Vector3(0.18, 1.27, 0.50), 0.03)
	k.paint(colour, 0.35)
	k.taper(Vector3(back + 0.20, 1.24, -0.53), Vector3(0.24, 1.24, 0.53), Vector3(back + 0.26, 1.24, -0.47), Vector3(0.14, 1.34, 0.47), 0.035)
	for s in [-1.0, 1.0]:
		k.hexa(_post(Vector3(0.62, 0.84, s * 0.60), Vector3(0.20, 1.26, s * 0.49), 0.04), 0.01)
		k.hexa(_post(Vector3(-0.20, 0.84, s * 0.61), Vector3(-0.20, 1.26, s * 0.50), 0.045), 0.01)
		k.hexa(_post(Vector3(back + 0.03, 0.84, s * 0.60), Vector3(back + 0.26, 1.26, s * 0.49), 0.05), 0.01)
	# bumpers, lamps, one of them out
	k.paint("bdb7aa", 0.8, 0.5)
	k.box(Vector3(1.50, 0.34, -0.66), Vector3(1.66, 0.46, 0.66), 0.03)
	k.box(Vector3(-1.64, 0.36, -0.66), Vector3(-1.48, 0.48, 0.66), 0.03)
	for s in [-1.0, 1.0]:
		k.paint("f4e7ba" if s > 0 else "3b3232", 0.7)
		k.lathe([Vector2(0.11, 0), Vector2(0.09, 0.05), Vector2(0, 0.06)], 10, Transform3D(Basis(Z, -PI / 2), Vector3(1.54, 0.58, s * 0.48)))
		k.paint("9c2a1c", 0.5)
		k.box(Vector3(-1.58, 0.56, s * 0.52 - 0.09), Vector3(-1.52, 0.70, s * 0.52 + 0.09), 0.01)
	# rust and door lines
	var rng := RandomNumberGenerator.new()
	rng.seed = kind + 3
	for s in [-1.0, 1.0]:
		k.paint("241a17", 0.0)
		for x in [0.42, -0.22, -0.56 if not wagon else -0.7]:
			k.decal([Vector2(x, 0.36), Vector2(x + 0.02, 0.36), Vector2(x + 0.02, 0.83), Vector2(x, 0.83)], Vector3(0, 0, s * 0.716), X, Vector3(0, 1, -s * 0.088), Vector3(0, 0, s))
		k.paint("7c4224", 0.05)
		for x in [1.25, 0.1, -0.45, -1.3]:
			k.decal(_blot(rng, rng.randf_range(0.10, 0.2)), Vector3(x, 0.52, s * 0.704), X, Vector3(0, 0.8, -s * 0.07), Vector3(0, 0, s))
	k.decal(_blot(rng, 0.24), Vector3(1.05, 0.815, 0.25), Vector3(1, -0.11, 0), Z, Y)
	k.decal(_blot(rng, 0.17), Vector3(-0.45, 1.345, -0.12), X, Z, Y)
	return k


static func _blot(rng: RandomNumberGenerator, r: float) -> Array:
	var o := []
	for i in 9:
		var a := TAU * i / 9.0
		o.append(Vector2(cos(a), sin(a)) * r * rng.randf_range(0.6, 1.1))
	return o


# ---------------------------------------------------------------- ramps

## The arena's jump: a timber deck that can be climbed from all four sides
static func _ramp(a: float, b: float, ta: float, tb: float, h: float) -> Kit:
	var k := Kit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	k.ink = false   # so many edges in ink would only shimmer from the high camera
	k.paint("85552f", 0.05)
	k.taper(Vector3(-a + 0.05, 0, -b + 0.05), Vector3(a - 0.05, 0, b - 0.05), Vector3(-ta, 0, -tb), Vector3(ta, h - 0.05, tb), 0.02)
	for d in 4:
		var alongx := d < 2
		var s := 1.0 if d % 2 == 0 else -1.0
		var rows := 7
		for i in rows:
			var t0 := i / float(rows) + 0.008
			var t1 := (i + 1) / float(rows) - 0.008
			var P := []
			for q in 8:
				var t := t1 if q & 1 else t0
				var out := lerpf(a if alongx else b, ta if alongx else tb, t)
				var wide := lerpf(b if alongx else a, tb if alongx else ta, t) - 0.015
				var y := h * t + (0.05 if q & 2 else -0.05)
				var sd := wide if q & 4 else -wide
				P.append(Vector3(s * out, y, sd) if alongx else Vector3(sd, y, s * out))
			k.paint(Color("9c6233").lerp(Color("bd7f45"), rng.randf()), 0.12)
			k.hexa(P, 0.02)
		# a painted chevron up each side
		var n := Vector3(s * h, (a - ta), 0).normalized() if alongx else Vector3(0, (b - tb), s * h).normalized()
		var base := Vector3(s * a, 0, 0) if alongx else Vector3(0, 0, s * b)
		var top := Vector3(s * ta, h, 0) if alongx else Vector3(0, h, s * tb)
		var up := top - base
		var across := Z if alongx else X
		k.paint(Color("ffd34d"), 0.3)
		for e in [0.12, 0.46]:
			k.decal([Vector2(-0.62, e), Vector2(0, e + 0.30), Vector2(0.62, e), Vector2(0.62, e + 0.17), Vector2(0, e + 0.47), Vector2(-0.62, e + 0.17)], base + n * 0.062, across, up, n)
	k.ink = true
	for i in 5:
		var z0 := lerpf(-tb, tb, i / 5.0)
		k.paint(Color("cf9a5c").lerp(Color("e6bd80"), rng.randf()), 0.12)
		k.box(Vector3(-ta - 0.04, h - 0.04, z0 + 0.012), Vector3(ta + 0.04, h + 0.06, z0 + 2.0 * tb / 5.0 - 0.012), 0.02)
	k.paint("8b8f92", 0.8, 0.6)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			k.tube(Vector3(sx * a, 0.05, sz * b), Vector3(sx * ta, h + 0.05, sz * tb), 0.07, 6)
	return k


## The finishing jump: a tall striped wedge that climbs towards +x
static func _big_ramp(l: float, w: float, h: float) -> Kit:
	var k := Kit.new()
	k.paint(RED, 0.4)
	var P0 := []
	for q in 8:
		P0.append(Vector3(l if q & 1 else -l, (h - 0.08 if q & 1 else 0.01) if q & 2 else 0.0, (w - 0.1) * (1 if q & 4 else -1)))
	k.hexa(P0, 0.0)
	var up := Vector3(2 * l, h, 0)
	var n := Vector3(-h, 2 * l, 0).normalized()
	for i in 9:
		var P := []
		for q in 8:
			var t := (i + (0.99 if q & 1 else 0.01)) / 9.0
			P.append(Vector3(-l, 0, 0) + up * t + n * (0.09 if q & 2 else -0.03) + Z * (w if q & 4 else -w))
		k.paint(Color("bd7f45") if i % 2 else Color("a96d39"), 0.15)
		k.hexa(P, 0.02)
	for i in 3:
		var e := 0.08 + i * 0.30
		k.paint(CREAM if i % 2 else MUST, 0.4)
		k.decal([Vector2(-w * 0.7, e), Vector2(0, e + 0.18), Vector2(w * 0.7, e), Vector2(w * 0.7, e + 0.12), Vector2(0, e + 0.30), Vector2(-w * 0.7, e + 0.12)], Vector3(-l, 0, 0) + n * 0.1, Z, up, n)
	for s in [-1.0, 1.0]:
		k.paint(CREAM, 0.3)
		for i in range(1, 7):
			if i % 2 == 0:
				continue
			var x0 := lerpf(-l, l, i / 7.0)
			var x1 := lerpf(-l, l, (i + 1) / 7.0)
			var y0 := h * i / 7.0 - 0.14
			var y1 := h * (i + 1) / 7.0 - 0.14
			k.decal([Vector2(x0, 0.03), Vector2(x1, 0.03), Vector2(x1, y1), Vector2(x0, y0)], Vector3(0, 0, s * (w - 0.08)), X, Y, Vector3(0, 0, s))
		k.paint(STEEL, 0.9, 0.6)
		k.tube(Vector3(-l, 0.1, s * w), Vector3(l, h + 0.1, s * w), 0.06, 6)
	return k


## Points at the next letter, if nobody has moved for a while
static func _arrow() -> Kit:
	var k := Kit.new()
	k.paint(MUST, 0.4, 0.0, 0.3)
	k.extrude([Vector2(0, 0), Vector2(1.0, 1.1), Vector2(0.42, 1.1), Vector2(0.42, 2.2), Vector2(-0.42, 2.2), Vector2(-0.42, 1.1), Vector2(-1.0, 1.1)], 0.22, 0.06)
	return k


# ---------------------------------------------------------------- the prize

## A gold cup with two handles and a red star, about 3 m tall, so it can stand beside the truck
static func _cup() -> Kit:
	var k := Kit.new()
	k.paint("e9a92c", 1.0, 0.25, 0.10)
	k.lathe([Vector2(0.0, 1.05), Vector2(0.55, 1.10), Vector2(0.95, 1.40), Vector2(1.18, 1.90), Vector2(1.27, 2.50), Vector2(1.30, 3.00)], 28, Transform3D.IDENTITY, 0.6)
	k.lathe([Vector2(1.30, 2.96), Vector2(1.44, 2.98), Vector2(1.47, 3.08), Vector2(1.42, 3.18), Vector2(1.28, 3.18), Vector2(1.18, 3.02), Vector2(1.10, 2.40), Vector2(0.0, 2.2)], 28, Transform3D.IDENTITY, 0.6)
	k.paint("c98518", 1.0, 0.25)
	k.lathe([Vector2(0.62, 0.42), Vector2(0.34, 0.56), Vector2(0.20, 0.78), Vector2(0.26, 0.92), Vector2(0.42, 1.0), Vector2(0.30, 1.10)], 20, Transform3D.IDENTITY, 0.5)
	k.paint("e9a92c", 1.0, 0.25, 0.10)
	for s in [-1.0, 1.0]:
		var pts := [Vector3(s * 0.95, 1.66, 0)]
		for i in 15:
			var a := lerpf(-1.35, 1.75, i / 14.0)
			pts.append(Vector3(s * (1.36 + cos(a) * 0.62), 2.26 + sin(a) * 0.55, 0))
		k.pipe(pts, 0.12)
	k.paint("3a2624", 0.6)
	k.box(Vector3(-0.85, 0.0, -0.85), Vector3(0.85, 0.42, 0.85), 0.07)
	k.paint(MUST, 0.9, 0.2, 0.1)
	k.box(Vector3(-0.45, 0.10, 0.82), Vector3(0.45, 0.32, 0.89), 0.02)
	k.paint(RED, 0.6, 0.0, 0.1)
	var st := star(0.44).map(func(p): return p * Vector2(1, 1))
	# wrapped round the bowl
	k.ink = false
	var n0: int = k.v.size()
	k.decal(st, Vector3(0, 2.30, 0), X, Y, Z)
	for i in range(n0, k.v.size()):
		var p: Vector3 = k.v[i]
		var r := 1.27 + (p.y - 2.5) * 0.10
		k.v[i] = Vector3(sin(p.x / r) * r, p.y, cos(p.x / r) * r + 0.03)
	return k


## What the cup lands on
static func _plinth() -> Kit:
	var k := Kit.new()
	k.paint(RED, 0.4)
	k.lathe([Vector2(0, 0), Vector2(2.1, 0), Vector2(2.1, 0.34), Vector2(2.02, 0.42), Vector2(0, 0.42)], 28, Transform3D.IDENTITY, 0.9)
	k.paint(CREAM, 0.3)
	k.lathe([Vector2(1.6, 0.42), Vector2(1.6, 0.80), Vector2(1.52, 0.88), Vector2(0, 0.88)], 28, Transform3D.IDENTITY, 0.9)
	k.ink = false
	k.paint(MUST, 0.4, 0.0, 0.1)
	for i in 12:
		var a := TAU * i / 12
		var out := Vector3(sin(a), 0, cos(a))
		k.decal(star(0.13), out * 2.11 + Vector3(0, 0.18, 0), Vector3(cos(a), 0, -sin(a)), Y, out)
	return k


# ---------------------------------------------------------------- the garage

## The workshop: a back wall with tools, shelves and lamps, and a painted floor. The truck's turntable is separate, as it turns.
static func _room() -> Kit:
	var k := Kit.new()
	var W := 11.0
	var B := -6.4
	k.ink = false
	# floor: big worn tiles
	for i in 11:
		for j in 7:
			k.paint(Color("6a5c52").lerp(Color("5b4e46"), float((i + j) % 2)), 0.35)
			k.decal([Vector2(-W + i * 2, B + j * 2), Vector2(-W + i * 2 + 1.97, B + j * 2), Vector2(-W + i * 2 + 1.97, B + j * 2 + 1.97), Vector2(-W + i * 2, B + j * 2 + 1.97)], Vector3.ZERO, X, Z, Y)
	k.paint("453a35")
	k.decal([Vector2(-W, B), Vector2(W, B), Vector2(W, 8), Vector2(-W, 8)], Vector3(0, -0.02, 0), X, Z, Y)
	# wall: teal boards, a mustard line and a dark skirting
	for i in 22:
		k.paint(Color("3c7a78").lerp(Color("34706f"), float(i % 2)), 0.1)
		k.box(Vector3(-W + i, 0, B - 0.2), Vector3(-W + i + 0.97, 9, B), 0.02)
	k.paint("22393a", 0.1)
	k.box(Vector3(-W, 0, B - 0.05), Vector3(W, 0.45, B + 0.08), 0.02)
	k.paint(MUST, 0.3)
	k.box(Vector3(-W, 2.02, B - 0.05), Vector3(W, 2.16, B + 0.03), 0.01)
	for s in [-1.0, 1.0]:
		k.paint("2d6361", 0.1)
		k.box(Vector3(s * W - 0.1, 0, B), Vector3(s * W + 0.1, 9, 8), 0.02)
	k.ink = true
	# a shutter door in the middle, with a sign over it
	k.paint("22393a", 0.2)
	k.box(Vector3(-3.3, 0, B - 0.02), Vector3(3.3, 5.0, B + 0.14), 0.04)
	k.ink = false
	for i in 12:
		k.paint(Color("d8c9a4").lerp(Color("c6b58d"), float(i % 2)), 0.3)
		k.box(Vector3(-3.0, i * 0.395, B + 0.05), Vector3(3.0, i * 0.395 + 0.37, B + 0.2), 0.05)
	k.ink = true
	k.paint(RED, 0.4)
	k.box(Vector3(-2.3, 5.25, B), Vector3(2.3, 6.35, B + 0.24), 0.08)
	k.ink = false
	k.paint(CREAM, 0.2, 0.0, 0.25)
	for x in [-1.5, 0.0, 1.5]:
		k.decal(star(0.40), Vector3(x, 5.78, B + 0.25), X, Y, Z)
	k.ink = true
	# left: a board of tools
	k.paint("b98a55", 0.1)
	k.box(Vector3(-9.6, 2.7, B), Vector3(-4.4, 5.9, B + 0.12), 0.04)
	var z := B + 0.22
	k.paint(STEEL, 1.0, 0.8)
	for i in 4:                                        # spanners, in a row of sizes
		var x := -9.0 + i * 0.62
		var l := 1.7 - i * 0.22
		k.tube(Vector3(x, 5.2 - l, z), Vector3(x, 5.2, z), 0.075, 6)
		for e in [5.2, 5.2 - l]:
			k.lathe([Vector2(0.10, -0.06), Vector2(0.22, -0.06), Vector2(0.22, 0.06), Vector2(0.10, 0.06)], 10, Transform3D(Basis(X, PI / 2), Vector3(x, e, z)))
	k.paint("8c5a30", 0.2)                             # a hammer
	k.tube(Vector3(-6.1, 3.3, z), Vector3(-6.1, 4.9, z), 0.08, 6)
	k.paint(STEEL, 1.0, 0.7)
	k.box(Vector3(-6.55, 4.8, z - 0.13), Vector3(-5.65, 5.15, z + 0.13), 0.05)
	k.paint(RED, 0.6)                                  # a saw
	k.box(Vector3(-5.25, 4.6, z - 0.06), Vector3(-4.75, 5.2, z + 0.06), 0.08)
	k.paint(STEEL, 1.0, 0.8)
	k.taper(Vector3(-5.05, 3.2, z - 0.02), Vector3(-4.92, 3.2, z + 0.02), Vector3(-5.2, 3.2, z - 0.02), Vector3(-4.78, 4.62, z + 0.02), 0.01)
	# below it a red chest of drawers with a toolbox on top
	k.paint(RED, 0.5)
	k.box(Vector3(-9.4, 0.12, B + 0.1), Vector3(-5.2, 1.9, B + 1.5), 0.06)
	for i in 3:
		k.paint("a82d1b", 0.5)
		k.box(Vector3(-9.2, 0.3 + i * 0.52, B + 1.45), Vector3(-5.4, 0.74 + i * 0.52, B + 1.56), 0.03)
		k.paint(STEEL, 1.0, 0.8)
		k.box(Vector3(-7.9, 0.50 + i * 0.52, B + 1.55), Vector3(-6.7, 0.58 + i * 0.52, B + 1.64), 0.02)
	k.paint("3a78b5", 0.5)
	k.box(Vector3(-8.9, 1.92, B + 0.35), Vector3(-7.2, 2.5, B + 1.2), 0.06)
	k.paint(STEEL, 1.0, 0.7)
	k.tube(Vector3(-8.5, 2.72, B + 0.78), Vector3(-7.6, 2.72, B + 0.78), 0.05, 6)
	for x in [-8.5, -7.6]:
		k.tube(Vector3(x, 2.48, B + 0.78), Vector3(x, 2.72, B + 0.78), 0.05, 6)
	# right: shelves of paint pots
	for r in 2:
		k.paint("a56e3b", 0.15)
		k.box(Vector3(4.5, 2.7 + r * 1.55, B), Vector3(9.7, 2.86 + r * 1.55, B + 0.85), 0.03)
		for i in 5:
			var at := Transform3D(Basis.IDENTITY, Vector3(5.05 + i * 1.02, 2.86 + r * 1.55, B + 0.45))
			k.paint([RED, Color("3b7fc0"), Color("4f9c4a"), Color("ee8526"), Color("8558ad"), MUST, TEAL.lightened(0.2), CREAM, Color("4b4757"), Color("d987b5")][i + r * 5], 0.7)
			k.lathe([Vector2(0, 0), Vector2(0.34, 0), Vector2(0.34, 0.62), Vector2(0, 0.62)], 14, at)
			k.paint(STEEL, 1.0, 0.7)
			k.lathe([Vector2(0.37, 0.60), Vector2(0.37, 0.70), Vector2(0, 0.72)], 14, at)
	# tyres stacked below them, and one leaning
	for p in [[Vector3(6.0, 0, B + 1.4), 3], [Vector3(8.4, 0, B + 1.6), 2]]:
		for j in p[1]:
			k.paint("332d2e", 0.15)
			k.lathe([Vector2(0.44, 0.05), Vector2(0.80, 0.0), Vector2(1.04, 0.10), Vector2(1.06, 0.42), Vector2(0.80, 0.52), Vector2(0.44, 0.47), Vector2(0.38, 0.2)], 18, Transform3D(Basis.IDENTITY, p[0] + Vector3(0.05 * sin(j * 2.0), j * 0.51, 0.05 * cos(j * 3.0))))
	# lamps on the wall
	for x in [-4.0, 4.0]:
		k.paint("2c2829", 0.5)
		k.tube(Vector3(x, 6.3, B), Vector3(x, 6.3, B + 0.8), 0.06, 6)
		k.lathe([Vector2(0.12, 0.35), Vector2(0.46, 0.0), Vector2(0.42, 0.0), Vector2(0.10, 0.28)], 14, Transform3D(Basis.IDENTITY, Vector3(x, 5.95, B + 0.8)))
		k.paint("fff0bd", 0.5, 0.0, 1.2)
		k.ball(Vector3(x, 6.0, B + 0.8), Vector3(0.24, 0.2, 0.24), 10, 6)
	return k


## The turntable: a low round stage with a striped edge and studs, so you can see it going round
static func _turntable() -> Kit:
	var k := Kit.new()
	k.paint("3a3233", 0.4)
	k.lathe([Vector2(0, 0), Vector2(4.05, 0), Vector2(4.05, 0.10), Vector2(3.9, 0.16)], 48, Transform3D.IDENTITY, 0.9)
	k.paint("c9a56a", 0.35)
	k.lathe([Vector2(3.9, 0.16), Vector2(3.9, 0.26), Vector2(3.78, 0.32), Vector2(0, 0.32)], 48, Transform3D.IDENTITY, 0.9)
	k.ink = false
	for i in 24:
		var a0 := TAU * i / 24
		var pts := []
		for q in 4:
			pts.append(Vector2(cos(a0 + q * TAU / 72), sin(a0 + q * TAU / 72)) * 3.74)
		for q in 4:
			pts.append(Vector2(cos(a0 + (3 - q) * TAU / 72), sin(a0 + (3 - q) * TAU / 72)) * 3.38)
		k.paint(RED if i % 2 else CREAM, 0.3)
		k.decal(pts, Vector3(0, 0.328, 0), X, Z, Y)
	k.paint("b08a50", 0.3)
	for i in 8:
		k.xf = Transform3D(Basis(Y, TAU * i / 8), Vector3.ZERO)
		k.decal([Vector2(1.2, -0.05), Vector2(3.2, -0.05), Vector2(3.2, 0.05), Vector2(1.2, 0.05)], Vector3(0, 0.328, 0), X, Z, Y)
	k.xf = Transform3D.IDENTITY
	return k


# ---------------------------------------------------------------- letters

## The loops a letter is drawn with, y up, 64 to the font's full height
static func _outline(ch: String) -> Array:
	var ts := TextServerManager.get_primary_interface()
	var file := Kit.face("res://fonts/Andika-Bold.woff2")
	var font: RID = file.get_rids()[0]
	var g: Dictionary = ts.font_get_glyph_contours(font, 64, ts.font_get_glyph_index(font, 64, ch.unicode_at(0), 0))
	var out := []
	var at := 0
	for end in g.contours:
		var pts := []                     # with the points the font leaves out put back in, half-way between two curve points
		var m: int = end - at + 1
		for i in m:
			var a: Vector3 = g.points[at + i] * Vector3(1, -1, 1)   # they come with y down
			var b: Vector3 = g.points[at + (i + 1) % m] * Vector3(1, -1, 1)
			pts.append(a)
			if a.z == 0 and b.z == 0:
				pts.append(Vector3((a.x + b.x) / 2, (a.y + b.y) / 2, 1))
		while pts[0].z == 0:
			pts.append(pts.pop_front())
		var loop := PackedVector2Array()
		for i in pts.size():
			var p: Vector3 = pts[i]
			if p.z != 0:
				loop.append(Vector2(p.x, p.y))
				continue
			var p0: Vector3 = pts[i - 1]
			var p1: Vector3 = pts[(i + 1) % pts.size()]
			for t in [0.25, 0.5, 0.75]:
				loop.append(Vector2(p0.x, p0.y).lerp(Vector2(p.x, p.y), t).lerp(Vector2(p.x, p.y).lerp(Vector2(p1.x, p1.y), t), t))
		# a stroke that crosses itself, as in this font's n, is tidied into one plain loop
		for clean in Geometry2D.offset_polygon(loop, 0.02):
			if absf(_area(clean)) > 4.0:
				out.append(clean)
		at = end + 1
	return out


static func _area(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size():
		s += p[i].cross(p[(i + 1) % p.size()]) / 2
	return s


## A letter: a coloured block with a pale face let into it, so it stands out from the dirt and still reads as ink on paper
static func _tile(ch: String, air: bool) -> Kit:
	var k := Kit.new()
	var side := func(a: float, r: float) -> Array:
		var pr := []
		for q in 4:
			pr.append_array(arc((a - r) * (1 if q in [0, 3] else -1), (a - r) * (1 if q < 2 else -1), r, q * 90, q * 90 + 90, 4))
		return pr
	k.paint("b5402a" if air else "2c6a68", 0.25)
	k.extrude(side.call(1.18, 0.30), 0.30, 0.09)
	for s in [-1.0, 1.0]:
		k.paint("f3bd45" if air else "f3e4bf", 0.0)
		k.decal(side.call(0.98, 0.20), Vector3(0, 0, s * 0.306), X, Y, Vector3(0, 0, s))
	# the letter's own outline, cut down the middle of any hole so that each piece is a plain shape
	var pieces := []
	var loops := _outline(ch)
	var box := Rect2(loops[0][0], Vector2.ZERO)
	for l in loops:
		for p in l:
			box = box.expand(p)
	var holes := loops.filter(func(l): return loops.any(func(o): return o != l and Geometry2D.is_point_in_polygon(l[0], o)))
	for l in loops:
		if l in holes:
			continue
		var inside := holes.filter(func(h): return Geometry2D.is_point_in_polygon(h[0], l))
		if inside.is_empty():
			pieces.append(l)
			continue
		var hole := Rect2(inside[0][0], Vector2.ZERO)
		for p in inside[0]:
			hole = hole.expand(p)
		for side_ in 2:
			var half := Rect2(hole.get_center().x - side_ * 999.0, -500, 999, 1000)
			var part := PackedVector2Array([half.position, Vector2(half.end.x, half.position.y), half.end, Vector2(half.position.x, half.end.y)])
			for bit in Geometry2D.intersect_polygons(l, part):
				pieces.append_array(Geometry2D.clip_polygons(bit, inside[0]))
	k.paint(INK, 0.0)
	var big := 0.0300
	for p in pieces:
		k.decal(Array(p).map(func(q): return (q - box.get_center()) * big), Vector3(0, 0, 0.322), X, Y, Z)
	return k


# ---------------------------------------------------------------- the stadium

const HX := 29.6   # the inside of the walls
const HZ := 17.8


static func _stadium() -> Kit:
	var k := Kit.new()
	# walls of painted blocks
	for side in 3:
		var len := HX * 2 if side == 0 else HZ * 2
		var cnt := 20 if side == 0 else 12
		var st := len / cnt
		for i in cnt:
			var x0 := -len / 2 + i * st + 0.02
			match side:
				0: k.xf = Transform3D(Basis.IDENTITY, Vector3(0, 0, -HZ))
				1: k.xf = Transform3D(Basis(Y, PI / 2), Vector3(-HX, 0, 0))
				2: k.xf = Transform3D(Basis(Y, -PI / 2), Vector3(HX, 0, 0))
			k.paint(RED if i % 2 else Color("efe0bb"), 0.3)
			k.taper(Vector3(x0, 0, -0.75), Vector3(x0 + st - 0.04, 0, 0.0), Vector3(x0, 0, -0.60), Vector3(x0 + st - 0.04, 1.25, -0.15), 0.05)
			if i % 4 == 1:
				k.paint(MUST, 0.4, 0.0, 0.1)
				k.decal(star(0.38), Vector3(x0 + st / 2, 0.60, -0.066), X, Vector3(0, 1, -0.12), Z)
	k.xf = Transform3D.IDENTITY
	# the near wall is only a low kerb, so it hides nothing
	for i in 20:
		var st := HX * 2 / 20
		k.paint(RED if i % 2 else Color("efe0bb"), 0.3)
		k.box(Vector3(-HX + i * st + 0.02, 0, HZ), Vector3(-HX + (i + 1) * st - 0.02, 0.45, HZ + 0.7), 0.06)
	# the stands: concrete steps, with a rail and a dark back wall
	for r in 7:
		k.paint(Color("4d7573").lerp(Color("2c4a4c"), r / 6.0), 0.05)
		k.box(Vector3(-52, 0, -HZ - 2.4 - (r + 1) * 1.5), Vector3(52, 1.0 + r * 0.95, -HZ - 0.9 - r * 1.5), 0.05)
		for s in [-1.0, 1.0]:
			var x0: float = HX + 0.9 + r * 1.5
			k.box(Vector3(min(s * x0, s * (x0 + 1.5)), 0, -HZ - 1.0), Vector3(max(s * x0, s * (x0 + 1.5)), 1.0 + r * 0.95, HZ + 6), 0.05)
	k.paint("1d3236", 0.05)
	k.box(Vector3(-52, 0, -HZ - 13.6), Vector3(52, 9.6, -HZ - 12.9), 0.05)
	k.paint(STEEL, 0.7, 0.5)
	k.tube(Vector3(-HX, 1.95, -HZ - 0.95), Vector3(HX, 1.95, -HZ - 0.95), 0.05, 6)
	for i in 21:
		k.tube(Vector3(-HX + i * HX / 10, 1.0, -HZ - 0.95), Vector3(-HX + i * HX / 10, 1.95, -HZ - 0.95), 0.045, 5)
	# banners hung along the back
	for i in 9:
		var x := -44.0 + i * 11.0
		k.paint([RED, MUST, TEAL][i % 3], 0.1)
		k.box(Vector3(x - 1.9, 6.7, -HZ - 12.9), Vector3(x + 1.9, 9.4, -HZ - 12.7), 0.04)
		k.paint(CREAM, 0.1)
		k.decal(star(0.95), Vector3(x, 8.05, -HZ - 12.68), X, Y, Z)
	# light towers
	for x in [-37.0, -12.5, 12.5, 37.0]:
		k.paint("41585b", 0.4, 0.3)
		for s in [-1.0, 1.0]:
			k.tube(Vector3(x + s * 0.7, 0, -HZ - 14.4), Vector3(x + s * 0.5, 17, -HZ - 14.4), 0.16, 6)
		for j in 8:
			k.tube(Vector3(x - 0.65, 2 + j * 1.9, -HZ - 14.4), Vector3(x + 0.6, 3.9 + j * 1.9, -HZ - 14.4), 0.08, 5)
		k.box(Vector3(x - 2.8, 16, -HZ - 14.6), Vector3(x + 2.8, 19.4, -HZ - 14.1), 0.08)
		k.paint("fff4cf", 0.5, 0.0, 1.6)
		for i in 5:
			for j in 3:
				k.lathe([Vector2(0.42, 0), Vector2(0.36, 0.12), Vector2(0, 0.14)], 10, Transform3D(Basis(X, PI / 2), Vector3(x - 2.1 + i * 1.05, 16.7 + j * 1.0, -HZ - 14.1)))
	# tyre stacks in the corners
	for p in [Vector3(-HX + 1.2, 0, -HZ + 1.2), Vector3(HX - 1.2, 0, -HZ + 1.2), Vector3(-HX + 1.1, 0, HZ - 1.1), Vector3(HX - 1.1, 0, HZ - 1.1), Vector3(-HX + 2.7, 0, -HZ + 1.0), Vector3(HX - 2.7, 0, -HZ + 1.0)]:
		for j in 3 if p.z < 0 else 2:
			k.paint("332d2e", 0.15) if j % 2 == 0 else k.paint("e9dcbc", 0.15)
			k.lathe([Vector2(0.28, 0.04), Vector2(0.52, 0.0), Vector2(0.70, 0.07), Vector2(0.72, 0.24), Vector2(0.52, 0.34), Vector2(0.28, 0.30), Vector2(0.24, 0.12)], 14, Transform3D(Basis.IDENTITY, p + Vector3(0.06 * sin(j * 2.0), j * 0.34, 0.05 * cos(j * 3.0))))
	return k


## Behind the back wall, where only a squarer screen sees: a field, with trees along it
static func _beyond() -> Kit:
	var k := Kit.new()
	k.ink = false
	k.paint("386a6b", 0.05)
	k.box(Vector3(-130, -1.0, -125), Vector3(130, -0.2, -HZ - 15.5), 0.05)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for row in 3:
		for i in 26:
			var big := rng.randf_range(2.6, 4.2)
			var at := Vector3(-78.0 + i * 6.2 + rng.randf_range(-1.6, 1.6), 0, -HZ - 22.0 - row * 9.0 + rng.randf_range(-2.0, 2.0))
			k.paint(Color("2f5f52").lerp(Color("5b8d5c"), rng.randf()), 0.05)
			k.ball(at + Vector3(0, big * 0.9, 0), Vector3(big, big * 1.15, big), 9, 6)
	return k


## The evening sky in flat bands with wobbly edges and a few long clouds, like the Funny Monkey card, and hills in front.
## It's a painted dome: a real sky shader costs the TV a second to get ready, and more every frame.
static func _sky() -> Kit:
	var k := Kit.new()
	k.ink = false
	var top := Color(0.13, 0.36, 0.42)
	var mid := Color(0.36, 0.62, 0.62)
	var low := Color(0.98, 0.80, 0.52)
	var shade := func(i: int) -> Color:
		var b := minf(i / 7.0, 1.0)
		return low.lerp(mid, b / 0.45) if b < 0.45 else mid.lerp(top, (b - 0.45) / 0.55)
	var on := func(a: float, h: float, r: float) -> Vector3: return Vector3(sin(a) * sqrt(1.0 - h * h), h, -cos(a) * sqrt(1.0 - h * h)) * r
	var wob := func(a: float) -> float: return 0.012 * sin(a * 5.0) + 0.008 * sin(a * 11.0 + 1.0)
	for i in range(-1, 8):
		k.paint(Color(0.45, 0.27, 0.14) if i < 0 else shade.call(i))
		for j in 72:
			var a0 := TAU * j / 72
			var a1 := TAU * (j + 1) / 72
			var at := func(a: float, n: int) -> float: return -0.3 if n < 0 else (1.0 if n > 7 else n * 0.0775 - (wob.call(a) if n else 0.0))
			var P := [on.call(a0, at.call(a0, i), 210), on.call(a1, at.call(a1, i), 210), on.call(a1, at.call(a1, i + 1), 210), on.call(a0, at.call(a0, i + 1), 210)]
			k._q(k._p(P[0], -P[0]), k._p(P[1], -P[1]), k._p(P[2], -P[2]), k._p(P[3], -P[3]))
	for c in [[-0.55, 0.30, 0.20, 0.016], [-0.45, 0.325, 0.11, 0.018], [0.30, 0.235, 0.17, 0.013], [0.62, 0.37, 0.22, 0.017], [0.70, 0.395, 0.12, 0.018], [-1.2, 0.25, 0.24, 0.015], [1.3, 0.28, 0.24, 0.015]]:
		k.paint(shade.call(int(c[1] / 0.0775)).lerp(low.lerp(Color.WHITE, 0.35), 0.75))
		var hub: int = k._p(on.call(c[0], c[1], 206), Vector3.BACK)
		var rim := []
		for t in 48:
			var q := Vector2(cos(TAU * t / 48), sin(TAU * t / 48))
			var p: Vector3 = on.call(c[0] + q.x * c[2], c[1] + (q.y - 0.25 * sin(q.x * 5.0 + c[0] * 9.0)) * c[3], 206)
			rim.append(k._p(p, Vector3.BACK))
		for t in 48:
			k._t(hub, rim[t], rim[(t + 1) % 48])
	for layer in [[120.0, 21.0, "508b8c", 1.0], [100.0, 14.0, "386a6b", 2.3]]:
		k.paint(layer[2])
		var pts := []
		var up := []
		for i in 41:
			var x := -190.0 + i * 9.5
			up.append(Vector2(x, layer[1] * (0.62 + 0.25 * sin(i * 0.42 * layer[3]) + 0.13 * sin(i * 1.13 + layer[3]))))
		pts.append(Vector2(190, -5))
		pts.append(Vector2(-190, -5))
		pts.append_array(up)
		k.decal(pts, Vector3(0, 0, -layer[0]), X, Y, Z)
	return k


## One animal in the crowd. Metal 1 marks the shirt, which each instance colours for itself. UV.x = 1 at the hands.
static func _fan(kind: int) -> Mesh:
	var k := Kit.new()
	var fur: String = ["8b5a36", "d6c8ae", "cf6a32", "7f9a56", "d99a8c"][kind]
	k.paint("ffffff", 0.0, 1.0)
	k.lathe([Vector2(0.42, 0), Vector2(0.44, 0.45), Vector2(0.20, 0.82)], 6, Transform3D.IDENTITY, -1.0)
	k.paint(fur, 0.0)
	k.ball(Vector3(0, 1.12, 0), Vector3(0.45, 0.41, 0.40), 8, 5)
	for s in [-1.0, 1.0]:
		match kind:
			0: k.ball(Vector3(s * 0.34, 1.46, 0), Vector3(0.16, 0.16, 0.09), 5, 3)
			1: k.ball(Vector3(s * 0.17, 1.78, 0), Vector3(0.11, 0.40, 0.08), 5, 4)
			2: k.lathe([Vector2(0.17, 0), Vector2(0, 0.36)], 4, Transform3D(Basis(Z, -s * 0.35), Vector3(s * 0.27, 1.36, 0)))
			3: k.ball(Vector3(s * 0.22, 1.46, 0.1), Vector3(0.17, 0.17, 0.16), 5, 3)
			4: k.lathe([Vector2(0.15, 0), Vector2(0, 0.24)], 4, Transform3D(Basis(Z, -s * 0.7), Vector3(s * 0.33, 1.36, 0)))
	k.paint(["d9b089", "f1e8d6", "f7e6c8", "dcd8a0", "c4786b"][kind], 0.0)
	k.ball(Vector3(0, 1.0, 0.30), Vector3(0.24, 0.17, 0.16), 6, 4)
	# eyes and mouth are flat discs, just proud of the face
	var ey := 1.48 if kind == 3 else 1.22
	var ez := 0.27 if kind == 3 else 0.40
	for s in [-1.0, 1.0]:
		k.paint("fffaf0", 0.0)
		k.decal(arc(0, 0, 0.105, 0, 315, 7), Vector3(s * 0.17, ey, ez), X, Y * 1.2, Z)
		k.paint("1d1412", 0.0)
		k.decal(arc(0, 0, 0.055, 0, 300, 5), Vector3(s * 0.155, ey, ez + 0.02), X, Y * 1.2, Z)
	k.paint("5e1d17", 0.0)
	k.decal(arc(0, 0, 0.11, 180, 360, 4), Vector3(0, 0.98, 0.47), X, Y, Z)
	for s in [-1.0, 1.0]:
		var i0: int = k.v.size()
		k.paint("ffffff", 0.0, 1.0)
		k.lathe([Vector2(0.11, 0), Vector2(0.09, 0.72)], 4, Kit.along(Vector3(s * 0.34, 0.62, 0.04), Vector3(s * 0.62, 1.30, 0.12)))
		k.paint(fur, 0.0)
		k.ball(Vector3(s * 0.64, 1.38, 0.12), Vector3(0.13, 0.13, 0.12), 4, 3)
		for i in range(i0, k.v.size()):
			k.uv[i] = Vector2(clampf((k.v[i].y - 0.62) / 0.7, 0.0, 1.0), 0)
	return k.mesh()


## more: with the near ends of the side stands full too, which a TV's picture doesn't reach
static func crowd(more := false) -> Array:
	var kinds: Array = Store.thing("crowd", _crowd)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/crowd.gdshader")
	var out := []
	for k in kinds:
		var o := MultiMeshInstance3D.new()
		o.multimesh = MultiMesh.new()
		o.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		o.multimesh.use_custom_data = true
		o.multimesh.use_colors = true
		o.multimesh.mesh = k[0]
		var who: PackedFloat32Array = k[1]
		if more:
			who = who + k[2]
		o.multimesh.instance_count = who.size() / 20
		o.multimesh.buffer = who
		o.material_override = mat
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.append(o)
	return out


static func _crowd() -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var seats := [[], [], [], [], []]
	for r in 7:
		var y := 1.0 + r * 0.95
		var z := -HZ - 1.75 - r * 1.5
		var x := -44.0 + rng.randf()
		while x < 44.0:
			if rng.randf() > 0.13:
				seats[rng.randi() % 5].append(Transform3D(Basis(Y, rng.randf_range(-0.25, 0.25) - x * 0.006).scaled(Vector3.ONE * rng.randf_range(0.92, 1.12)), Vector3(x, y, z + rng.randf_range(-0.12, 0.12))))
			x += rng.randf_range(1.45, 1.85)
	for r in 3:
		for s in [-1.0, 1.0]:
			var z := -HZ + 0.5
			while z < 6.0:
				if rng.randf() > 0.2:
					seats[rng.randi() % 5].append(Transform3D(Basis(Y, -s * PI / 2 + rng.randf_range(-0.2, 0.2) + s * 0.5), Vector3(s * (HX + 1.65 + r * 1.5), 1.0 + r * 0.95, z)))
				z += rng.randf_range(1.5, 1.95)
	var shirts := [RED, TEAL.lightened(0.15), MUST, Color("8a5a86"), Color("4f79a8"), Color("6f9a4e"), CREAM]
	for i in 5:
		# twenty numbers a seat, as MultiMesh wants them: the place, a colour, and the shirt with the rhythm
		var b := PackedFloat32Array()
		for t: Transform3D in seats[i]:
			var c: Color = shirts[rng.randi() % shirts.size()]
			for r in 3:
				b.append_array([t.basis.x[r], t.basis.y[r], t.basis.z[r], t.origin[r]])
			b.append_array([1, 1, 1, 1, c.r, c.g, c.b, rng.randf()])
		out.append([_fan(i), b])
	for i in 5:
		out[i].append(PackedFloat32Array())
	for r in 7:
		for s in [-1.0, 1.0]:
			var z := 6.6 if r < 3 else -HZ + 0.5
			while z < HZ + 5.0:
				if rng.randf() > 0.2:
					var t := Transform3D(Basis(Y, -s * PI / 2 + rng.randf_range(-0.2, 0.2) + s * 0.5), Vector3(s * (HX + 1.65 + r * 1.5), 1.0 + r * 0.95, z))
					var c: Color = shirts[rng.randi() % shirts.size()]
					var b: PackedFloat32Array = out[rng.randi() % 5][2]
					for j in 3:
						b.append_array([t.basis.x[j], t.basis.y[j], t.basis.z[j], t.origin[j]])
					b.append_array([1, 1, 1, 1, c.r, c.g, c.b, rng.randf()])
				z += rng.randf_range(1.5, 1.95)
	return out
