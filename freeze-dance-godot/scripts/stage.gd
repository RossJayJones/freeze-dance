extends Node3D
## The dance floor and the stage behind it: glowing tiles, a sunburst in a ring of bulbs, loudspeakers, curtains, and spotlights
## that swing slowly. It turns to ice for a freeze and to night at the end. All its light is painted on or worked out in the
## shaders: there are no Godot lights.
##
## Nothing here ever flashes. The quickest thing is the loudspeakers' small thump; lamps take seconds to swell and fade.

const Store := preload("res://scripts/store.gd")

static var mat: ShaderMaterial

var floor_mat := ShaderMaterial.new()
var ground := MeshInstance3D.new()
var rays: MeshInstance3D
var ball: MeshInstance3D
var beams := []
var beam_mat := ShaderMaterial.new()
var icicles: MeshInstance3D
var moon: MeshInstance3D
var theme := Vector3(0.18, 0.44, 0.68)
var theme_to := theme
var ice := 0.0
var ice_to := 0.0
var night := 0.0
var night_to := 0.0
var drop := 0.0                          # how far the icicles have come down, and how fast they're moving
var drop_v := 0.0
var clock := 0.0
var spot := Vector4(0, 0, 1.2, 1)
var spot_to := spot


## Something made with form.gd that isn't a dancer, as a node
static func thing(id: String, file: String, what: String) -> MeshInstance3D:
	if mat == null:
		mat = ShaderMaterial.new()
		mat.shader = load("res://shaders/set.gdshader")
	var m: Array = Store.thing(id, Store.maker(file, what, [], true))
	var o := MeshInstance3D.new()
	o.mesh = m[0]
	o.material_override = mat
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return o


const LAMPS := [-3.4, -1.75, 0.0, 1.75, 3.4]


func _init():
	floor_mat.shader = load("res://shaders/floor.gdshader")
	floor_mat.render_priority = -2
	var p := PlaneMesh.new()
	p.size = Vector2(22, 11)
	ground.mesh = p
	ground.position.z = 0.5
	ground.material_override = floor_mat
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
	add_child(thing("scenery", "scenery", "scenery"))
	rays = thing("sunburst", "scenery", "sunburst")
	rays.position = Vector3(0, 1.75, -4.36)
	add_child(rays)
	ball = thing("mirror_ball", "scenery", "mirror_ball")
	ball.position = Vector3(1.62, 2.72, -1.2)
	add_child(ball)
	moon = thing("moon", "scenery", "moon_shape")
	moon.position = Vector3(1.2, 0.98, -3.95)
	moon.scale = Vector3.ONE * 0.62
	add_child(moon)
	icicles = thing("icicles", "props", "icicles")
	icicles.visible = false
	add_child(icicles)
	moon.visible = false
	beam_mat.shader = load("res://shaders/beam.gdshader")
	var shape: ArrayMesh = Store.thing("beam", Store.maker("scenery", "beam_shape"))
	for x in LAMPS:
		var b := MeshInstance3D.new()
		b.mesh = shape
		b.material_override = beam_mat
		b.position = Vector3(x, 3.25, -1.75)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(b)
		beams.append(b)


func colour(c: Color, now := false):
	theme_to = Vector3(c.r, c.g, c.b)
	if now:
		theme = theme_to


func light(at: Vector3, wide := 1.2, bright := 1.0):
	spot_to = Vector4(at.x, at.z, wide, bright)


## pic: how high the top of the picture is over the middle of the floor, for the icicles
func step(dt: float, beat: float, thump: float, top: float, moving := 1.0):
	clock += dt * moving
	theme = theme.lerp(theme_to, 1.0 - exp(-dt * 7.0))
	ice = move_toward(ice, ice_to, dt * (6.0 if ice_to > 0.0 else 3.0))
	night = move_toward(night, night_to, dt * 0.8)
	spot = spot.lerp(spot_to, 1.0 - exp(-dt * 9.0))
	for g in [["theme", theme], ["ice", ice], ["night", night], ["beat", beat], ["thump", thump * (1.0 - ice)]]:
		if _told.get(g[0]) != g[1]:
			_told[g[0]] = g[1]
			RenderingServer.global_shader_parameter_set(g[0], g[1])
	moon.visible = night > 0.05
	floor_mat.set_shader_parameter(&"spot", spot)
	rays.rotation.z = clock * 0.05
	ball.rotation.y = clock * 0.35
	for i in beams.size():
		beams[i].rotation = Vector3(0.25, 0, -LAMPS[i] * 0.13 + 0.16 * sin(clock * 0.55 + i * 1.7))
	# the icicles shoot down, and bounce once
	var to := 1.0 if ice_to > 0.0 else 0.0
	drop_v += ((to - drop) * 260.0 - drop_v * 18.0) * minf(dt, 0.03)
	drop = clampf(drop + drop_v * minf(dt, 0.03), -0.2, 1.25)
	icicles.visible = drop > 0.02
	icicles.position = Vector3(0, top + 0.75 * (1.0 - drop), 0.6)

var _told := {}
