extends RefCounted
## Turns the first version's drawings into solid shapes. Everything is given in the drawing's own coordinates (x right, y DOWN,
## as in SVG) plus z towards the viewer, so the numbers can be compared with the first version's.
##
## - ball, turn, puff, pipe, prism and box make solids. Each gets an ink outline as heavy as `w`, as in the drawings.
## - patch, stroke, brush and disc paint flat colour onto whatever solid is there already, following its surface (seat).
## - `bone` says which moving part it belongs to, and `bend` how much it lags behind when the whole thing swings.
##
## A finished mesh is one draw call, outline included: the outline is the same shape again, inside out, marked by COLOR.a = 0
## with its thickness in COLOR.r. See shaders/toon.gdshader. UV = (bone, bend).

const Curves := preload("res://scripts/curves.gd")
const INK := Color("2b1d16")

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var ix := PackedInt32Array()
var ink_ix := PackedInt32Array()
var ink_w := PackedFloat32Array()       # outline weight of each corner
var dark_ix := PackedInt32Array()       # what casts a shadow

var col := Color.WHITE
var w := 3.0
var bone := 0
var bend := []                          # [x, y, reach]: nothing bends at (x, y), everything does `reach` away from it
var lit := true
var fill := true                        # false: only an outline
var shade := true                       # casts a shadow
var two := false                        # paint both the front and the back
var tops := []                          # the solids painted on so far: func(x, y) -> z, or -INF beside it
var cut := Callable()                   # leave out triangles whose middle (x, y, z) this says yes to
var layer := 0.0
var off := Vector3.ZERO                 # draw everything this much further along, as when a drawing is used twice


func ink(colour, weight := 3.0):
	col = Color(colour)
	w = weight
	return self


# ---------------------------------------------------------------- corners and triangles

func _p(p: Vector3, nn: Vector3) -> int:
	v.append(Vector3(p.x + off.x, -p.y - off.y, p.z + off.z))
	n.append(Vector3(nn.x, -nn.y, nn.z).normalized())
	c.append(Color(col.r, col.g, col.b, 1.0 if lit else 0.5))
	var f := 0.0
	if bend:
		f = clampf(Vector2(p.x - bend[0], p.y - bend[1]).length() / bend[2], 0.0, 1.0)
		f *= f
	uv.append(Vector2(bone, f))
	ink_w.append(w)
	return v.size() - 1


func _t(a: int, b: int, d: int, solid := true):
	var cr := (v[b] - v[a]).cross(v[d] - v[a])
	if cr.length_squared() < 1e-10:
		return
	if cut.is_valid():
		var m := (v[a] + v[b] + v[d]) / 3.0
		if cut.call(m.x - off.x, -m.y - off.y, m.z - off.z):
			return
	var tri := [a, b, d] if cr.dot(n[a] + n[b] + n[d]) < 0.0 else [a, d, b]
	if fill:
		ix.append_array(tri)
	if solid:
		if w > 0.0:
			ink_ix.append_array(tri)
		if shade:
			dark_ix.append_array(tri)


func _q(a: int, b: int, d: int, e: int, solid := true):
	_t(a, b, d, solid)
	_t(a, d, e, solid)


# ---------------------------------------------------------------- reading SVG paths

static func around(pts, deg: float, at: Vector2) -> Array:
	var out := []
	for p in pts:
		out.append(at + (p - at).rotated(deg_to_rad(deg)))
	return out


static func ring(x: float, y: float, rx: float, ry: float, deg := 0.0, count := 12) -> Array:
	var out := []
	for i in count:
		var a := TAU * i / count
		out.append(Vector2(x, y) + Vector2(cos(a) * rx, sin(a) * ry).rotated(deg_to_rad(deg)))
	return out


# ---------------------------------------------------------------- where the surface is

## The front of whatever has been made so far at (x, y); beside everything, the nearest guess
func seat(x: float, y: float) -> float:
	var z := -INF
	for t in tops:
		z = maxf(z, t.call(x, y))
	return z


# ---------------------------------------------------------------- solids

## An egg shape. d is its half depth.
func ball(x: float, y: float, rx: float, ry: float, z := 0.0, d := -1.0, deg := 0.0, seg := 0, top := true):
	if d < 0.0:
		d = minf(rx, ry)
	var big := maxf(rx, ry)
	if seg == 0:
		seg = 8 if big < 4.0 else (10 if big < 7.0 else (12 if big < 11.0 else (16 if big < 20.0 else 22)))
	var rings := 4 if big < 7.0 else (5 if big < 11.0 else (7 if big < 20.0 else 9))
	var rot := deg_to_rad(deg)
	var rows := []
	for i in rings + 1:
		var a := PI * i / rings
		var row := []
		for s in (1 if i == 0 or i == rings else seg):
			var t := TAU * s / seg
			var u := Vector3(sin(a) * cos(t), sin(a) * sin(t), cos(a))
			var f := Vector2(u.x * rx, u.y * ry).rotated(rot)
			var g := Vector2(u.x / rx, u.y / ry).rotated(rot)
			row.append(_p(Vector3(x + f.x, y + f.y, z + u.z * d), Vector3(g.x, g.y, u.z / d)))
		rows.append(row)
	for i in rings:
		for s in seg:
			var a: Array = rows[i]
			var b: Array = rows[i + 1]
			if a.size() == 1:
				_t(a[0], b[s], b[(s + 1) % seg])
			elif b.size() == 1:
				_t(a[s], b[0], a[(s + 1) % seg])
			else:
				_q(a[s], b[s], b[(s + 1) % seg], a[(s + 1) % seg])
	if top:
		tops.append(func(px: float, py: float) -> float:
			var q := Vector2(px - x, py - y).rotated(-rot) / Vector2(rx, ry)
			var k := 1.0 - q.length_squared()
			return z + d * sqrt(k) if k > 0.0 else -INF)


## A shape that's the same on both sides of x = cx, turned like a pot. flat squashes its depth.
func turn(path: String, flat := 0.85, z := 0.0, seg := 14, rows := 9, cx := 0.0):
	var pts: Array = Curves.outline(path, 1.5)[0]
	var y0 := INF
	var y1 := -INF
	for p in pts:
		y0 = minf(y0, p.y)
		y1 = maxf(y1, p.y)
	var half := func(y: float) -> float:
		var r := 0.0
		for i in pts.size():
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[(i + 1) % pts.size()]
			if (a.y <= y and b.y > y) or (b.y <= y and a.y > y):
				r = maxf(r, lerpf(a.x, b.x, (y - a.y) / (b.y - a.y)) - cx)
		return r
	var prof := []
	for i in rows + 1:
		var y := lerpf(y0, y1, 0.5 - 0.5 * cos(PI * i / rows))
		prof.append(Vector2(half.call(clampf(y, y0 + 0.02, y1 - 0.02)) if i > 0 and i < rows else 0.0, y))
	# a flat top or bottom needs its rim
	for e in [[1, y0, 0], [prof.size() - 2, y1, prof.size() - 1]]:
		var rim: float = half.call(e[1] + (0.05 if e[2] == 0 else -0.05))
		if rim > 3.0:
			prof.insert(1 if e[2] == 0 else prof.size() - 1, Vector2(rim, e[1]))
	var grid := []
	for i in prof.size():
		var a: Vector2 = prof[maxi(i - 1, 0)]
		var b: Vector2 = prof[mini(i + 1, prof.size() - 1)]
		var t := (b - a).normalized()
		var row := []
		for s in (1 if prof[i].x < 0.01 else seg):
			var g := TAU * s / seg
			row.append(_p(Vector3(cx + prof[i].x * cos(g), prof[i].y, z + prof[i].x * flat * sin(g)), Vector3(cos(g) * t.y, -t.x, sin(g) * t.y / flat)))
		grid.append(row)
	for i in grid.size() - 1:
		var a: Array = grid[i]
		var b: Array = grid[i + 1]
		for s in seg:
			var s2 := (s + 1) % seg
			if a.size() == 1 and b.size() == 1:
				break
			elif a.size() == 1:
				_t(a[0], b[s], b[s2])
			elif b.size() == 1:
				_t(a[s], b[0], a[s2])
			else:
				_q(a[s], b[s], b[s2], a[s2])
	tops.append(func(px: float, py: float) -> float:
		if py <= y0 or py >= y1:
			return -INF
		var r: float = half.call(py)
		var k := r * r - (px - cx) * (px - cx)
		return z + flat * sqrt(k) if k > 0.0 else -INF)


## The points of an outline spread evenly, and some inside, as triangles
static func _fill(pts: Array, step: float) -> Array:
	var rim := []
	for i in pts.size():
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		var m := maxi(1, roundi(a.distance_to(b) / step))
		if rim.is_empty() or a.distance_to(rim[-1]) > step * 0.3:
			rim.append(a)
		for k in range(1, m):
			rim.append(a.lerp(b, float(k) / m))
	if rim.size() > 3 and rim[0].distance_to(rim[-1]) < step * 0.3:
		rim.pop_back()
	var poly := PackedVector2Array(rim)
	var lo := poly[0]
	var hi := poly[0]
	for p in poly:
		lo = lo.min(p)
		hi = hi.max(p)
	var inner := []
	var row := 0
	var y := lo.y + step * 0.6
	while y < hi.y:
		var x := lo.x + step * (0.5 if row % 2 else 1.0)
		while x < hi.x:
			var p := Vector2(x, y)
			if Geometry2D.is_point_in_polygon(p, poly) and _edge(p, rim) > step * 0.55:
				inner.append(p)
			x += step
		y += step * 0.87
		row += 1
	var every := PackedVector2Array(rim + inner)
	var tris := []
	var de := Geometry2D.triangulate_delaunay(every)
	for i in range(0, de.size(), 3):
		if Geometry2D.is_point_in_polygon((every[de[i]] + every[de[i + 1]] + every[de[i + 2]]) / 3.0, poly):
			tris.append([de[i], de[i + 1], de[i + 2]])
	return [rim, inner, tris]


static func _edge(p: Vector2, rim: Array) -> float:
	var m := INF
	for i in rim.size():
		m = minf(m, p.distance_to(Geometry2D.get_closest_point_to_segment(p, rim[i], rim[(i + 1) % rim.size()])))
	return m


## Any closed outline, blown up like a cushion: t is how far its middle bulges. shape is a path or a list of points.
func puff(shape, t: float, z := 0.0, step := 0.0, flip := false, top := true, back := 1.0):
	var pts: Array = Curves.outline(shape, 3.0 if step == 0.0 else step * 0.7, flip)[0] if shape is String else shape
	if step == 0.0:
		var lo: Vector2 = pts[0]
		var hi := lo
		for p in pts:
			lo = lo.min(p)
			hi = hi.max(p)
		step = clampf((hi - lo).length() / 11.0, 1.6, 9.0)
	var f := _fill(pts, step)
	var rim: Array = f[0]
	var inner: Array = f[1]
	var deep := 0.4
	for p in inner:
		deep = maxf(deep, _edge(p, rim))
	var high := func(p: Vector2) -> float:
		var k := 1.0 - minf(_edge(p, rim) / deep, 1.0)
		return t * sqrt(maxf(0.0, 1.0 - k * k))
	var poly := PackedVector2Array(rim)
	var lean := func(p: Vector2) -> Vector2:
		var e := step * 0.35
		return Vector2(high.call(p - Vector2(e, 0)) - high.call(p + Vector2(e, 0)), high.call(p - Vector2(0, e)) - high.call(p + Vector2(0, e))) / (2.0 * e)
	var area := 0.0
	for i in rim.size():
		area += rim[i].cross(rim[(i + 1) % rim.size()])
	var ids := [[], []]
	for i in rim.size():
		var d: Vector2 = rim[(i + 1) % rim.size()] - rim[(i + rim.size() - 1) % rim.size()]
		var out := Vector2(d.y, -d.x).normalized() * signf(area)
		var id := _p(Vector3(rim[i].x, rim[i].y, z), Vector3(out.x, out.y, 0.15))
		ids[0].append(id)
		ids[1].append(id)
	for p in inner:
		var h: float = high.call(p)
		var g: Vector2 = lean.call(p)
		ids[0].append(_p(Vector3(p.x, p.y, z + h), Vector3(g.x, g.y, 1.0)))
		ids[1].append(_p(Vector3(p.x, p.y, z - h * back), Vector3(g.x, g.y, -1.0)))
	for tr in f[2]:
		for side in ids:
			# a triangle with all its corners on the rim has no side to face: let it follow the side it's on
			if tr[0] < rim.size() and tr[1] < rim.size() and tr[2] < rim.size():
				if side == ids[1]:
					continue
			_t(side[tr[0]], side[tr[1]], side[tr[2]])
	if top:
		tops.append(func(px: float, py: float) -> float:
			var p := Vector2(px, py)
			return z + high.call(p) if Geometry2D.is_point_in_polygon(p, poly) else -INF)


## A round bar through some points, thick as r (one number, or one for each point), with rounded ends
func pipe(pts: Array, r, seg := 7, ends := true, top := true):
	var rs := []
	for i in pts.size():
		if pts[i] is Vector2:
			pts[i] = Vector3(pts[i].x, pts[i].y, 0)
		rs.append(float(r[i]) if r is Array else float(r))
	var rows := []
	var side := Vector3.ZERO
	for i in pts.size():
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		if side == Vector3.ZERO:
			side = d.cross(Vector3.BACK if absf(d.z) < 0.9 else Vector3.RIGHT)
		side = (side - d * side.dot(d)).normalized()
		var up := d.cross(side)
		var put := func(at: Vector3, rad: float, tip: float):
			var row := []
			for s in seg:
				var a := TAU * s / seg
				var o := side * cos(a) + up * sin(a)
				row.append(_p(at + o * rad, o + d * tip))
			rows.append(row)
		if i == 0 and ends:
			rows.append([_p(pts[0] - d * rs[0], -d)])
			put.call(pts[0] - d * rs[0] * 0.7, rs[0] * 0.7, -1.0)
		put.call(pts[i], rs[i], 0.0)
		if i == pts.size() - 1 and ends:
			put.call(pts[i] + d * rs[i] * 0.7, rs[i] * 0.7, 1.0)
			rows.append([_p(pts[i] + d * rs[i], d)])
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
				_q(a[s], b[s], b[s2], a[s2])
	if top:
		tops.append(func(px: float, py: float) -> float:
			var best := -INF
			for i in pts.size() - 1:
				var a := Vector2(pts[i].x, pts[i].y)
				var b := Vector2(pts[i + 1].x, pts[i + 1].y)
				var q := Geometry2D.get_closest_point_to_segment(Vector2(px, py), a, b)
				var u := a.distance_to(q) / maxf(0.001, a.distance_to(b))
				var rad := lerpf(rs[i], rs[i + 1], u)
				var k := rad * rad - q.distance_squared_to(Vector2(px, py))
				if k > 0.0:
					best = maxf(best, lerpf(pts[i].z, pts[i + 1].z, u) + sqrt(k))
			return best)


## A flat outline with straight sides pushed from z0 (back) to z1 (front), hard edged
func prism(shape, z0: float, z1: float, flip := false, step := 6.0):
	var pts: Array = Curves.outline(shape, step, flip)[0] if shape is String else shape
	var area := 0.0
	for i in pts.size():
		area += pts[i].cross(pts[(i + 1) % pts.size()])
	for i in pts.size():
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		var d := (b - a).normalized() * signf(area)
		var o := Vector3(d.y, -d.x, 0)
		_q(_p(Vector3(a.x, a.y, z0), o), _p(Vector3(b.x, b.y, z0), o), _p(Vector3(b.x, b.y, z1), o), _p(Vector3(a.x, a.y, z1), o))
	var poly := PackedVector2Array(pts)
	var tr := Geometry2D.triangulate_polygon(poly)
	for e in [[z0, Vector3.FORWARD], [z1, Vector3.BACK]]:
		var base := v.size()
		for p in pts:
			_p(Vector3(p.x, p.y, e[0]), e[1])
		for i in range(0, tr.size(), 3):
			_t(base + tr[i], base + tr[i + 1], base + tr[i + 2])
	tops.append(func(px: float, py: float) -> float: return z1 if Geometry2D.is_point_in_polygon(Vector2(px, py), poly) else -INF)


func box(x: float, y: float, wide: float, high: float, z0: float, z1: float):
	prism([Vector2(x, y), Vector2(x + wide, y), Vector2(x + wide, y + high), Vector2(x, y + high)], z0, z1)


## A skin over some rings of points, one after another, with as many points in each. An end is closed by a flat lid. The rings
## are lists of Vector3 in the drawing's coordinates; closed says that each goes all the way round.
func loft(rings: Array, lid0 := false, lid1 := false, closed := true, hard := false):
	var count: int = rings[0].size()
	var mid := Vector3.ZERO
	for r in rings:
		for p in r:
			mid += p / float(count * rings.size())
	var at := func(i: int, s: int) -> Vector3:
		return rings[clampi(i, 0, rings.size() - 1)][posmod(s, count) if closed else clampi(s, 0, count - 1)]
	var ids := []
	var turn_ := 0.0
	var norms := []
	for i in rings.size():
		var row := []
		for s in count:
			var nn: Vector3 = (at.call(i, s + 1) - at.call(i, s - 1)).cross(at.call(i + 1, s) - at.call(i - 1, s))
			row.append(nn.normalized())
			turn_ += nn.normalized().dot((at.call(i, s) - mid).normalized())
		norms.append(row)
	var way := 1.0 if turn_ >= 0.0 else -1.0
	if not hard:
		for i in rings.size():
			var row := []
			for s in count:
				row.append(_p(rings[i][s], norms[i][s] * way))
			ids.append(row)
	for i in rings.size() - 1:
		for s in (count if closed else count - 1):
			var s2 := (s + 1) % count
			if hard:
				var f: Vector3 = ((rings[i][s2] - rings[i][s]).cross(rings[i + 1][s] - rings[i][s])).normalized() * way
				_q(_p(rings[i][s], f), _p(rings[i][s2], f), _p(rings[i + 1][s2], f), _p(rings[i + 1][s], f))
			else:
				_q(ids[i][s], ids[i][s2], ids[i + 1][s2], ids[i + 1][s])
	for e in [[lid0, 0, 1], [lid1, rings.size() - 1, rings.size() - 2]]:
		if not e[0]:
			continue
		var r: Array = rings[e[1]]
		var c0 := Vector3.ZERO
		var c1 := Vector3.ZERO
		for s in count:
			c0 += r[s] / count
			c1 += rings[e[2]][s] / count
		var up := Vector3.ZERO
		for s in count:
			up += (r[s] - c0).cross(r[(s + 1) % count] - c0)
		up = up.normalized()
		if up.dot(c0 - c1) < 0.0:
			up = -up
		var hub := _p(c0, up)
		var rim := []
		for s in count:
			rim.append(_p(r[s], up))
		for s in count:
			_t(hub, rim[s], rim[(s + 1) % count])


## A level ring round (x, y), like a tub's rim: rx wide, rz deep, r thick
func hoop(x: float, y: float, rx: float, rz: float, r: float, seg := 22, thick := 6):
	var rings := []
	for i in seg + 1:
		var a := TAU * i / seg
		var out := Vector3(cos(a), 0, sin(a))
		var row := []
		for s in thick:
			var b := TAU * s / thick
			row.append(Vector3(x + out.x * (rx + cos(b) * r), y + sin(b) * r, out.z * (rz + cos(b) * r)))
		rings.append(row)
	loft(rings)


## A level oval, seen from above, such as the water in a tub
func pool(x: float, y: float, rx: float, rz: float, z := 0.0, seg := 22):
	var up := Vector3(0, -1, 0)
	var hub := _p(Vector3(x, y, z), up)
	var rim := []
	for i in seg:
		rim.append(_p(Vector3(x + cos(TAU * i / seg) * rx, y, z + sin(TAU * i / seg) * rz), up))
	for i in seg:
		_t(hub, rim[i], rim[(i + 1) % seg])


## Put another drawing's shapes into this one, made bigger and moved along
func add(o, x: float, y: float, z: float, size := 1.0, part := -1):
	put(o, Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3(x, -y, z)), part)


## The same, turned any way. t is in y up, like the finished mesh.
func put(o, t: Transform3D, part := -1):
	var base := v.size()
	var size := t.basis.x.length()
	for i in o.v.size():
		v.append(t * o.v[i])
		n.append((t.basis * o.n[i]).normalized())
		c.append(o.c[i])
		uv.append(o.uv[i] if part < 0 else Vector2(part, 0))
		ink_w.append(o.ink_w[i] * size)
	for i in o.ix:
		ix.append(base + i)
	for i in o.ink_ix:
		ink_ix.append(base + i)
	for i in o.dark_ix:
		dark_ix.append(base + i)


## Turn it left to right
func mirror():
	for i in v.size():
		v[i].x = -v[i].x
		n[i].x = -n[i].x
	ix.reverse()                         # which turns every triangle the other way round
	ink_ix.reverse()
	dark_ix.reverse()
	return self


## A thin sheet, such as a sail: a flat outline (a path or points) whose height at each spot is high(x, y)
func sheet(shape, high: Callable, thick := 2.0, step := 0.0):
	var pts: Array = Curves.outline(shape, 3.0 if step == 0.0 else step * 0.7)[0] if shape is String else shape
	if step == 0.0:
		step = 9.0
	var f := _fill(pts, step)
	var all: Array = f[0] + f[1]
	var rim: Array = f[0]
	var norm := func(p: Vector2) -> Vector3:
		return Vector3(high.call(p.x - 1, p.y) - high.call(p.x + 1, p.y), high.call(p.x, p.y - 1) - high.call(p.x, p.y + 1), 2.0).normalized()
	for side in [1.0, -1.0]:
		var base := v.size()
		for p in all:
			var nn: Vector3 = norm.call(p) * side
			_p(Vector3(p.x, p.y, high.call(p.x, p.y) + side * thick / 2), nn)
		for t in f[2]:
			_t(base + t[0], base + t[1], base + t[2])
	var area := 0.0
	for i in rim.size():
		area += rim[i].cross(rim[(i + 1) % rim.size()])
	for i in rim.size():
		var a: Vector2 = rim[i]
		var b: Vector2 = rim[(i + 1) % rim.size()]
		var d := (b - a).normalized() * signf(area)
		var o := Vector3(d.y, -d.x, 0)
		var za: float = high.call(a.x, a.y)
		var zb: float = high.call(b.x, b.y)
		_q(_p(Vector3(a.x, a.y, za - thick / 2), o), _p(Vector3(b.x, b.y, zb - thick / 2), o), _p(Vector3(b.x, b.y, zb + thick / 2), o), _p(Vector3(a.x, a.y, za + thick / 2), o))
	tops.append(func(px: float, py: float) -> float: return high.call(px, py) + thick / 2)


# ---------------------------------------------------------------- paint

func _on(p: Vector2, low: float, lift: float) -> Vector3:
	var z := seat(p.x, p.y)
	return Vector3(p.x, p.y, (low if z == -INF else z) + lift)


func _paint(pts: PackedVector2Array, tris: Array, lift: float):
	layer += 0.05
	lift += 0.5 + layer
	var low := INF
	for p in pts:
		var z := seat(p.x, p.y)
		if z > -INF:
			low = minf(low, z)
	if low == INF:
		low = 0.0
	for s in ([1.0, -1.0] if two else [1.0]):
		var base := v.size()
		for p in pts:
			var at := _on(p, low, lift)
			var e := 0.6
			var dx := _on(p + Vector2(e, 0), low, lift).z - at.z
			var dy := _on(p + Vector2(0, e), low, lift).z - at.z
			var nn := Vector3(clampf(-dx / e, -2, 2), clampf(-dy / e, -2, 2), 1.0)
			_p(at * Vector3(1, 1, s), nn * Vector3(1, 1, s))
		for t in tris:
			_t(base + t[0], base + t[1], base + t[2], false)


## A flat shape painted on, following the surface under it
func patch(shape, lift := 0.0, step := 0.0, flip := false):
	var lists: Array = Curves.outline(shape, 3.0 if step == 0.0 else step, flip) if shape is String else [shape]
	for pts in lists:
		var lo: Vector2 = pts[0]
		var hi := lo
		for p in pts:
			lo = lo.min(p)
			hi = hi.max(p)
		var f := _fill(pts, clampf((hi - lo).length() / 10.0, 0.8, 9.0) if step == 0.0 else step)
		_paint(PackedVector2Array(f[0] + f[1]), f[2], lift)


func disc(x: float, y: float, rx: float, ry: float, deg := 0.0, lift := 0.0):
	var big := maxf(rx, ry)
	var count := 8 if big < 2.5 else (12 if big < 9.0 else 18)
	var pts := ring(x, y, rx, ry, deg, count)
	pts.append(Vector2(x, y))
	var tris := []
	for i in count:
		tris.append([i, (i + 1) % count, count])
	_paint(PackedVector2Array(pts), tris, lift)


## A painted line along a path, thick in the middle and pointed at the ends if taper is on
func stroke(path, thick: float, lift := 0.0, taper := false, step := 3.0, flip := false):
	for line in (Curves.outline(path, step, flip) if path is String else [path]):
		var pts := []
		for i in line.size() - 1:
			var m := maxi(1, roundi(line[i].distance_to(line[i + 1]) / (step * 1.6)))
			for k in m:
				pts.append(line[i].lerp(line[i + 1], float(k) / m))
		pts.append(line[-1])
		var flat := PackedVector2Array()
		var tris := []
		for i in pts.size():
			var d: Vector2 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
			var h := thick * 0.5 * (sin(PI * clampf((i + 0.15) / (pts.size() - 0.7), 0.04, 0.96)) if taper else 1.0)
			var at: Vector2 = pts[i]
			if not taper and i == 0:
				at -= d * thick * 0.3
			if not taper and i == pts.size() - 1:
				at += d * thick * 0.3
			flat.append(at + d.orthogonal() * h)
			flat.append(at - d.orthogonal() * h)
			if i:
				tris.append([i * 2 - 2, i * 2 - 1, i * 2])
				tris.append([i * 2 - 1, i * 2 + 1, i * 2])
		_paint(flat, tris, lift)


## The old game's tapered brush mark from one point to another, bulging up by b and t thick
func brush(x1: float, y1: float, x2: float, y2: float, b: float, t: float, lift := 0.0):
	if x2 < x1:
		var k := [x1, y1]
		x1 = x2
		y1 = y2
		x2 = k[0]
		y2 = k[1]
	var a := Vector2(x1, y1)
	var e := Vector2(x2, y2)
	var up := Vector2(e.y - a.y, -(e.x - a.x)).normalized()
	var flat := PackedVector2Array()
	var tris := []
	for i in 9:
		var u := i / 8.0
		var q := a.lerp(e, u) + up * (2.0 * u * (1.0 - u)) * b
		var h := t * 2.0 * u * (1.0 - u) + 0.12
		flat.append(q + up * h)
		flat.append(q)
		if i:
			tris.append([i * 2 - 2, i * 2 - 1, i * 2])
			tris.append([i * 2 - 1, i * 2 + 1, i * 2])
	_paint(flat, tris, lift)


## A round bar drawn like the old game's inked lines: colour with an outline of its own
func twig(path: String, colour, thick: float, z := 0.0, weight := 1.6, step := 5.0):
	ink(colour, weight)
	for l in Curves.outline(path, step):
		var pts := []
		for p in l:
			pts.append(Vector3(p.x, p.y, z))
		pipe(pts, thick * 0.5, 6, true, false)


# ---------------------------------------------------------------- finished

func _surface(vv, nn, cc, uu, ii) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = vv
	a[Mesh.ARRAY_NORMAL] = nn
	a[Mesh.ARRAY_COLOR] = cc
	a[Mesh.ARRAY_TEX_UV] = uu
	a[Mesh.ARRAY_INDEX] = ii
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## [the whole thing with its outline, the same solids alone for casting a shadow]
func meshes() -> Array:
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var C := PackedColorArray()
	var U := PackedVector2Array()
	var I := PackedInt32Array()
	var use := {}
	for i in ix:                        # only the corners that are used
		if not use.has(i):
			use[i] = V.size()
			V.append(v[i])
			N.append(n[i])
			C.append(c[i])
			U.append(uv[i])
		I.append(use[i])
	var at := {}
	var sum := {}
	var out := PackedInt32Array()
	for i in ink_ix:
		var p := (v[i] * 40.0).round()
		var k := "%d,%d,%d,%d" % [p.x, p.y, p.z, int(uv[i].x)]
		if not at.has(k):
			at[k] = V.size()
			V.append(v[i])
			N.append(Vector3.ZERO)
			C.append(Color(clampf(ink_w[i] / 8.0, 0.0, 1.0), 0, 0, 0))
			U.append(uv[i])
			sum[k] = Vector3.ZERO
		sum[k] += n[i]
		out.append(at[k])
	for k in at:
		N[at[k]] = sum[k].normalized() if sum[k].length() > 0.01 else Vector3.UP
	for i in range(0, out.size(), 3):   # inside out
		I.append(out[i])
		I.append(out[i + 2])
		I.append(out[i + 1])
	var whole := _surface(V, N, C, U, I)
	var dark: ArrayMesh = null
	if dark_ix.size():
		at.clear()
		V = PackedVector3Array()
		N = PackedVector3Array()
		C = PackedColorArray()
		U = PackedVector2Array()
		I = PackedInt32Array()
		for i in dark_ix:
			var p := (v[i] * 40.0).round()
			var k := "%d,%d,%d,%d" % [p.x, p.y, p.z, int(uv[i].x)]
			if not at.has(k):
				at[k] = V.size()
				V.append(v[i])
				N.append(Vector3.UP)
				C.append(Color.BLACK)
				U.append(uv[i])
			I.append(at[k])
		dark = _fewer(_surface(V, N, C, U, I))
	return [whole, dark]


## The same shape in far fewer triangles, nowhere more than two units out: plenty for a flat shadow
func _fewer(m: ArrayMesh) -> ArrayMesh:
	var a := m.surface_get_arrays(0)
	var tool := ImporterMesh.new()
	tool.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	tool.generate_lods(25, 60, [])
	var best: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for l in tool.get_surface_lod_count(0):
		if tool.get_surface_lod_size(0, l) <= 2.1:
			best = tool.get_surface_lod_indices(0, l)
	var use := {}
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var C := PackedColorArray()
	var U := PackedVector2Array()
	var I := PackedInt32Array()
	for i in best:
		if not use.has(i):
			use[i] = V.size()
			V.append(a[Mesh.ARRAY_VERTEX][i])
			N.append(Vector3.UP)
			C.append(Color.BLACK)
			U.append(a[Mesh.ARRAY_TEX_UV][i])
		I.append(use[i])
	return _surface(V, N, C, U, I)
