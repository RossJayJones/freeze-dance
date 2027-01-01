extends Node3D
## One of the four places, with the parts of it that move: clouds, smoke, palms, snow and the shelter's doors.

const Actor := preload("res://scripts/actor.gd")
const Scenery := preload("res://scripts/place_facts.gd")
const Store := preload("res://scripts/store.gd")
const Fx := preload("res://scripts/fx.gd")
const Pose := preload("res://scripts/pose.gd")
const DUST := {forest = "ddc996", winter = "ffffff", desert = "f0d3a0", christmas = "ffffff"}
const FLAKES := 100

var key := ""
var shelter: Actor
var front: Actor
var clouds: Actor
var halo: MeshInstance3D
var snow: MeshInstance3D
var side := 0.0                          # how much further out a wide screen shows, in the game's pixels
var wings: MeshInstance3D
var clock := 0.0
var open := 0.0                          # the doors, 0..1
var open_to := 0.0
var tick := 0


static func snow_mesh() -> ArrayMesh:
	return Store.thing("snow", Fx.snow.bind(FLAKES))


func _init(k := ""):
	if k.is_empty():
		return
	key = k
	name = k.capitalize()
	var m: Array = Store.thing("land_" + key, func(): return load("res://scripts/scenery.gd").new().land(key))
	add_child(_mesh(m[0], "paint"))
	if m[1]:
		halo = _mesh(m[1], "halo")
		add_child(halo)
	shelter = Actor.new("shelter_" + key, Store.maker("scenery", "shelter", [key]), Scenery.U)
	shelter.transform = Scenery.home_at()
	shelter.fall(Vector3(-0.35, 0, -0.2))
	add_child(shelter)
	front = Actor.new("front_" + key, Store.maker("scenery", "front", [key]), Scenery.U)
	front.fall(Vector3(-0.35, 0, -0.2))
	add_child(front)
	clouds = Actor.new("clouds_" + key, Store.maker("scenery", "clouds", [key]), 1.0, false)
	clouds.body.custom_aabb = AABB(Vector3(-90, -20, -90), Vector3(180, 80, 60))
	add_child(clouds)
	if key in ["winter", "christmas"]:
		snow = _mesh(snow_mesh(), "snow")
		snow.custom_aabb = AABB(Vector3(-40, -4, -20), Vector3(80, 30, 40))
		add_child(snow)
	step(0.0)


static func _mesh(m: Mesh, shader: String) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh = m
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/%s.gdshader" % shader)
	o.material_override = mat
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return o


## A phone or a tablet sees past the edges of what a TV shows, so there's more land there. A TV never draws it.
func shape(side_: float, spread: float):
	side = side_
	var more := side > 0.0 or spread > 1.0
	if more and wings == null:
		wings = _mesh(Store.thing("wings_" + key, func(): return load("res://scripts/scenery.gd").new().wings(key)), "paint")
		add_child(wings)
	if wings:
		wings.visible = more
	if snow:
		snow.material_override.set_shader_parameter("spread", Vector2(1.0 + side / 800.0, spread))
	tick = 1                             # so that the clouds move at once
	step(0.0)


func light():
	var l: Array = Scenery.LIGHT[key]
	RenderingServer.global_shader_parameter_set("sun_tint", l[0])
	RenderingServer.global_shader_parameter_set("shade_tint", l[1])
	RenderingServer.global_shader_parameter_set("fall_tint", l[2])


func step(dt: float):
	clock += dt
	# the slow things only need moving every other frame
	tick += 1
	if tick % 2 and dt > 0.0 and open == open_to:
		return
	open = move_toward(open, open_to, dt * 2.6)
	for i in 3:
		var c: Array = [[90, 260, 90.0], [200, 190, 120.0], [320, 230, 105.0]][i]
		var u := fmod(clock / c[2] + 0.2 + i * 0.3, 1.0)
		var d := 70.0
		var k: float = c[1] / 100.0 * Scenery.U * (30.0 + d) / 30.0
		clouds.bone(i, Transform3D(Basis.from_scale(Vector3.ONE * k), Scenery.place(-c[1] * 0.5 - 60 - side + (1720.0 + c[1] + side * 2.0) * u, c[0] + c[1] * 0.225, d)))
	clouds.push()
	var wide := open * open * (3.0 - 2.0 * open)
	match key:
		"forest":
			for s: int in [-1, 1]:
				shelter.bone(1 if s < 0 else 2, Actor.about(s * Scenery.DOOR, 0, Basis(Vector3.UP, s * wide * 1.9)))
		"desert":
			shelter.bone(1, Actor.about(-24, 0, Basis(Vector3.UP, -wide * 1.8)))
			for i in 2:
				var top: Vector2 = Scenery.PALMS[i]
				var s := Pose.swing(clock, 2600 + i * 500)
				shelter.bone(3 + i, Actor.about(top.x, top.y, Basis.from_euler(Vector3(0.03 * cos(clock * 0.9), 0, 0.055 * s)), Vector3.ZERO, [14, 30][i]))
		_:
			shelter.bone(1, Actor.about(-24, 0, Basis(Vector3.UP, -wide * 1.8)))
			for i in 4:
				var u := fmod(clock / 4.6 + i * 0.25, 1.0)
				var s := lerpf(0.35, 1.7, sqrt(u)) * smoothstep(0.0, 0.1, u) * (1.0 - smoothstep(0.6, 1.0, u))
				var at := Scenery.CHIMNEY
				shelter.bone(5 + i, Actor.about(at.x, at.y, Basis.from_scale(Vector3.ONE * maxf(s, 0.001)), Vector3(-70.0 * u * u - 14 * u, 150.0 * (1.0 - (1.0 - u) * (1.0 - u)), 0), at.z))
			shelter.bone(9, Transform3D.IDENTITY if fmod(clock, 1.3) < 0.75 else Actor.NONE)
	shelter.push()
