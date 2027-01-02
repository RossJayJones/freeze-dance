extends Node3D
## Smoke, steam, spray, confetti, and everything that glows. Each kind is one MultiMesh, so one draw call however much there is.

const MOST := 150
const GLOWS := 90
const BITS := 110
const HEARTS := 12
const PARTY := [Color("f04a3a"), Color("ffc53a"), Color("3fb58e"), Color("fff3d6"), Color("4f93e6"), Color("b48cf0")]
const Store := preload("res://scripts/store.gd")

var puffs := MultiMesh.new()
var glows := MultiMesh.new()
var bits := MultiMesh.new()
var hearts := MultiMesh.new()
var loving := []                         # {p, t, turn}
var face := Basis.IDENTITY               # the camera's, for what turns to it
var falling := []                        # {p, v, t, life, axis, turn, spin, col}
var live := []                           # {p, v, t, life, s0, s1, drag, g, col, seed, turn}
var n := 0
static var lump: Texture2D
static var grain: Texture2D


static func noise(size: int, fine: float) -> Texture2D:
	var nz := FastNoiseLite.new()
	nz.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	nz.frequency = fine
	nz.fractal_octaves = 3
	var i := nz.get_seamless_image(size, size)
	i.generate_mipmaps()
	return ImageTexture.create_from_image(i)


func _init():
	lump = Store.thing("noise_lump", func(): return noise(96, 0.045))
	grain = Store.thing("noise_grain", func(): return noise(256, 0.11))
	for m in [[puffs, MOST, "puff"], [glows, GLOWS, "glow"]]:
		var q := QuadMesh.new()
		q.size = Vector2(2, 2)
		m[0].transform_format = MultiMesh.TRANSFORM_3D
		m[0].use_colors = true
		m[0].use_custom_data = true
		m[0].mesh = q
		m[0].instance_count = m[1]
		m[0].visible_instance_count = 0
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/%s.gdshader" % m[2])
		if m[2] == "puff":
			mat.set_shader_parameter("lump", lump)
		mat.render_priority = 1 if m[2] == "glow" else 0
		var o := MultiMeshInstance3D.new()
		o.multimesh = m[0]
		o.material_override = mat
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.custom_aabb = AABB(Vector3(-500, -50, -500), Vector3(1000, 200, 1000))
		add_child(o)
	bits.transform_format = MultiMesh.TRANSFORM_3D
	bits.use_colors = true
	bits.mesh = Store.thing("confetti", func():
		var k: RefCounted = load("res://scripts/draw/kit.gd").new()
		k.paint("ffffff", 0, 0, 0.55)
		k.crate(Vector3(-0.5, -0.02, -0.32), Vector3(0.5, 0.02, 0.32), "yY")
		return k.mesh())
	hearts.transform_format = MultiMesh.TRANSFORM_3D
	hearts.use_colors = true
	hearts.mesh = Store.thing("heart", func(): return load("res://scripts/draw/beings.gd").hearts().mesh())
	for m in [[bits, BITS], [hearts, HEARTS]]:
		m[0].instance_count = m[1]
		m[0].visible_instance_count = 0
		var b := MultiMeshInstance3D.new()
		b.multimesh = m[0]
		b.material_override = ShaderMaterial.new()
		b.material_override.shader = load("res://shaders/fixed.gdshader")
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.custom_aabb = AABB(Vector3(-500, -50, -500), Vector3(1000, 200, 1000))
		add_child(b)


func clear():
	live.clear()
	falling.clear()
	loving.clear()
	hearts.visible_instance_count = 0
	puffs.visible_instance_count = 0
	bits.visible_instance_count = 0


## Confetti out of the sky over a place, `wide` across, for a few seconds
func party(over: Vector3, wide: Vector3):
	falling.clear()
	for i in BITS:
		falling.append({p = over + Vector3(randf_range(-1, 1), randf_range(0, 2.2), randf_range(-1, 1)) * wide, v = Vector3(0, randf_range(-2.1, -1.3), 0), t = -randf() * 1.2, life = 9.0,
			axis = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized(), turn = randf() * TAU, spin = randf_range(2.0, 5.0), col = PARTY.pick_random()})


## A heart that floats up, after a moment
func heart(at: Vector3, after := 0.0):
	if loving.size() < HEARTS:
		loving.append({p = at, t = -after, turn = randf() * TAU})


func puff(at: Vector3, vel: Vector3, life: float, s0: float, s1: float, col: Color, drag := 1.5, g := 0.0):
	if live.size() >= MOST:
		live.pop_front()
	live.append({p = at, v = vel, t = 0.0, life = life, s0 = s0, s1 = s1, drag = drag, g = g, col = col, seed = randf(), turn = randf() * TAU})


## Start this frame's list of glows
func dark():
	n = 0


## Light in the air round a lamp
func glow(at: Vector3, size: float, col: Color, strong: float, hard := 0.0):
	_glow(Transform3D(Basis.from_scale(Vector3.ONE * size), at), col, strong, hard, 1.0)


## Light on the ground, long in the direction of `yaw`
func pool(at: Vector3, long: float, wide: float, yaw: float, col: Color, strong: float):
	_glow(Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI / 2) * Basis.from_scale(Vector3(long, wide, 1)), at), col, strong, 0.0, 0.0)


func _glow(t: Transform3D, col: Color, strong: float, hard: float, face: float):
	if n >= GLOWS or strong < 0.01:
		return
	glows.set_instance_transform(n, t)
	glows.set_instance_color(n, Color(col, strong))
	glows.set_instance_custom_data(n, Color(face, hard, 0, 0))
	n += 1


func lay():
	glows.visible_instance_count = n


func _process(dt: float):
	dt = minf(dt, 0.05)
	if falling:
		_confetti(dt)
	if loving:
		_love(dt)
	if live.is_empty():
		puffs.visible_instance_count = 0
		return
	var i := 0
	for b in live:
		b.t += dt
		b.v += Vector3(0, b.g, 0) * dt
		b.v *= exp(-b.drag * dt)
		b.p += b.v * dt
	live = live.filter(func(b): return b.t < b.life)
	for b in live:
		var u: float = b.t / b.life
		puffs.set_instance_transform(i, Transform3D(Basis.IDENTITY, b.p))
		puffs.set_instance_color(i, b.col)
		puffs.set_instance_custom_data(i, Color(u, b.turn, b.seed, lerpf(b.s0, b.s1, 1.0 - (1.0 - u) * (1.0 - u))))
		i += 1
	puffs.visible_instance_count = i


func _love(dt: float):
	loving = loving.filter(func(b): return b.t < 2.0)
	var i := 0
	for b in loving:
		b.t += dt
		if b.t <= 0.0:
			continue
		b.p.y += dt * 0.55
		var big: float = 0.34 * minf(1.0, b.t * 5.0) * (1.0 - smoothstep(1.5, 2.0, b.t))
		hearts.set_instance_transform(i, Transform3D((face * Basis(Vector3.BACK, 0.2 * sin(b.t * 3.0 + b.turn))).scaled(Vector3.ONE * maxf(big, 0.001)), b.p + Vector3(sin(b.t * 2.2 + b.turn) * 0.12, 0, 0)))
		hearts.set_instance_color(i, Color("ef4a5f"))
		i += 1
	hearts.visible_instance_count = i


func _confetti(dt: float):
	falling = falling.filter(func(b): return b.p.y > 0.0 and b.t < b.life)
	var i := 0
	for b in falling:
		b.t += dt
		b.turn += b.spin * dt
		b.p += (b.v + Vector3(sin(b.turn * 0.7) * 0.7, 0, cos(b.turn * 0.5) * 0.3)) * dt
		bits.set_instance_transform(i, Transform3D(Basis(b.axis, b.turn).scaled(Vector3.ONE * 0.26), b.p))
		bits.set_instance_color(i, b.col)
		i += 1
	bits.visible_instance_count = i
