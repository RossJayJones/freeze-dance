extends Node3D
## Dust, smoke, earth, water, sparkles, confetti and the z's of whoever's asleep. Each kind is one MultiMesh, so one draw however many
## there are, and none when there aren't any. All solid: see-through layers are what a slow TV minds most.

const STARS := [Color("e8b33a"), Color("fbf0d6"), Color("f0a07a"), Color("9fd0c8")]
const PAPER := [Color("e8b33a"), Color("cf4a2f"), Color("2f7470"), Color("fbf0d6"), Color("6f8f4e"), Color("c27a9a")]
const EARTH := [Color("8f6238"), Color("a5733f"), Color("7a5230")]
const WATER := [Color("bfe6e0"), Color("7fc4c4"), Color("4a9dae")]

var pools := {}
var few := 1.0                          # share of the confetti


class Pool:
	var o := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	var live := []


class Bit:
	var p: Vector3
	var v: Vector3
	var t := 0.0
	var life := 1.0
	var size := 1.0
	var turn := 0.0
	var spin := 0.0
	var tumble := 0.0
	var g := 0.0
	var drag := 0.0
	var grow := 1.0
	var col: Color


func _ready():
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/bits.gdshader")
	_pool("star", _star(), mat, 60)
	_pool("puff", _lump(), mat, 70)
	_pool("lump", _clod(), mat, 60)
	_pool("paper", _paper(), mat, 90)
	_pool("zed", _zed(), mat, 12)


func _pool(id: String, mesh: Mesh, mat: Material, most: int):
	var p := Pool.new()
	p.mm.transform_format = MultiMesh.TRANSFORM_3D
	p.mm.use_colors = true
	p.mm.mesh = mesh
	p.mm.instance_count = most
	p.mm.visible_instance_count = 0
	p.o.multimesh = p.mm
	p.o.material_override = mat
	p.o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.o.custom_aabb = AABB(Vector3(-20, -3, -20), Vector3(80, 20, 60))
	p.o.visible = false
	add_child(p.o)
	pools[id] = p


static func _build(add: Callable) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	add.call(func(p: Vector3, n: Vector3, ink: bool):
		st.set_color(Color(1, 1, 1, 0.0 if ink else 1.0))
		st.set_normal(n)
		st.add_vertex(p))
	return st.commit()


## A four-pointed star, inked, lying back a little towards us. One unit from its middle to a point.
static func _star() -> ArrayMesh:
	return _build(func(put: Callable):
		for layer in 2:
			var r := 1.0 if layer else 1.36
			for i in 8:
				var a := TAU * i / 8
				var b := TAU * (i + 1) / 8
				var ra := r if i % 2 == 0 else (0.32 if layer else 0.50)
				var rb := r if i % 2 else (0.32 if layer else 0.50)
				var z := 0.05 * layer
				put.call(Vector3(0, 0, z), Vector3.UP, not layer)
				put.call(Vector3(cos(b) * rb, sin(b) * rb, z), Vector3.UP, not layer)
				put.call(Vector3(cos(a) * ra, sin(a) * ra, z), Vector3.UP, not layer))


static func _balls(put: Callable, list: Array, rows_: int, round_: int):
	for b in list:
		var rows := []
		for i in rows_ + 1:
			var t := PI * i / rows_
			var row := []
			for s in round_:
				var u := TAU * s / round_
				row.append(Vector3(sin(t) * cos(u), cos(t), sin(t) * sin(u)))
			rows.append(row)
		for i in rows_:
			for s in round_:
				for q in [[0, 0], [1, 1], [0, 1], [0, 0], [1, 0], [1, 1]]:
					if (i == 0 and q == [0, 1]) or (i == rows_ - 1 and q == [1, 0]):
						pass
					var n: Vector3 = rows[i + q[0]][(s + q[1]) % round_]
					put.call(b[0] + n * b[1], n, false)


static func _lump() -> ArrayMesh:
	return _build(func(put: Callable):
		_balls(put, [[Vector3(-0.5, -0.1, 0), 0.6], [Vector3(0.1, 0.12, 0.1), 0.78], [Vector3(0.65, -0.12, 0), 0.52]], 3, 7))


static func _clod() -> ArrayMesh:
	return _build(func(put: Callable):
		_balls(put, [[Vector3.ZERO, 1.0]], 3, 5))


static func _paper() -> ArrayMesh:
	return _build(func(put: Callable):
		for p in [[-1, -1.5], [1, 1.5], [1, -1.5], [-1, -1.5], [-1, 1.5], [1, 1.5]]:
			put.call(Vector3(p[0], p[1], 0), Vector3.UP, false))


static func _zed() -> ArrayMesh:
	return _build(func(put: Callable):
		for layer in 2:
			var w := 0.0 if layer else 0.26
			var z := 0.06 * layer
			var quad := func(a: Vector2, b: Vector2, c: Vector2, d: Vector2):
				for q in [a, b, c, a, c, d]:
					put.call(Vector3(q.x, q.y, z), Vector3.UP, not layer)
			quad.call(Vector2(-0.8 - w, 0.45 - w), Vector2(0.8 + w, 0.45 - w), Vector2(0.8 + w, 0.9 + w), Vector2(-0.8 - w, 0.9 + w))
			quad.call(Vector2(-0.8 - w, -0.9 - w), Vector2(0.8 + w, -0.9 - w), Vector2(0.8 + w, -0.45 + w), Vector2(-0.8 - w, -0.45 + w))
			quad.call(Vector2(-0.8 - w, -0.5), Vector2(-0.15 + w, -0.5), Vector2(0.8 + w, 0.5), Vector2(0.15 - w, 0.5)))


func _add(id: String, at: Vector3, vel: Vector3, life: float, size: float, col: Color) -> Bit:
	var p: Pool = pools[id]
	if p.live.size() >= p.mm.instance_count:
		p.live.pop_front()
	var b := Bit.new()
	b.p = at
	b.v = vel
	b.life = life
	b.size = size
	b.col = col
	p.live.append(b)
	return b


func clear():
	for p in pools.values():
		p.live.clear()


func sparkles(at: Vector3, n := 10):
	for i in n:
		var a := TAU * (i + randf()) / n
		var b := _add("star", at + Vector3(0, 0.2, 0.1), Vector3(cos(a), sin(a) + 0.5, -sin(a) * 0.4) * randf_range(1.6, 3.4), randf_range(0.6, 0.95), randf_range(0.09, 0.15), STARS[randi() % 4])
		b.drag = 3.4
		b.g = 1.5
		b.spin = randf_range(-2, 2)


func smoke(at: Vector3, k := 1.0):
	var b := _add("puff", at, Vector3(randf_range(-0.10, 0.06), randf_range(0.7, 1.0), randf_range(-0.1, 0.1)), 0.75, 0.085 * k, Color("8f8880").lerp(Color("cfc6b8"), randf()))
	b.drag = 1.2
	b.turn = randf_range(-0.3, 0.3)
	b.grow = 1.8


## Dust, kicked up sideways
func dust(at: Vector3, n := 3, k := 1.0, col := Color("e6d5ac")):
	for i in n:
		var a := TAU * (i + randf() * 0.8) / n
		var b := _add("puff", at + Vector3(cos(a) * 0.12, 0.08, sin(a) * 0.12), Vector3(cos(a), randf_range(0.3, 0.8), sin(a)) * randf_range(0.5, 1.2) * k, randf_range(0.45, 0.7), 0.13 * k, col.lerp(Color.WHITE, randf() * 0.25))
		b.drag = 3.0
		b.turn = randf_range(-0.2, 0.2)


## Lumps of earth, hopping ahead
func clods(at: Vector3, d: Vector3, n := 1, k := 1.0, cols := EARTH):
	for i in n:
		var b := _add("lump", at, (d * randf_range(0.2, 0.9) + Vector3(randf_range(-0.6, 0.6), randf_range(1.0, 1.9), randf_range(-0.6, 0.6))) * k, randf_range(0.35, 0.6), randf_range(0.030, 0.058) * k, cols[randi() % cols.size()])
		b.g = 7.0
		b.spin = randf_range(-6, 6)


func burst(at: Vector3, n: int, cols: Array, k := 1.0):
	for i in n:
		var a := TAU * (i + randf() * 0.7) / n
		var b := _add("lump", at + Vector3(cos(a) * 0.15, 0.1, sin(a) * 0.15), Vector3(cos(a) * randf_range(0.6, 1.5), randf_range(2.0, 3.6), sin(a) * randf_range(0.6, 1.4)) * k, randf_range(0.7, 0.95), randf_range(0.045, 0.095), cols[randi() % cols.size()])
		b.g = 8.0
		b.spin = randf_range(-6, 6)


func zed(at: Vector3):
	var b := _add("zed", at, Vector3(0.10, 0.26, -0.20), 2.2, 0.085, Color("fbf0d6"))
	b.turn = -0.12
	b.spin = 0.12
	b.grow = 1.5


## Over an area w by d, from h up
func confetti(mid := Vector3.ZERO, w := 9.0, d := 5.0, h := 4.5):
	for i in int(44 * few):
		var b := _add("paper", mid + Vector3(randf_range(-w, w) / 2, h + randf_range(0, 2.6), randf_range(-d, d) / 2), Vector3(0, -1.5, 0), 4.2, 0.052 * w / 9.0, PAPER[randi() % 6])
		b.spin = randf_range(-5, 5)
		b.tumble = randf_range(3, 8)


func _process(dt: float):
	dt = minf(dt, 0.05)
	for id in pools:
		var p: Pool = pools[id]
		if p.live.is_empty():
			if p.o.visible:
				p.o.visible = false
				p.mm.visible_instance_count = 0
			continue
		var i := 0
		var keep := []
		var lean := Basis(Vector3.RIGHT, -0.75)
		for b: Bit in p.live:
			b.t += dt
			if b.t >= b.life or b.p.y < -0.5:
				continue
			b.v.y -= b.g * dt
			b.v *= exp(-b.drag * dt)
			b.p += b.v * dt
			b.turn += b.spin * dt
			var u := b.t / b.life
			var s := b.size
			var bs := Basis(Vector3.BACK, b.turn)
			match id:
				"star":
					bs = lean * bs
					s *= smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.65, 1.0, u))
				"zed":
					bs = lean * bs
					s *= smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(0.75, 1.0, u)) * lerpf(0.7, b.grow, u)
				"puff": s *= lerpf(0.35, 1.2 * b.grow, 1.0 - (1.0 - u) * (1.0 - u)) * (1.0 - smoothstep(0.5, 1.0, u))
				"lump": s *= 1.0 - smoothstep(0.8, 1.0, u)
				"paper":
					bs = lean * bs * Basis(Vector3.RIGHT, b.t * b.tumble)
					b.p.x += sin(b.t * 2.0 + b.tumble) * dt * 0.4
			p.mm.set_instance_transform(i, Transform3D(bs.scaled(Vector3.ONE * maxf(s, 0.001)), b.p))
			p.mm.set_instance_color(i, b.col)
			i += 1
			keep.append(b)
		p.live = keep
		p.mm.visible_instance_count = i
		p.o.visible = i > 0
