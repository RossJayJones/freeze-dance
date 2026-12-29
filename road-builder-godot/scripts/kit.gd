extends RefCounted
## Makes solid shapes out of sums. x is east, y up, z south (towards the viewer), and a square of the board is 100 across.
##
## A finished mesh is one draw call with its ink outline in it: the outline is the same shape again, inside out, marked by
## COLOR.a = 0 with its thickness in COLOR.r (shaders/toon.gdshaderinc). UV.x is the bone a corner follows, UV.y which of the
## bulldozer's paints it wears.

const INK := Color("2b1d16")

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var ix := PackedInt32Array()
var ink_ix := PackedInt32Array()
var ink_w := PackedFloat32Array()

var col := Color.WHITE
var w := 3.0                             # how heavy the outline is, 0 for none
var bone := 0
var paint := 0                           # 1 the main colour, 2 the dark one, 3 the light one
var lit := true
var xf := Transform3D.IDENTITY           # everything is put through this first
var detail := 1.0                       # fewer sides to balls and pipes, for things that are only ever small
var edges := 1.0                        # 0 leaves the bevels off boxes
var low := -INF                          # below this height it gets darker towards `floor_`, as things do near the ground
var floor_ := 0.0
var rng := RandomNumberGenerator.new()


func ink(colour, weight := 3.0, paint_ := 0):
	col = Color(colour)
	w = weight
	paint = paint_
	return self


func put(at: Vector3, turn := Vector3.ZERO, size := Vector3.ONE):
	xf = Transform3D(Basis.from_euler(turn * PI / 180.0) * Basis.from_scale(size), at)
	return self


# ---------------------------------------------------------------- corners and triangles

func _p(p: Vector3, nn: Vector3, k := 1.0) -> int:
	p = xf * p
	v.append(p)
	n.append((xf.basis.inverse().transposed() * nn).normalized())
	if p.y < low:
		k *= lerpf(0.72, 1.0, clampf((p.y - floor_) / (low - floor_), 0.0, 1.0))
	c.append(Color(col.r * k, col.g * k, col.b * k, 1.0 if lit else 0.5))
	uv.append(Vector2(bone, paint))
	ink_w.append(w)
	return v.size() - 1


func _t(a: int, b: int, d: int):
	var cr := (v[b] - v[a]).cross(v[d] - v[a])
	if cr.length_squared() < 1e-8:
		return
	var tri := [a, b, d] if cr.dot(n[a] + n[b] + n[d]) < 0.0 else [a, d, b]
	ix.append_array(tri)
	if w > 0.0:
		ink_ix.append_array(tri)


## A flat face through these points, all with one normal (or its own if none is given)
func face(pts: Array, nn := Vector3.ZERO, k := 1.0):
	if nn == Vector3.ZERO:
		nn = (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized()
	var base := v.size()
	for p in pts:
		_p(p, nn, k)
	for i in range(1, pts.size() - 1):
		_t(base, base + i, base + i + 1)


# ---------------------------------------------------------------- solids

## A closed outline in (u, v) pushed from h0 to h1 along the third axis, with its edges cut off by `bevel`.
## axes: which way u, v and h go. shrink: how much smaller the h1 end is than the h0 end.
func extrude(poly: Array, h0: float, h1: float, bevel: float, axes: Basis, shrink := 0.0, both := true, crown := 1.10):
	var area := 0.0
	for i in poly.size():
		area += poly[i].cross(poly[(i + 1) % poly.size()])
	var s := signf(area)
	var inset := func(by: float) -> Array:
		var out := []
		for i in poly.size():
			var a: Vector2 = poly[i - 1]
			var b: Vector2 = poly[i]
			var d: Vector2 = poly[(i + 1) % poly.size()]
			var n1 := (b - a).normalized().orthogonal() * -s
			var n2 := (d - b).normalized().orthogonal() * -s
			var m := n1 + n2
			out.append(b + m * 2.0 * by / maxf(0.5, m.length_squared()))
		return out
	var up := signf(h1 - h0)
	var rows := []
	if both and bevel > 0.0:
		rows.append([inset.call(bevel), h0])
	rows.append([inset.call(0.0), h0 + (up * bevel if both else 0.0)])
	rows.append([inset.call(shrink), h1 - up * bevel])
	if bevel > 0.0:
		rows.append([inset.call(shrink + bevel), h1])
	var at := func(p: Vector2, h: float) -> Vector3: return axes * Vector3(p.x, p.y, h)
	var mid := Vector2.ZERO
	for p in poly:
		mid += p / poly.size()
	for r in rows.size() - 1:
		var k := crown if r == rows.size() - 2 and bevel > 0.0 else 1.0
		for i in poly.size():
			var j := (i + 1) % poly.size()
			var a: Vector3 = at.call(rows[r][0][i], rows[r][1])
			var b: Vector3 = at.call(rows[r][0][j], rows[r][1])
			var d: Vector3 = at.call(rows[r + 1][0][j], rows[r + 1][1])
			var e: Vector3 = at.call(rows[r + 1][0][i], rows[r + 1][1])
			var nn := (b - a).cross(e - a)
			if nn.length_squared() < 1e-8:
				nn = (d - b).cross(e - b)
			var edge: Vector2 = (poly[j] - poly[i]).normalized().orthogonal() * s
			var out: Vector3 = axes * Vector3(edge.x, edge.y, 0)
			if both and r == 0 and bevel > 0.0:
				out -= axes * Vector3(0, 0, up)
			elif k > 1.0:
				out += axes * Vector3(0, 0, up)
			if nn.dot(out) < 0.0:
				nn = -nn
			face([a, b, d, e], nn.normalized(), k)
	for e in [[rows[0], -up], [rows[-1], up]]:
		var pts := PackedVector2Array(e[0][0])
		var tr := Geometry2D.triangulate_polygon(pts)
		var base := v.size()
		for p in pts:
			_p(at.call(p, e[0][1]), axes * Vector3(0, 0, e[1]))
		for i in range(0, tr.size(), 3):
			_t(base + tr[i], base + tr[i + 1], base + tr[i + 2])


const UP := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0))      # an outline on the ground, pushed up
const SIDE := Basis(Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1))    # an outline seen from the south, pushed north to south
const FRONT := Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(1, 0, 0))   # seen from the east: (z, y), pushed east


static func rect(x0: float, y0: float, x1: float, y1: float) -> Array:
	return [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]


static func rounded(x0: float, y0: float, x1: float, y1: float, r: float, seg := 3) -> Array:
	var out := []
	for q in [[x1 - r, y1 - r, 0.0], [x0 + r, y1 - r, 90.0], [x0 + r, y0 + r, 180.0], [x1 - r, y0 + r, 270.0]]:
		for i in seg + 1:
			var a := deg_to_rad(q[2] + 90.0 * i / seg)
			out.append(Vector2(q[0] + cos(a) * r, q[1] + sin(a) * r))
	return out


static func ring(x: float, y: float, rx: float, ry: float, count := 12, turn := 0.0) -> Array:
	var out := []
	for i in count:
		var a := TAU * i / count + turn
		out.append(Vector2(x + cos(a) * rx, y + sin(a) * ry))
	return out


## A box by its middle and its size
func box(at: Vector3, s: Vector3, bevel := 2.0, shrink := 0.0):
	bevel *= edges
	extrude(rect(at.x - s.x / 2, at.z - s.z / 2, at.x + s.x / 2, at.z + s.z / 2), at.y - s.y / 2, at.y + s.y / 2, minf(bevel, minf(s.x, minf(s.y, s.z)) * 0.4), UP, shrink)


## Turned like a pot about a line: prof is [(radius, along)], from one end to the other. crisp: each band flat, or smooth.
func lathe(at: Vector3, prof: Array, seg := 12, crisp := false, axis := Vector3.UP, shades := []):
	if seg > 9:
		seg = maxi(9, roundi(seg * detail))
	var side := axis.cross(Vector3.FORWARD if absf(axis.z) < 0.9 else Vector3.RIGHT).normalized()
	var other := axis.cross(side)
	var pt := func(i: int, s: float) -> Vector3:
		var a := TAU * s / seg
		return at + axis * prof[i].y + (side * cos(a) + other * sin(a)) * prof[i].x
	var lean := func(i: int, j: int, s: float) -> Vector3:
		var d: Vector2 = prof[j] - prof[i]
		var a := TAU * s / seg
		return (side * cos(a) + other * sin(a)) * d.y - axis * d.x
	var turn := 1.0 if prof[-1].y >= prof[0].y else -1.0
	var old := []
	for i in prof.size() - 1:
		var k: float = shades[i] if shades else 1.0
		if crisp:
			for s in seg:
				var nn: Vector3 = lean.call(i, i + 1, s + 0.5) * turn
				var base := v.size()
				for q in [[i, s], [i, s + 1], [i + 1, s + 1], [i + 1, s]]:
					_p(pt.call(q[0], float(q[1])), nn, k)
				_t(base, base + 1, base + 2)
				_t(base, base + 2, base + 3)
		else:
			var rows := []
			for e in [i, i + 1]:
				var row := []
				for s in seg:
					var nn := Vector3.ZERO
					if e > 0:
						nn += lean.call(e - 1, e, float(s)).normalized()
					if e < prof.size() - 1:
						nn += lean.call(e, e + 1, float(s)).normalized()
					row.append(_p(pt.call(e, float(s)), nn * turn, k))
				rows.append(row)
			for s in seg:
				var s2 := (s + 1) % seg
				_t(rows[0][s], rows[0][s2], rows[1][s2])
				_t(rows[0][s], rows[1][s2], rows[1][s])


func ball(at: Vector3, r, seg := 12, rings := 7, turn := Vector3.ZERO):
	if not r is Vector3:
		r = Vector3.ONE * r
	seg = maxi(6, roundi(seg * detail))
	rings = maxi(4, roundi(rings * detail))
	var b := Basis.from_euler(turn * PI / 180.0)
	var rows := []
	for i in rings + 1:
		var a := PI * i / rings
		var row := []
		for s in (1 if i == 0 or i == rings else seg):
			var t := TAU * s / seg
			var u := Vector3(sin(a) * cos(t), cos(a), sin(a) * sin(t))
			row.append(_p(at + b * (u * r), b * (u / r)))
		rows.append(row)
	for i in rings:
		var a: Array = rows[i]
		var d: Array = rows[i + 1]
		for s in seg:
			var s2 := (s + 1) % seg
			if a.size() == 1:
				_t(a[0], d[s], d[s2])
			elif d.size() == 1:
				_t(a[s], d[0], a[s2])
			else:
				_t(a[s], d[s], d[s2])
				_t(a[s], d[s2], a[s2])


## A round bar through some points, thick as r (one number, or one for each)
func pipe(pts: Array, r, seg := 7):
	seg = maxi(5, roundi(seg * detail))
	var rows := []
	var side := Vector3.ZERO
	for i in pts.size():
		var rad: float = r[i] if r is Array else r
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		if side == Vector3.ZERO:
			side = d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT)
		side = (side - d * side.dot(d)).normalized()
		var other := d.cross(side)
		var row := func(at: Vector3, k: float, tip: float):
			var l := []
			for s in seg:
				var a := TAU * s / seg
				var o := side * cos(a) + other * sin(a)
				l.append(_p(at + o * k, o + d * tip))
			rows.append(l)
		if i == 0:
			rows.append([_p(pts[0] - d * rad * 0.6, -d)])
			row.call(pts[0] - d * rad * 0.4, rad * 0.75, -1.0)
		row.call(pts[i], rad, 0.0)
		if i == pts.size() - 1:
			row.call(pts[i] + d * rad * 0.4, rad * 0.75, 1.0)
			rows.append([_p(pts[i] + d * rad * 0.6, d)])
	for i in rows.size() - 1:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		for s in seg:
			var s2 := (s + 1) % seg
			if a.size() == 1:
				_t(a[0], b[s], b[s2])
			elif b.size() == 1:
				_t(a[s], b[0], a[s2])
			else:
				_t(a[s], b[s], b[s2])
				_t(a[s], b[s2], a[s2])


## A knobbly lump with flat facets: rough 0 is a ball. Nothing goes below y = `flat_`.
func rock(at: Vector3, r: Vector3, seed_: int, rough := 0.22, seg := 8, rings := 5, flat_ := -INF, hues := 0.06):
	rng.seed = seed_
	var rows := []
	for i in rings + 1:
		var a := PI * i / rings
		var row := []
		for s in (1 if i == 0 or i == rings else seg):
			var t := TAU * (s + 0.5 * (i % 2)) / seg
			var k := 1.0 + rng.randf_range(-rough, rough)
			var p := at + Vector3(sin(a) * cos(t), cos(a), sin(a) * sin(t)) * r * k
			p.y = maxf(p.y, flat_)
			row.append(p)
		rows.append(row)
	for i in rings:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		for s in seg:
			var s2 := (s + 1) % seg
			var tris := []
			if a.size() == 1:
				tris = [[a[0], b[s], b[s2]]]
			elif b.size() == 1:
				tris = [[a[s], b[0], a[s2]]]
			elif i % 2:
				tris = [[a[s], b[s], a[s2]], [a[s2], b[s], b[s2]]]
			else:
				tris = [[a[s], b[s], b[s2]], [a[s], b[s2], a[s2]]]
			for t in tris:
				var nn: Vector3 = (t[1] - t[0]).cross(t[2] - t[0])
				if nn.length_squared() < 1e-6:
					continue
				if nn.dot((t[0] + t[1] + t[2]) / 3.0 - at) < 0.0:
					nn = -nn
				face(t, nn.normalized(), 1.0 + rng.randf_range(-hues, hues))


## Flat paint, just off a surface: an outline on a plane. No outline of its own.
func decal(poly: Array, axes: Basis, h: float):
	var keep := w
	w = 0.0
	var tr := Geometry2D.triangulate_polygon(PackedVector2Array(poly))
	var base := v.size()
	for p in poly:
		_p(axes * Vector3(p.x, p.y, h), axes.z)
	for i in range(0, tr.size(), 3):
		_t(base + tr[i], base + tr[i + 1], base + tr[i + 2])
	w = keep


## A painted line on such a plane
func line(pts: Array, thick: float, axes: Basis, h: float):
	for i in pts.size() - 1:
		var d: Vector2 = (pts[i + 1] - pts[i]).normalized() * thick * 0.5
		var o := d.orthogonal()
		decal([pts[i] - d * 0.6 + o, pts[i + 1] + d * 0.6 + o, pts[i + 1] + d * 0.6 - o, pts[i] - d * 0.6 - o], axes, h)


# ---------------------------------------------------------------- finished

static func surface(vv, nn, cc, uu, ii, u2 = null) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = vv
	a[Mesh.ARRAY_NORMAL] = nn
	a[Mesh.ARRAY_COLOR] = cc
	a[Mesh.ARRAY_TEX_UV] = uu
	if u2 != null:
		a[Mesh.ARRAY_TEX_UV2] = u2
	a[Mesh.ARRAY_INDEX] = ii
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## [the whole thing with its outline, the bare solid for casting a shadow]
func meshes() -> Array:
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var C := PackedColorArray()
	var U := PackedVector2Array()
	var I := PackedInt32Array()
	var use := {}
	for i in ix:                         # each corner once
		var k := [v[i], n[i].snappedf(0.02), c[i], uv[i]]
		if not use.has(k):
			use[k] = V.size()
			V.append(v[i])
			N.append(n[i])
			C.append(c[i])
			U.append(uv[i])
		I.append(use[k])
	var at := {}
	var sum := {}
	var out := PackedInt32Array()
	var seen := {}
	for i in ink_ix:
		var p := (v[i] * 20.0).round()
		var k := Vector4(p.x, p.y, p.z, uv[i].x)
		if not at.has(k):
			at[k] = V.size()
			V.append(v[i])
			N.append(Vector3.ZERO)
			C.append(Color(clampf(ink_w[i] / 8.0, 0.0, 1.0), 0, 0, 0))
			U.append(uv[i])
			sum[k] = Vector3.ZERO
			seen[k] = {}
		var way := n[i].snappedf(0.1)
		if not seen[k].has(way):         # each way it faces counts once, however many triangles meet there
			seen[k][way] = 1
			sum[k] += n[i]
		out.append(at[k])
	for k in at:
		N[at[k]] = sum[k].normalized() if sum[k].length() > 0.01 else Vector3.UP
	for i in range(0, out.size(), 3):    # inside out
		I.append(out[i])
		I.append(out[i + 2])
		I.append(out[i + 1])
	var whole := surface(V, N, C, U, I)
	V = PackedVector3Array()
	N = PackedVector3Array()
	C = PackedColorArray()
	U = PackedVector2Array()
	I = PackedInt32Array()
	at.clear()
	for i in (ink_ix if ink_ix else ix):
		var p := (v[i] * 20.0).round()
		var k := Vector4(p.x, p.y, p.z, uv[i].x)
		if not at.has(k):
			at[k] = V.size()
			V.append(v[i])
			N.append(Vector3.UP)
			C.append(Color.BLACK)
			U.append(uv[i])
		I.append(at[k])
	return [whole, surface(V, N, C, U, I)]
