extends RefCounted
## The board itself: squares of grass, ponds, holes, the slab they're cut into, the table, and every piece of road. All in
## metres, a square being 1 across, with its middle at 0 and the top of the grass at y = 0.

const Kit := preload("res://scripts/kit.gd")
const GRASS := Color(1, 1, 1, 1)         # a square's own green goes on top of this
const DIRT := Color("8d6440", 0.8)
const DIRT_D := Color("5f412a", 0.8)
const CLAY := Color("a9744a", 0.8)
const SAND := Color("d9bd86", 0.8)
const STONE := Color("8b8078", 0.8)
const WOOD := Color("b78a58", 0.4)
const DEEP := Color("2c7f8f", 0.6)
const SHOAL := Color("79c4b6", 0.6)

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var ix := PackedInt32Array()
var road := false
var rng := RandomNumberGenerator.new()


## A triangle or more, fan-wise, facing up unless told otherwise. cc: one colour or one for each corner
func face(pts: Array, cc, nn := Vector3.UP):
	var base := v.size()
	for i in pts.size():
		v.append(pts[i])
		n.append(nn)
		c.append(cc[i] if cc is Array else cc)
	for i in range(1, pts.size() - 1):
		var cr: Vector3 = (pts[i] - pts[0]).cross(pts[i + 1] - pts[0])
		if cr.length_squared() < 1e-12:
			continue
		ix.append_array([base, base + i, base + i + 1] if cr.dot(nn) < 0.0 else [base, base + i + 1, base + i])


## A strip between two lines of points, each with its height and colour
func strip(a: Array, b: Array, ya: float, yb: float, ca: Color, cb: Color, closed := false, out := 0.0):
	for i in a.size() - (0 if closed else 1):
		var j := (i + 1) % a.size()
		var p := [Vector3(a[i].x, ya, a[i].y), Vector3(a[j].x, ya, a[j].y), Vector3(b[j].x, yb, b[j].y), Vector3(b[i].x, yb, b[i].y)]
		var nn: Vector3 = (p[1] - p[0]).cross(p[3] - p[0])
		if nn.length_squared() < 1e-12:
			nn = (p[2] - p[1]).cross(p[3] - p[1])
		nn = nn.normalized()
		if out == 0.0:
			if nn.y < 0.0:
				nn = -nn
		else:
			var side := Vector3((a[i].x + a[j].x) / 2, 0, (a[i].y + a[j].y) / 2) * out
			if nn.dot(side) < 0.0:
				nn = -nn
		face(p, [ca, ca, cb, cb], nn)


func mesh() -> ArrayMesh:
	return Kit.surface(v, n, c, uv if uv else _none(), ix, uv2 if uv2 else null)


func _none() -> PackedVector2Array:
	var u := PackedVector2Array()
	u.resize(v.size())
	return u


## The little picture the shaders take their grain from: flock, grit, wood and glints
static func grain() -> ImageTexture:
	var many := []
	for k in 5:
		var f := FastNoiseLite.new()
		f.seed = 7 + k
		f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		f.fractal_type = FastNoiseLite.FRACTAL_FBM if k != 4 else FastNoiseLite.FRACTAL_NONE
		f.fractal_octaves = 3
		f.frequency = [0.11, 0.16, 0.02, 0.035, 0.30][k]
		many.append(f.get_seamless_image(256, 256))
	var im := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 4
	for y in 256:
		for x in 256:
			var g: float = (many[0].get_pixel(x, y).r - 0.5) * 0.42 + (many[4].get_pixel(x, y).r - 0.5) * 0.30
			var e: float = (many[1].get_pixel(x, y).r - 0.5) * 0.50 + rnd.randf_range(-0.05, 0.05)
			if rnd.randf() < 0.012:
				e += rnd.randf_range(-0.16, 0.18)
			var wood: float = (many[1].get_pixel((x / 8) % 256, y).r - 0.5) * 0.24 + (many[2].get_pixel((x / 4) % 256, (y * 3) % 256).r - 0.5) * 0.22
			im.set_pixel(x, y, Color(0.5 + g * 0.5, 0.5 + e * 0.5, 0.5 + wood * 0.5, many[3].get_pixel(x, y).r))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


# ---------------------------------------------------------------- squares

const G := 0.022                         # half the groove between two squares


static func _sq(a: float) -> Array:
	return [Vector2(-a, -a), Vector2(a, -a), Vector2(a, a), Vector2(-a, a)]


func _groove():
	strip(_sq(0.5), _sq(0.5 - G), 0.0, 0.0, Color(0.70, 0.72, 0.66), Color(0.74, 0.76, 0.70), true)
	strip(_sq(0.5 - G), _sq(0.5 - G * 1.9), 0.0, 0.0, Color(1.08, 1.08, 1.02), Color(1.0, 1.0, 1.0), true)


static func grass() -> ArrayMesh:
	var l := new()
	l._groove()
	l.face(l._sq(0.5 - G * 1.9).map(func(p): return Vector3(p.x, 0, p.y)), GRASS)
	return l.mesh()


## A hole in the ground: torn turf, a lip of earth, and layers going down into the dark
static func hole() -> ArrayMesh:
	var l := new()
	l._groove()
	l.rng.seed = 3
	var count := 24
	var rim := []
	var lip := []
	var down := []
	var deep := []
	var edge := []
	for i in count:
		var a := TAU * i / count
		var k := 1.0 + l.rng.randf_range(-0.05, 0.05)
		var d := Vector2(cos(a), sin(a))
		var far := (0.5 - G * 1.9) / maxf(absf(d.x), absf(d.y))
		edge.append(d * far)
		rim.append(d * minf(0.435 * k, far))
		lip.append(d * 0.375 * k)
		down.append(d * 0.345 * k)
		deep.append(d * 0.30)
	l.strip(edge, rim, 0.0, 0.0, GRASS, GRASS, true)
	for i in 4:                          # the corners, which the ring cuts across
		var s := l._sq(0.5 - G * 1.9)
		var p: Vector2 = s[i]
		var near := edge.duplicate()
		near.sort_custom(func(a, b): return a.distance_squared_to(p) < b.distance_squared_to(p))
		if near[0].distance_to(p) > 0.001:
			l.face([Vector3(p.x, 0, p.y), Vector3(near[0].x, 0, near[0].y), Vector3(near[1].x, 0, near[1].y)], GRASS)
	l.strip(rim, lip, 0.022, 0.012, Color("a8784a", 0.8), Color("8d6440", 0.8), true)
	l.strip(rim, rim, 0.0, 0.022, Color("7a5434", 0.8), Color("a8784a", 0.8), true, 1.0)
	l.strip(lip, down, 0.012, -0.10, Color("7a5232", 0.8), Color("61402a", 0.8), true, -1.0)
	l.strip(down, down, -0.10, -0.16, Color("8a5c3c", 0.8), Color("6b4630", 0.8), true, -1.0)
	l.strip(down, deep, -0.16, -0.42, Color("463024", 0.8), Color("1f1512", 0.8), true, -1.0)
	l.face(deep.map(func(p): return Vector3(p.x, -0.42, p.y)), Color("1a1210", 0.2))
	return l.mesh()


## A quarter of a pond's square, the one towards +x and +z. The bank follows one of five lines: round the outside of a corner,
## straight along x (the water goes on that way), straight along z, round the inside of a corner, or nowhere.
const BANK := 0.085


static func pond(kind: String) -> ArrayMesh:
	var l := new()
	var b := 0.5 - BANK
	var line := []                       # the bank, from the x side round to the z side
	var back := []                       # and the edge of the square behind it
	match kind:
		"outer":
			var r := 0.27
			line = [Vector2(b, 0)]
			for i in 7:
				var a := PI / 2 * i / 6
				line.append(Vector2(b - r + cos(a) * r, b - r + sin(a) * r))
			line.append(Vector2(0, b))
			back = [Vector2(0.5, 0), Vector2(0.5, 0.18), Vector2(0.5, 0.30), Vector2(0.5, 0.40), Vector2(0.5, 0.5), Vector2(0.40, 0.5), Vector2(0.30, 0.5), Vector2(0.18, 0.5), Vector2(0, 0.5)]
		"along_x":
			for i in 5:
				line.append(Vector2(0.5 - 0.125 * i, b))
				back.append(Vector2(0.5 - 0.125 * i, 0.5))
		"along_z":
			for i in 5:
				line.append(Vector2(b, 0.125 * i))
				back.append(Vector2(0.5, 0.125 * i))
		"inner":
			for i in 5:
				var a := PI / 2 * i / 4
				line.append(Vector2(0.5 - cos(PI / 2 - a) * BANK, 0.5 - sin(PI / 2 - a) * BANK))
				back.append(Vector2(0.5, 0.5))
	var y := -0.075
	var bed := [Vector3(0, y, 0)]
	if kind == "full":
		l.face([Vector3(0, y, 0), Vector3(0.5, y, 0), Vector3(0.5, y, 0.5), Vector3(0, y, 0.5)], DEEP)
		return l.mesh()
	l.strip(back, line, 0.0, 0.0, Color(0.86, 0.88, 0.80), GRASS)
	# the bank: a lip of sand, then down to the water
	var step := func(by: float) -> Array:
		var out := []
		for i in line.size():
			var t: Vector2 = (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized().orthogonal()
			if t.dot(line[i] - Vector2(0.0, 0.0)) > 0.0:
				t = -t
			if kind == "inner":
				t = (line[i] - Vector2(0.5, 0.5)).normalized()
			if i == 0 and kind != "along_z" and kind != "outer" or i == line.size() - 1 and kind != "along_x" and kind != "outer":
				pass
			out.append(line[i] + t * by)
		return out
	var toe: Array = step.call(0.030)
	var wet: Array = step.call(0.055)
	var clear: Array = step.call(0.15)
	l.strip(line, toe, 0.0, -0.030, SAND, Color("b8925c", 0.8), false, -1.0 if kind != "inner" else -1.0)
	l.strip(toe, wet, -0.030, y, Color("9c7748", 0.8), Color("6f5636", 0.8), false, -1.0)
	l.strip(wet, clear, y, y, SHOAL, DEEP)
	# the rest of the quarter
	var rest := [Vector2(0, 0)]
	match kind:
		"outer": rest = [Vector2(0, 0)] + clear
		"along_x": rest = [Vector2(0, 0), Vector2(0.5, 0)] + clear
		"along_z": rest = [Vector2(0, 0)] + clear + [Vector2(0, 0.5)]
		"inner": rest = [Vector2(0, 0), Vector2(0.5, 0)] + clear + [Vector2(0, 0.5)]
	l.face(rest.map(func(p): return Vector3(p.x, y, p.y)), DEEP)
	return l.mesh()


# ---------------------------------------------------------------- the slab and the table

const SIDE := 1.0                        # grass outside the squares: left and right, behind, in front
const BACK := 1.12
const NEAR := 1.10
const THICK := 0.34


static func slab(cols: int, rows: int) -> ArrayMesh:
	var l := new()
	l.rng.seed = 11
	var x := cols / 2.0
	var z := rows / 2.0
	var green := Color("8f9a50").lerp(Color("9aa55a"), 0.4)
	green.a = 0.8
	var inner := [Vector2(-x, -z), Vector2(x, -z), Vector2(x, z), Vector2(-x, z)]
	var o := [-x - SIDE, -z - BACK, x + SIDE, z + NEAR]
	var r := 0.30
	# the grass round the outside, in pieces so that its greens can wander
	var nx := cols + 2
	var nz := rows + 2
	var xs := [o[0]]
	for i in cols + 1:
		xs.append(-x + i)
	xs.append(o[2])
	var zs := [o[1]]
	for i in rows + 1:
		zs.append(-z + i)
	zs.append(o[3])
	var tone := {}
	var shade := func(px: float, pz: float) -> Color:
		var k := "%.2f,%.2f" % [px, pz]
		if not tone.has(k):
			tone[k] = l.rng.randf_range(0.90, 1.06)
		var g: Color = green * float(tone[k])
		g.a = 1.0
		return g
	for i in nx:
		for j in nz:
			if i > 0 and i < nx - 1 and j > 0 and j < nz - 1:
				continue
			var p := [Vector2(xs[i], zs[j]), Vector2(xs[i + 1], zs[j]), Vector2(xs[i + 1], zs[j + 1]), Vector2(xs[i], zs[j + 1])]
			var corner := -1
			if (i == 0 or i == nx - 1) and (j == 0 or j == nz - 1):
				corner = (0 if i == 0 else 1) if j == 0 else (3 if i == 0 else 2)
			if corner >= 0:              # round it off
				var at: Vector2 = p[corner]
				var in_x := 1.0 if corner in [0, 3] else -1.0
				var in_z := 1.0 if corner in [0, 1] else -1.0
				var mid := at + Vector2(in_x, in_z) * r
				var arc := []
				for s in 6:
					var a := PI / 2 * s / 5
					arc.append(mid - Vector2(in_x * cos(a), in_z * sin(a)) * r)
				var far: Vector2 = p[(corner + 2) % 4]
				var poly := [far, Vector2(at.x, far.y)] + arc + [Vector2(far.x, at.y)]
				l.face(poly.map(func(q): return Vector3(q.x, 0, q.y)), poly.map(func(q): return shade.call(q.x, q.y)))
			else:
				l.face(p.map(func(q): return Vector3(q.x, 0, q.y)), p.map(func(q): return shade.call(q.x, q.y)))
	for i in l.c.size():                 # these greens aren't tinted by a square
		l.c[i].a = 0.8
	# a dark line round the squares, so that the edge of the board is plain
	var out := [Vector2(-x - 0.05, -z - 0.05), Vector2(x + 0.05, -z - 0.05), Vector2(x + 0.05, z + 0.05), Vector2(-x - 0.05, z + 0.05)]
	l.strip(out, inner, 0.004, 0.004, Color("66703a", 0.8), Color("747f42", 0.8), true)
	# the cut edge: turf, soil, clay with stones in it, and a wooden tray underneath
	var rim := func(by: float) -> Array:
		var pts := Kit.rounded(o[0] - by, o[1] - by, o[2] + by, o[3] + by, r + by, 5)
		return pts
	var a: Array = rim.call(0.0)
	l.strip(a, rim.call(0.012), 0.0, -0.05, Color("8c9850", 0.8), Color("66713a", 0.8), true, 1.0)
	l.strip(rim.call(0.0), rim.call(0.0), -0.05, -0.23, DIRT, DIRT_D, true, 1.0)
	l.strip(rim.call(0.0), rim.call(0.0), -0.23, -0.42, CLAY, CLAY.darkened(0.15), true, 1.0)
	# stones along the front
	for i in cols * 2:
		var px: float = lerpf(o[0] + r, o[2] - r, (i + l.rng.randf_range(0.15, 0.85)) / (cols * 2))
		var py := l.rng.randf_range(-0.34, -0.10)
		var s := l.rng.randf_range(0.025, 0.058)
		var stone := []
		for k in 6:
			stone.append(Vector3(px + cos(TAU * k / 6) * s * 1.4, py + sin(TAU * k / 6) * s, o[3] + 0.006))
		l.face(stone, STONE.lightened(l.rng.randf_range(0.0, 0.25)), Vector3.BACK)
	var t := 0.13
	l.strip(rim.call(0.0), rim.call(t), -0.39, -0.39, Color("8a6238", 0.4), Color("c99a62", 0.4), true)
	l.strip(rim.call(t), rim.call(t + 0.015), -0.39, -0.41, Color("dcb27a", 0.4), Color("c0905a", 0.4), true, 1.0)
	l.strip(rim.call(t + 0.015), rim.call(t + 0.015), -0.41, -0.60, Color("a87a48", 0.4), Color("7c5630", 0.4), true, 1.0)
	return l.mesh()


## The table top, a long way every way, with the board's soft shadow painted into it
static func table(cols: int, rows: int) -> ArrayMesh:
	var l := new()
	var x := cols / 2.0 + SIDE + 0.14
	var z0 := -rows / 2.0 - BACK - 0.14
	var z1 := rows / 2.0 + NEAR + 0.14
	var y := -0.60
	var top := Color("7f9a97", 0.4)      # an old painted workbench
	var col := func(d: float, k: float) -> Color:
		var g := top * lerpf(0.42, 1.0, d) * k
		g.a = 0.4
		return g
	var last := Kit.rounded(-x + 0.2, z0 + 0.2, x - 0.2, z1 - 0.2, 0.2, 3)
	var before: Color = col.call(0.0, 1.0)
	for s in [[0.0, 0.0, 0.0], [0.10, 0.45, 0.0], [0.28, 0.80, 0.10], [0.6, 1.0, 0.22], [2.2, 1.0, 0.3], [6.0, 0.72, 0.3], [16.0, 0.45, 0.3], [40.0, 0.44, 0.3]]:
		var e: float = s[0]
		var now := Kit.rounded(-x - e + s[2], z0 - e, x + e + s[2] * 1.6, z1 + e, 0.3 + e * 0.6, 3)
		var cc: Color = col.call(minf(s[1], 1.0), 1.0)
		l.strip(now, last, y, y, cc, before, true)
		last = now
		before = cc
	return l.mesh()


# ---------------------------------------------------------------- roads

const HALF := 0.33                       # half the tarmac
const KERB := 0.40                       # and to the outside of the kerb
const STYLES := [
	{curb = "ecd9ae", curb2 = "d6bd8c", asph = "5f5650", dash = "fbf0d6"}, {curb = "fbf0d6", curb2 = "e6d3a8", asph = "ffffff", dash = "fbf0d6"},
	{curb = "e2c99c", curb2 = "cbae7c", asph = "a8492f", dash = "d98a68"}, {curb = "fbf0d6", curb2 = "eab3bd", asph = "cf6f80", dash = "fbf0d6"}]
const KINDS := ["end", "straight", "corner", "tee", "cross"]


func _arm(kind: String, p: Vector2) -> Vector2:
	match kind:
		"end":
			return Vector2(0, clampf(p.x, 0.0, 0.5))
		"straight":
			return Vector2(0 if p.x >= 0.0 else 2, minf(absf(p.x), 0.5))
		"corner":
			var a := atan2(0.5 - p.x, 0.5 - p.y)      # 0 at the x side's edge ... measured about the square's corner
			a = clampf(a / (PI / 2), 0.0, 1.0)
			return Vector2(0, 0.5 - a) if a < 0.5 else Vector2(1, a - 0.5)
	var best := Vector2(0, p.x)
	for q in [Vector2(1, p.y), Vector2(2, -p.x)] + ([Vector2(3, -p.y)] if kind == "cross" else []):
		if q.y > best.y:
			best = q
	return Vector2(best.x, clampf(best.y, 0.0, 0.5))


## Tell the shader about the corners added since `from`: which arm, how far along, what they are. at: all as one, like a stone
func _tag(from: int, kind: String, what: int, at = null, rainbow := false):
	while uv.size() < v.size():
		var i := uv.size()
		uv.append(_arm(kind, at if at != null else Vector2(v[i].x, v[i].z)))
		uv2.append(Vector2(what, 1.0 if rainbow else 0.0))


## The edges of the road's surface, h from its middle line, as lines of points. For an end, right round it.
static func edges(kind: String, h: float) -> Array:
	var f := 0.5 - h                     # the little curves where two roads meet
	match kind:
		"straight":
			return [_line(Vector2(-0.5, -h), Vector2(0.5, -h)), _line(Vector2(-0.5, h), Vector2(0.5, h))]
		"end":
			var out := _line(Vector2(0.5, -h), Vector2(0, -h), 4)
			for i in range(1, 12):
				var a := -PI / 2 - PI * i / 12
				out.append(Vector2(cos(a), sin(a)) * h)
			return [out + _line(Vector2(0, h), Vector2(0.5, h), 4)]
		"corner":
			return [_arc(Vector2(0.5, 0.5), 0.5 + h, 12), _arc(Vector2(0.5, 0.5), 0.5 - h, 5)]
	var quarter := func(sx: float, sy: float) -> Array:
		return [Vector2(0.5 * sx, h * sy), Vector2((h + f * 0.5) * sx, h * sy), Vector2((h + f * 0.16) * sx, (h + f * 0.16) * sy), Vector2(h * sx, (h + f * 0.5) * sy), Vector2(h * sx, 0.5 * sy)]
	if kind == "tee":
		return [_line(Vector2(-0.5, -h), Vector2(0.5, -h)), quarter.call(1.0, 1.0), quarter.call(-1.0, 1.0)]
	return [quarter.call(1.0, 1.0), quarter.call(-1.0, 1.0), quarter.call(1.0, -1.0), quarter.call(-1.0, -1.0)]


static func _line(a: Vector2, b: Vector2, steps := 8) -> Array:
	var out := []
	for i in steps + 1:
		out.append(a.lerp(b, float(i) / steps))
	return out


static func _arc(mid: Vector2, r: float, steps: int) -> Array:
	var out := []
	for i in steps + 1:
		var a := PI / 2 * i / steps
		out.append(mid - Vector2(sin(a), cos(a)) * r)
	return out


## The road's surface out to h from the middle, as a mesh of small faces so that it can come up bit by bit
func _bed(kind: String, h: float, y: float, col: Color, what: int, rainbow := false):
	var from := v.size()
	var put := func(p: Array): face(p.map(func(q): return Vector3(q.x, y, q.y)), col)
	match kind:
		"straight":
			for i in 8:
				put.call([Vector2(-0.5 + i / 8.0, -h), Vector2(-0.375 + i / 8.0, -h), Vector2(-0.375 + i / 8.0, h), Vector2(-0.5 + i / 8.0, h)])
		"corner":
			var a := _arc(Vector2(0.5, 0.5), 0.5 + h, 12)
			var b := _arc(Vector2(0.5, 0.5), 0.5 - h, 12)
			for i in 12:
				put.call([a[i], a[i + 1], b[i + 1], b[i]])
		"end":
			for i in 4:
				put.call([Vector2(i / 8.0, -h), Vector2(i / 8.0 + 0.125, -h), Vector2(i / 8.0 + 0.125, h), Vector2(i / 8.0, h)])
			var cap := []
			for i in 13:
				var a := -PI / 2 - PI * i / 12
				cap.append(Vector2(cos(a), sin(a)) * h)
			put.call(cap)
		_:
			var arms := [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)] + ([Vector2(0, -1)] if kind == "cross" else [])
			put.call([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
			for d in arms:
				var s: Vector2 = d.orthogonal()
				put.call([d * h + s * h, d * 0.5 + s * h, d * 0.5 - s * h, d * h - s * h])
			var f := (0.5 - h)
			for q in ([Vector2(1, 1), Vector2(-1, 1)] if kind == "tee" else [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]):
				put.call([Vector2(h, h) * q, Vector2(h + f * 0.5, h) * q, Vector2(h + f * 0.16, h + f * 0.16) * q, Vector2(h, h + f * 0.5) * q])
	_tag(from, kind, what, null, rainbow)


## Where a point s along (-0.5 to 0.5) and t across the road is
static func along(kind: String, s: float, t: float) -> Vector2:
	if kind == "corner":
		var a := (s + 0.5) * PI / 2
		return Vector2(0.5, 0.5) - Vector2(cos(a), sin(a)) * (0.5 - t)
	return Vector2(s, t)


func _mark(kind: String, s0: float, s1: float, t0: float, t1: float, col: Color, y: float, lean := 0.0, steps := 1):
	var from := v.size()
	for i in steps:
		var a := lerpf(s0, s1, float(i) / steps)
		var b := lerpf(s0, s1, float(i + 1) / steps)
		var p := []
		for q in [[a, t0], [b, t0], [b, t1], [a, t1]]:
			var at := along(kind, clampf(q[0] + q[1] * lean, -0.5, 0.5), q[1])
			p.append(Vector3(at.x, y, at.y))
		face(p, col)
	_tag(from, kind, 3, along(kind, (s0 + s1) / 2, (t0 + t1) / 2))


static func piece(kind: String, style: int) -> ArrayMesh:
	var l := new()
	var st: Dictionary = STYLES[style]
	# pressed earth, a little wider than the road and ragged
	l._bed(kind, 0.45, 0.006, Color("a07a50"), 0)
	l._bed(kind, HALF + 0.02, 0.030, Color(st.asph), 1, style == 1)
	# kerbstones, one by one
	var inner := edges(kind, HALF)
	var outer := edges(kind, KERB)
	var turn := 0
	for e in inner.size():
		var a: Array = _even(inner[e], 0.125)
		var b: Array = _even(outer[e], 0.125, a.size() - 1)
		for i in a.size() - 1:
			var from := l.v.size()
			var g := 0.05                # the gap between two
			var p := [a[i].lerp(a[i + 1], g), a[i].lerp(a[i + 1], 1 - g), b[i].lerp(b[i + 1], 1 - g), b[i].lerp(b[i + 1], g)]
			var mid: Vector2 = (p[0] + p[1] + p[2] + p[3]) / 4
			var col := Color(st.curb if turn % 2 == 0 else st.curb2)
			turn += 1
			var top := p.map(func(q): return q.lerp(mid, 0.12))
			l.face(top.map(func(q): return Vector3(q.x, 0.062, q.y)), col)
			for k in 4:
				var q0: Vector2 = p[k]
				var q1: Vector2 = p[(k + 1) % 4]
				var t0: Vector2 = top[k]
				var t1: Vector2 = top[(k + 1) % 4]
				var nn := Vector3(q1.y - q0.y, 0, q0.x - q1.x)
				if nn.dot(Vector3((q0.x + q1.x) / 2 - mid.x, 0, (q0.y + q1.y) / 2 - mid.y)) < 0:
					nn = -nn
				l.face([Vector3(q0.x, 0.0, q0.y), Vector3(q1.x, 0.0, q1.y), Vector3(t1.x, 0.062, t1.y), Vector3(t0.x, 0.062, t0.y)], col.darkened(0.12), (nn.normalized() + Vector3.UP * 0.4).normalized())
			l._tag(from, kind, 2, mid)
	# what's painted on it
	var y := 0.034
	var dash := Color(st.dash)
	var bent := 4 if kind == "corner" else 1
	if style < 2:
		var w := 0.028
		if kind in ["straight", "corner"]:
			for s in [-0.25, 0.25]:
				l._mark(kind, s - 0.10, s + 0.10, -w, w, dash, y, 0.0, bent)
		elif kind == "end":
			l._mark(kind, 0.15, 0.35, -w, w, dash, y)
		else:
			for d in [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)] + ([Vector2(0, -1)] if kind == "cross" else []):
				var from := l.v.size()
				var s: Vector2 = d.orthogonal() * w
				l.face([d * 0.40 + s, d * 0.5 + s, d * 0.5 - s, d * 0.40 - s].map(func(q): return Vector3(q.x, y, q.y)), dash)
				l._tag(from, kind, 3, d * 0.45)
	else:
		var h := HALF - 0.005
		var s0 := -0.5 if kind != "end" else -0.12
		var s := s0
		var row := 0
		while s < 0.499:
			if style == 2:               # brick: a line across, then joints that take turns
				l._mark(kind, s - 0.008, s + 0.008, -h, h, dash, y)
				for j in 4:
					var t := -h + (j + (0.5 if row % 2 else 0.0)) * h / 2.0
					if t > -h + 0.02:
						l._mark(kind, s, s + 0.125, t - 0.008, t + 0.008, dash, y)
				s += 0.125
			else:                        # candy: slanting stripes
				l._mark(kind, s + 0.075, s + 0.175, -h, h, dash, y, 0.18 if kind == "straight" else 0.0)
				s += 0.25
			row += 1
		if kind in ["tee", "cross"]:
			for d in ([1.0] if kind == "tee" else [1.0, -1.0]):
				for k in 2:
					var from := l.v.size()
					var z: float = d * (0.375 + k * 0.0833)
					var t := 0.008 if style == 2 else 0.03
					l.face([Vector3(-h, y, z - t), Vector3(h, y, z - t), Vector3(h, y, z + t), Vector3(-h, y, z + t)], dash)
					l._tag(from, kind, 3, Vector2(0, z))
	return l.mesh()


## The same line with its points spread evenly
static func _even(line: Array, step: float, count := 0) -> Array:
	var long := 0.0
	for i in line.size() - 1:
		long += line[i].distance_to(line[i + 1])
	if count == 0:
		count = maxi(1, roundi(long / step))
	var out := [line[0]]
	var i := 0
	var gone := 0.0
	for k in range(1, count):
		var want := long * k / count
		while gone + line[i].distance_to(line[i + 1]) < want:
			gone += line[i].distance_to(line[i + 1])
			i += 1
		out.append(line[i].lerp(line[i + 1], (want - gone) / line[i].distance_to(line[i + 1])))
	out.append(line[-1])
	return out
