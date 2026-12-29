extends RefCounted
## Makes solid cartoon shapes, in metres, y up, facing +z. Everything a dancer or the stage is made of is a skin over rows
## of points: eggs, tubes, lofts (a stack of rounded rings) and rounded boxes, and flat plates.
##
## - Each solid gets an ink outline as thick as `pen`, in metres; 0 for none, which is how colour is painted on.
## - `bones` says which moving part a corner follows: one number, or a function of its place that gives [a, b, how much of b],
##   so that elbows and knees bend smoothly.
##
## A finished mesh is one draw call with its outline in it: the outline is the same shape again, inside out, marked by
## COLOR.a = 0, with its thickness in COLOR.r. UV = the two bones, UV2.x = how much of the second. UV2.y = 1 for things that glow.

const INK := Color("2b1d16")
const PEN := 0.04                        # COLOR.r = 1 means this thick

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var ix := PackedInt32Array()
var ink_ix := PackedInt32Array()
var ink_w := PackedFloat32Array()
var dark_ix := PackedInt32Array()

var col := Color.WHITE
var pen := 0.014
var bones = 0
var shade := true                        # casts a shadow
var glow := 0.0
var place := Transform3D.IDENTITY        # everything is put here


var detail := 1.0

func ink(colour, weight := 0.014):
	col = Color(colour)
	pen = weight
	return self


# ---------------------------------------------------------------- corners

func _p(p: Vector3, nn: Vector3) -> int:
	var at := place * p
	v.append(at)
	n.append((place.basis * nn).normalized())
	c.append(Color(col.r, col.g, col.b, 1.0))
	if bones is Callable:
		var b: Array = bones.call(at)
		uv.append(Vector2(b[0], b[1]))
		uv2.append(Vector2(b[2], glow))
	else:
		uv.append(Vector2(bones, bones))
		uv2.append(Vector2(0, glow))
	ink_w.append(pen)
	return v.size() - 1


func _t(a: int, b: int, d: int):
	var cr := (v[b] - v[a]).cross(v[d] - v[a])
	if cr.length_squared() < 1e-14:
		return
	var tri := [a, b, d] if cr.dot(n[a] + n[b] + n[d]) < 0.0 else [a, d, b]
	ix.append_array(tri)
	if pen > 0.0:
		ink_ix.append_array(tri)
		if shade:
			dark_ix.append_array(tri)


## A skin over rows of points that go round. A row of one point closes an end. The way out is away from `inside`, a point
## for each row.
func skin(rows: Array, inside: Array, loop := true):
	var ids := []
	for i in rows.size():
		var row: Array = rows[i]
		var got := []
		for s in row.size():
			var nn: Vector3
			if row.size() == 1:
				nn = row[0] - inside[1 if i == 0 else rows.size() - 2]
			else:
				var m := row.size()
				var along: Vector3 = row[(s + 1) % m if loop else mini(s + 1, m - 1)] - row[(s + m - 1) % m if loop else maxi(s - 1, 0)]
				var up: Vector3 = _at(rows, mini(i + 1, rows.size() - 1), s, m) - _at(rows, maxi(i - 1, 0), s, m)
				nn = along.cross(up)
				var out: Vector3 = row[s] - inside[i]
				if nn.length_squared() < 1e-16:
					nn = out
				elif nn.dot(out) < 0.0:
					nn = -nn
			got.append(_p(row[s], nn))
		ids.append(got)
	for i in ids.size() - 1:
		var a: Array = ids[i]
		var b: Array = ids[i + 1]
		var m := maxi(a.size(), b.size())
		for s in (m if loop else m - 1):
			var t := (s + 1) % m
			if a.size() == 1:
				_t(a[0], b[s], b[t])
			elif b.size() == 1:
				_t(a[s], b[0], a[t])
			else:
				_t(a[s], b[s], b[t])
				_t(a[s], b[t], a[t])


static func _at(rows: Array, i: int, s: int, m: int) -> Vector3:
	return rows[i][s * rows[i].size() / m]


# ---------------------------------------------------------------- solids

## Fewer corners round everything big: `detail` is the share that's kept. Small things keep all of theirs
func _fine(n_: int) -> int:
	return n_ if n_ < 8 else maxi(7, roundi(n_ * detail))


## An egg: r is its half width, height and depth. turn is in degrees, about x, y, z
func ball(at: Vector3, r, turn := Vector3.ZERO, seg := 14, rings := 8, from := 0.0, to := 1.0):
	seg = _fine(seg)
	rings = _fine(rings)
	var rr: Vector3 = r if r is Vector3 else Vector3.ONE * r
	var b := Basis.from_euler(turn * PI / 180.0)
	var rows := []
	var inside := []
	for i in rings + 1:
		var a := PI * lerpf(from, to, float(i) / rings)
		var row := []
		for s in (1 if sin(a) < 0.001 else seg):
			var t := TAU * s / seg
			row.append(at + b * (Vector3(sin(a) * sin(t), cos(a), sin(a) * cos(t)) * rr))
		rows.append(row)
		inside.append(at + b * Vector3(0, cos(a) * rr.y * 0.6, 0))
	skin(rows, inside)


## A tube through some points, thick as r (one number, or one for each point). flat squashes it: how deep it is for its width.
func tube(pts: Array, r, seg := 10, smooth := 0, flat := 1.0, side := Vector3.ZERO, ends := true):
	seg = _fine(seg)
	var ps := []
	var rs := []
	for i in pts.size():
		ps.append(pts[i])
		rs.append(float(r[i]) if r is Array else float(r))
	if smooth:
		var q := []
		var qr := []
		for i in ps.size() - 1:
			for k in smooth:
				var u := float(k) / smooth
				q.append(ps[i].cubic_interpolate(ps[i + 1], ps[maxi(i - 1, 0)], ps[mini(i + 2, ps.size() - 1)], u))
				qr.append(cubic_interpolate(rs[i], rs[i + 1], rs[maxi(i - 1, 0)], rs[mini(i + 2, ps.size() - 1)], u))
		q.append(ps[-1])
		qr.append(rs[-1])
		ps = q
		rs = qr
	var rows := []
	var inside := []
	for i in ps.size():
		var d: Vector3 = (ps[mini(i + 1, ps.size() - 1)] - ps[maxi(i - 1, 0)]).normalized()
		if side == Vector3.ZERO:
			side = d.cross(Vector3.BACK if absf(d.z) < 0.9 else Vector3.RIGHT)
		side = (side - d * side.dot(d)).normalized()
		var up := d.cross(side)
		var put := func(p: Vector3, rad: float):
			var row := []
			for s in seg:
				var a := TAU * s / seg
				row.append(p + (side * cos(a) + up * sin(a) * flat) * rad)
			rows.append(row)
			inside.append(p)
		if i == 0 and ends and rs[0] > 0.0005:
			var e: float = rs[0] * minf(1.0, flat * 1.4)
			rows.append([ps[0] - d * e])
			inside.append(ps[0])
			if rs[0] > 0.03:
				put.call(ps[0] - d * e * 0.87, rs[0] * 0.5)
			put.call(ps[0] - d * e * 0.5, rs[0] * 0.87)
		if rs[i] > 0.0005:
			put.call(ps[i], rs[i])
		else:
			rows.append([ps[i]])
			inside.append(ps[i])
		if i == ps.size() - 1 and ends and rs[i] > 0.0005:
			var e: float = rs[i] * minf(1.0, flat * 1.4)
			put.call(ps[i] + d * e * 0.5, rs[i] * 0.87)
			if rs[i] > 0.03:
				put.call(ps[i] + d * e * 0.87, rs[i] * 0.5)
			rows.append([ps[i] + d * e])
			inside.append(ps[i])
	skin(rows, inside)


## Where a loft's surface is. rings: [y, half width, half depth, how far forward, sideways], from the bottom up. a: the way
## round from the front, in radians; t: from the bottom ring, 0, to the top one, 1. out: that much further out.
static func on(rings: Array, a: float, t: float, out := 0.0, e := 2.0) -> Vector3:
	var u := clampf(t, 0.0, 1.0) * (rings.size() - 1)
	var i := mini(int(u), rings.size() - 2)
	u -= i
	var g := []
	for k in 5:
		var q := func(j: int) -> float:
			var ring: Array = rings[clampi(j, 0, rings.size() - 1)]
			return ring[k] if k < ring.size() else 0.0
		g.append(cubic_interpolate(q.call(i), q.call(i + 1), q.call(i - 1), q.call(i + 2), u))
	var s := sin(a)
	var co := cos(a)
	if e != 2.0:                         # squarer than round
		var m := pow(pow(absf(s), e) + pow(absf(co), e), -1.0 / e)
		s *= m
		co *= m
	return Vector3(g[4] + s * (maxf(g[1], 0.0) + out), g[0], g[3] + co * (maxf(g[2], 0.0) + out))


func loft(rings: Array, seg := 18, rows_n := 12, e := 2.0, closed := true):
	seg = _fine(seg)
	rows_n = _fine(rows_n)
	var rows := []
	var inside := []
	for i in rows_n + 1:
		var t := float(i) / rows_n
		var mid := (on(rings, 0, t) + on(rings, PI, t)) * 0.5
		var row := []
		var r: float = on(rings, PI / 2, t).x - on(rings, -PI / 2, t).x
		if r < 0.004:
			row.append(mid)
		else:
			for s in seg:
				row.append(on(rings, TAU * s / seg, t, 0.0, e))
		rows.append(row)
		inside.append(mid)
	if closed:
		for end in [0, -1]:
			if rows[end].size() > 1:
				var m: Vector3 = inside[end]
				rows.insert(0 if end == 0 else rows.size(), [m])
				inside.insert(0 if end == 0 else inside.size(), m)
	skin(rows, inside)


## Colour painted on a loft: an oval round (a, t), so wide and so high in those, lying just off its surface
func paint(rings: Array, a: float, t: float, wide: float, high: float, lift := 0.004, seg := 20, rows_n := 4, e := 2.0, turn := 0.0):
	paint_on(func(x: float, y: float) -> Vector3: return on(rings, x, y, lift, e), a, t, wide, high, seg, rows_n, turn)


## The same on any surface given as a function of two numbers
func paint_on(surface: Callable, a: float, t: float, wide: float, high: float, seg := 20, rows_n := 4, turn := 0.0):
	var was := pen
	pen = 0.0
	var put := func(x: float, y: float) -> int:
		var p: Vector3 = surface.call(x, y)
		var d := 0.02
		var nn: Vector3 = (surface.call(x + d, y) - surface.call(x - d, y)).cross(surface.call(x, y + d) - surface.call(x, y - d))
		return _p(p, nn)
	var mid: int = put.call(a, t)
	var last := []
	for r in range(1, rows_n + 1):
		var k := float(r) / rows_n
		var row := []
		for s in seg:
			var q := TAU * s / seg
			var o := Vector2(cos(q), sin(q)).rotated(turn)
			row.append(put.call(a + o.x * wide * k, t + o.y * high * k))
		for s in seg:
			var s2 := (s + 1) % seg
			if r == 1:
				_t(mid, row[s], row[s2])
			else:
				_t(last[s], row[s], row[s2])
				_t(last[s], row[s2], last[s2])
		last = row
	pen = was


## A box with rounded edges
func box(at: Vector3, size: Vector3, r := 0.03, turn := Vector3.ZERO, corner := 3):
	var b := Basis.from_euler(turn * PI / 180.0)
	var h := size / 2.0
	r = minf(r, minf(h.x, minf(h.y, h.z)))
	var rows := [[at + b * Vector3(0, -h.y, 0)]]
	var inside := [at]
	for half in 2:
		for i in corner:
			var a := PI / 2 * i / (corner - 1)
			if half == 0:
				a = a - PI / 2
			var y := (h.y - r) * (-1 if half == 0 else 1) + sin(a) * r
			var inset := r - cos(a) * r
			var row := []
			for q in 4:
				for k in corner:
					var g := PI / 2 * (q + float(k) / (corner - 1))
					var sx := 1.0 if q in [0, 1] else -1.0
					var sz := 1.0 if q in [0, 3] else -1.0
					row.append(at + b * Vector3(sx * (h.x - r) + sin(g) * (r - inset), y, sz * (h.z - r) + cos(g) * (r - inset)))
			rows.append(row)
			inside.append(at + b * Vector3(0, clampf(y, -h.y + r, h.y - r) * 0.8, 0))
	rows.append([at + b * Vector3(0, h.y, 0)])
	inside.append(at)
	skin(rows, inside)


## A flat shape (points x, y) with straight sides, from z = -deep / 2 to deep / 2, turned and moved
func plate(pts: Array, deep: float, t := Transform3D.IDENTITY):
	var area := 0.0
	for i in pts.size():
		area += pts[i].cross(pts[(i + 1) % pts.size()])
	for i in pts.size():
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		var d := (b - a).normalized() * signf(area)
		var o := t.basis * Vector3(d.y, -d.x, 0)
		var q := []
		for e in [[a, -1], [b, -1], [b, 1], [a, 1]]:
			q.append(_p(t * Vector3(e[0].x, e[0].y, e[1] * deep / 2), o))
		_t(q[0], q[1], q[2])
		_t(q[0], q[2], q[3])
	var tr := Geometry2D.triangulate_polygon(PackedVector2Array(pts))
	for e in [-1.0, 1.0]:
		var base := v.size()
		for p in pts:
			_p(t * Vector3(p.x, p.y, e * deep / 2), t.basis * Vector3(0, 0, e))
		for i in range(0, tr.size(), 3):
			_t(base + tr[i], base + tr[i + 1], base + tr[i + 2])


## A flat ribbon along some points, facing the way `out` does. For mouths, brows, stripes
func line(pts: Array, wide, out := Vector3.BACK, smooth := 6):
	var was := pen
	pen = 0.0
	var ps := []
	for i in pts.size() - 1:
		for k in smooth:
			ps.append(pts[i].cubic_interpolate(pts[i + 1], pts[maxi(i - 1, 0)], pts[mini(i + 2, pts.size() - 1)], float(k) / smooth))
	ps.append(pts[-1])
	var last := []
	for i in ps.size():
		var d: Vector3 = (ps[mini(i + 1, ps.size() - 1)] - ps[maxi(i - 1, 0)]).normalized()
		var side := d.cross(out).normalized()
		var u := float(i) / (ps.size() - 1)
		var h: float = (wide * (0.25 + 0.75 * sqrt(maxf(0.0, sin(PI * u))))) / 2.0
		var row := [_p(ps[i] + side * h, out), _p(ps[i] - side * h, out)]
		if last:
			_t(last[0], last[1], row[0])
			_t(last[1], row[1], row[0])
		last = row
	pen = was


static func star(r: float, inner := 0.46, points := 5) -> Array:
	var out := []
	for i in points * 2:
		var a := PI / 2 + PI * i / points
		out.append(Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * inner))
	return out


# ---------------------------------------------------------------- finished

func _surface(vv, nn, cc, uu, u2, ii) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = vv
	a[Mesh.ARRAY_NORMAL] = nn
	a[Mesh.ARRAY_COLOR] = cc
	a[Mesh.ARRAY_TEX_UV] = uu
	a[Mesh.ARRAY_TEX_UV2] = u2
	a[Mesh.ARRAY_INDEX] = ii
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## [the whole thing with its outline, the same solids alone for casting a shadow, everything but the outline]
func meshes() -> Array:
	var V := PackedVector3Array(v)
	var N := PackedVector3Array(n)
	var C := PackedColorArray(c)
	var U := PackedVector2Array(uv)
	var W := PackedVector2Array(uv2)
	var I := PackedInt32Array(ix)
	var at := {}
	var sum := {}
	var out := PackedInt32Array()
	var plain := _surface(V, N, C, U, W, I) if dark_ix.size() else null
	for i in ink_ix:                     # corners in the same place share one way out, so that the outline has no gaps
		var p := (v[i] * 2000.0).round()
		var k := Vector4(p.x, p.y, p.z, uv[i].x)
		if not at.has(k):
			at[k] = V.size()
			V.append(v[i])
			N.append(Vector3.ZERO)
			C.append(Color(clampf(ink_w[i] / PEN, 0.0, 1.0), 0, 0, 0))
			U.append(uv[i])
			W.append(uv2[i])
			sum[k] = Vector3.ZERO
		sum[k] += n[i]
		out.append(at[k])
	for k in at:
		N[at[k]] = sum[k].normalized() if sum[k].length() > 0.01 else Vector3.UP
	for i in range(0, out.size(), 3):    # inside out
		I.append(out[i])
		I.append(out[i + 2])
		I.append(out[i + 1])
	var whole := _surface(V, N, C, U, W, I)
	var dark: ArrayMesh = null
	if dark_ix.size():
		at.clear()
		V = PackedVector3Array()
		N = PackedVector3Array()
		C = PackedColorArray()
		U = PackedVector2Array()
		W = PackedVector2Array()
		I = PackedInt32Array()
		for i in dark_ix:
			var p := (v[i] * 2000.0).round()
			var k := Vector4(p.x, p.y, p.z, uv[i].x)
			if not at.has(k):
				at[k] = V.size()
				V.append(v[i])
				N.append(Vector3.UP)
				C.append(Color.BLACK)
				U.append(uv[i])
				W.append(uv2[i])
			I.append(at[k])
		dark = _surface(V, N, C, U, W, I)
	return [whole, dark, plain]


func triangles() -> int:
	return (ix.size() + ink_ix.size()) / 3


static func face(path: String) -> FontFile:
	var f := FontFile.new()
	f.data = FileAccess.get_file_as_bytes(path)
	return f
