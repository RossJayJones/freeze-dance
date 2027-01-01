extends Node3D
## Dust, wreckage, stars, confetti and fireworks. Each kind is one MultiMesh, so one draw call however much is flying.

const Kit := preload("res://scripts/kit.gd")
const DUST := Color("d9b283")

var pools := {}
var cam: Camera3D


class Pool:
	var mm := MultiMesh.new()
	var live := []
	var most := 0


class Bit:
	var p: Vector3
	var v: Vector3
	var t := 0.0
	var life := 1.0
	var s0 := 1.0
	var s1 := 1.0
	var spin := Vector3.ZERO
	var rot := Vector3.ZERO
	var g := 0.0
	var drag := 0.0
	var col: Color
	var seed := 0.0
	var floor_y := -100.0


func _ready():
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	var pm := ShaderMaterial.new()
	pm.shader = load("res://shaders/puff.gdshader")
	pm.set_shader_parameter("lump", _lump())
	_pool("puff", q, pm, 130, true)
	var flat := ShaderMaterial.new()
	flat.shader = load("res://shaders/flat.gdshader")
	var k := Kit.new()
	k.paint("ffffff")
	k.decal(preload("res://scripts/models.gd").star(1.0, 0.36, 4), Vector3.ZERO, Vector3.RIGHT, Vector3.UP, Vector3.BACK)
	_pool("star", k.mesh(), flat, 200)
	var c := QuadMesh.new()
	c.size = Vector2(0.34, 0.2)
	var paper := flat.duplicate()
	paper.set_shader_parameter("flutter", 0.45)
	_pool("paper", c, paper, 170)
	k = Kit.new()
	k.paint("ffffff")
	k.decal([Vector2(0.15, 1.0), Vector2(-0.65, -0.12), Vector2(-0.10, -0.08), Vector2(-0.32, -1.0), Vector2(0.65, 0.22), Vector2(0.12, 0.20), Vector2(0.45, 1.0)], Vector3.ZERO, Vector3.RIGHT, Vector3.UP, Vector3.BACK)
	_pool("bolt", k.mesh(), flat, 10)
	k = Kit.new()
	k.paint("ffffff")
	for i in 18:         # a soap bubble: a thin ring, and a glint
		var a0 := TAU * i / 18
		var a1 := TAU * (i + 1) / 18
		var d0 := Vector2(cos(a0), sin(a0))
		var d1 := Vector2(cos(a1), sin(a1))
		k.decal([d0 * 0.76, d0, d1, d1 * 0.76], Vector3.ZERO, Vector3.RIGHT, Vector3.UP, Vector3.BACK)
	k.decal([Vector2(-0.58, 0.20), Vector2(-0.20, 0.58), Vector2(-0.12, 0.42), Vector2(-0.42, 0.12)], Vector3.ZERO, Vector3.RIGHT, Vector3.UP, Vector3.BACK)
	_pool("bubble", k.mesh(), flat, 40)
	k = Kit.new()
	k.paint("ffffff", 0.4, 0.2)
	k.taper(Vector3(-0.5, -0.14, -0.3), Vector3(0.5, 0.14, 0.3), Vector3(-0.3, -0.14, -0.35), Vector3(0.42, 0.14, 0.2), 0.04)
	Kit.mats()
	_pool("chunk", k.mesh(), Kit.solid, 48)


func _pool(id: String, mesh: Mesh, mat: Material, most: int, custom := false):
	var p := Pool.new()
	p.most = most
	p.mm.transform_format = MultiMesh.TRANSFORM_3D
	p.mm.use_colors = true
	p.mm.use_custom_data = custom
	p.mm.mesh = mesh
	p.mm.instance_count = most
	p.mm.visible_instance_count = 0
	var o := MultiMeshInstance3D.new()
	o.multimesh = p.mm
	o.material_override = mat
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if id == "chunk" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 60, 120))
	add_child(o)
	pools[id] = p


func _add(id: String, at: Vector3, vel: Vector3, life: float, s0: float, s1: float, col: Color) -> Bit:
	var p: Pool = pools[id]
	if p.live.size() >= p.most:
		p.live.pop_front()
	var b := Bit.new()
	b.p = at
	b.v = vel
	b.life = life
	b.s0 = s0
	b.s1 = s1
	b.col = col
	b.seed = randf()
	b.rot = Vector3(randf(), randf(), randf()) * TAU
	p.live.append(b)
	return b


## Out of the exhausts: a lick of flame, or a zap for the lightning truck
func lick(at: Vector3, vel: Vector3, zap: bool):
	if zap:
		var b := _add("bolt", at, vel * 0.7 + Vector3(0, 1.5, 0), 0.30, 0.75, 0.35, Color("ffe95a"))
		b.rot.z = randf_range(-0.6, 0.6)
		b.drag = 2.0
	else:
		for c in [["ff7a1a", 0.62], ["ffd84a", 0.34]]:
			var b := _add("puff", at, vel, 0.34, c[1], c[1] * 0.35, Color(c[0]))
			b.col.a = 1.0
			b.drag = 1.5


## What the garage's trails leave behind the truck
func bubble(at: Vector3, vel: Vector3):
	var big := randf_range(0.45, 0.95)
	var b := _add("bubble", at, vel + Vector3(randf_range(-1.2, 1.2), randf_range(1.2, 2.6), randf_range(-1.2, 1.2)), randf_range(1.2, 2.0), big * 0.5, big, [Color("d9f6ff"), Color("a8e4ff"), Color("ffd2f0"), Color("ffffff")][randi() % 4])
	b.drag = 1.4


func twinkle(at: Vector3, vel: Vector3):
	var b := _add("star", at, vel + Vector3(randf_range(-1.4, 1.4), randf_range(0.8, 2.6), randf_range(-1.4, 1.4)), randf_range(0.8, 1.3), randf_range(0.7, 1.15), 0.0, [Color("ffd83a"), Color("fff6c8"), Color("ff9ad0"), Color("8fe4ff")][randi() % 4])
	b.drag = 1.8
	b.spin.z = randf_range(-3, 3)


func smoke(at: Vector3, vel: Vector3, hue: float):
	var b := _add("puff", at, vel + Vector3(randf_range(-0.4, 0.4), randf_range(0.4, 1.0), randf_range(-0.4, 0.4)), randf_range(1.2, 1.6), 0.6, 1.6, Color.from_hsv(fposmod(hue, 1.0), 0.72, 1.0))
	b.col.a = 0.95
	b.drag = 2.2


func clear():
	for p in pools.values():
		p.live.clear()


func dust(at: Vector3, vel := Vector3.ZERO, size := 1.0, life := 0.8, alpha := 0.9):
	var b := _add("puff", at + Vector3(0, 0.25 * size, 0), vel + Vector3(randf_range(-0.6, 0.6), randf_range(0.7, 1.6), randf_range(-0.6, 0.6)), life * randf_range(0.8, 1.25), 0.40 * size, 1.25 * size, DUST.lerp(Color("bb8d5d"), randf() * 0.7))
	b.col.a = alpha
	b.drag = 2.6
	b.spin.x = randf_range(-1.2, 1.2)


func ring(at: Vector3, n: int, speed: float, size := 1.2, r := 1.1):
	for i in n:
		var a := TAU * (i + randf() * 0.6) / n
		dust(at + Vector3(cos(a), 0, sin(a)) * r, Vector3(cos(a), 0.05, sin(a)) * speed, size * randf_range(0.8, 1.2), 0.9)


func clods(at: Vector3, vel: Vector3, n := 2):
	for i in n:
		var b := _add("chunk", at, vel + Vector3(randf_range(-2, 2), randf_range(2.5, 6), randf_range(-2, 2)), 0.8, 0.22, 0.12, Color("7d5130"))
		b.g = 22.0
		b.floor_y = 0.05
		b.spin = Vector3(randf(), randf(), randf()) * 14.0


## Wet lumps of quicksand
func sand(at: Vector3, vel: Vector3, n := 2, size := 0.4):
	for i in n:
		var b := _add("chunk", at, vel + Vector3(randf_range(-1.5, 1.5), randf_range(1.5, 5.5) if vel.y >= 0.0 else 0.0, randf_range(-1.5, 1.5)), 0.8, size * randf_range(0.7, 1.3), size * 0.4, Color("ecd096") if randf() < 0.7 else Color("cfac6c"))
		b.g = 20.0
		b.floor_y = 0.05
		b.spin = Vector3(randf(), randf(), randf()) * 9.0


## A drop of mud falling off the truck
func mud(at: Vector3, vel: Vector3):
	var b := _add("chunk", at, vel + Vector3(randf_range(-1, 1), randf_range(-0.5, 1.0), randf_range(-1, 1)), 0.7, randf_range(0.20, 0.34), 0.12, Color("7a5230") if randf() < 0.6 else Color("946a3e"))
	b.g = 20.0
	b.floor_y = 0.05
	b.spin = Vector3(randf(), randf(), randf()) * 9.0


## A ring of them thrown up and out, with a pale spray
func splash(at: Vector3, n: int, speed: float):
	for i in n:
		var a := TAU * (i + randf() * 0.7) / n
		var out := Vector3(cos(a), 0, sin(a))
		sand(at + out * 1.7, out * speed * randf_range(0.5, 1.0) + Vector3(0, speed * 0.5, 0), 1, 0.55)
		if i % 2:
			var b := _add("puff", at + out * 1.6 + Vector3(0, 0.3, 0), out * speed * 0.5 + Vector3(0, speed * 0.35, 0), randf_range(0.45, 0.7), 0.4, 1.1, Color("f1dba8"))
			b.drag = 2.4
			b.col.a = 0.9


func wreckage(at: Vector3, n: int, colour: Color, push: Vector3):
	var cols := [colour, colour.darkened(0.3), Color("c4c8ca"), Color("2f2a2b"), Color("7c4224"), Color("cfe3e4")]
	for i in n:
		var a := randf() * TAU
		var b := _add("chunk", at + Vector3(cos(a) * 1.5, 0.9, sin(a) * 1.1), Vector3(cos(a) * randf_range(4, 10), randf_range(7, 14), sin(a) * randf_range(4, 10)) + push * 0.3, randf_range(1.0, 1.7), randf_range(0.35, 0.95), 0.3, cols[i % cols.size()])
		b.g = 26.0
		b.floor_y = 0.12
		b.spin = Vector3(randf_range(-12, 12), randf_range(-12, 12), randf_range(-12, 12))


func stars(at: Vector3, n: int, speed := 7.0, size := 0.42):
	var cols := [Color("ffd24a"), Color("fff3cf"), Color("ff9a5a"), Color("a8e0d6")]
	for i in n:
		var a := TAU * i / n + randf() * 0.4
		var side := cam.global_basis.x * cos(a) + cam.global_basis.y * sin(a)
		var b := _add("star", at + side * 0.8, side * speed * randf_range(0.6, 1.2), randf_range(0.5, 0.9), size, 0.0, cols[i % 4])
		b.drag = 3.0
		b.g = 3.0
		b.spin.z = randf_range(-5, 5)


func firework(at: Vector3, colour: Color):
	for i in 44:
		var d := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized()
		var b := _add("star", at, d * randf_range(13, 17), randf_range(1.0, 1.6), 0.85, 0.05, colour if i % 3 else Color("fff6dc"))
		b.drag = 1.9
		b.g = 4.5


func confetti(at: Vector3, spread: Vector3, n: int):
	var cols := [Color("f0b32e"), Color("e04a30"), Color("3f9a93"), Color("fbf0d6"), Color("7fae55"), Color("d987b5")]
	for i in n:
		var b := _add("paper", at + Vector3(randf_range(-1, 1) * spread.x, randf_range(-1, 1) * spread.y, randf_range(-1, 1) * spread.z), Vector3(randf_range(-2, 2), randf_range(-1, 4), randf_range(-2, 2)), randf_range(3.5, 5.5), 1.0, 1.0, cols[randi() % 6])
		b.g = 5.0
		b.drag = 1.7
		b.floor_y = 0.05
		b.spin = Vector3(randf_range(-7, 7), randf_range(-4, 4), randf_range(-7, 7))


func _process(dt: float):
	dt = min(dt, 0.05)
	for id in pools:
		var p: Pool = pools[id]
		var i := 0
		var keep := []
		for b: Bit in p.live:
			b.t += dt
			if b.t >= b.life:
				continue
			b.v.y -= b.g * dt
			b.v *= exp(-b.drag * dt)
			b.p += b.v * dt
			b.rot += b.spin * dt
			if b.p.y < b.floor_y:
				b.p.y = b.floor_y
				b.v = Vector3(b.v.x * 0.5, -b.v.y * 0.35, b.v.z * 0.5)
				b.spin *= 0.4
			var u := b.t / b.life
			var s: float = lerpf(b.s0, b.s1, 1.0 - (1.0 - u) * (1.0 - u)) if id == "puff" else lerpf(b.s0, b.s1, u * u)
			var bs: Basis
			match id:
				"puff": bs = Basis.IDENTITY.scaled(Vector3.ONE * s)
				"star", "bolt", "bubble": bs = (cam.global_basis * Basis(Vector3.BACK, b.rot.z)).scaled(Vector3.ONE * maxf(s, 0.001))
				_: bs = Basis.from_euler(b.rot).scaled(Vector3.ONE * s)
			p.mm.set_instance_transform(i, Transform3D(bs, b.p))
			p.mm.set_instance_color(i, b.col)
			if id == "puff":
				p.mm.set_instance_custom_data(i, Color(u, b.rot.x, b.seed, s))
			i += 1
			keep.append(b)
		p.live = keep
		p.mm.visible_instance_count = i


## Soft lumps for the dust's edges, made to tile
func _lump() -> ImageTexture:
	var nz := FastNoiseLite.new()
	nz.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	nz.frequency = 0.045
	nz.fractal_octaves = 3
	return ImageTexture.create_from_image(nz.get_seamless_image(96, 96))
