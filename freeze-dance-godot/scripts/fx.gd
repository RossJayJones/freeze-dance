extends Node3D
## Dust, bits of ice, sparkles and confetti. Each kind is one MultiMesh, so one draw however many there are, and none when
## there aren't any. All solid: see-through layers are what a slow TV minds most.

const Store := preload("res://scripts/store.gd")
const PAPER := [Color("eeb73c"), Color("d8392f"), Color("26a892"), Color("fbf0d6"), Color("4f8fd0"), Color("c2589a")]

var pools := {}
var few := 1.0                           # share of the confetti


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
	var col: Color


func _ready():
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/bits.gdshader")
	_pool("star", Store.thing("bit_star", Store.maker("bits", "star")), mat, 60)
	_pool("puff", Store.thing("bit_puff", Store.maker("bits", "puff")), mat, 40)
	_pool("ice", Store.thing("bit_ice", Store.maker("bits", "ice")), mat, 60)
	_pool("paper", Store.thing("bit_paper", Store.maker("bits", "paper")), mat, 90)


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
	p.o.custom_aabb = AABB(Vector3(-10, -2, -8), Vector3(20, 12, 20))
	p.o.visible = false
	add_child(p.o)
	pools[id] = p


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


func sparkles(at: Vector3, n := 10, wide := 0.9):
	for i in n:
		var a := TAU * (i + randf()) / n
		var d := Vector3(cos(a), sin(a), 0)
		var b := _add("star", at + d * wide * 0.6 + Vector3(0, 0, 0.5), d * randf_range(0.8, 2.0), randf_range(0.6, 1.0), randf_range(0.05, 0.09), [Color("eeb73c"), Color("fbf0d6")][i % 2])
		b.drag = 2.6
		b.spin = randf_range(-2, 2)


func puffs(at: Vector3, n := 4, s := 1.0):
	for i in n:
		var side := 1.0 if i % 2 else -1.0
		var b := _add("puff", at + Vector3(side * 0.10, 0.05, 0.10), Vector3(side * randf_range(0.5, 1.1), randf_range(0.1, 0.35), randf_range(-0.1, 0.4)) * s, randf_range(0.35, 0.55), 0.085 * s, Color("e9dfd6"))
		b.drag = 3.0
		b.turn = randf_range(-0.2, 0.2)


## Chips fly off a statue: a few as it freezes, many as it thaws
func chips(at: Vector3, n := 16, k := 1.0):
	for i in n:
		var a := TAU * (i + randf()) / n
		var d := Vector3(cos(a), sin(a) * 0.9 + 0.3, randf_range(0.0, 0.7))
		var b := _add("ice", at + Vector3(cos(a) * 0.45, sin(a) * 0.75, 0.3), d * randf_range(1.4, 3.0) * k, randf_range(0.6, 0.95), randf_range(0.04, 0.085), Color("d6f3ff").lerp(Color.WHITE, randf()))
		b.g = 5.5
		b.drag = 0.8
		b.spin = randf_range(-7, 7)
		b.tumble = randf_range(2, 8)


## one: just a piece, to have it drawn
func confetti(one := false):
	for i in (1 if one else int(80 * few)):
		var b := _add("paper", Vector3(0, 1, 1) if one else Vector3(randf_range(-3.2, 3.2), 3.2 + randf_range(0, 3.5), randf_range(-1.2, 1.6)), Vector3(0, -1.25, 0), 5.6, 0.040, PAPER[randi() % 6])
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
		for b: Bit in p.live:
			b.t += dt
			if b.t >= b.life or b.p.y < 0.0:
				continue
			b.v.y -= b.g * dt
			b.v *= exp(-b.drag * dt)
			b.p += b.v * dt
			b.turn += b.spin * dt
			var u := b.t / b.life
			var s := b.size
			var bs := Basis(Vector3.BACK, b.turn)
			match id:
				"star": s *= smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.65, 1.0, u))
				"ice":
					s *= 1.0 - smoothstep(0.7, 1.0, u)
					bs = bs * Basis(Vector3.RIGHT, 0.5 * sin(b.t * b.tumble))
				"puff": s *= lerpf(0.35, 1.2, 1.0 - (1.0 - u) * (1.0 - u)) * (1.0 - smoothstep(0.55, 1.0, u))
				"paper":
					bs = bs * Basis(Vector3.RIGHT, b.t * b.tumble)
					b.p.x += sin(b.t * 2.0 + b.tumble) * dt * 0.35
			p.mm.set_instance_transform(i, Transform3D(bs.scaled(Vector3.ONE * maxf(s, 0.0005)), b.p))
			p.mm.set_instance_color(i, b.col)
			i += 1
			keep.append(b)
		p.live = keep
		p.mm.visible_instance_count = i
		p.o.visible = i > 0
