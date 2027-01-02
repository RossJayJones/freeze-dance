extends RefCounted
## Builds solid shapes into one mesh with colours on the vertices, so a whole truck body is one draw call.
## Every block has a small bevel whose shading rolls round the edge, which is what stops it looking like plain boxes.
## UV = (gloss, glow), COLOR.a = 1 - metal. UV2.x is what a part does: 1 and 2 are the left and right emergency lamps, 3 the
## brake lights, 4 an arm that waves. UV2.y is 100 + the axle's x for a part that turns with a wheel, or 0. From Monster truck.

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var ix := PackedInt32Array()
var ink_ix := PackedInt32Array()   # the triangles that get an ink outline
var ink_seen := PackedInt32Array()       # those that are left after trim()
var trimmed := false
var col := Color.WHITE
var gloss := 0.15
var glow := 0.0
var metal := 0.0
var slot := 0
var axle := 0.0
var outlined := true
var ink := true
var xf := Transform3D.IDENTITY


func paint(colour, g := 0.15, m := 0.0, e := 0.0):
	col = Color(colour)
	gloss = g
	metal = m
	glow = e
	slot = 0
	return self


func _p(p: Vector3, nn: Vector3) -> int:
	v.append(xf * p)
	n.append((xf.basis.inverse().transposed() * nn).normalized())
	c.append(Color(col.r, col.g, col.b, 1.0 - metal))
	uv.append(Vector2(gloss, glow))
	uv2.append(Vector2(slot, axle))
	return v.size() - 1


func _t(a: int, b: int, d: int):
	var want := n[a] + n[b] + n[d]
	var cr := (v[b] - v[a]).cross(v[d] - v[a])
	if cr.length_squared() < 1e-14:
		return
	var tri := [a, b, d] if cr.dot(want) < 0.0 else [a, d, b]
	ix.append_array(tri)
	if ink:
		ink_ix.append_array(tri)


func _q(a: int, b: int, d: int, e: int):
	_t(a, b, d)
	_t(a, d, e)


## Any six-sided block from its 8 corners. Corner i has bit 0 for x, bit 1 for y, bit 2 for z.
func hexa(P: Array, b := 0.03):
	var id := {}
	var fn := {}
	var mid := Vector3.ZERO
	for p in P:
		mid += p / 8.0
	for a in [1, 2, 4]:
		var j: int = [2, 4, 1][[1, 2, 4].find(a)]
		var k: int = 7 - a - j
		for s in [0, a]:
			var nn: Vector3 = (P[s | j | k] - P[s]).cross(P[s | k] - P[s | j])
			if nn.length() < 1e-9:
				nn = P[s] - mid
			nn = nn.normalized()
			if nn.dot((P[s] + P[s | j | k]) * 0.5 - mid) < 0.0:
				nn = -nn
			fn[a * 10 + s] = nn
	for i in 8:
		for a in [1, 2, 4]:
			var p: Vector3 = P[i]
			for e in [1, 2, 4]:
				if e != a:
					var d: Vector3 = P[i ^ e] - P[i]
					p += d.normalized() * min(b, d.length() * 0.45)
			id[i * 10 + a] = _p(p, fn[a * 10 + (i & a)])
	for a in [1, 2, 4]:
		var j: int = [2, 4, 1][[1, 2, 4].find(a)]
		var k: int = 7 - a - j
		for s in [0, a]:
			_q(id[s * 10 + a], id[(s | j) * 10 + a], id[(s | j | k) * 10 + a], id[(s | k) * 10 + a])
		# the bevels along the edges that run in direction k, between faces a and j
		for sa in [0, a]:
			for sj in [0, j]:
				var i0: int = sa | sj
				_q(id[i0 * 10 + a], id[(i0 | k) * 10 + a], id[(i0 | k) * 10 + j], id[i0 * 10 + j])
	for i in 8:
		_t(id[i * 10 + 1], id[i * 10 + 2], id[i * 10 + 4])


func box(a: Vector3, b: Vector3, bev := 0.03):
	taper(a, b, a, b, bev)


## A plain box of 12 triangles, for what's far away or small. `sides`: which are drawn, out of "xXyYzZ" (small is the low side)
func crate(a: Vector3, b: Vector3, sides := "xXYzZ"):
	var P := func(x: int, y: int, z: int) -> Vector3: return Vector3(b.x if x else a.x, b.y if y else a.y, b.z if z else a.z)
	for s in sides:
		var hi := int(s == s.to_upper())
		var q: Array
		var d := Vector3.ZERO
		match s.to_lower():
			"x":
				q = [P.call(hi, 0, 0), P.call(hi, 1, 0), P.call(hi, 1, 1), P.call(hi, 0, 1)]
				d.x = hi * 2 - 1
			"y":
				q = [P.call(0, hi, 0), P.call(1, hi, 0), P.call(1, hi, 1), P.call(0, hi, 1)]
				d.y = hi * 2 - 1
			"z":
				q = [P.call(0, 0, hi), P.call(1, 0, hi), P.call(1, 1, hi), P.call(0, 1, hi)]
				d.z = hi * 2 - 1
		_q(_p(q[0], d), _p(q[1], d), _p(q[2], d), _p(q[3], d))


## A flat four-cornered panel, with the side it's seen from
func panel(a: Vector3, b: Vector3, d: Vector3, e: Vector3, face_: Vector3):
	_q(_p(a, face_), _p(b, face_), _p(d, face_), _p(e, face_))


## A rectangle at the bottom (a..b in x and z) and another at the top (a2..b2).
func taper(a: Vector3, b: Vector3, a2: Vector3, b2: Vector3, bev := 0.03):
	var P := []
	for i in 8:
		var lo := (i & 2) == 0
		P.append(Vector3((a.x if lo else a2.x) if (i & 1) == 0 else (b.x if lo else b2.x), a.y if lo else b2.y,
			(a.z if lo else a2.z) if (i & 4) == 0 else (b.z if lo else b2.z)))
	hexa(P, bev)


## A profile of (radius, height) turned about the Y axis of `at`.
func lathe(prof: Array, seg := 16, at := Transform3D.IDENTITY, sharp := 0.75):
	var keep := xf
	xf = xf * at
	var m := prof.size()
	var sn := []
	for i in m - 1:
		var d: Vector2 = prof[i + 1] - prof[i]
		sn.append(Vector2(d.y, -d.x).normalized())
	for i in m - 1:
		var n0: Vector2 = sn[i]
		var n1: Vector2 = sn[i]
		if i > 0 and sn[i - 1].dot(sn[i]) > sharp:
			n0 = (sn[i - 1] + sn[i]).normalized()
		if i < m - 2 and sn[i + 1].dot(sn[i]) > sharp:
			n1 = (sn[i + 1] + sn[i]).normalized()
		var row0 := []
		var row1 := []
		for s in seg + 1:
			var a := TAU * s / seg
			var ca := cos(a)
			var sa := sin(a)
			row0.append(_p(Vector3(prof[i].x * ca, prof[i].y, prof[i].x * sa), Vector3(n0.x * ca, n0.y, n0.x * sa)))
			row1.append(_p(Vector3(prof[i + 1].x * ca, prof[i + 1].y, prof[i + 1].x * sa), Vector3(n1.x * ca, n1.y, n1.x * sa)))
		for s in seg:
			_q(row0[s], row0[s + 1], row1[s + 1], row1[s])
	xf = keep


## Lines the Y axis up with a..b
static func along(a: Vector3, b: Vector3) -> Transform3D:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.8 else Vector3.FORWARD).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), a)


func tube(a: Vector3, b: Vector3, r: float, seg := 8, r2 := -1.0):
	var l := a.distance_to(b)
	if r2 < 0.0:
		r2 = r
	lathe([Vector2(0, 0), Vector2(r, 0), Vector2(r2, l), Vector2(0, l)], seg, along(a, b))


## A bent pipe through some points, all in one skin so its outline is smooth
func pipe(pts: Array, r: float, seg := 8):
	var rows := []
	for i in pts.size():
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var side := d.cross(Vector3.BACK).normalized()
		var row := []
		for s in seg:
			var a := TAU * s / seg
			var out := side * cos(a) + Vector3.BACK * sin(a)
			row.append(_p(pts[i] + out * r, out))
		rows.append(row)
	for i in rows.size() - 1:
		for s in seg:
			_q(rows[i][s], rows[i][(s + 1) % seg], rows[i + 1][(s + 1) % seg], rows[i + 1][s])


func ball(at: Vector3, r: Vector3, seg := 8, rings := 5):
	var prof := []
	for i in rings + 1:
		var a := PI * i / rings
		prof.append(Vector2(sin(a), -cos(a)))
	lathe(prof, seg, Transform3D(Basis.from_scale(r), at), -2.0)


## A side view (x, y) pushed across z from -w to w, with bevelled rims. `tuck` narrows it towards the top.
func extrude(prof: Array, w: float, b := 0.05, tuck := 1.0, sharp := 0.8):
	var m := prof.size()
	var area := 0.0
	var y0 := INF
	var y1 := -INF
	for i in m:
		area += prof[i].cross(prof[(i + 1) % m])
		y0 = min(y0, prof[i].y)
		y1 = max(y1, prof[i].y)
	if area < 0.0:
		prof = prof.duplicate()
		prof.reverse()
	var en := []
	for i in m:
		var d: Vector2 = (prof[(i + 1) % m] - prof[i]).normalized()
		en.append(Vector2(d.y, -d.x))
	var inner := PackedVector2Array()
	for i in m:
		var a: Vector2 = en[(i + m - 1) % m]
		var bb: Vector2 = en[i]
		inner.append(prof[i] - (a + bb) * b / max(0.5, 1.0 + a.dot(bb)))
	var wide := func(y: float) -> float: return lerpf(1.0, tuck, (y - y0) / max(0.001, y1 - y0))
	for i in m:
		var j := (i + 1) % m
		var na: Vector2 = en[i]
		var nb: Vector2 = en[i]
		if en[(i + m - 1) % m].dot(en[i]) > sharp:
			na = (en[(i + m - 1) % m] + en[i]).normalized()
		if en[j].dot(en[i]) > sharp:
			nb = (en[j] + en[i]).normalized()
		var za: float = w * wide.call(prof[i].y)
		var zb: float = w * wide.call(prof[j].y)
		var A := Vector3(na.x, na.y, 0)
		var B := Vector3(nb.x, nb.y, 0)
		_q(_p(Vector3(prof[i].x, prof[i].y, -za + b), A), _p(Vector3(prof[j].x, prof[j].y, -zb + b), B),
			_p(Vector3(prof[j].x, prof[j].y, zb - b), B), _p(Vector3(prof[i].x, prof[i].y, za - b), A))
		for s in [-1.0, 1.0]:
			var Z := Vector3(0, 0, s)
			_q(_p(Vector3(prof[i].x, prof[i].y, s * (za - b)), A), _p(Vector3(prof[j].x, prof[j].y, s * (zb - b)), B),
				_p(Vector3(inner[j].x, inner[j].y, s * zb), Z), _p(Vector3(inner[i].x, inner[i].y, s * za), Z))
	var tr := Geometry2D.triangulate_polygon(inner)
	if tr.is_empty():
		push_error("a side view crosses itself: %s" % [prof])
	for s in [-1.0, 1.0]:
		var base := v.size()
		for p in inner:
			_p(Vector3(p.x, p.y, s * w * wide.call(p.y)), Vector3(0, 0, s))
		for i in range(0, tr.size(), 3):
			_t(base + tr[i], base + tr[i + 1], base + tr[i + 2])


## A flat painted shape: 2D points laid on a surface at o, along directions u and w. No ink, no thickness.
func decal(pts: Array, o: Vector3, u: Vector3, w: Vector3, face: Vector3):
	var was := ink
	ink = false
	var tr := Geometry2D.triangulate_polygon(PackedVector2Array(pts))
	if tr.is_empty():
		push_error("a painted shape crosses itself: %s" % [pts])
	var base := v.size()
	for p in pts:
		_p(o + u * p.x + w * p.y, face)
	for i in range(0, tr.size(), 3):
		_t(base + tr[i], base + tr[i + 1], base + tr[i + 2])
	ink = was


## Leaves out every triangle that can't be seen from any of these places. Each is a point, or a view as Plan.cone() makes it, which
## also leaves out what's beside the picture. slack: how far off facing away still counts, for things that sway and bend
func trim(from: Array, slack := 0.04):
	ix = _seen(ix, from, slack, 1.0)
	if ink_ix.size():
		ink_seen = _seen(ink_ix, from, slack, -1.0)
		trimmed = true
	return self


## way: 1 for what's seen from its front, -1 for the outline, which is drawn inside out
func _seen(list: PackedInt32Array, from: Array, slack: float, way: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in range(0, list.size(), 3):
		var a := v[list[i]]
		var b := v[list[i + 1]]
		var d := v[list[i + 2]]
		var face_ := -(b - a).cross(d - a).normalized() * way
		var mid := (a + b + d) / 3.0
		var r := maxf(mid.distance_to(a), maxf(mid.distance_to(b), mid.distance_to(d)))
		var turns := [face_]
		if uv2[list[i]].y > 50.0:            # it turns with its wheel
			mid.x = uv2[list[i]].y - 100.0
			for t in range(1, 10):
				turns.append(face_.rotated(Vector3.BACK, TAU * t / 10))
		if _any(from, mid, r, turns, slack):
			out.append_array([list[i], list[i + 1], list[i + 2]])
	return out


static func _any(from: Array, mid: Vector3, r: float, turns: Array, slack: float) -> bool:
	for e in from:
		var to: Vector3 = (e if e is Vector3 else e[0]) - mid
		if e is Array:
			var deep: float = -to.dot(e[3])
			if deep < -r or absf(to.dot(e[1])) - deep * e[4] > r * (1.0 + e[4]) or absf(to.dot(e[2])) - deep * e[5] > r * (1.0 + e[5]):
				continue
		var far := to.length() * slack
		for t in turns:
			if t.dot(to) > -far:
				return true
	return false


func mesh(moves := false) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var new := {}                            # only the corners that are still in use
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var C := PackedColorArray()
	var U := PackedVector2Array()
	var U2 := PackedVector2Array()
	var I := PackedInt32Array()
	for i in ix:
		if not new.has(i):
			new[i] = V.size()
			V.append(v[i])
			N.append(n[i])
			C.append(c[i])
			U.append(uv[i])
			U2.append(uv2[i])
		I.append(new[i])
	a[Mesh.ARRAY_VERTEX] = V
	a[Mesh.ARRAY_NORMAL] = N
	a[Mesh.ARRAY_COLOR] = C
	a[Mesh.ARRAY_TEX_UV] = U
	if moves:                                # only solid.gdshader wants it
		a[Mesh.ARRAY_TEX_UV2] = U2
	a[Mesh.ARRAY_INDEX] = I
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## The outline: the same shape with its corners welded, which the ink shader pushes outwards and draws inside out.
func ink_mesh() -> ArrayMesh:
	var at := {}
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var I := PackedInt32Array()
	var re := {}
	for i in ink_ix:
		if not re.has(i):
			var k := Vector3i((v[i] * 400.0).round())
			if not at.has(k):
				at[k] = V.size()
				V.append(v[i])
				N.append(Vector3.ZERO)
			var j: int = at[k]
			re[i] = j
			N[j] += n[i]
		if not trimmed:
			I.append(re[i])
	for i in ink_seen:
		I.append(re[i])
	for i in N.size():
		N[i] = N[i].normalized() if N[i].length() > 0.01 else Vector3.UP
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = V
	a[Mesh.ARRAY_NORMAL] = N
	a[Mesh.ARRAY_INDEX] = I
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## The shape and its outline (or null), ready to keep
func meshes() -> Array:
	return [mesh(true), ink_mesh() if outlined and ink_ix.size() else null]
