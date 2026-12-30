extends Node3D
## Stars, drops of water, smoke and ink over the sea. Each kind is one MultiMesh, so one draw however many there are, and
## none when there aren't any. All solid: see-through layers are what a slow TV minds most, so things shrink away and don't fade.
## Places and sizes are in the first version's pixels, on its stage.

const World := preload("res://scripts/world.gd")
const Store := preload("res://scripts/store.gd")
const STARS := [Color("e8b33a"), Color("fbf0d6"), Color("e0603e"), Color("e6f3f0")]
const UP := 1.6                          # how high over the sea they are

var pools := {}
var few := 1.0


class Pool:
	var o := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	var live := []


class Bit:
	var p: Vector2
	var a: Vector2                        # moves this far by the time it's at its biggest, and then this far
	var b: Vector2
	var peak := 0.7
	var t := 0.0
	var life := 1.0
	var size := 1.0
	var turn := 0.0
	var spin := 0.0
	var col: Color


func _ready():
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/bits.gdshader")
	for id in ["star", "drop", "puff"]:
		var p := Pool.new()
		p.mm.transform_format = MultiMesh.TRANSFORM_3D
		p.mm.use_colors = true
		p.mm.mesh = Store.thing("bit_" + id, Callable(self, "_" + id))
		p.mm.instance_count = 70 if id == "star" else 36
		p.mm.visible_instance_count = 0
		p.o.multimesh = p.mm
		p.o.material_override = mat
		p.o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.o.custom_aabb = AABB(Vector3(-40, -5, -60), Vector3(120, 40, 120))
		p.o.visible = false
		add_child(p.o)
		pools[id] = p


## Flat shapes facing up, 1 from the middle to the edge, with an inked edge
static func _flat(points: Array, fat := 0.16) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer in 2:
		for i in points.size():
			for p in [Vector2.ZERO, points[(i + 1) % points.size()], points[i]]:
				st.set_color(Color(1, 1, 1, layer))
				st.set_normal(Vector3.UP)
				var q: Vector2 = p if layer or p == Vector2.ZERO else p + p.normalized() * fat
				st.add_vertex(Vector3(q.x, 0.04 * layer, q.y))
	return st.commit()


static func _star() -> ArrayMesh:
	var p := []
	for i in 8:
		p.append(Vector2.from_angle(TAU * i / 8) * (1.0 if i % 2 == 0 else 0.4))
	return _flat(p, 0.17)


static func _drop() -> ArrayMesh:
	var p := []
	for i in 14:
		var a := TAU * i / 14
		var v := Vector2(cos(a) * 0.62, sin(a) * 0.62 + 0.3)
		if i in [10, 11]:
			v = Vector2(0, -1) if i == 10 else Vector2(0.25, -0.45)
		p.append(v)
	return _flat(p, 0.16)


static func _puff() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer in 2:
		for i in 3:
			for s in 18:
				for q in [[0, 0], [1, 1], [0, 1], [0, 0], [1, 0], [1, 1]]:
					var t: float = PI * 0.5 * (i + q[0]) / 3.0
					var u: float = TAU * (s + q[1]) / 18.0
					var n := Vector3(sin(t) * cos(u), cos(t), sin(t) * sin(u))
					st.set_color(Color(1, 1, 1, layer))
					st.set_normal(n)
					# nearly flat: anything lower would slide out from under it, as the lens is shifted
					st.add_vertex(Vector3(n.x, n.y * 0.2, n.z) * (1.0 if layer else 1.13) - Vector3(0, 0.0 if layer else 0.26, 0))
	return st.commit()


func _add(id: String, at: Vector2, a: Vector2, b: Vector2, life: float, size: float, col: Color) -> Bit:
	var p: Pool = pools[id]
	if p.live.size() >= p.mm.instance_count:
		p.live.pop_front()
	var o := Bit.new()
	o.p = at
	o.a = a
	o.b = b
	o.life = life
	o.size = size
	o.col = col
	p.live.append(o)
	return o


func clear():
	for p in pools.values():
		p.live.clear()


func sparkles(at: Vector2, n := 12, r0 := 60.0, big := 1.0):
	n = ceili(n * few)
	for i in n:
		var d := Vector2.from_angle(TAU * i / n + randf() * 0.3) * (r0 + randf() * 40)
		var o := _add("star", at, d, d * 1.1 + Vector2(0, 10), randf_range(0.9, 1.2), 15.5 * big, STARS[i % 4])
		o.spin = 2.4


func splash(at: Vector2):
	for i in 10:
		var a := TAU * i / 10
		var r := randf_range(50, 80)
		var o := _add("drop", at, Vector2(cos(a) * r, sin(a) * r * 0.6 - 20), Vector2(cos(a) * r * 1.15, sin(a) * r * 0.7 + 10), 0.8, 13.0, Color("e6f3f0"))
		o.turn = -a - PI / 2
		o.peak = 0.6


func smoke(at: Vector2):
	for i in 5:
		_add("puff", at, Vector2(randf_range(-20, 20), randf_range(-16, -36)), Vector2(randf_range(-28, 28), randf_range(-26, -52)), 0.7 + i * 0.08, randf_range(16, 25), Color("f3ead6")).peak = 0.45


func ink(at: Vector2):
	for i in 10:                         # a ring of them, so that its face shows in the middle
		var d := Vector2.from_angle(TAU * i / 10 + 0.3) * randf_range(62, 84) * Vector2(1, 0.8)
		_add("puff", at + Vector2(0, 14), d * 0.8, d * 1.15, 1.5 + (i % 3) * 0.12, randf_range(17, 27), Color("7d5fa6").lerp(Color("9a7cc4"), randf())).peak = 0.4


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
		for o: Bit in p.live:
			o.t += dt
			if o.t >= o.life:
				continue
			var u := o.t / o.life
			u = 1.0 - (1.0 - u) * (1.0 - u)
			var at := o.p + (o.a * (u / o.peak) if u < o.peak else o.a.lerp(o.b, (u - o.peak) / (1.0 - o.peak)))
			var s := o.size / 83.0 * (lerpf(0.3, 1.1, u / o.peak) if u < o.peak else 1.1 * (1.0 - pow((u - o.peak) / (1.0 - o.peak), 2)))
			p.mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, o.turn + o.spin * u).scaled(Vector3.ONE * maxf(s, 0.001)), World.under(at, UP + i * 0.004)))
			p.mm.set_instance_color(i, o.col)
			i += 1
			keep.append(o)
		p.live = keep
		p.mm.visible_instance_count = i
		p.o.visible = i > 0


func warm():
	sparkles(Vector2(800, 400), 1)
	splash(Vector2(800, 400))
	smoke(Vector2(800, 400))
