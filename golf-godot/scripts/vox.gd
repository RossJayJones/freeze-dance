extends RefCounted
## A block of voxels to model with, and the step that turns it into a mesh: faces nobody can see are left out, flat
## neighbours of the same colour become one face, and each corner is shaded by how boxed in it is.
##
## Positions are whole voxels. With `sym` on, everything drawn at x is drawn at -1 - x too, so a model is an even number
## of voxels wide with its middle at 0.

const Shape := preload("res://scripts/shape.gd")
const OPEN := [0.25, 0.55, 0.80, 1.0]     # shading for a corner with 3, 2, 1 or 0 neighbours round it

var lo: Vector3i
var dim: Vector3i
var grid := PackedByteArray()
var palette := [Color.WHITE]             # index 0 is empty
var index := {}
var sym := false


func _init(from: Vector3i, to: Vector3i, mirrored := false):
	lo = from
	dim = to - from + Vector3i.ONE
	grid.resize(dim.x * dim.y * dim.z)
	sym = mirrored


func ink(col) -> int:
	if col == null:
		return 0
	if not index.has(col):
		index[col] = palette.size()
		palette.append(col if col is Color else Color(col))
	return index[col]


func at(x: int, y: int, z: int) -> int:
	x -= lo.x
	y -= lo.y
	z -= lo.z
	if x < 0 or y < 0 or z < 0 or x >= dim.x or y >= dim.y or z >= dim.z:
		return 0
	return grid[x + dim.x * (y + dim.y * z)]


func _one(x: int, y: int, z: int, i: int):
	x -= lo.x
	y -= lo.y
	z -= lo.z
	if x < 0 or y < 0 or z < 0 or x >= dim.x or y >= dim.y or z >= dim.z:
		return
	grid[x + dim.x * (y + dim.y * z)] = i


func dot(x: int, y: int, z: int, col):
	var i := ink(col)
	_one(x, y, z, i)
	if sym:
		_one(-1 - x, y, z, i)


## Fill a box, both corners included. A null colour carves.
func box(a: Vector3i, b: Vector3i, col):
	var i := ink(col)
	for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
				_one(x, y, z, i)
				if sym:
					_one(-1 - x, y, z, i)


## A rounded lump filling the box from a to b. power 2 is an egg; the higher, the squarer. only: recolour, don't add
func lump(a: Vector3i, b: Vector3i, col, power := 3.0, only := false):
	var i := ink(col)
	var mid := (Vector3(a) + Vector3(b)) / 2.0
	var r := (Vector3(b) - Vector3(a)) / 2.0 + Vector3.ONE * 0.5
	for z in range(a.z, b.z + 1):
		for y in range(a.y, b.y + 1):
			for x in range(a.x, b.x + 1):
				var d := (Vector3(x, y, z) - mid).abs() / r
				if pow(d.x, power) + pow(d.y, power) + pow(d.z, power) <= 1.0:
					if not only or at(x, y, z):
						_one(x, y, z, i)
						if sym:
							_one(-1 - x, y, z, i)


## A thick line of voxels
func line(a: Vector3, b: Vector3, thick: int, col):
	var i := ink(col)
	var n := int((b - a).length() * 2.0) + 1
	for k in n + 1:
		var p := a.lerp(b, float(k) / n) - Vector3.ONE * (thick - 1) / 2.0
		var q := Vector3i(roundi(p.x), roundi(p.y), roundi(p.z))
		for z in thick:
			for y in thick:
				for x in thick:
					_one(q.x + x, q.y + y, q.z + z, i)
					if sym:
						_one(-1 - q.x - x, q.y + y, q.z + z, i)


## Paint the front-most voxel at (x, y), or stick a new one on it
func front(x: int, y: int, col, stick := false):
	for z in range(lo.z + dim.z - 1, lo.z - 1, -1):
		if at(x, y, z):
			dot(x, y, z + int(stick), col)
			return


func fronts(x0: int, y0: int, x1: int, y1: int, col, stick := false):
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			front(x, y, col, stick)


## Recolour what's there, by a rule: what(x, y, z) says which colour, or null to leave it
func paint(what: Callable):
	for z in range(lo.z, lo.z + dim.z):
		for y in range(lo.y, lo.y + dim.y):
			for x in range(lo.x, lo.x + dim.x):
				if at(x, y, z):
					var col = what.call(x, y, z)
					if col != null:
						_one(x, y, z, ink(col))


func filled() -> int:
	var k := 0
	for i in grid:
		k += int(i > 0)
	return k


## Add this to a shape: each voxel `size` across, voxel (0, 0, 0)'s low corner at `shift`
func into(s: Shape, size: float, shift := Vector3.ZERO, part := 0, skip := []):
	var ax := [Vector3i(1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, 0, 1)]
	var step := [1, dim.x, dim.x * dim.y]
	for a in 3:
		var u := (a + 1) % 3
		var w := (a + 2) % 3
		for side in [1, -1]:
			var out: Vector3i = ax[a] * side
			if out in skip:
				continue
			for i in dim[a]:
				var mask := PackedInt32Array()
				mask.resize(dim[u] * dim[w])
				var any := false
				for q in dim[w]:
					for p in dim[u]:
						var g: int = grid[i * step[a] + p * step[u] + q * step[w]]
						if g == 0:
							continue
						var o := Vector3i.ZERO
						o[a] = i + side
						o[u] = p
						o[w] = q
						o += lo
						if at(o.x, o.y, o.z):
							continue
						any = true
						var U: Vector3i = ax[u]
						var W: Vector3i = ax[w]
						var e := [0, 0, 0, 0]       # left, right, below, above in the layer in front of the face
						e[0] = int(at(o.x - U.x, o.y - U.y, o.z - U.z) > 0)
						e[1] = int(at(o.x + U.x, o.y + U.y, o.z + U.z) > 0)
						e[2] = int(at(o.x - W.x, o.y - W.y, o.z - W.z) > 0)
						e[3] = int(at(o.x + W.x, o.y + W.y, o.z + W.z) > 0)
						var key := g
						for k in 4:                  # corners: 0 low low, 1 high low, 2 low high, 3 high high
							var su := 1 if k & 1 else -1
							var sw := 1 if k & 2 else -1
							var s1: int = e[1 if k & 1 else 0]
							var s2: int = e[3 if k & 2 else 2]
							var d := o + U * su + W * sw
							var open := 0 if s1 and s2 else 3 - s1 - s2 - int(at(d.x, d.y, d.z) > 0)
							key |= open << (8 + k * 2)
						mask[p + q * dim[u]] = key
				if any:
					_faces(s, mask, a, u, w, i, side, size, shift, part)


func _faces(s: Shape, mask: PackedInt32Array, a: int, u: int, w: int, i: int, side: int, size: float, shift: Vector3, part: int):
	var nu := dim[u]
	var nw := dim[w]
	var face := Vector3.ZERO
	face[a] = side
	for q in nw:
		var p := 0
		while p < nu:
			var key := mask[p + q * nu]
			if key == 0:
				p += 1
				continue
			var o := [(key >> 8) & 3, (key >> 10) & 3, (key >> 12) & 3, (key >> 14) & 3]
			var wide := 1
			var tall := 1
			if o[0] == o[1] and o[2] == o[3]:
				while p + wide < nu and mask[p + wide + q * nu] == key:
					wide += 1
			if o[0] == o[2] and o[1] == o[3]:
				while q + tall < nw:
					var same := true
					for k in wide:
						if mask[p + k + (q + tall) * nu] != key:
							same = false
							break
					if not same:
						break
					tall += 1
			for y in tall:
				for x in wide:
					mask[p + x + (q + y) * nu] = 0
			var c := []
			for k in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var r := Vector3.ZERO
				r[a] = i + (1 if side > 0 else 0)
				r[u] = p + k[0] * wide
				r[w] = q + k[1] * tall
				c.append((r + Vector3(lo)) * size + shift)
			s.quad(c, face, palette[key & 255], [OPEN[o[0]], OPEN[o[1]], OPEN[o[3]], OPEN[o[2]]], part)
			p += wide
