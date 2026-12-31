extends RefCounted
## One smooth skin over many parts, for animals. The parts are eggs (blob) and tapering bars (bar), and where they meet they
## melt into each other, so there are no joins to see. It's worked out ahead of time (bake/), so it can take its time.
##
## Everything is in the drawing's coordinates, as in kit.gd: x right, y DOWN, z towards the viewer. Each corner follows the
## bone of the part it's nearest to, so a head can turn or a tail can sway while the skin stays whole.
##
## paint() colours a region with a clean edge: the triangles are cut along it.

const Kit := preload("res://scripts/kit.gd")

var parts := []
var regions := []
var plain := Callable()                 # where there's no outline
var soft := {}                           # bone: [x, y, reach], as `bend` in kit.gd


func _add(kind: int, a: Vector3, b: Vector3, r: Vector3, melt: float, bone: int, flat := 1.0, turn := Basis.IDENTITY):
	parts.append([kind, a, b, r, melt, bone, flat, turn.transposed()])
	return self


## An egg: its middle, how far it goes each way, how softly it melts into the rest, and its turn in degrees
func blob(at: Vector3, r: Vector3, bone := 0, melt := 5.0, deg := Vector3.ZERO):
	return _add(0, at, at, r, melt, bone, 1.0, Basis.from_euler(deg * PI / 180.0))


## A bar from a to b, ra thick at one end and rb at the other. flat squashes its depth.
func bar(a: Vector3, b: Vector3, ra: float, rb: float, bone := 0, melt := 4.0, flat := 1.0):
	return _add(1, a, b, Vector3(ra, rb, 0), melt, bone, flat)




## Colour wherever inside(p) is below 0
func paint(colour, inside: Callable):
	regions.append([Color(colour), inside])
	return self


static func _far(q: Array, p: Vector3) -> float:
	if q[0] == 0:
		var l: Vector3 = q[7] * (p - q[1])
		var r: Vector3 = q[3]
		var k := (l / r).length()
		var g := (l / (r * r)).length()
		return k * (k - 1.0) / g if g > 1e-6 else -minf(r.x, minf(r.y, r.z))
	var a: Vector3 = q[1]
	var ab: Vector3 = q[2] - a
	var ap := p - a
	var t := clampf(ap.dot(ab) / ab.length_squared(), 0.0, 1.0)
	var d := ap - ab * t
	d.z /= q[6]
	return (d.length() - lerpf(q[3].x, q[3].y, t)) * (1.0 if q[6] >= 1.0 else lerpf(q[6], 1.0, 0.4))


## Only the parts that matter within a box of this size round p: asking every part everywhere is slow
const BOX := 6.0
var _near := {}

func _by(p: Vector3) -> Array:
	var c := Vector3i((p / BOX).floor())
	if _near.has(c):
		return _near[c]
	var mid := (Vector3(c) + Vector3.ONE * 0.5) * BOX
	var all := []
	var least := 1e9
	for q in parts:
		var d := _far(q, mid)
		all.append([q, d])
		least = minf(least, d)
	var out := []
	for a in all:
		if a[1] < least + BOX * 2.2 + 7.0:
			out.append(a[0])
	_near[c] = out
	return out


func far(p: Vector3) -> float:
	var d := 1e9
	for q in _by(p):
		var e := _far(q, p)
		var h: float = maxf(q[4] - absf(d - e), 0.0) / q[4]
		d = minf(d, e) - h * h * q[4] * 0.25
	return d


func slope(p: Vector3) -> Vector3:
	var e := 0.25
	return Vector3(far(p + Vector3(e, 0, 0)) - far(p - Vector3(e, 0, 0)), far(p + Vector3(0, e, 0)) - far(p - Vector3(0, e, 0)),
		far(p + Vector3(0, 0, e)) - far(p - Vector3(0, 0, e))) / (2.0 * e)


func _onto(p: Vector3, times := 3) -> Vector3:
	for i in times:
		var g := slope(p)
		p -= g * far(p) / maxf(g.length_squared(), 0.2)
	return p


func _bone(p: Vector3) -> int:
	var best := 1e9
	var b := 0
	for q in _by(p):
		var d := _far(q, p)
		if d < best:
			best = d
			b = q[5]
	return b


## The front of the skin at (x, y)
func seat(x: float, y: float) -> float:
	var z := 60.0
	for i in 60:
		var d := far(Vector3(x, y, z))
		if d < 0.03:
			return z
		z -= maxf(d * 0.8, 0.03)
		if z < -50.0:
			break
	return -INF


## The skin's triangles, about as many as asked for, and a rougher lot for the shadow: [corners, indices, indices]
func _mesh(size: float, want: int) -> Array:
	var cell := Vector3(size, size, size * 0.6)     # thinner front to back, so that an ear isn't lost between two slices
	var lo := Vector3.ONE * 1e9
	var hi := -lo
	for q in parts:
		var r: Vector3 = q[3] if q[0] == 0 else Vector3.ONE * maxf(q[3].x, q[3].y)
		if q[0] == 0:
			r = Vector3.ONE * maxf(r.x, maxf(r.y, r.z))
		lo = lo.min(q[1] - r).min(q[2] - r)
		hi = hi.max(q[1] + r).max(q[2] + r)
	lo -= cell * 1.5 + Vector3.ONE
	var n := Vector3i(((hi - lo) / cell).ceil()) + Vector3i(3, 3, 3)
	var nx := n.x
	var nxy := n.x * n.y
	var f := PackedFloat32Array()
	f.resize(nxy * n.z)
	f.fill(1e9)
	var step := 4
	var reach := size * step * 0.8 + 3.0
	for k in range(0, n.z, step):
		for j in range(0, n.y, step):
			for i in range(0, n.x, step):
				var mid := lo + (Vector3(i, j, k) + Vector3.ONE * (step * 0.5)) * cell
				var d := far(mid)
				if absf(d) > reach * 1.35:
					if d < 0:
						for c in range(k, mini(k + step, n.z)):
							for b in range(j, mini(j + step, n.y)):
								for a in range(i, mini(i + step, n.x)):
									f[a + b * nx + c * nxy] = -1e9
					continue
				for c in range(k, mini(k + step, n.z)):
					for b in range(j, mini(j + step, n.y)):
						for a in range(i, mini(i + step, n.x)):
							f[a + b * nx + c * nxy] = far(lo + Vector3(a, b, c) * cell)
	var at := {}
	var pts := PackedVector3Array()
	var ends := [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]]
	for k in n.z - 1:
		for j in n.y - 1:
			for i in n.x - 1:
				var o := i + j * nx + k * nxy
				var c := [f[o], f[o + 1], f[o + nx], f[o + nx + 1], f[o + nxy], f[o + nxy + 1], f[o + nxy + nx], f[o + nxy + nx + 1]]
				var neg := 0
				for d in c:
					neg += int(d < 0.0)
				if neg == 0 or neg == 8:
					continue
				var sum := Vector3.ZERO
				var m := 0
				for e in ends:
					var a: float = c[e[0]]
					var b: float = c[e[1]]
					if (a < 0.0) != (b < 0.0):
						var t := clampf(a / (a - b), 0.0, 1.0)
						sum += Vector3(e[0] & 1, (e[0] >> 1) & 1, e[0] >> 2).lerp(Vector3(e[1] & 1, (e[1] >> 1) & 1, e[1] >> 2), t)
						m += 1
				at[o] = pts.size()
				pts.append(_onto(lo + (Vector3(i, j, k) + sum / m) * cell, 2))
	var ix := PackedInt32Array()
	for o: int in at:
		for w in [[1, nx, nxy], [nx, nxy, 1], [nxy, 1, nx]]:
			if (f[o] < 0.0) == (f[o + w[0]] < 0.0):
				continue
			var a = at.get(o)
			var b = at.get(o - w[1])
			var c = at.get(o - w[1] - w[2])
			var d = at.get(o - w[2])
			if a == null or b == null or c == null or d == null:
				continue
			var q := [a, b, c, a, c, d] if f[o] < 0.0 else [a, c, b, a, d, c]
			ix.append_array(PackedInt32Array(q))
	var rough := ix
	if ix.size() / 3 > want:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p in pts:
			st.set_normal(slope(p).normalized())
			st.add_vertex(p)
		for i in ix:
			st.add_index(i)
		var less := st.generate_lod(1.0, want * 3)
		if less.size():
			ix = less
		rough = st.generate_lod(1.0, int(want * 1.2))
		if rough.is_empty():
			rough = ix
	return [pts, ix, rough]


## Put it into the kit, with its outline and its shadow. tris: how many triangles to aim for.
func into(k: Kit, colour, weight := 3.0, tris := 1200, cell := 1.7):
	var m := _mesh(cell, tris)
	var pts: PackedVector3Array = m[0]
	var ix: PackedInt32Array = m[1]
	var put := func(p: Vector3, how: Color, ink: float) -> int:
		k.col = how
		k.w = ink
		k.bone = _bone(p)
		k.bend = soft.get(k.bone, [])
		return k._p(p, slope(p))
	# the outline, thinner in the hollows, where it would only show as scratches
	k.fill = false
	k.shade = false
	var ids := {}
	for i in range(0, ix.size(), 3):
		if plain.is_valid() and plain.call((pts[ix[i]] + pts[ix[i + 1]] + pts[ix[i + 2]]) / 3.0):
			continue
		for j in 3:
			if not ids.has(ix[i + j]):
				var p := pts[ix[i + j]]
				var open := far(p + slope(p).normalized() * weight * 1.6) / (weight * 1.6)
				ids[ix[i + j]] = put.call(p, Color(colour), weight * clampf(open * 2.0 - 0.8, 0.05, 1.0))
		k.w = weight
		k._t(ids[ix[i]], ids[ix[i + 1]], ids[ix[i + 2]])
	# the shadow
	k.shade = true
	var rough: PackedInt32Array = m[2]
	ids = {}
	for i in range(0, rough.size(), 3):
		for j in 3:
			if not ids.has(rough[i + j]):
				ids[rough[i + j]] = put.call(pts[rough[i + j]], Color(colour), 0.0)
		k._t(ids[rough[i]], ids[rough[i + 1]], ids[rough[i + 2]])
	k.fill = true
	# the skin, cut along the edges of its colours
	var tri := []
	for i in range(0, ix.size(), 3):
		tri.append([ix[i], ix[i + 1], ix[i + 2], Color(colour)])
	for g in regions:
		var inside: Callable = g[1]
		var val := {}
		var cut := {}
		var out := []
		for t in tri:
			var s := []
			for j in 3:
				if not val.has(t[j]):
					var v: float = inside.call(pts[t[j]])
					val[t[j]] = v if absf(v) > 1e-4 else 1e-4
				s.append(val[t[j]] < 0.0)
			if s[0] == s[1] and s[1] == s[2]:
				out.append([t[0], t[1], t[2], g[0] if s[0] else t[3]])
				continue
			var one := 0 if s[1] == s[2] else (1 if s[0] == s[2] else 2)     # the corner that's alone on its side
			var a: int = t[one]
			var b: int = t[(one + 1) % 3]
			var c: int = t[(one + 2) % 3]
			var mid := []
			for e: int in [b, c]:
				var key := Vector2i(mini(a, e), maxi(a, e))
				if not cut.has(key):
					var p := pts[a]
					var q := pts[e]
					var low: bool = val[a] < 0.0
					for n in 9:
						var h := (p + q) * 0.5
						if (inside.call(h) < 0.0) == low:
							p = h
						else:
							q = h
					cut[key] = pts.size()
					pts.append(_onto((p + q) * 0.5, 1))
					val[cut[key]] = 1e-4
				mid.append(cut[key])
			var mine: Color = g[0] if s[one] else t[3]
			var other: Color = t[3] if s[one] else g[0]
			out.append([a, mid[0], mid[1], mine])
			out.append([mid[0], b, c, other])
			out.append([mid[0], c, mid[1], other])
		tri = out
	ids = {}
	for t in tri:
		var o := []
		for j in 3:
			var key := "%d %s" % [t[j], t[3].to_html()]
			if not ids.has(key):
				ids[key] = put.call(pts[t[j]], t[3], 0.0)
			o.append(ids[key])
		k._t(o[0], o[1], o[2], false)
	k.bend = []
	k.bone = 0
	var me := self
	k.tops.append(func(x: float, y: float) -> float: return me.seat(x, y))
	return self
