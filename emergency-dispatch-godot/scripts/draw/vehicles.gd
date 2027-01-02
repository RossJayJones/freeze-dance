extends RefCounted
## The shapes of the vehicles. Lengths are metres; x is forward, y is up, z is to the right, and the ground is at 0.
## Each is one mesh, its wheels and lamps too: shaders/solid.gdshader turns the ones and lights the others.

const Kit := preload("res://scripts/draw/kit.gd")
const Plan := preload("res://scripts/plan.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const RED := Color("b3201c")
const CREAM := Color("efe4cc")
const GOLD := Color("eda423")
const STEEL := Color("bfc4c8")
const DARK := Color("28252a")
const GLASS := Color("15242c")
const LAMP := Color("fff0c8")
const LEFT := 1                          # parts that solid.gdshader knows
const RIGHT := 2
const BRAKE := 3

static func make(kind: String) -> Kit:
	match kind:
		"fire": return fire()
		"fire_bare": return fire(false)      # without its ladder, which is up against a tree
		"ambulance": return ambulance()
		"police": return police()
		"car_yellow": return hatch(Color("d99a1e"))
		"car_green": return saloon(Color("2f6b57"))
		"car_blue": return saloon(Color("34587f"))
		"car_wine": return hatch(Color("7d2f3b"))
		"car_cream": return hatch(Color("cfc4ae"))
		"van_purple": return van(Color("5d4a7d"))
		"bus_orange": return bus(Color("c8622a"))
	return null


## Its shadow is cast by a few plain blocks a little inside it. [low corner, high corner]
const BLOCKS := {
	fire = [[Vector3(-4.15, 0.55, -1.18), Vector3(1.0, 2.66, 1.18)], [Vector3(1.0, 0.55, -1.16), Vector3(4.1, 1.7, 1.16)], [Vector3(1.15, 1.7, -1.05), Vector3(3.7, 2.78, 1.05)], [Vector3(-4.5, 3.10, -0.92), Vector3(0.4, 3.16, -0.2)], [Vector3(2.8, 2.78, -1.0), Vector3(3.1, 3.2, 1.0)]],
	ambulance = [[Vector3(-3.05, 0.48, -1.06), Vector3(0.7, 2.66, 1.06)], [Vector3(0.7, 0.48, -0.98), Vector3(3.0, 1.1, 0.98)], [Vector3(0.7, 1.1, -0.88), Vector3(1.7, 2.1, 0.88)]],
	police = [[Vector3(-2.3, 0.36, -0.86), Vector3(2.35, 0.88, 0.86)], [Vector3(-1.1, 0.88, -0.66), Vector3(0.5, 1.46, 0.66)]],
	car_green = [[Vector3(-2.3, 0.36, -0.86), Vector3(2.3, 0.88, 0.86)], [Vector3(-1.1, 0.88, -0.66), Vector3(0.5, 1.46, 0.66)]],
	car_yellow = [[Vector3(-1.95, 0.36, -0.84), Vector3(2.05, 0.9, 0.84)], [Vector3(-1.6, 0.9, -0.64), Vector3(0.4, 1.52, 0.64)]],
	van_purple = [[Vector3(-2.42, 0.38, -0.92), Vector3(2.35, 0.95, 0.92)], [Vector3(-2.36, 0.95, -0.78), Vector3(1.1, 2.06, 0.78)]],
	bus_orange = [[Vector3(-4.6, 0.44, -1.16), Vector3(4.55, 2.5, 1.16)], [Vector3(-4.5, 2.5, -1.05), Vector3(4.3, 2.84, 1.05)]]}
const AXLES := {fire = [2.55, -2.15], ambulance = [2.10, -1.90], police = [1.52, -1.42], car_green = [1.52, -1.42], car_yellow = [1.34, -1.26], van_purple = [1.62, -1.62], bus_orange = [2.75, -2.55]}


static func shade(kind: String) -> Kit:
	var k := Kit.new()
	k.ink = false
	for b in BLOCKS[kind]:
		k.crate(b[0], b[1], "xXyYzZ")
	var r := Plan.hub(kind) * 0.92
	var w: float = BLOCKS[kind][0][1].z
	for x in AXLES[kind]:
		k.crate(Vector3(x - r * 0.8, 0.03, -w), Vector3(x + r * 0.8, r * 1.4, w), "xXyYzZ")
	return k


## The ladder's two lengths by themselves, for when it goes up: each lies along x from where it turns
static func ladder(top: bool) -> Kit:
	var k := Kit.new()
	var long := 4.35 if top else 5.12
	var w := 0.31 if top else 0.40
	k.paint(Color("b9a36a") if top else Color("d3d6d8"), 0.9, 0.5)
	for s in [-1.0, 1.0]:
		k.box(Vector3(0, 0, s * w - 0.035), Vector3(long, 0.11, s * w + 0.035), 0.012)
	k.ink = false
	for i in int(long / 0.36):
		k.crate(Vector3(0.175 + i * 0.36, 0.03, -w), Vector3(0.225 + i * 0.36, 0.08, w), "xXyY")
	return k


## The skin of a banana, for the wrong vehicle to slip on
static func banana() -> Kit:
	var k := Kit.new()
	for i in 4:
		var d := Vector3(cos(i * TAU / 4 + 0.4), 0, sin(i * TAU / 4 + 0.4))
		k.paint("f7c928", 0.5)
		k.pipe([Vector3(0, 0.46, 0), d * 0.22 + Vector3(0, 0.40, 0), d * 0.52 + Vector3(0, 0.15, 0), d * 0.86 + Vector3(0, 0.07, 0)], 0.085, 6)
	k.paint("6b4a1c", 0.3)
	k.tube(Vector3(0, 0.40, 0), Vector3(0.07, 0.72, 0), 0.075, 6, 0.05)
	return k


static func arc(cx: float, cy: float, r: float, a0: float, a1: float, n: int) -> Array:
	var o := []
	for i in n + 1:
		var a := deg_to_rad(lerpf(a0, a1, float(i) / n))
		o.append(Vector2(cx + cos(a) * r, cy + sin(a) * r))
	return o


## An arch cut out of the bottom edge of a side view
static func arch(cx: float, cy: float, r: float, sill: float) -> Array:
	return [Vector2(cx - r, sill)] + arc(cx, cy, r, 162, 18, 7) + [Vector2(cx + r, sill)]


## A wheel at x, its outside at z. heavy: a truck's, with a deep hub and lugs on its tread
static func wheel(k: Kit, x: float, z: float, r: float, w: float, rim: Color, heavy := false, seg := 14):
	var s := signf(z)
	k.axle = 100.0 + x
	var ink := k.ink
	var at := Transform3D(Basis(X, s * PI / 2), Vector3(x, r, z - s * w / 2))      # the lathe's axis points outwards
	var h := w / 2
	k.paint("232126", 0.14)
	k.ink = ink
	k.lathe([Vector2(r * 0.60, -h), Vector2(r * 0.88, -h), Vector2(r, -h * 0.62), Vector2(r, h * 0.62), Vector2(r * 0.93, h), Vector2(r * 0.66, h * 1.04), Vector2(r * 0.60, h * 0.80)], 18 if heavy else seg, at, 0.6)
	k.ink = false
	if heavy:
		k.paint("37343a", 0.1)
		for i in 15:
			k.xf = Transform3D(Basis(Z, TAU * i / 15.0), Vector3(x, r, z - s * h))
			k.crate(Vector3(-0.045, r - 0.02, -h * 0.9), Vector3(0.045, r + 0.022, h * 0.9), "xXYzZ")
		k.xf = Transform3D.IDENTITY
	k.paint(rim, 0.9, 0.35)
	k.lathe([Vector2(r * 0.64, h * 0.98), Vector2(r * 0.60, h * 0.98), Vector2(r * 0.52, h * 0.55), Vector2(r * 0.30, h * 0.42), Vector2(r * 0.24, h * (1.05 if heavy else 0.6)), Vector2(0, h * (1.12 if heavy else 0.66))], seg, at, 0.5)
	k.paint(DARK, 0.3)
	for i in 8 if heavy else 5:           # holes between the spokes
		var a := TAU * i / (8.0 if heavy else 5.0)
		var b := TAU * 0.35 / (8.0 if heavy else 5.0)
		var q := []
		for c in [[0.54, a - b], [0.54, a + b], [0.36, a + b * 0.8], [0.36, a - b * 0.8]]:
			q.append(at * Vector3(cos(c[1]) * r * c[0], h * 0.72 if c[0] > 0.5 else h * 0.54, sin(c[1]) * r * c[0]))
		k.panel(q[0], q[1], q[2], q[3], Vector3(0, 0, s))
	k.axle = 0.0
	k.ink = ink


## Dark inside the arches, so that there's depth behind the wheels
static func well(k: Kit, x: float, r: float, w: float):
	var ink := k.ink
	k.ink = false
	k.paint("151317", 0.0)
	k.crate(Vector3(x - r * 1.15, r * 0.75, -w), Vector3(x + r * 1.15, r * 2.1, w), "xXYzZ")
	k.ink = ink


static func post(a: Vector3, b: Vector3, w: float, deep := 0.7) -> Array:
	var P := []
	for i in 8:
		var e := b if i & 2 else a
		P.append(e + Vector3(w if i & 1 else -w, 0, w * deep if i & 4 else -w * deep))
	return P


## A flat shape on the side of a vehicle
static func side(k: Kit, pts: Array, z: float, s: float):
	k.decal(pts, Vector3(0, 0, s * z), X, Y, Vector3(0, 0, s))


static func rect(x0: float, y0: float, x1: float, y1: float) -> Array:
	return [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]


## A rolling shutter in a frame, as on a fire engine's lockers: from x0 to x1 on the side
static func shutter(k: Kit, x0: float, y0: float, x1: float, y1: float, z: float, s: float):
	k.ink = false
	k.paint("7e1512", 0.5)
	side(k, rect(x0 - 0.05, y0 - 0.05, x1 + 0.05, y1 + 0.05), z + 0.004, s)
	var n := int((y1 - y0) / 0.105)
	for i in n:
		k.paint(Color("aeb4b9") if i % 2 else Color("8d949b"), 0.7, 0.35)
		var h := (y1 - y0) / n
		side(k, rect(x0, y0 + i * h, x1, y0 + (i + 1) * h), z + 0.010, s)
	k.paint("2c2a2e", 0.5)
	k.crate(Vector3(x0 + 0.05, y0 + 0.05, minf(s * z, s * (z + 0.05))), Vector3(x1 - 0.05, y0 + 0.11, maxf(s * z, s * (z + 0.05))), "xXyYzZ")
	k.ink = true


static func beacon(k: Kit, a: Vector3, b: Vector3, colour, part: int):
	k.paint(colour, 0.9)
	k.slot = part
	k.box(a, b, 0.035)
	k.slot = 0


static func _heads(k: Kit, x: float, y: float, z: float, r: float):
	for s in [-1.0, 1.0]:
		var at := Transform3D(Basis(Z, -PI / 2), Vector3(x, y, s * z))
		k.paint(STEEL, 1.0, 0.7)
		k.lathe([Vector2(0, -0.04), Vector2(r, -0.04), Vector2(r, 0.05), Vector2(r * 0.8, 0.05)], 12, at)
		k.paint(LAMP, 0.9, 0.0, 0.9)
		k.lathe([Vector2(r * 0.8, 0.03), Vector2(r * 0.4, 0.07), Vector2(0, 0.08)], 12, at)


static func fire(with_ladder := true) -> Kit:
	var k := Kit.new()
	var W := 1.25
	# the frame, the wells and the axles
	k.paint("302d33", 0.3, 0.2)
	k.box(Vector3(-4.1, 0.50, -0.55), Vector3(4.0, 0.80, 0.55), 0.03)
	well(k, 2.55, 0.62, 1.16)
	well(k, -2.15, 0.62, 1.16)
	# the cab: one side view with a real arch, then glass all round under a red roof
	var cab := [Vector2(1.12, 0.55)]
	cab.append_array([Vector2(1.84, 0.55)])
	cab.append_array(arc(2.55, 0.56, 0.72, 176, 4, 9))
	cab.append_array([Vector2(3.26, 0.55), Vector2(4.10, 0.55), Vector2(4.20, 0.68), Vector2(4.20, 1.50), Vector2(4.13, 1.72), Vector2(1.12, 1.72)])
	k.paint(RED, 0.85)
	k.extrude(cab, W, 0.06)
	k.paint(GLASS, 1.0)
	k.taper(Vector3(1.18, 1.68, -1.19), Vector3(4.08, 1.68, 1.19), Vector3(1.18, 1.68, -1.13), Vector3(3.80, 2.68, 1.13), 0.03)
	k.paint(RED, 0.85)
	k.taper(Vector3(1.10, 2.60, -1.20), Vector3(3.92, 2.60, 1.20), Vector3(1.10, 2.60, -1.10), Vector3(3.66, 2.86, 1.10), 0.07)
	k.box(Vector3(1.10, 1.66, -W + 0.02), Vector3(1.36, 2.70, W - 0.02), 0.04)
	for s in [-1.0, 1.0]:
		k.hexa(post(Vector3(4.06, 1.68, s * 1.17), Vector3(3.80, 2.66, s * 1.11), 0.065), 0.015)
		k.hexa(post(Vector3(2.52, 1.68, s * 1.19), Vector3(2.52, 2.66, s * 1.13), 0.09), 0.015)
		k.ink = false
		# door lines, handles and steps
		k.paint("7e1512", 0.4)
		for x in [1.42, 2.50, 3.62]:
			side(k, rect(x, 1.30 if x > 2 and x < 3 else 0.62, x + 0.028, 1.70), W + 0.004, s)
		k.paint(STEEL, 1.0, 0.7)
		for x in [1.55, 2.66]:
			k.crate(Vector3(x, 1.44, minf(s * W, s * (W + 0.05))), Vector3(x + 0.24, 1.50, maxf(s * W, s * (W + 0.05))), "xXyYzZ")
		# a glint across the side windows
		k.paint("4d6f7a", 0.8)
		for x in [1.62, 2.86]:
			k.panel(Vector3(x, 1.78, s * 1.194), Vector3(x + 0.18, 1.78, s * 1.194), Vector3(x + 0.62, 2.56, s * 1.148), Vector3(x + 0.44, 2.56, s * 1.148), Vector3(0, 0, s))
		k.ink = true
		# the mirrors stand out on arms
		k.paint(DARK, 0.5)
		k.tube(Vector3(3.92, 2.46, s * 1.16), Vector3(4.28, 2.42, s * 1.46), 0.025, 5)
		k.box(Vector3(4.22, 1.98, s * 1.48 - 0.10), Vector3(4.33, 2.48, s * 1.48 + 0.10), 0.03)
	k.ink = false
	k.paint("5b7f8a", 0.8)                   # and across the windscreen
	var wn := Vector3(1.0, 0.28, 0).normalized()
	for g in [[-0.62, 0.30], [-0.20, 0.10]]:
		var f := func(z: float, h: float) -> Vector3: return Vector3(4.095 - h * 0.28, 1.70 + h, z)
		k.panel(f.call(g[0], 0.06), f.call(g[0] + g[1], 0.06), f.call(g[0] + g[1] + 0.34, 0.86), f.call(g[0] + 0.34, 0.86), wn)
	k.ink = true
	# the face: a deep grille, big lamps, a broad bumper with a winch
	k.paint("1a181b", 0.5)
	k.box(Vector3(4.14, 0.94, -0.64), Vector3(4.235, 1.50, 0.64), 0.03)
	k.paint(STEEL, 1.0, 0.7)
	k.ink = false
	for i in 4:
		k.box(Vector3(4.20, 1.00 + i * 0.125, -0.60), Vector3(4.265, 1.05 + i * 0.125, 0.60), 0.012)
	k.ink = true
	k.paint(CREAM, 0.7)
	k.box(Vector3(4.10, 0.50, -1.28), Vector3(4.46, 0.80, 1.28), 0.07)
	k.paint(DARK, 0.4)
	k.box(Vector3(4.40, 0.58, -0.34), Vector3(4.50, 0.74, 0.34), 0.02)
	_heads(k, 4.20, 1.14, 0.90, 0.17)
	k.paint("ff8c1e", 0.8, 0.0, 0.35)
	for s in [-1.0, 1.0]:
		k.box(Vector3(4.16, 1.38, s * 0.92 - 0.13), Vector3(4.23, 1.48, s * 0.92 + 0.13), 0.02)
	# the body, with its arch
	var body := [Vector2(-4.20, 0.60), Vector2(-2.86, 0.55)]
	body.append_array(arc(-2.15, 0.56, 0.72, 176, 4, 9))
	body.append_array([Vector2(-1.44, 0.55), Vector2(1.02, 0.55), Vector2(1.02, 2.70), Vector2(-4.20, 2.70)])
	k.paint(RED, 0.85)
	k.extrude(body, W, 0.05)
	for s in [-1.0, 1.0]:
		shutter(k, -4.06, 1.42, -3.04, 2.50, W, s)
		shutter(k, -2.84, 1.42, -1.46, 2.50, W, s)
		shutter(k, -1.26, 0.70, -0.24, 2.50, W, s)
		shutter(k, -0.06, 0.70, 0.90, 2.50, W, s)
		# mudguards, and the cream and gold line from end to end
		k.paint("232126", 0.3)
		for x in [2.55, -2.15]:
			var lip := arc(x, 0.56, 0.70, 174, 6, 9)
			lip.append_array(arc(x, 0.56, 0.79, 6, 174, 9))
			var keep := k.xf
			k.xf = k.xf.translated(Vector3(0, 0, s * (W + 0.0)))
			k.ink = false
			k.extrude(lip, 0.07, 0.015)
			k.ink = true
			k.xf = keep
		k.ink = false
		k.paint(CREAM, 0.6, 0.0, 0.05)
		side(k, rect(3.30, 1.06, 4.16, 1.28), W + 0.007, s)
		side(k, rect(1.14, 1.06, 1.90, 1.28), W + 0.007, s)
		side(k, rect(-4.16, 1.18, -2.92, 1.34), W + 0.007, s)
		k.paint(GOLD, 0.6, 0.0, 0.08)
		side(k, rect(3.34, 0.98, 4.16, 1.03), W + 0.007, s)
		side(k, rect(1.14, 0.98, 1.83, 1.03), W + 0.007, s)
		side(k, rect(-4.16, 1.10, -2.90, 1.15), W + 0.007, s)
		# lights along the top edge, off
		k.paint("e9d9b0", 0.9, 0.0, 0.25)
		for x in [-3.5, -0.75, 0.42]:
			k.crate(Vector3(x - 0.14, 2.57, minf(s * W, s * (W + 0.04))), Vector3(x + 0.14, 2.65, maxf(s * W, s * (W + 0.04))), "xXyYzZ")
		k.ink = true
	# the back: a shutter, hazard stripes, lamps, a step
	k.ink = false
	for i in 11:
		k.paint(Color("aeb4b9") if i % 2 else Color("8d949b"), 0.7, 0.35)
		k.panel(Vector3(-4.212, 1.50 + i * 0.095, -0.66), Vector3(-4.212, 1.50 + i * 0.095, 0.66), Vector3(-4.212, 1.595 + i * 0.095, 0.66), Vector3(-4.212, 1.595 + i * 0.095, -0.66), -X)
	for i in 10:                             # gold and red, pointing up to the middle
		for s in [-1.0, 1.0]:
			if i < 5:
				var z0: float = 0.02 + i * 0.25
				k.paint(GOLD, 0.5, 0.0, 0.10)
				var pts := []
				for p in Geometry2D.intersect_polygons(PackedVector2Array([Vector2(z0, 0.90), Vector2(z0 + 0.125, 0.90), Vector2(z0 - 0.375, 1.40), Vector2(z0 - 0.50, 1.40)]), PackedVector2Array(rect(0.0, 0.90, 1.18, 1.40))):
					pts = Array(p)
				if pts.size() > 2:
					k.decal(pts, Vector3(-4.212, 0, 0), Vector3(0, 0, s), Y, -X)
				pts = []
				for p in Geometry2D.intersect_polygons(PackedVector2Array([Vector2(z0 + 0.75, 0.90), Vector2(z0 + 0.875, 0.90), Vector2(z0 + 0.375, 1.40), Vector2(z0 + 0.25, 1.40)]), PackedVector2Array(rect(0.76, 0.90, 1.18, 1.40))):
					pts = Array(p)
				if pts.size() > 2 and i >= 3:
					k.decal(pts, Vector3(-4.212, 0, 0), Vector3(0, 0, s), Y, -X)
	k.ink = true
	k.paint(STEEL, 0.8, 0.5)
	k.box(Vector3(-4.48, 0.52, -1.22), Vector3(-4.15, 0.66, 1.22), 0.03)
	for s in [-1.0, 1.0]:
		k.paint("d8241c", 0.9)
		k.slot = BRAKE
		k.box(Vector3(-4.27, 1.52, s * 1.02 - 0.12), Vector3(-4.19, 1.80, s * 1.02 + 0.12), 0.02)
		k.slot = 0
		k.paint("f26a0c", 0.9, 0.0, 0.2)
		k.box(Vector3(-4.27, 1.86, s * 1.02 - 0.12), Vector3(-4.19, 2.02, s * 1.02 + 0.12), 0.02)
		k.paint(STEEL, 1.0, 0.7)
		k.tube(Vector3(-4.30, 1.50, s * 0.80), Vector3(-4.30, 2.45, s * 0.80), 0.025, 6)
	# the roof: a dark deck in a rim, chests, rolled hoses, a monitor and the ladder
	k.ink = false
	k.paint("3b383d", 0.15)
	k.panel(Vector3(-4.05, 2.708, -1.08), Vector3(0.90, 2.708, -1.08), Vector3(0.90, 2.708, 1.08), Vector3(-4.05, 2.708, 1.08), Y)
	k.ink = true
	k.paint(RED, 0.8)
	for s in [-1.0, 1.0]:
		k.box(Vector3(-4.20, 2.66, s * 1.17 - 0.08), Vector3(1.02, 2.84, s * 1.17 + 0.08), 0.03)
	k.box(Vector3(-4.20, 2.66, -1.2), Vector3(-4.06, 2.84, 1.2), 0.03)
	k.paint(STEEL, 0.8, 0.45)
	k.box(Vector3(-3.6, 2.70, 0.52), Vector3(-0.9, 2.98, 1.02), 0.03)
	k.paint("8d949b", 0.8, 0.4)
	k.ink = false
	for x in [-3.0, -2.25, -1.5]:
		k.crate(Vector3(x - 0.02, 2.72, 0.50), Vector3(x + 0.02, 2.99, 1.04), "xXyYzZ")
	k.ink = true
	for h in [[Vector3(-0.35, 2.71, 0.72), "d9b04a"], [Vector3(0.35, 2.71, 0.72), "c44a30"]]:       # hoses, rolled flat
		k.paint(h[1], 0.15)
		k.lathe([Vector2(0.10, 0.0), Vector2(0.31, 0.0), Vector2(0.32, 0.05), Vector2(0.32, 0.17), Vector2(0.28, 0.20), Vector2(0.22, 0.17), Vector2(0.19, 0.20), Vector2(0.13, 0.17), Vector2(0.10, 0.20)], 14, Transform3D(Basis.IDENTITY, h[0]), 0.2)
	# the monitor: a turret on the front of the deck, where the water comes from
	k.paint(STEEL, 1.0, 0.6)
	k.lathe([Vector2(0.24, 0), Vector2(0.24, 0.08), Vector2(0.13, 0.12), Vector2(0.13, 0.52), Vector2(0.0, 0.52)], 12, Transform3D(Basis.IDENTITY, Vector3(0.55, 2.71, 0)))
	k.paint(GOLD, 0.8, 0.1)
	k.tube(Vector3(0.25, 3.16, 0), Vector3(0.74, 3.46, 0), 0.115, 10, 0.095)
	k.paint(DARK, 0.6)
	k.tube(Vector3(0.74, 3.46, 0), Vector3(0.95, 3.59, 0), 0.085, 10, 0.125)
	# a ladder in two lengths, lying on two stands along the left of the deck
	k.paint("3b383d", 0.4)
	for x in [-3.6, -0.7]:
		k.box(Vector3(x - 0.05, 2.70, -0.98), Vector3(x + 0.05, 3.08, -0.14), 0.02)
	for lay in ([[3.10, 0.0, -4.62, 0.50, 0.40], [3.24, 0.04, -4.20, 0.15, 0.31]] if with_ladder else []):
		k.paint(Color("d3d6d8") if lay[1] == 0.0 else Color("b9a36a"), 0.9, 0.5)
		for s in [-1.0, 1.0]:
			k.box(Vector3(lay[2], lay[0], -0.56 + s * lay[4] - 0.035), Vector3(lay[3], lay[0] + 0.11, -0.56 + s * lay[4] + 0.035), 0.012)
		k.ink = false
		var n := int((lay[3] - lay[2]) / 0.36)
		for i in n:
			var x: float = lay[2] + 0.2 + i * 0.36
			k.crate(Vector3(x - 0.025, lay[0] + 0.03, -0.56 - lay[4]), Vector3(x + 0.025, lay[0] + 0.08, -0.56 + lay[4]), "xXyY")
		k.ink = true
	# the light bar on the cab, and two more lamps at the back
	k.paint("201e22", 0.6)
	k.box(Vector3(2.76, 2.84, -1.06), Vector3(3.14, 2.98, 1.06), 0.03)
	beacon(k, Vector3(2.76, 2.97, -1.04), Vector3(3.14, 3.26, -0.36), "f0200f", LEFT)
	beacon(k, Vector3(2.76, 2.97, 0.36), Vector3(3.14, 3.26, 1.04), "ff4a00", RIGHT)
	k.paint(STEEL, 1.0, 0.6)
	k.box(Vector3(2.80, 2.97, -0.32), Vector3(3.10, 3.18, 0.32), 0.03)
	for s in [-1.0, 1.0]:
		k.paint("201e22", 0.6)
		k.box(Vector3(-4.20, 2.82, s * 1.02 - 0.16), Vector3(-3.90, 2.88, s * 1.02 + 0.16), 0.015)
		beacon(k, Vector3(-4.18, 2.87, s * 1.02 - 0.14), Vector3(-3.92, 3.10, s * 1.02 + 0.14), "f0200f" if s < 0 else "ff4a00", LEFT if s < 0 else RIGHT)
	# two horns
	k.paint(GOLD, 1.0, 0.6)
	for z in [-0.2, 0.2]:
		k.tube(Vector3(3.20, 2.92, z), Vector3(3.62, 2.94, z), 0.03, 7, 0.085)
	for x in [2.55, -2.15]:
		for s in [-1.0, 1.0]:
			wheel(k, x, s * (W + 0.02), 0.56, 0.36, Color("c9ccce"), true)
	return k


static func ambulance() -> Kit:
	var k := Kit.new()
	var W := 1.06
	var WHITE := Color("e9e6de")
	k.paint("302d33", 0.3, 0.2)
	k.box(Vector3(-3.0, 0.42, -0.5), Vector3(2.8, 0.66, 0.5), 0.03)
	well(k, 2.10, 0.48, 0.98)
	well(k, -1.90, 0.48, 1.02)
	# a van's nose: a short bonnet and a raked screen
	var cab := [Vector2(0.55, 0.45), Vector2(1.54, 0.45)]
	cab.append_array(arc(2.10, 0.43, 0.56, 176, 4, 8))
	cab.append_array([Vector2(2.66, 0.45), Vector2(3.06, 0.46), Vector2(3.14, 0.58), Vector2(3.12, 1.02), Vector2(3.0, 1.18), Vector2(2.30, 1.38), Vector2(0.55, 1.42)])
	k.paint(WHITE, 0.8)
	k.extrude(cab, W, 0.07, 0.97)
	k.paint(GLASS, 1.0)
	k.taper(Vector3(0.60, 1.38, -0.98), Vector3(2.34, 1.38, 0.98), Vector3(0.60, 1.38, -0.90), Vector3(1.52, 2.20, 0.90), 0.03)
	k.paint(WHITE, 0.8)
	k.taper(Vector3(0.55, 2.14, -0.96), Vector3(1.66, 2.14, 0.96), Vector3(0.55, 2.14, -0.88), Vector3(1.36, 2.34, 0.88), 0.06)
	for s in [-1.0, 1.0]:
		k.hexa(post(Vector3(2.32, 1.36, s * 0.97), Vector3(1.54, 2.18, s * 0.89), 0.06), 0.015)
		k.hexa(post(Vector3(1.02, 1.36, s * 0.98), Vector3(1.00, 2.18, s * 0.90), 0.06), 0.015)
		k.ink = false
		k.paint("8f8c88", 0.4)
		side(k, rect(1.00, 0.60, 1.025, 1.40), W + 0.0, s)
		side(k, rect(2.02, 1.02, 2.045, 1.38), W - 0.005, s)
		k.paint(DARK, 0.6)
		k.crate(Vector3(1.10, 1.20, minf(s * 1.0, s * 1.09)), Vector3(1.32, 1.25, maxf(s * 1.0, s * 1.09)), "xXyYzZ")
		k.ink = true
		k.paint(DARK, 0.5)
		k.box(Vector3(1.96, 1.42, s * 1.20 - 0.13), Vector3(2.08, 1.76, s * 1.20 + 0.10), 0.03)
	k.ink = false
	k.paint("5b7f8a", 0.8)
	var f := func(z: float, h: float) -> Vector3: return Vector3(2.348 - h * 1.0, 1.39 + h, z)
	k.panel(f.call(-0.5, 0.06), f.call(-0.2, 0.06), f.call(0.1, 0.70), f.call(-0.2, 0.70), Vector3(0.7, 0.7, 0))
	k.ink = true
	k.paint("1a181b", 0.5)
	k.box(Vector3(3.06, 0.72, -0.52), Vector3(3.155, 1.00, 0.52), 0.03)
	k.paint(STEEL, 1.0, 0.7)
	for i in 3:
		k.box(Vector3(3.10, 0.765 + i * 0.085, -0.48), Vector3(3.175, 0.795 + i * 0.085, 0.48), 0.008)
	k.paint("3a373c", 0.4)
	k.box(Vector3(3.0, 0.38, -1.08), Vector3(3.24, 0.62, 1.08), 0.06)
	_heads(k, 3.07, 0.90, 0.78, 0.15)
	# the box behind, higher and wider than the cab
	var B := 1.14
	var body := [Vector2(-3.12, 0.48), Vector2(-2.9, 0.45)]
	body.append_array(arch(-1.90, 0.43, 0.57, 0.45))
	body.append_array([Vector2(0.78, 0.45), Vector2(0.78, 2.50), Vector2(0.52, 2.74), Vector2(-3.02, 2.74), Vector2(-3.12, 2.64)])
	k.paint(WHITE, 0.8)
	k.extrude(body, B, 0.08)
	for s in [-1.0, 1.0]:
		k.ink = false
		# a red band with a heartbeat drawn through it, and green and gold checks under it
		k.paint("b8281f", 0.6, 0.0, 0.03)
		side(k, rect(-3.10, 1.30, 0.76, 1.74), B + 0.004, s)
		side(k, rect(0.79, 1.13, 1.99, 1.34), W + 0.004, s)
		k.paint("fbf4e4", 0.6, 0.0, 0.25)
		var beat := [Vector2(-2.9, 0), Vector2(-1.75, 0), Vector2(-1.62, 0.07), Vector2(-1.50, 0), Vector2(-1.38, 0), Vector2(-1.26, 0.165), Vector2(-1.10, -0.15), Vector2(-0.98, 0.04), Vector2(-0.88, 0), Vector2(0.55, 0)]
		for i in beat.size() - 1:
			var a: Vector2 = beat[i] + Vector2(0, 1.52)
			var b: Vector2 = beat[i + 1] + Vector2(0, 1.52)
			var w := (b - a).normalized().orthogonal() * 0.026
			side(k, [a - w, b - w, b + w, a + w], B + 0.009, s)
		for i in 10:
			for j in 2:
				k.paint(Color("2e7a4e") if (i + j) % 2 else Color("e2b52a"), 0.5, 0.0, 0.05)
				var x := -3.06 + i * 0.38
				var y := 1.02 + j * 0.13
				if x > -2.6 and x < -1.45 and y < 1.05:
					continue
				side(k, rect(x, y, x + 0.38, y + 0.13), B + 0.004, s)
		k.paint(GLASS, 1.0)                     # a window, and a door to slide
		side(k, rect(-0.52, 1.88, 0.42, 2.34), B + 0.004, s)
		side(k, rect(-2.72, 1.88, -1.55, 2.34), B + 0.004, s)
		k.paint("5b7f8a", 0.8)
		side(k, [Vector2(-0.34, 1.88), Vector2(-0.18, 1.88), Vector2(0.10, 2.34), Vector2(-0.06, 2.34)], B + 0.008, s)
		side(k, [Vector2(-2.44, 1.88), Vector2(-2.28, 1.88), Vector2(-2.0, 2.34), Vector2(-2.16, 2.34)], B + 0.008, s)
		k.paint("8f8c88", 0.4)
		for x in [-0.68, 0.60]:
			side(k, rect(x, 0.56, x + 0.025, 2.46), B + 0.010, s)
		k.ink = true
	# the back doors
	k.ink = false
	k.paint("b8281f", 0.6)
	k.panel(Vector3(-3.127, 1.30, -1.06), Vector3(-3.127, 1.30, 1.06), Vector3(-3.127, 1.74, 1.06), Vector3(-3.127, 1.74, -1.06), -X)
	for s in [-1.0, 1.0]:
		k.paint(GLASS, 1.0)
		k.panel(Vector3(-3.13, 1.88, s * 0.14), Vector3(-3.13, 1.88, s * 0.76), Vector3(-3.13, 2.36, s * 0.76), Vector3(-3.13, 2.36, s * 0.14), -X)
	k.paint("8f8c88", 0.4)
	k.panel(Vector3(-3.134, 0.60, -0.014), Vector3(-3.134, 0.60, 0.014), Vector3(-3.134, 2.5, 0.014), Vector3(-3.134, 2.5, -0.014), -X)
	k.ink = true
	k.paint(STEEL, 0.8, 0.5)
	k.box(Vector3(-3.34, 0.42, -1.08), Vector3(-3.08, 0.54, 1.08), 0.03)
	for s in [-1.0, 1.0]:
		k.paint("d8241c", 0.9)
		k.slot = BRAKE
		k.box(Vector3(-3.17, 0.86, s * 0.96 - 0.10), Vector3(-3.10, 1.20, s * 0.96 + 0.10), 0.02)
		k.slot = 0
	k.paint("201e22", 0.6)
	k.box(Vector3(0.30, 2.72, -0.96), Vector3(0.72, 2.80, 0.96), 0.02)
	beacon(k, Vector3(0.28, 2.79, -0.98), Vector3(0.74, 3.04, -0.30), "2f7dff", LEFT)
	beacon(k, Vector3(0.28, 2.79, 0.30), Vector3(0.74, 3.04, 0.98), "2f7dff", RIGHT)
	k.paint(STEEL, 1.0, 0.6)
	k.box(Vector3(0.32, 2.79, -0.27), Vector3(0.70, 2.96, 0.27), 0.03)
	for s in [-1.0, 1.0]:
		beacon(k, Vector3(-3.06, 2.72, s * 0.86 - 0.15), Vector3(-2.80, 2.92, s * 0.86 + 0.15), "2f7dff", LEFT if s < 0 else RIGHT)
	k.paint("cfccc4", 0.6)
	k.box(Vector3(-2.2, 2.72, -0.5), Vector3(-1.0, 2.90, 0.5), 0.05)
	for x in [2.10, -1.90]:
		for s in [-1.0, 1.0]:
			wheel(k, x, s * (W + (0.0 if x > 0 else 0.06)), 0.43, 0.27, Color("b9bdc0"), false)
	return k


## The shape most cars share: a lower body from its side view, a glass cabin and a roof. glass: [x0, x1 at the bottom, x0, x1 at the top]
static func shell(k: Kit, paint: Color, W: float, r: float, fx: float, rx: float, low: Array, high: Array, belt: float, top: float, glass: Array, posts: Array, in_ := 0.16):
	k.paint("201e22", 0.2)
	k.ink = false
	k.crate(Vector3(rx - 0.3, r * 0.55, -W * 0.8), Vector3(fx + 0.3, r * 1.2, W * 0.8), "yzZ")
	k.ink = true
	well(k, fx, r * 1.12, W - 0.08)
	well(k, rx, r * 1.12, W - 0.08)
	var line := low.duplicate()
	line.append_array(arch(rx, r, r * 1.26, r * 0.95))
	line.append_array(arch(fx, r, r * 1.26, r * 0.95))
	line.append_array(high)
	k.paint(paint, 0.85)
	k.extrude(line, W, 0.045, 0.95)
	var g := W - 0.10
	k.paint(GLASS, 1.0)
	k.taper(Vector3(glass[0], belt - 0.03, -g), Vector3(glass[1], belt - 0.03, g), Vector3(glass[2], belt, -g + in_), Vector3(glass[3], top - 0.03, g - in_), 0.03)
	k.paint(paint, 0.85)
	k.taper(Vector3(glass[2] - 0.05, top - 0.06, -g + in_ - 0.02), Vector3(glass[3] + 0.06, top - 0.06, g - in_ + 0.02), Vector3(glass[2] + 0.05, top, -g + in_ + 0.05), Vector3(glass[3] - 0.06, top + 0.04, g - in_ - 0.05), 0.035)
	for s in [-1.0, 1.0]:
		k.hexa(post(Vector3(glass[1] - 0.02, belt - 0.03, s * g), Vector3(glass[3], top - 0.04, s * (g - in_)), 0.045), 0.01)
		k.hexa(post(Vector3(glass[0] + 0.04, belt - 0.03, s * g), Vector3(glass[2] + 0.02, top - 0.04, s * (g - in_)), 0.07), 0.01)
		for x in posts:
			k.hexa(post(Vector3(x, belt - 0.03, s * g), Vector3(x, top - 0.04, s * (g - in_)), 0.04), 0.01)
		k.box(Vector3(glass[1] - 0.42, belt + 0.0, s * (W + 0.06) - 0.09), Vector3(glass[1] - 0.28, belt + 0.17, s * (W + 0.06) + 0.07), 0.03)
		k.ink = false
		k.paint(paint.darkened(0.45), 0.4)
		for x in posts + [glass[1] - 0.30]:
			side(k, rect(x, r * 1.1, x + 0.02, belt - 0.05), W + 0.003, s)
		k.paint(STEEL, 0.9, 0.5)
		for x in posts:
			k.crate(Vector3(x + 0.09, belt - 0.20, minf(s * (W - 0.05), s * (W + 0.025))), Vector3(x + 0.25, belt - 0.165, maxf(s * (W - 0.05), s * (W + 0.025))), "xXyYzZ")
		k.ink = true
		k.paint(paint, 0.85)


static func _ends(k: Kit, nose: float, tail: float, W: float, y0: float, y1: float):
	k.paint("343137", 0.4)
	k.box(Vector3(nose - 0.14, 0.24, -W + 0.02), Vector3(nose + 0.05, 0.46, W - 0.02), 0.05)
	k.box(Vector3(tail - 0.05, 0.26, -W + 0.02), Vector3(tail + 0.14, 0.48, W - 0.02), 0.05)
	k.paint("1a181b", 0.5)
	k.box(Vector3(nose - 0.08, y0 - 0.08, -W * 0.52), Vector3(nose + 0.015, y0 + 0.10, W * 0.52), 0.02)
	k.ink = false
	for s in [-1.0, 1.0]:
		k.paint(LAMP, 0.9, 0.0, 0.85)
		k.box(Vector3(nose - 0.12, y0 - 0.08, s * W * 0.76 - 0.15), Vector3(nose + 0.02, y0 + 0.09, s * W * 0.76 + 0.15), 0.03)
		k.paint("e0281e", 0.9)
		k.slot = BRAKE
		k.box(Vector3(tail - 0.025, y1 - 0.09, s * W * 0.78 - 0.15), Vector3(tail + 0.10, y1 + 0.09, s * W * 0.78 + 0.15), 0.03)
		k.slot = 0
	k.paint("e8dfc8", 0.3)
	k.panel(Vector3(tail - 0.02, y1 - 0.14, -0.24), Vector3(tail - 0.02, y1 - 0.14, 0.24), Vector3(tail - 0.02, y1 - 0.01, 0.24), Vector3(tail - 0.02, y1 - 0.01, -0.24), -X)
	k.ink = true


static func saloon(paint: Color, police_ := false) -> Kit:
	var k := Kit.new()
	var W := 0.93
	shell(k, paint, W, 0.37 if police_ else 0.34, 1.52, -1.42, [Vector2(-2.40, 0.62), Vector2(-2.32, 0.36)],
		[Vector2(2.30, 0.34), Vector2(2.42, 0.48), Vector2(2.38, 0.78), Vector2(2.16, 0.90), Vector2(1.10, 1.02), Vector2(-1.50, 1.04), Vector2(-2.28, 1.00), Vector2(-2.40, 0.90)],
		1.03, 1.50, [-1.62, 1.16, -1.06, 0.42], [-0.28])
	_ends(k, 2.40, -2.40, W, 0.66, 0.80)
	for x in [1.52, -1.42]:
		for s in [-1.0, 1.0]:
			wheel(k, x, s * (W + 0.01), 0.37 if police_ else 0.34, 0.24, Color("b9bdc0"), false, 14 if police_ else 10)
	return k


static func hatch(paint: Color) -> Kit:
	var k := Kit.new()
	var W := 0.90
	shell(k, paint, W, 0.34, 1.34, -1.26, [Vector2(-2.02, 0.66), Vector2(-1.96, 0.36)],
		[Vector2(2.02, 0.34), Vector2(2.14, 0.50), Vector2(2.08, 0.82), Vector2(1.86, 0.94), Vector2(1.02, 1.06), Vector2(-1.90, 1.10), Vector2(-2.02, 1.00)],
		1.07, 1.58, [-1.92, 1.10, -1.56, 0.36], [-0.42])
	_ends(k, 2.12, -2.02, W, 0.70, 0.88)
	k.paint(DARK, 0.5)                       # rails on the roof
	for s in [-1.0, 1.0]:
		k.box(Vector3(-1.40, 1.60, s * 0.58 - 0.02), Vector3(0.20, 1.66, s * 0.58 + 0.02), 0.01)
	for x in [1.34, -1.26]:
		for s in [-1.0, 1.0]:
			wheel(k, x, s * (W + 0.01), 0.34, 0.24, Color("b9bdc0"), false, 10)
	return k


static func police() -> Kit:
	var k := saloon(Color("e6e4df"), true)
	var W := 0.93
	for s in [-1.0, 1.0]:
		k.ink = false
		k.paint("1d3c78", 0.7)                # the doors are blue, with a gold star
		var up := Vector3(0, 1, -s * 0.066).normalized()
		var o := Vector3(0, 0, s * (W + 0.036))
		k.decal([Vector2(-1.00, 0.80), Vector2(-0.92, 0.50), Vector2(-0.78, 0.36), Vector2(0.96, 0.36), Vector2(1.06, 0.60), Vector2(1.12, 0.98), Vector2(-1.00, 1.00)], o, X, up, Vector3(0, 0, s))
		k.paint("1d3c78", 0.7)
		k.decal([Vector2(-2.30, 0.66), Vector2(-1.92, 0.72), Vector2(-1.80, 0.80), Vector2(-2.30, 0.80)], o, X, up, Vector3(0, 0, s))
		k.paint(GOLD, 0.7, 0.0, 0.12)
		var star := []
		for i in 10:
			var a := PI * i / 5 + PI / 2
			star.append(Vector2(cos(a), sin(a)) * (0.20 if i % 2 == 0 else 0.088) + Vector2(0.34, 0.70))
		k.decal(star, o + Vector3(0, 0, s * 0.005), X, up, Vector3(0, 0, s))
		k.paint("6d83ad", 0.4)
		side(k, rect(-0.28, 0.42, -0.262, 0.98), W + 0.042, s)
		k.ink = true
	k.ink = false
	k.paint("1d3c78", 0.7)                    # and the bonnet has two blue lines
	for s in [-1.0, 1.0]:
		k.panel(Vector3(2.14, 0.910, s * 0.30), Vector3(1.20, 1.016, s * 0.30), Vector3(1.20, 1.016, s * 0.62), Vector3(2.14, 0.910, s * 0.62), Y)
	k.ink = true
	k.paint("201e22", 0.6)
	k.box(Vector3(-0.34, 1.52, -0.66), Vector3(0.04, 1.59, 0.66), 0.02)
	beacon(k, Vector3(-0.35, 1.58, -0.66), Vector3(0.05, 1.77, -0.16), "f0200f", LEFT)
	beacon(k, Vector3(-0.35, 1.58, 0.16), Vector3(0.05, 1.77, 0.66), "2f7dff", RIGHT)
	k.paint(STEEL, 1.0, 0.6)
	k.box(Vector3(-0.32, 1.58, -0.13), Vector3(0.02, 1.73, 0.13), 0.02)
	k.paint(DARK, 0.5)                       # a push bar
	for s in [-1.0, 1.0]:
		k.box(Vector3(2.40, 0.34, s * 0.34 - 0.04), Vector3(2.56, 0.84, s * 0.34 + 0.04), 0.02)
	k.tube(Vector3(2.52, 0.76, -0.48), Vector3(2.52, 0.76, 0.48), 0.035, 7)
	k.tube(Vector3(2.52, 0.48, -0.48), Vector3(2.52, 0.48, 0.48), 0.035, 7)
	return k


static func van(paint: Color) -> Kit:
	var k := Kit.new()
	var W := 1.0
	shell(k, paint, W, 0.38, 1.62, -1.62, [Vector2(-2.50, 0.70), Vector2(-2.44, 0.38)],
		[Vector2(2.36, 0.36), Vector2(2.50, 0.54), Vector2(2.46, 0.90), Vector2(2.28, 1.06), Vector2(1.70, 1.20), Vector2(-2.50, 1.22)],
		1.20, 2.12, [-2.46, 1.84, -2.36, 1.00], [0.62], 0.12)
	_ends(k, 2.48, -2.50, W, 0.78, 1.06)
	k.paint(paint, 0.85)                     # no glass behind the front seats: plain panels
	k.taper(Vector3(-2.48, 1.16, -0.915), Vector3(0.56, 1.16, 0.915), Vector3(-2.40, 1.16, -0.81), Vector3(0.56, 2.12, 0.81), 0.04)
	k.ink = false
	for s in [-1.0, 1.0]:
		k.paint("d9cdb4", 0.5)
		side(k, rect(-2.30, 0.98, 0.40, 1.06), W - 0.01, s)
		k.paint(GLASS, 1.0)
		k.panel(Vector3(-2.49, 1.42, s * 0.10), Vector3(-2.49, 1.42, s * 0.70), Vector3(-2.43, 1.92, s * 0.66), Vector3(-2.43, 1.92, s * 0.10), -X)
	k.paint(paint.darkened(0.45), 0.4)
	k.panel(Vector3(-2.515, 0.5, -0.012), Vector3(-2.515, 0.5, 0.012), Vector3(-2.43, 2.0, 0.012), Vector3(-2.43, 2.0, -0.012), -X)
	k.ink = true
	k.paint(STEEL, 0.8, 0.5)                 # planks on a rack
	for x in [-1.9, -0.2]:
		k.box(Vector3(x - 0.03, 2.14, -0.72), Vector3(x + 0.03, 2.26, 0.72), 0.01)
	k.paint("a8774a", 0.2)
	k.box(Vector3(-2.3, 2.26, -0.4), Vector3(0.6, 2.32, 0.1), 0.015)
	for x in [1.62, -1.62]:
		for s in [-1.0, 1.0]:
			wheel(k, x, s * (W + 0.01), 0.38, 0.25, Color("a9adb0"), false, 10)
	return k


static func bus(paint: Color) -> Kit:
	var k := Kit.new()
	var W := 1.25
	k.paint("302d33", 0.2)
	k.box(Vector3(-4.3, 0.36, -1.0), Vector3(4.3, 0.6, 1.0), 0.03)
	well(k, 2.75, 0.56, 1.16)
	well(k, -2.55, 0.56, 1.16)
	var low := [Vector2(-4.62, 0.48)]
	low.append_array(arch(-2.55, 0.50, 0.64, 0.43))
	low.append_array(arch(2.75, 0.50, 0.64, 0.43))
	low.append_array([Vector2(4.56, 0.44), Vector2(4.68, 0.60), Vector2(4.66, 1.42), Vector2(-4.66, 1.42), Vector2(-4.70, 0.70)])
	k.paint(paint, 0.85)
	k.extrude(low, W, 0.06)
	k.paint(GLASS, 1.0)
	k.taper(Vector3(-4.62, 1.38, -1.21), Vector3(4.62, 1.38, 1.21), Vector3(-4.58, 1.38, -1.18), Vector3(4.46, 2.50, 1.18), 0.04)
	k.paint(CREAM, 0.7)
	k.taper(Vector3(-4.68, 2.42, -1.25), Vector3(4.58, 2.42, 1.25), Vector3(-4.56, 2.42, -1.12), Vector3(4.40, 2.92, 1.12), 0.08)
	k.box(Vector3(-4.68, 1.36, -1.24), Vector3(-4.38, 2.48, 1.24), 0.04)
	for s in [-1.0, 1.0]:
		for i in 6:
			k.hexa(post(Vector3(-3.05 + i * 1.42, 1.38, s * 1.215), Vector3(-3.05 + i * 1.42, 2.46, s * 1.185), 0.06), 0.012)
		k.hexa(post(Vector3(4.58, 1.38, s * 1.20), Vector3(4.46, 2.46, s * 1.17), 0.06), 0.012)
		k.ink = false
		k.paint(CREAM, 0.6)
		side(k, rect(-4.60, 1.20, 4.60, 1.32), W + 0.004, s)
		k.paint("ffdf9a", 0.5, 0.0, 0.45)         # lit inside
		for i in 5:
			side(k, rect(-2.92 + i * 1.42, 1.66, -1.76 + i * 1.42, 2.30), 1.222, s)
		k.ink = true
	# the back: a window, an engine cover, lamps
	k.ink = false
	k.paint(GLASS, 1.0)
	k.panel(Vector3(-4.69, 1.56, -0.94), Vector3(-4.69, 1.56, 0.94), Vector3(-4.69, 2.34, 0.94), Vector3(-4.69, 2.34, -0.94), -X)
	k.paint("5b7f8a", 0.8)
	k.panel(Vector3(-4.695, 1.60, -0.5), Vector3(-4.695, 1.60, -0.2), Vector3(-4.695, 2.30, 0.25), Vector3(-4.695, 2.30, -0.05), -X)
	k.paint("7c3c1a", 0.3)
	for i in 5:
		k.panel(Vector3(-4.712, 0.74 + i * 0.10, -0.62), Vector3(-4.712, 0.74 + i * 0.10, 0.62), Vector3(-4.712, 0.79 + i * 0.10, 0.62), Vector3(-4.712, 0.79 + i * 0.10, -0.62), -X)
	k.ink = true
	k.paint("343137", 0.4)
	k.box(Vector3(-4.84, 0.40, -1.2), Vector3(-4.60, 0.62, 1.2), 0.05)
	k.box(Vector3(4.56, 0.40, -1.2), Vector3(4.80, 0.64, 1.2), 0.05)
	for s in [-1.0, 1.0]:
		k.paint("e0281e", 0.9)
		k.slot = BRAKE
		k.box(Vector3(-4.76, 0.80, s * 1.0 - 0.13), Vector3(-4.66, 1.18, s * 1.0 + 0.13), 0.03)
		k.slot = 0
	_heads(k, 4.64, 0.86, 0.95, 0.15)
	k.paint("d9d3c6", 0.4)
	k.box(Vector3(-3.6, 2.88, -0.7), Vector3(-1.9, 3.10, 0.7), 0.06)
	k.box(Vector3(0.6, 2.88, -0.5), Vector3(1.8, 3.02, 0.5), 0.05)
	for x in [2.75, -2.55]:
		for s in [-1.0, 1.0]:
			wheel(k, x, s * (W + 0.01), 0.50, 0.30, Color("a9adb0"), false, 10)
	return k
