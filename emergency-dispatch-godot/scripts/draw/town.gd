extends RefCounted
## Only for the bake: the shapes of the town. The street, its buildings, trees and lamps, the house at the end, the fire station, the people and
## the sky. The street runs along x; buildings stand on both sides of it with their fronts at FRONT. None of it ever moves, so
## shaders/fixed.gdshader lights it cheaply. What casts a shadow is a plain box in the same place.

const Kit := preload("res://scripts/draw/kit.gd")
const Plan := preload("res://scripts/plan.gd")
const V := preload("res://scripts/draw/vehicles.gd")
const Beings := preload("res://scripts/draw/beings.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const KERB := Plan.KERB
const FRONT := Plan.FRONT
const WARM := Color("ffc46b")
const PANE := Color("2f4654")
const STONE := Color("c9b596")

static var boxes := []                   # [transform, low corner, high corner] of everything that casts a shadow


static func solid(k: Kit, a: Vector3, b: Vector3, sides := "xXYzZ"):
	k.crate(a, b, sides)
	boxes.append([k.xf, a, b])


## A window let into a wall at z = 0: a frame that stands out, a pane, a bar and a sill
static func window(k: Kit, x: float, y: float, w: float, h: float, lit: bool, trim: Color, bars := 1):
	k.paint(trim)
	k.crate(Vector3(x - 0.10, y - 0.16, 0), Vector3(x + w + 0.10, y, 0.20), "xXYyZ")
	k.crate(Vector3(x - 0.08, y + h, 0), Vector3(x + w + 0.08, y + h + 0.14, 0.14), "xXyYZ")
	k.crate(Vector3(x - 0.08, y, 0), Vector3(x, y + h, 0.09), "xXZ")
	k.crate(Vector3(x + w, y, 0), Vector3(x + w + 0.08, y + h, 0.09), "xXZ")
	if lit:
		k.paint(WARM, 0, 0, 0.85)
	else:
		k.paint(PANE, 0, 0, 0.25)
	k.panel(Vector3(x, y, 0.01), Vector3(x + w, y, 0.01), Vector3(x + w, y + h, 0.01), Vector3(x, y + h, 0.01), Z)
	k.paint(WARM.lightened(0.35) if lit else Color("5f7f8c"), 0, 0, 0.8 if lit else 0.3)      # the sky in the glass
	if not lit:
		k.decal([Vector2(x + w * 0.08, y), Vector2(x + w * 0.38, y), Vector2(x + w * 0.92, y + h), Vector2(x + w * 0.62, y + h)], Vector3(0, 0, 0.015), X, Y, Z)
	else:
		k.panel(Vector3(x, y, 0.015), Vector3(x + w, y, 0.015), Vector3(x + w, y + h * 0.42, 0.015), Vector3(x, y + h * 0.42, 0.015), Z)
	k.paint(trim)
	for i in bars:
		var bx := x + w * (i + 1) / (bars + 1)
		k.crate(Vector3(bx - 0.03, y, 0.0), Vector3(bx + 0.03, y + h, 0.05), "xXZ")
	k.crate(Vector3(x, y + h * 0.58, 0.0), Vector3(x + w, y + h * 0.58 + 0.05, 0.05), "yYZ")


static func door(k: Kit, x: float, w: float, h: float, colour: Color, trim: Color):
	k.paint(trim)
	k.crate(Vector3(x - 0.14, 0, 0), Vector3(x + w + 0.14, h + 0.16, 0.12), "xXYZ")
	k.paint(colour)
	k.panel(Vector3(x, 0.1, 0.125), Vector3(x + w, 0.1, 0.125), Vector3(x + w, h, 0.125), Vector3(x, h, 0.125), Z)
	k.paint(colour.darkened(0.25))
	for j in 2:
		k.panel(Vector3(x + w * 0.16, 0.3 + j * h * 0.48, 0.13), Vector3(x + w * 0.84, 0.3 + j * h * 0.48, 0.13), Vector3(x + w * 0.84, h * 0.42 + j * h * 0.48, 0.13), Vector3(x + w * 0.16, h * 0.42 + j * h * 0.48, 0.13), Z)
	k.paint("e0b04a", 0, 0, 0.2)
	k.crate(Vector3(x + w * 0.88 - 0.05, h * 0.46, 0.12), Vector3(x + w * 0.88 + 0.03, h * 0.50, 0.19))
	k.paint("9c8f7c")
	k.crate(Vector3(x - 0.2, 0, 0), Vector3(x + w + 0.2, 0.14, 0.5), "xXYZ")


## A shop's front: big panes with the lights on, and an awning in two colours
static func shop(k: Kit, w: float, colour: Color, stripe: Color, door_left: bool):
	k.paint(colour.darkened(0.35))
	k.crate(Vector3(0.2, 0, 0), Vector3(w - 0.2, 3.3, 0.16), "xXYZ")
	var d0 := 0.5 if door_left else w - 1.7
	var p0 := 2.0 if door_left else 0.5
	var p1 := w - 0.5 if door_left else w - 2.0
	k.paint(WARM, 0, 0, 0.9)
	k.panel(Vector3(p0, 0.7, 0.17), Vector3(p1, 0.7, 0.17), Vector3(p1, 2.5, 0.17), Vector3(p0, 2.5, 0.17), Z)
	k.panel(Vector3(d0 + 0.15, 0.5, 0.17), Vector3(d0 + 1.05, 0.5, 0.17), Vector3(d0 + 1.05, 2.3, 0.17), Vector3(d0 + 0.15, 2.3, 0.17), Z)
	k.paint("c97a35", 0, 0, 0.7)            # shelves inside
	for j in 2:
		var n := int((p1 - p0) / 0.5)
		for i in n:
			var h: float = 0.28 + 0.16 * absf(sin(i * 2.3 + j + w))
			k.paint([Color("b0562c"), Color("d99a3a"), Color("7f6a3a"), Color("9a3f33")][(i * 3 + j) % 4], 0, 0, 0.7)
			k.panel(Vector3(p0 + 0.1 + i * 0.5, 0.75 + j * 0.8, 0.18), Vector3(p0 + 0.42 + i * 0.5, 0.75 + j * 0.8, 0.18), Vector3(p0 + 0.42 + i * 0.5, 0.75 + j * 0.8 + h, 0.18), Vector3(p0 + 0.1 + i * 0.5, 0.75 + j * 0.8 + h, 0.18), Z)
	k.paint(colour)
	for i in 3:
		var x := lerpf(p0, p1, i / 2.0)
		k.crate(Vector3(x - 0.05, 0.6, 0.16), Vector3(x + 0.05, 2.6, 0.24), "xXZ")
	k.crate(Vector3(0.2, 2.62, 0.1), Vector3(w - 0.2, 3.3, 0.30), "xXyYZ")
	k.paint("f0e2c2", 0, 0, 0.15)
	k.panel(Vector3(0.6, 2.82, 0.31), Vector3(w - 0.6, 2.82, 0.31), Vector3(w - 0.6, 3.12, 0.31), Vector3(0.6, 3.12, 0.31), Z)
	var n := int(w / 0.6)
	for i in n:
		k.paint(stripe if i % 2 else Color("eadcbf"))
		var x0 := 0.2 + (w - 0.4) * i / n
		var x1 := 0.2 + (w - 0.4) * (i + 1) / n
		k.panel(Vector3(x0, 2.72, 0.3), Vector3(x1, 2.72, 0.3), Vector3(x1, 2.30, 1.5), Vector3(x0, 2.30, 1.5), Vector3(0, 0.94, 0.33))
		k.panel(Vector3(x0, 2.30, 1.5), Vector3(x1, 2.30, 1.5), Vector3(x1, 2.06, 1.5), Vector3(x0, 2.06, 1.5), Z)


static func gable(k: Kit, w: float, h: float, deep: float, rise: float, roof: Color, wall: Color, along := true):
	k.paint(wall)
	if along:                                # the ridge runs along the street
		for s in [0.0, w]:
			k.decal([Vector2(0, h), Vector2(-deep, h), Vector2(-deep / 2, h + rise)], Vector3(s, 0, 0), Z, Y, X if s > 0 else -X)
		var n0 := Vector3(0, deep / 2, rise).normalized()
		k.paint(roof.darkened(0.25))
		for s in [1.0, -1.0]:
			var y0 := h - 0.45 * rise * 2 / deep
			var z0: float = 0.44 if s > 0 else -deep - 0.44
			k.panel(Vector3(-0.28, y0, z0), Vector3(w + 0.28, y0, z0), Vector3(w + 0.28, h + rise, -deep / 2), Vector3(-0.28, h + rise, -deep / 2), Vector3(0, n0.y, n0.z * s))
		var rows := 6
		for i in rows:
			k.paint(roof.lightened(0.05 * (i % 2)).darkened(0.05 * ((i + 1) % 2)))
			for s in [1.0, -1.0]:
				var a := Vector2(0.45, h - 0.45 * rise * 2 / deep).lerp(Vector2(-deep / 2, h + rise), i / float(rows))
				var b := Vector2(0.45, h - 0.45 * rise * 2 / deep).lerp(Vector2(-deep / 2, h + rise), (i + 1) / float(rows))
				if s < 0:
					a.x = -deep - a.x
					b.x = -deep - b.x
				k.panel(Vector3(-0.3, a.y + 0.10, a.x), Vector3(w + 0.3, a.y + 0.10, a.x), Vector3(w + 0.3, b.y + 0.04, b.x), Vector3(-0.3, b.y + 0.04, b.x), Vector3(0, n0.y, n0.z * s))
		k.paint(roof.darkened(0.3))
		k.crate(Vector3(-0.3, h - 0.45 * rise * 2 / deep - 0.10, 0.40), Vector3(w + 0.3, h - 0.45 * rise * 2 / deep + 0.10, 0.48), "xXyZ")
		# what's under the eaves, for whoever looks up at them
		k.panel(Vector3(-0.3, h - 0.45 * rise * 2 / deep - 0.10, -0.1), Vector3(w + 0.3, h - 0.45 * rise * 2 / deep - 0.10, -0.1), Vector3(w + 0.3, h - 0.45 * rise * 2 / deep - 0.10, 0.48), Vector3(-0.3, h - 0.45 * rise * 2 / deep - 0.10, 0.48), -Y)
		k.crate(Vector3(-0.3, h + rise - 0.02, -deep / 2 - 0.12), Vector3(w + 0.3, h + rise + 0.14, -deep / 2 + 0.12), "xXYzZ")
	else:                                    # its pointed end faces the street
		k.decal([Vector2(0, h), Vector2(w, h), Vector2(w / 2, h + rise)], Vector3.ZERO, X, Y, Z)
		k.paint(roof.darkened(0.25))
		for s in [0.0, 1.0]:
			var x0 := -0.38 if s == 0 else w + 0.38
			var y0 := h - 0.8 * rise / w
			k.panel(Vector3(x0, y0, 0.38), Vector3(x0, y0, -deep), Vector3(w / 2, h + rise, -deep), Vector3(w / 2, h + rise, 0.38), Vector3(-rise if s == 0 else rise, w / 2, 0).normalized())
		for i in 5:
			k.paint(roof.lightened(0.05 * (i % 2)).darkened(0.05 * ((i + 1) % 2)))
			for s in [0.0, 1.0]:
				var a := Vector2(-0.4, h - 0.8 * rise / w).lerp(Vector2(w / 2, h + rise), i / 5.0)
				var b := Vector2(-0.4, h - 0.8 * rise / w).lerp(Vector2(w / 2, h + rise), (i + 1) / 5.0)
				if s > 0:
					a.x = w - a.x
					b.x = w - b.x
				k.panel(Vector3(a.x, a.y + 0.1, 0.4), Vector3(a.x, a.y + 0.1, -deep), Vector3(b.x, b.y + 0.04, -deep), Vector3(b.x, b.y + 0.04, 0.4), Vector3(-rise if s == 0 else rise, w / 2, 0).normalized())
		k.paint(Color("e8dcc2"))
		for s in [0.0, 1.0]:
			var a := Vector2(-0.4, h - 0.8 * rise / w)
			var b := Vector2(w / 2, h + rise)
			if s > 0:
				a.x = w - a.x
			k.panel(Vector3(a.x, a.y - 0.16, 0.42), Vector3(b.x, b.y - 0.16, 0.42), Vector3(b.x, b.y + 0.10, 0.42), Vector3(a.x, a.y + 0.10, 0.42), Z)
			# and what's behind that board, under the edge of the roof. Without it the board hangs in the air
			k.paint(roof.lightened(0.15))
			k.panel(Vector3(a.x, a.y - 0.16, 0.0), Vector3(b.x, b.y - 0.16, 0.0), Vector3(b.x, b.y - 0.16, 0.42), Vector3(a.x, a.y - 0.16, 0.42), -Vector3(-rise if s == 0 else rise, w / 2, 0).normalized())
			k.paint(Color("e8dcc2"))
	boxes.append([k.xf, Vector3(w * 0.12 if not along else 0.0, h, -deep * (0.72 if along else 1.0)), Vector3(w * 0.88 if not along else w, h + rise * 0.62, -deep * 0.28 if along else 0.0)])


static func chimney(k: Kit, x: float, y: float, z: float, colour: Color):
	k.paint(colour)
	solid(k, Vector3(x - 0.45, y - 1.5, z - 0.35), Vector3(x + 0.45, y + 1.2, z + 0.35))
	k.paint(colour.darkened(0.3))
	k.crate(Vector3(x - 0.55, y + 1.2, z - 0.45), Vector3(x + 0.55, y + 1.38, z + 0.45), "xXyYzZ")
	k.paint("a5522f")
	for s in [-0.22, 0.22]:
		k.crate(Vector3(x + s - 0.12, y + 1.38, z - 0.12), Vector3(x + s + 0.12, y + 1.75, z + 0.12))


const STYLES := [
	# wall, trim, floors, kind of roof, shop's colours or a door
	["8f4330", "d9c6a0", 3, "flat", ["2c5f5b", "2c6e68"]],
	["c49a5e", "efe2c6", 2, "street", ["7c2f2a", "a83a2c"]],
	["5d7480", "dcd5c4", 4, "flat", []],
	["a65f3c", "e6d3ae", 2, "point", []],
	["cdb88f", "7d5a40", 3, "street", ["34507a", "3a5f94"]],
	["6f3a34", "d8c19a", 4, "flat", ["a06a1e", "c98a26"]],
	["566b52", "e3d8bb", 2, "street", []],
	["b57a55", "efe2c6", 3, "flat", ["4a3c66", "6a4f8c"]],
	["7a5f6c", "ddd0b8", 3, "street", []]]


## One building, its front along x from 0 to w, facing +z
static func building(k: Kit, w: float, style: int, rng: RandomNumberGenerator):
	var s: Array = STYLES[style % STYLES.size()]
	var wall := Color(s[0]).lerp(Color("a08a70"), rng.randf() * 0.15)
	var trim := Color(s[1])
	var floors: int = s[2]
	var h := 3.5 + (floors - 1) * 2.9 + 0.5
	var deep := 9.0
	k.paint(wall)
	solid(k, Vector3(0, 0, -deep), Vector3(w, h, 0), "xXYZ")
	k.paint(wall.darkened(0.12))             # a few courses of stone that differ
	for i in 7:
		var y := rng.randf_range(3.6, h - 0.4)
		var x := rng.randf_range(0.2, w - 1.2)
		k.panel(Vector3(x, y, 0.006), Vector3(x + rng.randf_range(0.5, 1.0), y, 0.006), Vector3(x + 0.8, y + 0.16, 0.006), Vector3(x, y + 0.16, 0.006), Z)
	k.paint(trim.darkened(0.12))             # corners and a band over the ground floor
	for x in [0.0, w - 0.3]:
		k.crate(Vector3(x, 0, 0), Vector3(x + 0.3, h, 0.07), "xXZ")
	k.crate(Vector3(0, 3.36, 0), Vector3(w, 3.56, 0.18), "xXyYZ")
	if s[4].size():
		shop(k, w, Color(s[4][0]), Color(s[4][1]), rng.randf() < 0.5)
	else:
		var at := w / 2 - 0.6
		door(k, at, 1.2, 2.4, [Color("2b5a58"), Color("8a2f28"), Color("2f4a72")][rng.randi() % 3], trim)
		for x in [at - 2.4, at + 2.2]:
			if x > 0.4 and x + 1.4 < w - 0.3:
				window(k, x, 0.95, 1.4, 1.6, rng.randf() < 0.7, trim)
	var n := maxi(2, int(w / 2.5))
	for f in floors - 1:
		for i in n:
			var ww := 1.15
			window(k, (w - 0.6) * (i + 0.5) / n + 0.3 - ww / 2, 4.1 + f * 2.9, ww, 1.65, rng.randf() < 0.42, trim)
	match s[3]:
		"flat":
			k.paint(trim)
			k.crate(Vector3(-0.12, h - 0.30, -deep), Vector3(w + 0.12, h + 0.10, 0.34), "xXyYZ")
			k.paint(wall.darkened(0.1))
			k.crate(Vector3(0, h + 0.10, -0.3), Vector3(w, h + 0.75, 0.05), "xXYzZ")
			k.paint(trim)
			k.crate(Vector3(-0.06, h + 0.75, -0.36), Vector3(w + 0.06, h + 0.88, 0.12), "xXyYzZ")
			k.paint("6d655f")                # a hut and a vent on the roof
			solid(k, Vector3(w * 0.55, h, -6.0), Vector3(w * 0.55 + 2.2, h + 1.9, -3.6))
			k.paint("9aa0a2")
			k.crate(Vector3(w * 0.18, h, -3.4), Vector3(w * 0.18 + 1.1, h + 0.8, -2.4))
		"street":
			gable(k, w, h, deep, 2.6, [Color("56504f"), Color("7c4030"), Color("4b5a5c")][style % 3], wall)
			chimney(k, w * 0.82, h + 2.2, -deep * 0.62, wall.darkened(0.2))
		"point":
			gable(k, w, h, deep, 3.0, Color("7c4030"), wall, false)
			window(k, w / 2 - 0.5, h + 0.45, 1.0, 1.2, true, trim)


# ---------------------------------------------------------------- the street

## Both sides of the street from x0 to x1, in pieces so that what's behind the camera isn't drawn. Returns kits
static func street(x0: float, x1: float, house_at: float) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var out := []
	for side in [-1.0, 1.0]:
		var x := x0
		var k := Kit.new()
		k.ink = false
		var i := 0 if side < 0 else 4
		var start := x
		while x < x1:
			var w: float = [8.4, 9.6, 7.6, 7.2, 9.0][i % 5]
			# a garden for the house on the left, and a park across from it, where the camera stands for the rescue
			var gap := [house_at - 9.5, house_at + 13.0] if side < 0 else [house_at - 22.0, house_at + 34.0]
			if x + w > gap[0] and x < gap[1]:
				x = gap[1]
				if k.v.size():
					out.append(k)
				k = Kit.new()
				k.ink = false
				start = x
				continue
			k.xf = Transform3D(Basis.IDENTITY, Vector3(x, 0, -FRONT)) if side < 0 else Transform3D(Basis(Y, PI), Vector3(x + w, 0, FRONT))
			building(k, w, i, rng)
			x += w + 0.02
			i += 1
			if x - start > 24.0:
				out.append(k)
				k = Kit.new()
				k.ink = false
				start = x
		if k.v.size():
			out.append(k)
	return out


static func ground(x0: float, x1: float, house_at: float) -> Kit:
	var k := Kit.new()
	k.ink = false
	var strip := func(a: float, b: float, z0: float, z1: float, y: float, c: Color, rough := 1.0):
		k.paint(c, rough)
		var x := a
		while x < b - 0.01:
			var e := minf(b, x + 12.0)
			k.panel(Vector3(x, y, z0), Vector3(e, y, z0), Vector3(e, y, z1), Vector3(x, y, z1), Y)
			x = e
	var road := Color("5b565b")
	strip.call(x0, x1, -KERB, KERB, 0.0, road)
	strip.call(x0, x1, -KERB, -KERB + 0.5, 0.004, road.darkened(0.16))
	strip.call(x0, x1, KERB - 0.5, KERB, 0.004, road.darkened(0.16))
	for z in [-1.35, 1.35]:                  # where the tyres go
		strip.call(x0, x1, z - 0.42, z + 0.42, 0.004, road.darkened(0.07))
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for i in 16:                             # mended patches
		var x := rng.randf_range(x0, x1)
		var z := rng.randf_range(-5.5, 4.0)
		k.paint(road.darkened(rng.randf_range(0.06, 0.16)), 1.0)
		k.panel(Vector3(x, 0.006, z), Vector3(x + rng.randf_range(1.5, 4), 0.006, z), Vector3(x + 3, 0.006, z + rng.randf_range(0.8, 1.6)), Vector3(x, 0.006, z + 1.2), Y)
	k.paint("e2d8c2", 0.7)
	var x := x0
	while x < x1:
		for z in [-2.2, 2.2]:
			k.panel(Vector3(x, 0.012, z - 0.08), Vector3(x + 2.0, 0.012, z - 0.08), Vector3(x + 2.0, 0.012, z + 0.08), Vector3(x, 0.012, z + 0.08), Y)
		x += 4.0
	for c in [[house_at - 62.0], [house_at - 24.0]]:        # crossings
		for i in 11:
			var z := -5.9 + i * 1.14
			k.panel(Vector3(c[0], 0.016, z), Vector3(c[0] + 3.0, 0.016, z), Vector3(c[0] + 3.0, 0.016, z + 0.60), Vector3(c[0], 0.016, z + 0.60), Y)
	# the kerb and the pavement, in big slabs
	for s in [-1.0, 1.0]:
		k.paint("b3a48e", 0.5)
		var xx := x0
		while xx < x1:
			var e := minf(x1, xx + 12.0)
			k.panel(Vector3(xx, 0.0, s * KERB), Vector3(e, 0.0, s * KERB), Vector3(e, 0.16, s * KERB), Vector3(xx, 0.16, s * KERB), Vector3(0, 0, -s))
			xx = e
		strip.call(x0, x1, minf(s * KERB, s * (KERB + 0.3)), maxf(s * KERB, s * (KERB + 0.3)), 0.16, Color("c6b698"), 0.5)
		strip.call(x0, x1, minf(s * (KERB + 0.3), s * (FRONT + 0.1)), maxf(s * (KERB + 0.3), s * (FRONT + 0.1)), 0.155, Color("a3937f"), 0.8)
		xx = x0
		while xx < x1:
			k.paint("8a7c6c", 0.6)
			k.panel(Vector3(xx, 0.162, s * (KERB + 0.3)), Vector3(xx + 0.05, 0.162, s * (KERB + 0.3)), Vector3(xx + 0.05, 0.162, s * FRONT), Vector3(xx, 0.162, s * FRONT), Y)
			xx += 1.5
		k.panel(Vector3(x0, 0.163, s * 8.6), Vector3(x1, 0.163, s * 8.6), Vector3(x1, 0.163, s * 8.65), Vector3(x0, 0.163, s * 8.65), Y)
	# grass behind and round it all; the house's lawn and path
	for s in [-1.0, 1.0]:
		for n in 60:
			var i := n % 12
			var z0: float = [FRONT, 16.0, 24.0, 36.0, 55.0][n / 12]
			var z1: float = [16.0, 24.0, 36.0, 55.0, 90.0][n / 12]
			k.paint(Color("5f7442").lerp(Color("6f7f46"), (i % 2) * 1.0), 1.3)
			var a := lerpf(x0, x1, i / 12.0)
			var b := lerpf(x0, x1, (i + 1) / 12.0)
			k.panel(Vector3(a, 0.14, s * z0), Vector3(b, 0.14, s * z0), Vector3(b, 0.14, s * z1), Vector3(a, 0.14, s * z1), Y)
	k.paint("b7a283", 0.8)
	for i in 3:
		k.panel(Vector3(house_at + 0.7, 0.17, -FRONT - 2.0 + i * 0.72), Vector3(house_at + 2.3, 0.17, -FRONT - 2.0 + i * 0.72), Vector3(house_at + 2.3, 0.17, -FRONT - 1.4 + i * 0.72), Vector3(house_at + 0.7, 0.17, -FRONT - 1.4 + i * 0.72), Y)
	return k


static func tree(far := false) -> Kit:
	var k := Kit.new()
	k.ink = false
	k.paint("5a4030")
	if far:
		k.lathe([Vector2(0.17, 0), Vector2(0.10, 2.8)], 4)
	else:
		k.tube(Vector3(0, 0, 0), Vector3(0.05, 2.6, 0), 0.17, 6, 0.10)
		k.tube(Vector3(0.04, 2.1, 0), Vector3(0.7, 3.2, 0.2), 0.08, 5, 0.05)
		k.tube(Vector3(0.04, 2.0, 0), Vector3(-0.6, 3.3, -0.2), 0.08, 5, 0.05)
	var balls := [[0.0, 3.3, 0.0, 1.35, "4d6233"], [0.85, 3.5, 0.35, 0.95, "56703a"], [-0.85, 3.6, -0.25, 1.0, "4a6034"], [0.15, 3.7, 0.95, 0.95, "5d763c"], [-0.1, 3.7, -0.95, 0.95, "44592f"],
			[0.35, 4.5, 0.1, 1.05, "6b8342"], [-0.4, 4.6, 0.2, 0.9, "64803f"], [0.05, 5.2, 0.0, 0.7, "7d9149"]]
	for b in balls:
		k.paint(b[4])
		k.ball(Vector3(b[0], b[1], b[2]), Vector3(b[3], b[3] * 0.82, b[3]), 6 if far else 8, 4 if far else 5)
	_hollow(k, balls)
	return k


## A street lamp, its arm reaching out along +z
static func lamp() -> Kit:
	var k := Kit.new()
	k.ink = false
	k.paint("2c3436")
	k.lathe([Vector2(0.20, 0), Vector2(0.18, 0.35), Vector2(0.09, 0.5), Vector2(0.06, 5.2), Vector2(0, 5.2)], 7)
	k.tube(Vector3(0, 5.1, 0), Vector3(0, 5.5, 1.3), 0.045, 5)
	k.taper(Vector3(-0.24, 5.34, 0.95), Vector3(0.24, 5.34, 1.75), Vector3(-0.12, 5.34, 1.05), Vector3(0.12, 5.52, 1.65), 0.02)
	k.paint("ffe2a0", 0, 0, 1.0)
	k.crate(Vector3(-0.19, 5.28, 1.0), Vector3(0.19, 5.34, 1.7), "xXyzZ")
	return k


## Small things along the pavement: benches, bins, planters, a hydrant, and cars at the kerb of the side away from the traffic
static func bits(x0: float, x1: float, house_at: float) -> Kit:
	var k := Kit.new()
	k.ink = false
	var i := 0
	var x := x0 + 4.0
	while x < x1:
		for s in [-1.0, 1.0]:
			if absf(x - house_at) < (30.0 if s > 0 else 9.0):
				continue
			k.xf = Transform3D(Basis(Y, 0.0 if s < 0 else PI), Vector3(x + (2.5 if s > 0 else 0.0), 0.16, s * 9.3))
			match (i + int(s)) % 4:
				0:
					k.paint("7a4a2c")
					for j in 3:
						k.crate(Vector3(-0.9, 0.42, -0.2 + j * 0.17), Vector3(0.9, 0.48, -0.07 + j * 0.17), "xXyYzZ")
						k.crate(Vector3(-0.9, 0.58 + j * 0.15, -0.30), Vector3(0.9, 0.69 + j * 0.15, -0.25), "xXyYzZ")
					k.paint("2c3436")
					for e in [-0.75, 0.75]:
						k.crate(Vector3(e - 0.04, 0, -0.3), Vector3(e + 0.04, 0.95, -0.22))
						k.crate(Vector3(e - 0.04, 0, 0.20), Vector3(e + 0.04, 0.42, 0.28))
				1:
					k.paint("7c6a58")
					k.taper(Vector3(-0.8, 0, -0.35), Vector3(0.8, 0, 0.35), Vector3(-0.9, 0, -0.42), Vector3(0.9, 0.55, 0.42), 0.03)
					for j in 5:
						k.paint([Color("58703a"), Color("b24a32"), Color("617c3e"), Color("d09a36"), Color("58703a")][j])
						k.ball(Vector3(-0.66 + j * 0.33, 0.68, 0.06 * (j % 2)), Vector3(0.26, 0.26, 0.28), 6, 4)
				2:
					k.paint("2f4f45")
					k.lathe([Vector2(0.26, 0), Vector2(0.30, 0.85), Vector2(0.20, 0.98), Vector2(0, 1.0)], 8)
				3:
					k.paint("a8261f")
					k.lathe([Vector2(0.17, 0), Vector2(0.14, 0.1), Vector2(0.14, 0.62), Vector2(0.17, 0.66), Vector2(0.10, 0.82), Vector2(0, 0.86)], 8)
					k.tube(Vector3(-0.24, 0.45, 0), Vector3(0.24, 0.45, 0), 0.06, 6)
			i += 1
		x += 8.0
	k.xf = Transform3D.IDENTITY
	return k


# ---------------------------------------------------------------- the house at the end

const HOUSE_W := 10.0
const HOUSE_H := 6.3


## Its front is at z = 0 and its middle at x = 0
static func house() -> Kit:
	var k := Kit.new()
	k.ink = false
	var wall := Color("d0b98d")
	var trim := Color("f0e6d0")
	k.xf = Transform3D(Basis.IDENTITY, Vector3(-HOUSE_W / 2, 0, 0))
	k.paint(wall)
	solid(k, Vector3(0, 0, -8), Vector3(HOUSE_W, HOUSE_H, 0), "xXZ")
	k.paint("8a4a35")                        # a brick foot
	k.crate(Vector3(-0.05, 0, -8), Vector3(HOUSE_W + 0.05, 0.75, 0.07), "xXYZ")
	k.paint(trim)
	for x in [0.0, HOUSE_W - 0.28]:
		k.crate(Vector3(x, 0.75, 0), Vector3(x + 0.28, HOUSE_H, 0.08), "xXZ")
	k.crate(Vector3(0, 3.28, 0), Vector3(HOUSE_W, 3.44, 0.12), "xXyYZ")
	for i in 14:                             # boards
		k.paint(wall.darkened(0.07))
		var y := 0.98 + i * 0.37
		k.panel(Vector3(0.28, y, 0.005), Vector3(HOUSE_W - 0.28, y, 0.005), Vector3(HOUSE_W - 0.28, y + 0.05, 0.005), Vector3(0.28, y + 0.05, 0.005), Z)
	gable(k, HOUSE_W, HOUSE_H, 8.0, 3.3, Color("7b3b2c"), wall)
	chimney(k, HOUSE_W * 0.80, HOUSE_H + 2.5, -5.2, Color("8a4a35"))
	# a pointed gable over the door, with a round window
	k.xf = Transform3D(Basis.IDENTITY, Vector3(-0.1, 0, 0.9))
	k.paint(wall)
	solid(k, Vector3(0, 0, -1), Vector3(3.2, 5.2, 0), "xXZ")
	gable(k, 3.2, 5.2, 4.0, 2.0, Color("7b3b2c"), wall, false)
	k.paint(trim)
	k.lathe([Vector2(0.52, 0), Vector2(0.52, 0.1), Vector2(0.38, 0.1)], 12, Transform3D(Basis(X, PI / 2), Vector3(1.6, 5.55, 0)))
	k.paint(WARM, 0, 0, 0.85)
	k.lathe([Vector2(0.38, 0.03), Vector2(0, 0.03)], 12, Transform3D(Basis(X, PI / 2), Vector3(1.6, 5.55, 0)))
	window(k, 0.95, 3.35, 1.3, 1.35, true, trim)
	door(k, 0.95, 1.3, 2.3, Color("2a5d63"), trim)
	k.paint("7b3b2c")                        # a little roof on two posts
	k.panel(Vector3(0.1, 2.95, 0), Vector3(3.1, 2.95, 0), Vector3(3.3, 2.6, 1.4), Vector3(-0.1, 2.6, 1.4), Vector3(0, 0.95, 0.25))
	k.paint(trim)
	k.crate(Vector3(-0.1, 2.46, 1.32), Vector3(3.3, 2.62, 1.42), "xXyYZ")
	for x in [0.05, 3.0]:
		k.crate(Vector3(x, 0, 1.18), Vector3(x + 0.14, 2.5, 1.32))
	k.xf = Transform3D(Basis.IDENTITY, Vector3(-HOUSE_W / 2, 0, 0))
	for x in [0.9, 2.45]:
		for y in [1.15, 4.1]:
			if x == 0.9 or y < 9.0:
				window(k, x - 0.1, y, 1.2, 1.5, false, trim)
	window(k, 8.25, 1.15, 1.2, 1.5, true, trim)
	window(k, 8.25, 4.1, 1.2, 1.5, true, trim)
	k.xf = Transform3D.IDENTITY              # bushes, and a fence of pickets with a gap at the path
	for b in [[-4.3, 0.7], [-3.3, 0.55], [-2.2, 0.65], [4.0, 0.6], [4.9, 0.7]]:
		k.paint("566d38")
		k.ball(Vector3(b[0], 0.35, 0.75), Vector3(0.75, b[1], 0.6), 8, 5)
	k.paint(trim)
	for i in 56:
		var x := -8.4 + i * 0.36
		if x > 0.5 and x < 2.6:
			continue
		k.crate(Vector3(x, 0.1, 2.20), Vector3(x + 0.16, 0.95, 2.26), "xXYZ")
	for y in [0.35, 0.72]:
		k.crate(Vector3(-8.4, y, 2.15), Vector3(0.5, y + 0.09, 2.2), "xXYZ")
		k.crate(Vector3(2.6, y, 2.15), Vector3(11.8, y + 0.09, 2.2), "xXYZ")
	return k


# ---------------------------------------------------------------- the fire station

const BAY := Plan.BAY


static func station() -> Kit:
	var k := Kit.new()
	k.ink = false
	var brick := Color("8c3f2e")
	var trim := Color("dcc9a4")
	var w := BAY * 3 + 1.6
	var h := 7.4
	# piers between three open doors, and the wall over them
	for i in 4:
		var x := -w / 2 + 0.8 + i * BAY - 0.8
		k.paint(brick)
		k.crate(Vector3(x, 0, -1.2), Vector3(x + 1.6, 4.7, 0.0), "xXZ")
		k.paint(trim)
		k.crate(Vector3(x - 0.08, 0, -0.1), Vector3(x + 1.68, 0.7, 0.14), "xXYZ")
		k.crate(Vector3(x - 0.08, 4.1, -0.1), Vector3(x + 1.68, 4.4, 0.12), "xXyYZ")
		for j in 7:                          # brick courses
			k.paint(brick.darkened(0.16))
			k.panel(Vector3(x, 0.95 + j * 0.45, 0.006), Vector3(x + 1.6, 0.95 + j * 0.45, 0.006), Vector3(x + 1.6, 1.0 + j * 0.45, 0.006), Vector3(x, 1.0 + j * 0.45, 0.006), Z)
		k.paint("232b2d")                    # a lantern on each
		k.crate(Vector3(x + 0.62, 3.05, 0.0), Vector3(x + 0.98, 3.15, 0.42), "xXyYZ")
		k.crate(Vector3(x + 0.60, 3.72, 0.06), Vector3(x + 1.0, 3.84, 0.46), "xXyYzZ")
		k.paint("ffe0a0", 0, 0, 1.0)
		k.crate(Vector3(x + 0.66, 3.15, 0.12), Vector3(x + 0.94, 3.72, 0.40), "xXZ")
	k.paint(brick)
	k.crate(Vector3(-w / 2, 4.7, -9), Vector3(w / 2, h, 0.0), "xXYZ")
	k.paint(brick.darkened(0.16))
	for j in 5:
		k.panel(Vector3(-w / 2, 5.0 + j * 0.45, 0.006), Vector3(w / 2, 5.0 + j * 0.45, 0.006), Vector3(w / 2, 5.05 + j * 0.45, 0.006), Vector3(-w / 2, 5.05 + j * 0.45, 0.006), Z)
	k.paint(trim)
	k.crate(Vector3(-w / 2 - 0.1, 4.55, -0.1), Vector3(w / 2 + 0.1, 4.85, 0.2), "xXyYZ")
	k.crate(Vector3(-w / 2 - 0.2, h, -9), Vector3(w / 2 + 0.2, h + 0.35, 0.35), "xXyYZ")
	for i in 3:                              # upstairs, the lights are on
		for j in 2:
			window(k, (i - 1) * BAY - 1.7 + j * 2.0, 5.35, 1.4, 1.4, (i + j) % 3 != 1, trim)
	# inside: a floor to drive on, back walls with lockers, lamps in the ceiling
	for i in 3:
		var x := (i - 1) * BAY
		k.paint("5a5250", 0, 0, 0.25)
		k.panel(Vector3(x - 2.55, 0.02, -8.5), Vector3(x + 2.55, 0.02, -8.5), Vector3(x + 2.55, 0.02, 0), Vector3(x - 2.55, 0.02, 0), Y)
		k.paint("7d5a3e", 0, 0, 0.35)
		k.panel(Vector3(x - 2.55, 0, -8.5), Vector3(x + 2.55, 0, -8.5), Vector3(x + 2.55, 4.7, -8.5), Vector3(x - 2.55, 4.7, -8.5), Z)
		k.paint("5f4433", 0, 0, 0.3)
		k.panel(Vector3(x - 2.55, 0, -8.5), Vector3(x - 2.55, 0, -1.2), Vector3(x - 2.55, 4.7, -1.2), Vector3(x - 2.55, 4.7, -8.5), X)
		k.panel(Vector3(x + 2.55, 0, -8.5), Vector3(x + 2.55, 0, -1.2), Vector3(x + 2.55, 4.7, -1.2), Vector3(x + 2.55, 4.7, -8.5), -X)
		k.paint("3d2f28", 0, 0, 0.3)
		k.panel(Vector3(x - 2.55, 4.69, -8.5), Vector3(x + 2.55, 4.69, -8.5), Vector3(x + 2.55, 4.69, 0), Vector3(x - 2.55, 4.69, 0), -Y)
		for j in 5:                          # lockers, with coats and helmets
			k.paint(Color("2b4b4c") if j % 2 else Color("335a59"), 0, 0, 0.35)
			k.crate(Vector3(x - 2.2 + j * 0.9, 0.1, -8.45), Vector3(x - 1.4 + j * 0.9, 2.3, -8.0), "xXYZ")
			k.paint("d9a032", 0, 0, 0.5)
			k.ball(Vector3(x - 1.8 + j * 0.9, 2.48, -8.2), Vector3(0.24, 0.18, 0.24), 8, 4)
		k.paint("ffe2a8", 0, 0, 1.0)
		for z in [-6.5, -3.0]:
			k.crate(Vector3(x - 1.2, 4.5, z - 0.12), Vector3(x + 1.2, 4.6, z + 0.12), "xXyzZ")
		k.paint("c3bdb0")                    # the door, rolled up
		for j in 4:
			k.crate(Vector3(x - 2.55, 4.05 + j * 0.16, -0.75), Vector3(x + 2.55, 4.19 + j * 0.16, -0.68), "yZ")
	# a tower, as stations have to dry their hoses
	k.paint(brick.darkened(0.05))
	k.crate(Vector3(-w / 2 - 4.2, 0, -7), Vector3(-w / 2 - 0.2, 12.5, -2.4), "xXZ")
	k.paint(trim)
	k.crate(Vector3(-w / 2 - 4.4, 12.5, -7.2), Vector3(-w / 2, 12.9, -2.2), "xXyYZ")
	k.crate(Vector3(-w / 2 - 4.3, 8.0, -7.0), Vector3(-w / 2 - 0.1, 8.25, -2.3), "xXyYZ")
	k.xf = Transform3D(Basis.IDENTITY, Vector3(-w / 2 - 4.2, 0, -2.4))
	for y in [2.0, 5.2, 9.6]:
		window(k, 1.4, y, 1.2, 1.8, y != 5.2, trim)
	k.xf = Transform3D.IDENTITY
	return k


static func forecourt() -> Kit:
	var k := Kit.new()
	k.ink = false
	var c := Color("726a67")
	k.paint(c.darkened(0.45), 0.6)
	k.panel(Vector3(-35, -0.01, -7), Vector3(35, -0.01, -7), Vector3(35, -0.01, 23), Vector3(-35, -0.01, 23), Y)
	for i in 10:                             # concrete, in big slabs
		for j in range(-1, 4):
			k.paint(c.darkened(0.06 * ((i * 7 + j * 3) % 3)), 1.0)
			k.panel(Vector3(-35 + i * 7.0 + 0.03, 0, -1 + j * 6.0 + 0.03), Vector3(-28 + i * 7.0 - 0.03, 0, -1 + j * 6.0 + 0.03), Vector3(-28 + i * 7.0 - 0.03, 0, 5 + j * 6.0 - 0.03), Vector3(-35 + i * 7.0 + 0.03, 0, 5 + j * 6.0 - 0.03), Y)
	k.paint("56693c", 1.3)
	for i in 9:
		for j in 5:
			var a := Vector3(-90 + i * 20, -0.02, -70 + j * 20)
			k.panel(a, a + Vector3(20, 0, 0), a + Vector3(20, 0, 20), a + Vector3(0, 0, 20), Y)
	return k


## A frame painted on the forecourt round a vehicle, `long` by `wide`. It's lit up under the one that's chosen
static func frame(long: float, wide: float, t := 0.20) -> Kit:
	var k := Kit.new()
	k.ink = false
	k.paint("ffbe3a", 0, 0, 1.0)
	var ring := func(r: float, grow: float) -> Array:
		var o := []
		for c in [[1, 1, 0], [-1, 1, 90], [-1, -1, 180], [1, -1, 270]]:
			o.append_array(V.arc(c[0] * (long / 2 - 0.7), c[1] * (wide / 2 - 0.7), r + grow, c[2], c[2] + 90, 5))
		return o
	var a: Array = ring.call(0.7, 0.0)
	var b: Array = ring.call(0.7, t)
	for i in a.size():
		var j := (i + 1) % a.size()
		k.panel(Vector3(a[i].x, 0.03, a[i].y), Vector3(a[j].x, 0.03, a[j].y), Vector3(b[j].x, 0.03, b[j].y), Vector3(b[i].x, 0.03, b[i].y), Y)
	return k


# ---------------------------------------------------------------- people

## How far somebody who sits is lower than somebody who stands, for somebody 1.75 tall
const SIT := 0.38


## kind: what they wear. They face +z, and their feet are at 0. One arm is up, and waves.
## o.sit: on a bench. o.walk: their legs can swing. o.arms: "wave", "down", or "lap". o.sad: not smiling.
## Also o.scarf, o.bag, o.tash, and o.plaster, on the right knee
static func person(tall: float, skin: Color, hair: Color, top: Color, legs: Color, kind: String, o := {}) -> Kit:
	var k := Kit.new()
	var child := kind == "kid"
	var feet := Transform3D(Basis.from_scale(Vector3.ONE * tall / 1.75), Vector3.ZERO)
	k.xf = feet
	var hw := 0.20 if not child else 0.19
	for s in [-1.0, 1.0]:                    # shoes and legs
		if o.has("sit"):
			_lap(k, s, skin, legs, child)
			continue
		if o.has("walk"):                    # no outline, as that doesn't know about legs
			k.ink = false
			k.paint("33272a", 0.3)
			k.slot = 5 if s < 0 else 6
			k.box(Vector3(s * 0.12 - 0.07, 0, -0.10), Vector3(s * 0.12 + 0.07, 0.10, 0.19), 0.03)
			k.paint(legs, 0.1)
			k.slot = 5 if s < 0 else 6
			k.tube(Vector3(s * 0.12, 0.07, 0), Vector3(s * 0.105, 0.86, 0), 0.085, 8, 0.112)
			k.slot = 0
			k.ink = true
			continue
		k.paint("33272a", 0.3)
		k.box(Vector3(s * 0.12 - 0.065, 0, -0.10), Vector3(s * 0.12 + 0.065, 0.10, 0.19), 0.03)
		if kind != "dress":
			k.paint(legs, 0.1)
			if child:                        # in shorts
				k.tube(Vector3(s * 0.115, 0.46, 0), Vector3(s * 0.105, 0.86, 0), 0.105, 8, 0.112)
				k.paint(skin, 0.1)
				k.tube(Vector3(s * 0.12, 0.07, 0), Vector3(s * 0.115, 0.48, 0), 0.055, 7, 0.070)
			else:
				k.tube(Vector3(s * 0.12, 0.07, 0), Vector3(s * 0.105, 0.86, 0), 0.078, 8, 0.108)
		else:
			k.paint(skin, 0.1)
			k.tube(Vector3(s * 0.11, 0.07, 0), Vector3(s * 0.10, 0.60, 0), 0.050, 7, 0.066)
	if o.has("plaster"):
		plaster(k, Transform3D(Basis(X, PI / 2), Vector3(0.118, 0.40, 0.055)))
	if o.has("sit"):
		k.xf = feet * Transform3D(Basis.IDENTITY, Vector3(0, -SIT, 0))
	k.paint(top, 0.1)
	if kind == "dress":
		k.lathe([Vector2(0.30, 0.48), Vector2(0.22, 0.80), Vector2(0.155, 1.00), Vector2(0.19, 1.26), Vector2(0.17, 1.38), Vector2(0.06, 1.44)], 12, Transform3D(Basis.from_scale(Vector3(1, 1, 0.74)), Vector3.ZERO), 0.3)
	elif kind == "crew":                     # a long dark coat with two bright bands
		k.lathe([Vector2(0.245, 0.66), Vector2(0.215, 0.95), Vector2(0.235, 1.28), Vector2(0.19, 1.40), Vector2(0.08, 1.46)], 12, Transform3D(Basis.from_scale(Vector3(1, 1, 0.74)), Vector3.ZERO), 0.3)
		k.ink = false
		k.paint("f0c033", 0.3, 0.0, 0.25)
		for y in [0.74, 1.10]:
			k.lathe([Vector2(0.250, y), Vector2(0.240, y + 0.08)], 12, Transform3D(Basis.from_scale(Vector3(1, 1, 0.76)), Vector3.ZERO))
		k.ink = true
	else:
		k.lathe([Vector2(0.185, 0.82), Vector2(0.18, 0.98), Vector2(0.215, 1.26), Vector2(0.18, 1.38), Vector2(0.07, 1.45)], 12, Transform3D(Basis.from_scale(Vector3(1, 1, 0.70)), Vector3.ZERO), 0.3)
		k.paint(legs.darkened(0.3), 0.3)
		k.lathe([Vector2(0.19, 0.80), Vector2(0.188, 0.87)], 12, Transform3D(Basis.from_scale(Vector3(1, 1, 0.72)), Vector3.ZERO))
	# arms: the left one on the hip or down, the right one up
	var sleeve := top if kind != "dress" else top.lightened(0.06)
	var held := [[-1.0, Vector3(-0.235, 1.33, 0), Vector3(-0.34, 1.07, 0.02), Vector3(-0.30, 0.82, 0.12)], [1.0, Vector3(0.235, 1.33, 0), Vector3(0.43, 1.47, 0.04), Vector3(0.47, 1.76, 0.06)]]
	var wave: bool = o.get("arms", "wave") == "wave"
	match o.get("arms", "wave"):
		"down":
			held[1] = [0.5, Vector3(0.235, 1.33, 0), Vector3(0.33, 1.07, 0.03), Vector3(0.32, 0.82, 0.14)]
		"lap":                               # both hands on the right knee
			held = [[-1.0, Vector3(-0.225, 1.33, 0), Vector3(-0.25, 1.06, 0.14), Vector3(0.03, 0.97, 0.20)], [1.0, Vector3(0.225, 1.33, 0), Vector3(0.31, 1.07, 0.12), Vector3(0.20, 0.97, 0.20)]]
	if kind in ["medic", "officer"]:         # a bright band, and a belt
		k.ink = false
		k.paint("f3ead2" if kind == "medic" else "e9c04a", 0.3, 0.0, 0.25)
		k.lathe([Vector2(0.219, 1.13), Vector2(0.221, 1.19)], 12, Transform3D(Basis.from_scale(Vector3(1, 1, 0.74)), Vector3.ZERO))
		k.ink = true
	if o.has("scarf"):
		k.paint("c0392b", 0.1)
		k.lathe([Vector2(0.10, 1.35), Vector2(0.150, 1.39), Vector2(0.145, 1.46), Vector2(0.09, 1.49)], 10, Transform3D.IDENTITY, -2.0)
		k.box(Vector3(0.02, 1.08, 0.13), Vector3(0.12, 1.42, 0.18), 0.02)
	if o.has("bag"):                         # in the left hand, with a heart on it
		k.paint("c8372c", 0.5)
		k.box(Vector3(-0.42, 0.44, -0.06), Vector3(-0.22, 0.74, 0.34), 0.03)
		k.paint("33272a", 0.3)
		k.box(Vector3(-0.335, 0.74, 0.05), Vector3(-0.305, 0.80, 0.23), 0.01)
		k.ink = false
		k.paint("fbf3e2", 0.2, 0.0, 0.2)
		for s in [-1.0, 1.0]:
			k.decal(Beings.heart(0.10), Vector3(-0.32 + s * 0.104, 0.59, 0.14), Z * s, Y, X * s)
		k.ink = true
	for a in held:
		k.slot = 4 if a[0] > 0 and wave else 0
		k.paint(sleeve, 0.1)
		k.slot = 4 if a[0] > 0 and wave else 0
		k.tube(a[1], a[2], 0.066, 7, 0.056)
		if kind in ["crew", "jumper", "medic", "officer"]:
			k.tube(a[2], a[3], 0.056, 7, 0.046)
		else:
			k.paint(skin, 0.1)
			k.slot = 4 if a[0] > 0 and wave else 0
			k.tube(a[2], a[3], 0.047, 7, 0.036)
		k.paint(skin, 0.1)
		k.slot = 4 if a[0] > 0 and wave else 0
		var up: Vector3 = (a[3] - a[2]).normalized()
		k.ball(a[3] + up * 0.05, Vector3(0.052, 0.072, 0.036), 7, 5)
		k.slot = 0
	# the head
	var big := 1.34 if child else 1.10
	k.paint(skin, 0.15)
	k.tube(Vector3(0, 1.38, 0), Vector3(0, 1.52, 0), 0.058, 8)
	var c := Vector3(0, 1.50 + 0.125 * big, 0.01)
	k.lathe([Vector2(0, -0.145), Vector2(0.050, -0.138), Vector2(0.088, -0.085), Vector2(0.108, 0.0), Vector2(0.106, 0.065), Vector2(0.075, 0.125), Vector2(0, 0.145)], 12, Transform3D(Basis.from_scale(Vector3(1, 1, 1.06) * big), c), -2.0)
	k.ball(c + Vector3(0, -0.012, 0.118) * big, Vector3(0.016, 0.020, 0.018) * big, 5, 4)
	for s in [-1.0, 1.0]:
		k.ball(c + Vector3(s * 0.108, -0.008, -0.005) * big, Vector3(0.016, 0.03, 0.022) * big, 5, 4)
	k.ink = false
	k.paint("241a1c", 0.3)
	for s in [-1.0, 1.0]:
		k.ball(c + Vector3(s * 0.043, 0.026, 0.100) * big, Vector3(0.0155, 0.021, 0.012) * big, 6, 4)
	k.paint("8e2f2a", 0.2)                   # a broad smile, just proud of the face
	if o.has("sad"):                         # a small mouth turned down, and brows that lean
		k.decal([Vector2(-0.034, -0.034), Vector2(-0.016, -0.018), Vector2(0.016, -0.018), Vector2(0.034, -0.034), Vector2(0.030, -0.040), Vector2(0.013, -0.029), Vector2(-0.013, -0.029), Vector2(-0.030, -0.040)], c + Vector3(0, -0.030, 0.121) * big, X * big, Y * big, Z)
		k.paint(hair.darkened(0.2), 0.2)
		for s in [-1.0, 1.0]:
			k.decal([Vector2(s * 0.022, 0.066), Vector2(s * 0.066, 0.050), Vector2(s * 0.066, 0.058), Vector2(s * 0.022, 0.076)], c + Vector3(0, 0, 0.122) * big, X * big, Y * big, Z)
	else:
		var smile := V.arc(0, 0.014, 0.056, 190, 350, 8)
		k.decal(smile, c + Vector3(0, -0.040, 0.121) * big, X * big, Y * big, Z)
		k.paint("fff6ea", 0.2)
		k.decal([Vector2(-0.044, 0.002), Vector2(-0.036, -0.012), Vector2(0.036, -0.012), Vector2(0.044, 0.002)], c + Vector3(0, -0.040, 0.123) * big, X * big, Y * big, Z)
	k.ink = true
	if o.has("ill"):                         # a red nose and cheeks. A thermometer looked like a cigarette
		k.ink = false
		k.paint("d9503c", 0.3, 0.0, 0.1)
		k.ball(c + Vector3(0, -0.012, 0.126) * big, Vector3(0.026, 0.026, 0.020) * big, 8, 5)
		k.paint("e08a6c", 0.1)
		for s in [-1.0, 1.0]:
			k.ball(c + Vector3(s * 0.066, -0.020, 0.088) * big, Vector3(0.024, 0.018, 0.012) * big, 7, 4)
		k.ink = true
	if o.has("tash"):
		k.paint(hair, 0.2)
		for s in [-1.0, 1.0]:
			k.ball(c + Vector3(s * 0.026, -0.036, 0.115) * big, Vector3(0.034, 0.014, 0.018) * big, 7, 4)
	k.paint(hair, 0.35)
	var cap := Transform3D(Basis(X, -0.32) * Basis.from_scale(Vector3(1, 1, 1.08) * big), c + Vector3(0, 0.012, -0.012) * big)
	match kind:
		"crew":
			k.paint("e0a526", 0.9)
			k.lathe([Vector2(0.185, 0.035), Vector2(0.185, 0.050), Vector2(0.128, 0.060), Vector2(0.118, 0.13), Vector2(0.07, 0.185), Vector2(0, 0.20)], 14, Transform3D(Basis(X, -0.10) * Basis.from_scale(Vector3(0.95, 1, 1.12) * big), c), 0.6)
			k.paint("c23a24", 0.6)
			k.box(c + Vector3(-0.035, 0.075, 0.125) * big, c + Vector3(0.035, 0.150, 0.145) * big, 0.006)
		"officer":                           # a cap with a peak and a gold badge
			k.paint("22304f", 0.5)
			k.lathe([Vector2(0.118, 0.045), Vector2(0.120, 0.085), Vector2(0.158, 0.125), Vector2(0.150, 0.150), Vector2(0, 0.168)], 14, Transform3D(Basis(X, -0.10) * Basis.from_scale(Vector3(1, 1, 1.08) * big), c), 0.5)
			k.paint("17171d", 0.9)
			k.box(c + Vector3(-0.085, 0.046, 0.095) * big, c + Vector3(0.085, 0.060, 0.185) * big, 0.008)
			k.paint("f0c033", 0.9, 0.0, 0.2)
			k.ball(c + Vector3(0, 0.100, 0.138) * big, Vector3(0.022, 0.026, 0.014) * big, 7, 4)
		"dress":
			k.lathe([Vector2(0.116, -0.01), Vector2(0.120, 0.06), Vector2(0.085, 0.135), Vector2(0, 0.160)], 12, cap, -2.0)
			k.ball(c + Vector3(0, -0.05, -0.065) * big, Vector3(0.115, 0.155, 0.065) * big, 9, 6)
		_:
			k.lathe([Vector2(0.114, 0.0), Vector2(0.117, 0.06), Vector2(0.084, 0.132), Vector2(0, 0.156)], 12, cap, -2.0)
	return k


## The legs of somebody on a bench: out over its edge and down. s: which one
static func _lap(k: Kit, s: float, skin: Color, legs: Color, child: bool):
	var knee := Vector3(s * 0.125, 0.52, 0.44)
	k.paint(legs, 0.1)
	k.tube(Vector3(s * 0.105, 0.53, -0.02), knee if not child else Vector3(s * 0.12, 0.525, 0.30), 0.108, 8, 0.088)
	if child:
		k.paint(skin, 0.1)
		k.tube(Vector3(s * 0.12, 0.525, 0.28), knee, 0.070, 7, 0.068)
	k.ball(knee, Vector3(0.073, 0.073, 0.073) if child else Vector3(0.09, 0.09, 0.09), 8, 5)
	k.tube(knee, Vector3(s * 0.125, 0.07, 0.48), 0.068 if child else 0.086, 7, 0.052 if child else 0.07)
	k.paint("33272a", 0.3)
	k.box(Vector3(s * 0.125 - 0.065, 0, 0.38), Vector3(s * 0.125 + 0.065, 0.10, 0.67), 0.03)


## A big sticking plaster, with stars, whose middle is at `at` and whose face is up
static func plaster(k: Kit, at: Transform3D):
	var keep := k.xf
	k.xf = k.xf * at
	k.paint("ff8fb0", 0.3, 0.0, 0.15)
	k.box(Vector3(-0.155, 0.010, -0.058), Vector3(0.155, 0.040, 0.058), 0.012)
	k.ink = false
	k.paint("fff6ea", 0.2, 0.0, 0.25)
	k.crate(Vector3(-0.060, 0.035, -0.050), Vector3(0.060, 0.045, 0.050), "xXYzZ")
	k.paint("ffd23c", 0.2, 0.0, 0.3)
	for x in [-0.108, 0.108]:
		k.decal(Beings.star(0.034), Vector3(x, 0.043, 0), X, -Z, Y)
	k.ink = true
	k.xf = keep


# ---------------------------------------------------------------- what else can be at the end of the road

static func bench(k: Kit, at: Vector3, long := 1.9):
	var keep := k.xf
	k.xf = Transform3D(Basis.IDENTITY, at)
	for j in 4:
		k.paint(Color("8a5832").darkened(0.08 * (j % 2)))
		k.crate(Vector3(-long / 2, 0.36, -0.30 + j * 0.15), Vector3(long / 2, 0.42, -0.17 + j * 0.15), "xXyYzZ")
		if j < 3:
			k.crate(Vector3(-long / 2, 0.54 + j * 0.17, -0.38), Vector3(long / 2, 0.67 + j * 0.17, -0.32), "xXyYzZ")
	k.paint("2c3436")
	for e in [-long / 2 + 0.2, long / 2 - 0.2]:
		k.crate(Vector3(e - 0.05, 0, -0.42), Vector3(e + 0.05, 1.0, -0.345), "xXzZ")
		k.crate(Vector3(e - 0.05, 0, 0.18), Vector3(e + 0.05, 0.36, 0.28), "xXzZ")
	k.xf = keep
	boxes.append([Transform3D(Basis.IDENTITY, at), Vector3(-long / 2, 0.30, -0.30), Vector3(long / 2, 0.42, 0.28)])
	boxes.append([Transform3D(Basis.IDENTITY, at), Vector3(-long / 2, 0.54, -0.38), Vector3(long / 2, 1.0, -0.33)])


## A slide, swings, a climbing arch and a fence behind, round the middle of the plot, on the lawn. x is from house_at()
static func playground() -> Kit:
	var k := Kit.new()
	k.ink = false
	bench(k, Plan.BENCH)
	var y := 0.16
	k.paint("d9b777")                        # bark to fall on
	k.decal(Array(V.arc(0, 0, 1.0, 0, 340, 18)).map(func(p): return Vector2(p.x * 8.0, p.y * 2.9)), Vector3(-0.5, y + 0.005, -14.0), X, Z, Y)
	# the slide, its steps at the back
	var s := Vector3(2.4, y, -14.6)
	k.paint("e0532f", 0, 0, 0.1)
	for z in [-0.55, 0.55]:
		for x in [0.0, 1.1]:
			k.tube(s + Vector3(x, 0, z), s + Vector3(x, 3.5, z), 0.07, 6)
	k.panel(s + Vector3(-0.2, 3.35, -0.75), s + Vector3(1.3, 3.35, -0.75), s + Vector3(0.55, 4.25, 0), s + Vector3(0.55, 4.25, 0), Vector3(0, 0.6, -0.8))
	k.panel(s + Vector3(-0.2, 3.35, 0.75), s + Vector3(1.3, 3.35, 0.75), s + Vector3(0.55, 4.25, 0), s + Vector3(0.55, 4.25, 0), Vector3(0, 0.6, 0.8))
	boxes.append([Transform3D(Basis.IDENTITY, s), Vector3(-0.1, 1.9, -0.6), Vector3(1.2, 3.6, 0.6)])
	k.paint("3a6fb0", 0, 0, 0.1)
	k.crate(s + Vector3(-0.05, 1.95, -0.6), s + Vector3(1.15, 2.1, 0.6), "xXyYzZ")
	k.paint("f0b429", 0, 0, 0.15)
	k.hexa([s + Vector3(-3.4, 0.25, -0.42), s + Vector3(0, 2.0, -0.42), s + Vector3(-3.4, 0.35, -0.42), s + Vector3(0, 2.1, -0.42), s + Vector3(-3.4, 0.25, 0.42), s + Vector3(0, 2.0, 0.42), s + Vector3(-3.4, 0.35, 0.42), s + Vector3(0, 2.1, 0.42)], 0.02)
	for z in [-0.48, 0.44]:
		k.hexa([s + Vector3(-3.45, 0.25, z), s + Vector3(0, 2.0, z), s + Vector3(-3.45, 0.62, z), s + Vector3(0, 2.45, z), s + Vector3(-3.45, 0.25, z + 0.06), s + Vector3(0, 2.0, z + 0.06), s + Vector3(-3.45, 0.62, z + 0.06), s + Vector3(0, 2.45, z + 0.06)], 0.01)
	# two swings
	var w := Vector3(-5.6, y, -14.2)
	k.paint("3f8a78", 0, 0, 0.1)
	for x in [0.0, 3.6]:
		for z in [-0.9, 0.9]:
			k.tube(w + Vector3(x, 0, z), w + Vector3(x, 2.9, 0), 0.06, 6)
	k.tube(w + Vector3(-0.15, 2.9, 0), w + Vector3(3.75, 2.9, 0), 0.06, 6)
	boxes.append([Transform3D(Basis.IDENTITY, w), Vector3(0, 2.8, -0.08), Vector3(3.6, 2.95, 0.08)])
	for x in [0.95, 2.65]:
		k.paint("cfcac0")
		for e in [-0.28, 0.28]:
			k.crate(w + Vector3(x + e - 0.015, 0.65, -0.015), w + Vector3(x + e + 0.015, 2.9, 0.015), "xXZ")
		k.paint("c8372c", 0, 0, 0.1)
		k.crate(w + Vector3(x - 0.34, 0.58, -0.16), w + Vector3(x + 0.34, 0.66, 0.16), "xXyYzZ")
	k.paint("e8dcc2")                        # a fence, and bushes along it
	for i in 44:
		k.crate(Vector3(-9.4 + i * 0.52, y, -18.1), Vector3(-9.16 + i * 0.52, 1.25, -18.04), "xXYZ")
	for h in [0.45, 0.95]:
		k.crate(Vector3(-9.4, h, -18.16), Vector3(13.4, h + 0.1, -18.1), "YZ")
	for i in 9:
		k.paint(Color("566d38").lightened(0.06 * (i % 3)))
		k.ball(Vector3(-9.0 + i * 2.7, 0.8, -19.4), Vector3(1.6, 1.3 + 0.35 * (i % 2), 1.0), 8, 5)
	return k


## The tree the cat is in, with one bare branch that reaches out over the kerb
static func tall_tree() -> Kit:
	var k := Kit.new()
	k.ink = false
	var t := Plan.TREE
	var b := Plan.BRANCH
	k.paint("4b3a2c")                        # earth round its foot
	k.decal(Array(V.arc(0, 0, 1.15, 0, 340, 14)), t + Vector3(0, 0.012, 0), X, Z, Y)
	k.paint("6a4c38")
	k.lathe([Vector2(0.62, 0), Vector2(0.42, 0.5), Vector2(0.34, 2.5), Vector2(0.30, 5.6), Vector2(0.18, 8.0)], 10, Transform3D(Basis.IDENTITY, t))
	k.pipe([t + Vector3(0, 4.9, 0), t.lerp(b, 0.35) * Vector3(1, 0, 1) + Vector3(0, 5.55, 0), t.lerp(b, 0.75) * Vector3(1, 0, 1) + Vector3(0, b.y - 0.17, 0), b + Vector3(0, -0.12, 0), b + (b - t) * Vector3(0.28, 0, 0.28) + Vector3(0, 0.10, 0)], 0.125, 7)
	k.tube(t + Vector3(0, 5.2, 0), t + Vector3(1.9, 7.2, 0.6), 0.16, 7, 0.10)
	k.tube(t + Vector3(0, 5.6, 0), t + Vector3(-1.2, 7.6, -0.9), 0.15, 7, 0.10)
	var balls := [[0.0, 8.2, -0.2, 2.1, "4d6233"], [1.9, 7.7, 0.5, 1.7, "56703a"], [-1.7, 8.1, -0.9, 1.6, "4a6034"], [0.7, 7.9, 1.3, 1.45, "5d763c"], [0.4, 7.6, -1.6, 1.5, "44592f"],
			[1.0, 9.5, 0.2, 1.65, "6b8342"], [-0.8, 9.6, 0.1, 1.55, "64803f"], [0.2, 10.5, 0.0, 1.2, "7d9149"]]
	for c in balls:
		k.paint(c[4])
		k.ball(t + Vector3(c[0], c[1], c[2]), Vector3(c[3], c[3] * 0.82, c[3]), 11, 7)
		c[0] += t.x
		c[1] += t.y
		c[2] += t.z
		boxes.append([Transform3D.IDENTITY, Vector3(c[0], c[1], c[2]) - Vector3.ONE * c[3] * 0.62, Vector3(c[0], c[1], c[2]) + Vector3.ONE * c[3] * 0.62])
	_hollow(k, balls)
	boxes.append([Transform3D(Basis.IDENTITY, t), Vector3(-0.3, 0, -0.3), Vector3(0.3, 7.0, 0.3)])
	return k


## What makes grandpa feel better: a warm blanket over his knees, and a cup of tea beside him
static func comfort() -> Kit:
	var k := Kit.new()
	var tall := Transform3D(Basis.from_scale(Vector3.ONE * 1.08), Vector3.ZERO)
	k.xf = tall
	k.paint("2f7f9a", 0.05, 0.0, 0.05)
	k.taper(Vector3(-0.30, 0.18, -0.10), Vector3(0.30, 0.18, 0.60), Vector3(-0.25, 0.18, -0.08), Vector3(0.25, 0.655, 0.53), 0.05)
	k.ink = false
	for i in 3:
		k.paint(["f0c35a", "e9e2cf", "f0c35a"][i], 0.05, 0.0, 0.1)
		var x := -0.17 + i * 0.17
		k.panel(Vector3(x - 0.03, 0.659, -0.04), Vector3(x + 0.03, 0.659, -0.04), Vector3(x + 0.03, 0.659, 0.49), Vector3(x - 0.03, 0.659, 0.49), Y)
		k.panel(Vector3(x * 1.17 - 0.03, 0.20, 0.603), Vector3(x * 1.17 + 0.03, 0.20, 0.603), Vector3(x + 0.03, 0.61, 0.544), Vector3(x - 0.03, 0.61, 0.544), Z)
	k.ink = true
	k.paint("e9e4d6", 0.9)
	k.lathe([Vector2(0.07, 0.0), Vector2(0.095, 0.02), Vector2(0.105, 0.17), Vector2(0.085, 0.17), Vector2(0.08, 0.13), Vector2(0, 0.13)], 12, Transform3D(Basis.IDENTITY, Vector3(-0.56, 0.39, 0.0)))
	return k


# ---------------------------------------------------------------- far away

## The evening sky in flat bands, as in Monster truck, with long clouds, hills, and the roofs of the rest of the town
static func sky() -> Kit:
	var k := Kit.new()
	k.ink = false
	var ramp := [[0.0, Color("f6c07c")], [0.14, Color("f0a26c")], [0.32, Color("c98a86")], [0.55, Color("7f7f9d")], [1.0, Color("3d5578")]]
	var shade := func(h: float) -> Color:
		for i in ramp.size() - 1:
			if h <= ramp[i + 1][0]:
				return ramp[i][1].lerp(ramp[i + 1][1], (h - ramp[i][0]) / (ramp[i + 1][0] - ramp[i][0]))
		return ramp[-1][1]
	var on := func(a: float, h: float, r: float) -> Vector3: return Vector3(cos(a) * sqrt(1.0 - h * h), h, sin(a) * sqrt(1.0 - h * h)) * r
	var tops := [-0.3, 0.05, 0.10, 0.155, 0.22, 0.30, 0.39, 0.50, 0.64, 0.82, 1.0]
	for i in tops.size() - 1:
		k.paint(shade.call((maxf(0.0, tops[i]) + tops[i + 1]) / 2), 0, 0, 2.0)
		for j in 64:
			var a0 := TAU * j / 64
			var a1 := TAU * (j + 1) / 64
			var w := func(a: float, n: int) -> float: return tops[n] + (0.0 if n == 0 or n == tops.size() - 1 else 0.010 * sin(a * 5.0 + n) + 0.006 * sin(a * 11.0))
			var P := [on.call(a0, w.call(a0, i), 200), on.call(a1, w.call(a1, i), 200), on.call(a1, w.call(a1, i + 1), 200), on.call(a0, w.call(a0, i + 1), 200)]
			k.panel(P[0], P[1], P[2], P[3], -P[0].normalized())
	for c in [[0.20, 0.17, 0.22, 0.013], [0.30, 0.19, 0.12, 0.015], [-0.42, 0.25, 0.20, 0.014], [-0.02, 0.33, 0.16, 0.015], [-1.35, 0.20, 0.25, 0.014], [-1.75, 0.27, 0.20, 0.015], [-1.60, 0.29, 0.10, 0.016], [-1.05, 0.35, 0.16, 0.015], [-2.2, 0.16, 0.2, 0.012]]:
		k.paint(shade.call(c[1]).lerp(Color("ffdcae"), 0.55), 0, 0, 2.0)
		var hub: int = k._p(on.call(c[0], c[1], 196), Vector3.UP)
		var rim := []
		for t in 40:
			var q := Vector2(cos(TAU * t / 40), sin(TAU * t / 40))
			rim.append(k._p(on.call(c[0] + q.x * c[2], c[1] + (q.y - 0.3 * sin(q.x * 5.0 + c[0] * 9.0)) * c[3], 196), Vector3.UP))
		for t in 40:
			var q2: Vector3 = k.v[rim[t]]
			k.ix.append_array([hub, rim[t], rim[(t + 1) % 40], hub, rim[(t + 1) % 40], rim[t]])
	# hills, then roofs, nearer and darker
	for l in [[192.0, 0.075, Color("b98a80"), 1.0], [188.0, 0.050, Color("94737a"), 2.3]]:
		k.paint(l[2], 0, 0, 2.0)
		for j in 96:
			var h := func(n: int) -> float: return l[1] * (0.62 + 0.25 * sin(n * TAU / 96 * 6.0 + l[3]) + 0.13 * sin(n * TAU / 96 * 15.0 * 1.0 + l[3]))
			var a0 := TAU * j / 96
			var a1 := TAU * (j + 1) / 96
			k.panel(on.call(a0, -0.1, l[0]), on.call(a1, -0.1, l[0]), on.call(a1, h.call((j + 1) % 96), l[0]), on.call(a0, h.call(j), l[0]), -on.call(a0, 0.0, 1.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var a := 0.0
	while a < TAU:
		var w := rng.randf_range(0.018, 0.05)
		var h := rng.randf_range(0.018, 0.050) + (0.035 if rng.randf() < 0.10 else 0.0)
		k.paint(Color("755f6c").lerp(Color("85697a"), rng.randf()), 0, 0, 2.0)
		k.panel(on.call(a, -0.1, 184), on.call(a + w, -0.1, 184), on.call(a + w, h, 184), on.call(a, h, 184), -on.call(a, 0.0, 1.0))
		if rng.randf() < 0.5:
			k.panel(on.call(a, h, 184), on.call(a + w, h, 184), on.call(a + w * 0.5, h + w * 0.35, 184), on.call(a + w * 0.5, h + w * 0.35, 184), -on.call(a, 0.0, 1.0))
		k.paint("ffce85", 0, 0, 2.0)
		for i in int(w / 0.010):
			if rng.randf() < 0.5:
				var b := a + 0.005 + i * 0.010
				k.panel(on.call(b, h - 0.010, 183), on.call(b + 0.003, h - 0.010, 183), on.call(b + 0.003, h - 0.005, 183), on.call(b, h - 0.005, 183), -on.call(a, 0.0, 1.0))
		a += w
	return k


## Everything that was `solid`, as one shape that's only ever seen as a shadow
static func shadows() -> Mesh:
	var k := Kit.new()
	k.ink = false
	for b in boxes:
		k.xf = b[0]
		k.crate(b[1], b[2], "xXYzZ")
	return k.mesh() if boxes.size() else null


# ---------------------------------------------------------------- the room with the phone

const DESK := 1.0


static func office() -> Kit:
	var k := Kit.new()
	k.ink = false
	var wall := Color("35605f")
	k.paint(wall)                            # round a window, through which the evening sky shows
	k.crate(Vector3(-9, 0, -2.5), Vector3(-3.5, 5, -2.2), "XZ")
	k.crate(Vector3(-1.0, 0, -2.5), Vector3(9, 5, -2.2), "xZ")
	k.crate(Vector3(-3.5, 0, -2.5), Vector3(-1.0, 1.45, -2.2), "YZ")
	k.crate(Vector3(-3.5, 3.5, -2.5), Vector3(-1.0, 5, -2.2), "yZ")
	k.paint(wall.darkened(0.22))             # boards below
	k.crate(Vector3(-9, 0, -2.2), Vector3(9, 1.30, -2.16), "YZ")
	k.paint("c9a66b")
	k.crate(Vector3(-9, 1.30, -2.2), Vector3(9, 1.38, -2.10), "yYZ")
	k.paint("ead9b6")
	k.crate(Vector3(-3.66, 1.33, -2.22), Vector3(-0.84, 1.47, -2.02), "xXYyZ")
	k.crate(Vector3(-3.64, 3.48, -2.2), Vector3(-0.86, 3.62, -2.08), "xXyYZ")
	for x in [-3.62, -1.02]:
		k.crate(Vector3(x, 1.45, -2.2), Vector3(x + 0.14, 3.5, -2.1), "xXZ")
	k.crate(Vector3(-2.28, 1.45, -2.4), Vector3(-2.21, 3.5, -2.3), "xXZ")
	k.crate(Vector3(-3.5, 2.55, -2.4), Vector3(-1.0, 2.62, -2.3), "yYZ")
	k.paint("4f6138")                      # a hedge outside
	for i in 9:
		k.ball(Vector3(-9.0 + i * 0.95, 0.9, -7.0 - 0.3 * (i % 2)), Vector3(0.8, 0.75 + 0.12 * (i % 3), 0.7), 8, 5)
	# a map of the town, with pins
	k.paint("8a5a34")
	k.crate(Vector3(0.95, 1.55, -2.2), Vector3(3.55, 3.45, -2.1), "xXyYZ")
	var o := Vector3(1.05, 1.65, -2.09)
	k.paint("ecdcb4")
	k.decal([Vector2(0, 0), Vector2(2.4, 0), Vector2(2.4, 1.7), Vector2(0, 1.7)], o, X, Y, Z)
	var put := func(c: String, pts: Array, up: float):
		k.paint(c)
		k.decal(pts, o + Vector3(0, 0, up), X, Y, Z)
	put.call("9dbb74", [Vector2(0.08, 1.0), Vector2(0.72, 1.1), Vector2(0.66, 1.62), Vector2(0.08, 1.62)], 0.005)
	put.call("9dbb74", [Vector2(1.55, 0.08), Vector2(2.32, 0.08), Vector2(2.32, 0.55), Vector2(1.70, 0.46)], 0.005)
	put.call("7fb0c4", [Vector2(0.0, 0.30), Vector2(0.8, 0.42), Vector2(1.35, 0.12), Vector2(1.5, 0.0), Vector2(1.75, 0.0), Vector2(1.45, 0.28), Vector2(0.85, 0.60), Vector2(0.0, 0.50)], 0.006)
	for r in [[0, 0.78, 2.4, 0.90], [0, 1.36, 2.4, 1.45]]:
		put.call("fbf3de", V.rect(r[0], r[1], r[2], r[3]), 0.008)
	for x in [0.86, 1.48, 2.02]:
		put.call("fbf3de", V.rect(x, 0.0 if x < 1 else 0.5, x + 0.09, 1.7), 0.008)
	for b in [[1.06, 1.02, "c9814e"], [1.24, 1.06, "b0604a"], [1.66, 1.02, "8a93a8"], [1.84, 1.0, "c9814e"], [2.18, 1.04, "b0604a"], [1.08, 1.50, "8a93a8"], [1.68, 1.50, "b0604a"], [2.16, 1.5, "c9814e"], [0.24, 0.60, "b0604a"], [1.10, 0.56, "8a93a8"]]:
		put.call(b[2], V.rect(b[0], b[1], b[0] + 0.14, b[1] + 0.13), 0.010)
	for b in [[0.90, 1.40, "d03a26"], [2.06, 0.84, "e8a11c"], [1.52, 0.84, "2f6fc4"]]:
		k.paint(b[2], 0, 0, 0.25)
		k.ball(o + Vector3(b[0], b[1], 0.10), Vector3(0.075, 0.075, 0.075), 10, 6)
	return k


## The desk takes shadows, so it's drawn as the ground is. Its boards run along x
static func desk() -> Kit:
	var k := Kit.new()
	k.ink = false
	var c := Color("8a5832")
	for i in 7:
		k.paint(c.darkened(0.06 * ((i * 2) % 3)), 1.0)
		k.panel(Vector3(-7, DESK, -1.5 + i * 0.7), Vector3(7, DESK, -1.5 + i * 0.7), Vector3(7, DESK, -0.815 + i * 0.7), Vector3(-7, DESK, -0.815 + i * 0.7), Y)
	k.paint(c.darkened(0.5), 0.3)
	k.panel(Vector3(-7, DESK - 0.004, -1.5), Vector3(7, DESK - 0.004, -1.5), Vector3(7, DESK - 0.004, 3.4), Vector3(-7, DESK - 0.004, 3.4), Y)
	return k


## A big red telephone of the old kind, on y = 0. The handset is apart, as it jumps when it rings
static func phone() -> Kit:
	var k := Kit.new()
	var red := Color("c8261c")
	k.paint("2a2024", 0.4)
	k.box(Vector3(-0.84, 0, -0.56), Vector3(0.84, 0.07, 0.70), 0.03)
	k.paint(red, 0.95)
	k.taper(Vector3(-0.86, 0.06, -0.56), Vector3(0.86, 0.06, 0.72), Vector3(-0.52, 0.06, -0.44), Vector3(0.52, 0.72, 0.02), 0.07)
	for s in [-1.0, 1.0]:                    # what the handset lies on
		k.box(Vector3(s * 0.43 - 0.10, 0.68, -0.44), Vector3(s * 0.43 + 0.10, 0.80, -0.02), 0.03)
		k.box(Vector3(s * 0.43 - 0.10, 0.76, -0.46), Vector3(s * 0.43 + 0.10, 0.93, -0.38), 0.03)
		k.box(Vector3(s * 0.43 - 0.10, 0.76, -0.08), Vector3(s * 0.43 + 0.10, 0.93, 0.0), 0.03)
	# the dial, on the slope
	var up := Vector3(0, 0.70, 0.66).normalized()
	var at := Transform3D(Basis(X, up, X.cross(up)), Vector3(0, 0.36, 0.385))
	k.paint(V.STEEL, 1.0, 0.6)
	k.lathe([Vector2(0.345, 0), Vector2(0.345, 0.045), Vector2(0.31, 0.055), Vector2(0, 0.055)], 24, at)
	k.ink = false
	k.paint(V.CREAM, 0.6, 0.0, 0.1)
	k.lathe([Vector2(0.30, 0.050), Vector2(0.30, 0.068), Vector2(0, 0.068)], 24, at)
	k.paint("2a2024", 0.3)
	for i in 10:
		var a := TAU * i / 11.5 + 0.9
		k.lathe([Vector2(0.046, 0.066), Vector2(0.046, 0.073), Vector2(0, 0.073)], 9, at * Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.215, 0, sin(a) * 0.215)))
	k.paint(V.GOLD, 0.8, 0.0, 0.1)
	k.lathe([Vector2(0.11, 0.066), Vector2(0.10, 0.085), Vector2(0, 0.085)], 16, at)
	k.ink = true
	# the curly cord
	k.paint("2a2024", 0.5)
	var pts := []
	for i in 91:
		var u := i / 90.0
		var mid := Vector3(-0.80, 0.16, 0.0).lerp(Vector3(-1.34, 0.12, 0.42), sin(u * PI * 0.5)) if u < 0.5 else Vector3.ZERO
		mid = Vector3(-0.74 - 0.72 * sin(u * PI), 0.14 + 0.74 * u * u, 0.10 + 0.50 * sin(u * PI) - 0.30 * u)
		var a := u * TAU * 11.0
		pts.append(mid + Vector3(sin(a) * 0.03, cos(a) * 0.075, sin(a) * 0.06))
	k.pipe(pts, 0.026, 5)
	return k


## Its middle is at the origin, and it lies along x
static func handset() -> Kit:
	var k := Kit.new()
	k.paint("c8261c", 0.95)
	var bar := []
	for i in 13:
		var u := i / 6.0 - 1.0
		bar.append(Vector3(u * 0.74, 0.17 - 0.20 * u * u, 0))
	k.pipe(bar, 0.115, 10)
	for s in [-1.0, 1.0]:
		k.paint("c8261c", 0.95)
		k.lathe([Vector2(0, 0.13), Vector2(0.14, 0.11), Vector2(0.215, 0.0), Vector2(0.235, -0.13), Vector2(0.21, -0.17), Vector2(0, -0.17)], 16, Transform3D(Basis(Z, s * 0.16), Vector3(s * 0.76, 0.0, 0)), 0.3)
		k.paint("2a2024", 0.4)
		k.lathe([Vector2(0.17, -0.165), Vector2(0.17, -0.19), Vector2(0, -0.19)], 14, Transform3D(Basis(Z, s * 0.16), Vector3(s * 0.76, 0.0, 0)))
	return k


## What lies on the desk beside it: a fire helmet, and a mug
static func desk_things() -> Kit:
	var k := Kit.new()
	var at := Transform3D(Basis(Y, 0.5) * Basis(X, 0.06), Vector3(1.78, 0.02, -0.35))
	k.paint("dc9a1c", 0.95)
	k.lathe([Vector2(0.66, 0.0), Vector2(0.68, 0.05), Vector2(0.47, 0.13), Vector2(0.44, 0.34), Vector2(0.30, 0.56), Vector2(0, 0.66)], 20, at * Transform3D(Basis.from_scale(Vector3(0.88, 1, 1.12)), Vector3.ZERO), 0.5)
	k.xf = at
	k.box(Vector3(-0.045, 0.42, -0.44), Vector3(0.045, 0.72, 0.36), 0.03)
	k.paint("b8281f", 0.8)
	k.hexa([Vector3(-0.13, 0.16, 0.50), Vector3(0.13, 0.16, 0.50), Vector3(-0.17, 0.50, 0.38), Vector3(0.17, 0.50, 0.38), Vector3(-0.13, 0.16, 0.56), Vector3(0.13, 0.16, 0.56), Vector3(-0.17, 0.50, 0.44), Vector3(0.17, 0.50, 0.44)], 0.02)
	k.xf = Transform3D(Basis(Y, 0.4), Vector3(-2.15, 0.0, 0.10))
	k.paint("2f6fa8", 0.9)
	k.lathe([Vector2(0.22, 0.0), Vector2(0.24, 0.05), Vector2(0.24, 0.50), Vector2(0.20, 0.50), Vector2(0.20, 0.40), Vector2(0, 0.40)], 16)
	k.pipe([Vector3(0.22, 0.42, 0), Vector3(0.36, 0.42, 0), Vector3(0.42, 0.30, 0), Vector3(0.38, 0.16, 0), Vector3(0.22, 0.10, 0)], 0.035, 7)
	k.xf = Transform3D.IDENTITY
	return k


# ---------------------------------------------------------------- all of it, for the bake

## Drops what's hidden inside the other balls of a tree's crown, and its underside that nobody is low enough to see
static func _hollow(k: Kit, balls: Array):
	var out := PackedInt32Array()
	for i in range(0, k.ix.size(), 3):
		var inside := false
		for b in balls:
			var r := Vector3(b[3], b[3] * 0.82, b[3]) * 0.96
			if range(3).all(func(j): return ((k.v[k.ix[i + j]] - Vector3(b[0], b[1], b[2])) / r).length() < 0.97):
				inside = true
				break
		if not inside:
			out.append_array(k.ix.slice(i, i + 3))
	k.ix = out


## Everybody there is: [how tall, skin, hair, top, legs, what they wear, and the rest as person() takes it]
const CAST := {
	dad = [1.72, "c98f68", "3a2a22", "b5762a", "3f4a63", "jumper", {}],
	mum = [1.64, "a8714d", "2a1d1a", "9c3a3a", "000000", "dress", {}],
	kid = [1.12, "b98058", "33231d", "2f7f78", "5a4a3a", "kid", {}],
	girl = [1.18, "8a5a3c", "1d1514", "d9a032", "000000", "dress", {}],
	boy = [1.14, "d3a07a", "7a4a26", "c0452f", "39506e", "kid", {}],
	crew = [1.80, "8a5a3c", "1d1514", "2b3148", "2b3148", "crew", {}],
	hurt = [1.16, "b98058", "33231d", "3f78b8", "4a4150", "kid", {sit = 1, arms = "lap", sad = 1}],
	better = [1.16, "b98058", "33231d", "3f78b8", "4a4150", "kid", {plaster = 1}],
	poorly = [1.66, "d6a582", "dcd8d0", "7a8a5c", "5b5148", "jumper", {sit = 1, arms = "lap", sad = 1, scarf = 1, ill = 1}],
	well = [1.66, "d6a582", "dcd8d0", "7a8a5c", "5b5148", "jumper", {sit = 1, scarf = 1}],
	medic = [1.74, "a8714d", "2a1d1a", "2f8a5c", "24463a", "medic", {walk = 1, arms = "down", bag = 1}],
	officer = [1.78, "c98f68", "3a2a22", "2f4f8f", "22304f", "officer", {walk = 1, arms = "down"}]}
## Where the ones stand that aren't in Plan.PLACES as people. The walkers turn every way, so they're whole
const SEATED := {hurt = "playground", better = "playground", poorly = "cottage", well = "cottage"}


## Everybody, as {who: [mesh, outline, shadow]}, without what nobody sees of them where they stand
static func cast() -> Dictionary:
	var o := {}
	for who in CAST:
		var p: Array = CAST[who]
		var big: float = p[0] * 1.12
		var k := person(big, Color(p[1]), Color(p[2]), Color(p[3]), Color(p[4]), p[5], p[6])
		var from := []
		var h := Vector3(Plan.house_at(), 0, 0)
		for place in Plan.PLACES:
			var at := []
			for q in Plan.PLACES[place].people:
				if q[0] == who:
					at.append([Vector3(q[1], 0.16, q[2]), q[3]])
			if SEATED.get(who, "") == place:
				at.append([Plan.BENCH, 0.0])
				at.append([Plan.BENCH + Vector3(0.1, 0, 0.9), 0.0])
			for q in at:
				for v in Plan.around(place):
					for turn in [-0.35, 0.0, 0.35]:
						from.append((v[0] - h - q[0]) * Basis(Y, q[1] + turn))
		if not p[6].has("walk"):
			k.trim(from, 0.25)
		var s := Kit.new()
		s.ink = false
		var low := Vector3(0, -SIT, 0) if p[6].has("sit") else Vector3.ZERO
		s.xf = Transform3D(Basis.from_scale(Vector3.ONE * big / 1.75), Vector3.ZERO)
		s.crate(Vector3(-0.17, 0.02 - low.y, -0.08) + low, Vector3(0.17, 1.40, 0.08) + low, "xXyYzZ")
		s.ball(Vector3(0, 1.62, 0) + low, Vector3(0.11, 0.15, 0.11), 6, 4)
		if p[6].has("sit"):
			s.crate(Vector3(-0.19, 0.02, 0.40), Vector3(0.19, 0.58, 0.52), "xXyYzZ")
		o[who] = [k.mesh(true), k.ink_mesh(), s.mesh()]
	return o


const PARTS := 9


## The street and everything that stands still on it
static func whole_street() -> Dictionary:
	boxes.clear()
	var x0 := Plan.X0
	var x1 := Plan.X1
	var h := Plan.house_at()
	var from := Plan.views("street")
	var o := {fixed = [], trees = [], posts = [], lamps = []}
	for k in street(x0, x1, h):
		if k.trim(from).ix.size():           # some stand behind every camera
			o.fixed.append(k.mesh())
	var n := boxes.size()
	var k := house()
	var street_boxes := boxes.slice(0, n)    # the house's shadow is its own, as it isn't at every place
	boxes = boxes.slice(n)
	o.house_shade = shadows()
	var near := []
	for v in from:
		near.append([v[0] - Plan.house()] + v.slice(1))
	o.house = k.trim(near).mesh()
	for n_ in 7:
		var some: Kit = bits(x0 + n_ * 32.0, minf(x0 + n_ * 32.0 + 28.1, x1), h).trim(from)
		if some.ix.size():
			o.fixed.append(some.mesh())
	boxes = street_boxes
	o.shade = shadows()
	boxes = []
	o.ground = ground(x0, x1, h).trim(from).mesh()
	# trees and lamps take turns along both kerbs, and more trees stand in the park
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	for i in PARTS + 1:                      # in short stretches, so that those out of sight aren't drawn. The last is the park
		o.trees.append([])
		o.posts.append([])
	var x := x0 + 3.0
	var i := 0
	while x < x1:
		for s in [-1.0, 1.0]:
			var part := clampi(int((x - x0) / (x1 - x0) * PARTS), 0, PARTS - 1)
			var near_house: bool = s < 0 and absf(x - h) < 9.0
			# none on the right where the camera looks at the house from, and no lamps there at all: they'd hide the traffic
			if s > 0 and (i % 2 or absf(x - h) < 30.0):
				continue
			if s > 0 or i % 2 == 0:
				if not near_house:
					o.trees[part].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.85, 1.05) * (0.8 if s > 0 else 1.0)), Vector3(x, 0.15, 9.1 if s > 0 else -7.9)))
			elif not near_house:
				o.posts[part].append(Transform3D(Basis(Vector3.UP, 0.0 if s < 0 else PI), Vector3(x, 0.15, s * 7.3)))
				o.lamps.append(Vector3(x, 5.4, s * 5.95))
		x += 8.0
		i += 1
	for m in 26:
		o.trees[PARTS].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(1.1, 1.7)), Vector3(h + rng.randf_range(-20, 32), 0.1, rng.randf_range(27, 48))))
	# no camera ever looks that way, so the park's are only counted when one does
	o.trees[PARTS] = o.trees[PARTS].filter(func(t): return from.any(func(v): return -(v[0] - t.origin).dot(v[3]) > 0.0 and absf((v[0] - t.origin).dot(v[1])) < 6.0 - (v[0] - t.origin).dot(v[3]) * v[4]))
	for p in [[-9.0, -19.0, 1.5], [8.5, -19.0, 1.4], [12.4, -15.5, 1.15], [-3.0, -26.0, 1.7], [5.0, -26.5, 1.8], [14.0, -24.0, 1.6], [-8.0, -25.0, 1.4]]:
		o.trees[PARTS].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * p[2]), Vector3(h + p[0], 0.1, p[1])))
	o.tree = tree().mesh()
	o.tree_far = tree(true).mesh()
	o.tree_shade = tree_shade().mesh()
	o.lamp = lamp().mesh()
	o.cast = cast()
	# what stands at each place, round house_at()
	var round_ := from.map(func(v): return [v[0] - Vector3(h, 0, 0)] + v.slice(1))
	for p in [["playground", playground], ["tall_tree", tall_tree], ["cottage", seat]]:
		boxes = []
		var made: Kit = p[1].call().trim(round_)
		o[p[0]] = [made.mesh(), shadows()]
	o.comfort = comfort().meshes()
	o.stuck = stuck().meshes()
	for a in ["cat", "dog"]:
		o[a] = Beings.make(a).meshes() + [Beings.shade(a).mesh()]
	o.ladder = [V.ladder(false).meshes(), V.ladder(true).meshes()]
	return o


static func seat() -> Kit:
	var k := Kit.new()
	k.ink = false
	bench(k, Plan.BENCH)
	return k


## The plaster by itself, for the knee of somebody who sits
static func stuck() -> Kit:
	var k := Kit.new()
	plaster(k, Transform3D(Basis.from_scale(Vector3.ONE * 1.16 * 1.12 / 1.75) * Basis(X, 1.05), Vector3.ZERO))
	return k


static func tree_shade() -> Kit:
	var k := Kit.new()
	k.ink = false
	k.ball(Vector3(0, 3.9, 0), Vector3(1.75, 1.75, 1.7), 8, 5)
	k.crate(Vector3(-0.13, 0, -0.13), Vector3(0.13, 2.6, 0.13), "xXzZ")
	return k


## The fire station and its yard, and the frames that are lit up on the ground
static func yard() -> Dictionary:
	var from := Plan.views("station").map(func(v): return [v[0] - Plan.STATION] + v.slice(1))
	var deep := Vector3(0, 0, -7.5)
	var o := {station = station().trim(from.map(func(v): return [v[0] - deep] + v.slice(1))).mesh(), at = deep,
		forecourt = forecourt().trim(from).mesh(), frames = [], trees = []}
	for i in 3:
		o.frames.append(frame([9.9, 8.0, 6.4][i], [3.6, 3.5, 2.9][i], 0.24).mesh())
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	for p in [[-21, -4], [-19, -13], [-26, -9], [-24, -18], [13.5, -6], [16.5, -10], [20, -5], [15, -17], [23, -13], [27, -8], [19, -20]]:
		o.trees.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(1.0, 1.35)), Vector3(p[0], 0, p[1])))
	var k := Kit.new()                       # the beam over the one that's chosen: a cone of light, brightest at the top
	k.ink = false
	k.paint("ffffff")
	k.lathe([Vector2(3.6, 0), Vector2(0.5, 9.5)], 24)
	o.beam = k.mesh()
	return o


static func room() -> Dictionary:
	var from := Plan.views("ring").map(func(v): return [v[0] - Plan.OFFICE] + v.slice(1))
	var o := {office = office().trim(from).mesh(), desk = desk().trim(from).mesh()}
	for a in ["duck", "frog"]:               # also in the yard, for the celebration
		o[a] = Beings.make(a).meshes() + [Beings.shade(a).mesh()]
	for w in [["phone", phone()], ["handset", handset()], ["things", desk_things()]]:
		o[w[0]] = w[1].trim(from.map(func(v): return v[0] - Vector3(0, DESK, 0)), 0.2).meshes()
	return o


static func heaven() -> Mesh:
	return sky().trim(Plan.views("sky"), 0.3).mesh()
