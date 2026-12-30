extends Node
## Makes the pictures the TV's home screen shows: the banner and the app's icons. The fox has just hit the ball, and it's
## coming our way. Each has a scene and a camera of its own. Run by tools/badge.sh, which saves them in android-tv/.
## Not part of the game.

const Animals := preload("res://scripts/animals.gd")
const Course := preload("res://scripts/course.gd")
const Game := preload("res://scripts/game.gd")
const Hud := preload("res://scripts/hud.gd")
const Rig := preload("res://scripts/rig.gd")
const Shape := preload("res://scripts/shape.gd")
const Things := preload("res://scripts/things.gd")
const Vox := preload("res://scripts/vox.gd")
const CAPS := [[Color("d9483b"), Color("8e2a22")], [Color("4a86d6"), Color("23508f")]]
const TURF := [Color("5d9a3e"), Color("7cae4a"), Color("9cc564"), Color("8d5f3a"), Color("6e4527")]
const LAWN := {title = "The lawn", w = 15, h = 6, S = Vector2i(0, 5), H = Vector2i(14, 5), par = 2, least = 1, look = 0,
	rows = ["...............", "...............", "...............", "...............", "...............", "..............."]}

## A golfer at the end of a big swing: arms and club are modelled for the picture, larger than in the game
class Star extends "res://scripts/rig.gd":
	func _bone(i: int, x: Transform3D):
		super(i, x if i in [Animals.BODY, Animals.HEAD, Animals.TAIL, Animals.FOOT_L, Animals.FOOT_R, Animals.EYES] else Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, 0.3, 0)))

	## hands: where they are, in blocks from the feet. up: the way the club points
	func dress_up(hands: Vector3, up: Vector3, long: float, fur: Color):
		var s := Shape.new()
		for side in [-1.0, 1.0]:
			var a := Vector3(3.2 * side, 5.0, 1.2)
			var way := hands - a
			_bar(s, a, way, Vector3(-1, 0, -1), Vector3(1, way.length(), 1), fur)
		_bar(s, hands, up, Vector3(-1.4, -1.3, -1.4), Vector3(1.4, 1.3, 1.4), Animals.DARK)
		# an iron, with a face big enough to know from across the room
		_bar(s, hands, up, Vector3(-0.5, -1.0, -0.5), Vector3(0.5, 3, 0.5), Color("2b1d16"))
		_bar(s, hands, up, Vector3(-0.4, 3, -0.4), Vector3(0.4, long + 1, 0.4), Color("dfe5ea"))
		_bar(s, hands, up, Vector3(-3.4, long, -0.5), Vector3(0.5, long + 3.4, 0.5), Color("eef2f5"))
		var m := MeshInstance3D.new()
		m.mesh = s.mesh()
		m.material_override = Things.solid
		body.add_child(m)

	## A plain block that starts at a place and lies along a way
	func _bar(s: RefCounted, at: Vector3, way: Vector3, a: Vector3, b: Vector3, col: Color):
		var y := way.normalized()
		var x := y.cross(Vector3.BACK).normalized()
		Animals._block(s, 0, at + a, at + b, col, at, Basis(x, y, x.cross(y)))

const Outline := "shader_type canvas_item;
uniform float wide = 6.0; uniform vec4 ink : source_color;
void fragment() { vec4 c = texture(TEXTURE, UV); float a = 0.0;
	for (int i = 0; i < 24; i++) { float r = float(i) * 0.2618; a = max(a, texture(TEXTURE, UV + vec2(cos(r), sin(r)) * wide * TEXTURE_PIXEL_SIZE).a); }
	COLOR = vec4(mix(ink.rgb, min(c.rgb * vec3(1.14, 1.10, 1.04), vec3(1.0)), c.a), max(a, c.a)); }"
const Quiet := "shader_type canvas_item;
uniform vec2 glow = vec2(0.5); uniform float soft = 3.0;
void fragment() { vec3 c = vec3(0.0);
	for (int i = 0; i < 25; i++) c += texture(TEXTURE, UV + (vec2(float(i % 5), float(i / 5)) - 2.0) * soft * TEXTURE_PIXEL_SIZE).rgb / 25.0;
	float d = distance(UV, glow);
	c = mix(c, vec3(dot(c, vec3(0.3, 0.6, 0.1))), 0.05) * mix(vec3(1.06, 1.03, 0.94), vec3(0.42, 0.52, 0.66), smoothstep(0.12, 0.78, d));
	COLOR = vec4(c, 1.0); }"


func _ready():
	Things.mats()
	Course.ground_shader = load("res://shaders/ground.gdshader")
	await _picture("banner", Vector2i(1920, 1080), {cam = [Vector3(6.0, 0.40, 5.6), Vector3(5.98, 0.89, 3.0), 39.0], fox = [Vector3(6.24, 0, 3.0), -0.62],
		ball = [Vector3(5.36, 0.47, 4.2), 0.155], flag = Vector3(7.25, 0, 1.4), bear = Vector3(8.5, 0, 0.3), from = Vector3(5.75, 0.05, 3.35), title = true, glow = Vector2(0.55, 0.6)})
	await _picture("icon_wide", Vector2i(1296, 1296), {cam = [Vector3(5.76, 0.40, 6.2), Vector3(5.76, 0.66, 3.0), 47.0], fox = [Vector3(6.12, 0, 3.0), -0.62],
		ball = [Vector3(5.50, 0.34, 4.2), 0.17], flag = Vector3(6.78, 0, 1.7), from = Vector3(5.75, 0.05, 3.35), glow = Vector2(0.5, 0.5)})
	get_tree().quit()


func _view(size: Vector2i, clear: bool, c: Array) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = size
	vp.own_world_3d = true
	vp.transparent_bg = clear
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.fov = c[2]
	cam.near = 0.2
	cam.look_at_from_position(c[0], c[1])
	return vp


func _picture(name_: String, size: Vector2i, o: Dictionary):
	seed(7)
	# behind: the park, the flag and its hole, somebody cheering
	var far := _view(size, false, o.cam)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("6db6c6")
	far.add_child(env)
	var park := Course.new(LAWN)
	far.add_child(park)
	park.flag.position = o.flag
	park.cloth.rotation.y = 0.25
	if o.has("bear"):
		var b := Rig.new("bear")
		far.add_child(b)
		b.set_process(false)
		b.stand(o.bear, -0.42, false)
		b.floor_y = 0.001
		b.hop = 0.25
		b.happy = true
		b.open = 1.0
		b.wide = 0.95
		b.colours(CAPS[1][0], CAPS[1][1])
		b._pose(1.0)
	var near := _view(size, true, o.cam)
	for vp in [far, near]:
		var f := Star.new("fox")
		vp.add_child(f)
		f.set_process(false)
		f.stand(o.fox[0], o.fox[1], false)
		f.floor_y = 0.004
		f.twist = -8.0
		f.lean = -4.0
		f.nod = Vector3(3, 30, 7)
		f.tail = 6.0
		f.colours(CAPS[0][0], CAPS[0][1])
		f._pose(1.0)
		f.body.visible = vp == near
		f.shade.visible = vp == far
		if vp == near:
			f.dress_up(Vector3(-5, 7, 5.5), Vector3(-0.70, 0.66, 0.1), 7.5, Color("e67c32"))
	near.add_child(_ball(o.ball[0], o.ball[1]))
	# bits of turf, thrown from where the ball was
	var from: Vector3 = o.from
	var bits := []
	for i in 46:
		var u := randf()
		var at := from.lerp(o.ball[0], u * 0.95) + Vector3(randf_range(-1, 1), randf_range(-0.5, 1.1), randf_range(-0.6, 0.6)) * 0.28 * (0.5 + u)
		at.y = maxf(at.y, 0.03)
		if at.distance_to(o.ball[0]) < o.ball[1] * 2.0 or (at.x > 5.78 and at.y > 0.3):
			continue
		var c: Color = TURF[randi() % 5]
		bits.append([Transform3D(Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU) * Basis.from_scale(Vector3.ONE * randf_range(0.028, 0.062)), at), c])
	near.add_child(Things.many(Things.mesh("bit"), bits))
	# put together: the background softer and darker towards the edges, then the fox with a dark edge, then the name
	var out := SubViewport.new()
	out.size = size
	out.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(out)
	for p in [[far, Quiet], [near, Outline]]:
		var r := TextureRect.new()
		r.texture = p[0].get_texture()
		var sh := Shader.new()
		sh.code = p[1]
		var m := ShaderMaterial.new()
		m.shader = sh
		r.material = m
		out.add_child(r)
		if p[1] == Quiet:
			r.material.set_shader_parameter("glow", o.glow)
			r.material.set_shader_parameter("soft", size.y / 700.0)
		else:
			r.material.set_shader_parameter("ink", Color("2b1d16"))
			r.material.set_shader_parameter("wide", size.y / 200.0)
	if o.has("title"):
		var hud := Hud.new()
		var l := Label.new()
		out.add_child(l)
		hud.dress(l, 250, Hud.CREAM, 58)
		l.add_theme_constant_override("shadow_offset_x", 5)
		l.add_theme_constant_override("shadow_offset_y", 14)
		l.text = "Counting golf"
		l.size = Vector2(1920, 300)
		l.position = Vector2(0, 12)
		hud.free()
	for i in 8:
		await RenderingServer.frame_post_draw
	var im := out.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	for s in ([["banner", 640, 360]] if name_ == "banner" else [["icon_wide", 432, 432], ["icon", 192, 192]]):
		var small: Image = im.duplicate()
		if s[0] == "icon":           # tighter: a launcher cuts the edges off the wide one by itself
			small = im.get_region(Rect2i(size.x * 13 / 100, size.y * 14 / 100, size.x * 72 / 100, size.y * 72 / 100))
		small.resize(s[1], s[2], Image.INTERPOLATE_LANCZOS)
		small.save_png("res://android-tv/%s.png" % s[0])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			im.save_png(a.substr(4).path_join(name_ + ".png"))
	for vp in [far, near, out]:
		vp.queue_free()


## A white one, so that nobody can take it for anything but golf
func _ball(at: Vector3, r: float) -> Node3D:
	var v := Vox.new(Vector3i(-5, -5, -5), Vector3i(4, 4, 4))
	for x in range(-5, 5):
		for y in range(-5, 5):
			for z in range(-5, 5):
				var d := Vector3(x + 0.5, y + 0.5, z + 0.5)
				if d.length() < 5.2:
					v.dot(x, y, z, Color("fffdf6"))
	# dimples
	v.paint(func(x, y, z):
		var n := [x, y, z].filter(func(q): return q in [-2, 1]).size()
		return Color("cdd3d9") if n >= 2 and Vector3(x, y, z).abs()[Vector3(x, y, z).abs().max_axis_index()] > 3 else null)
	var s := Shape.new()
	v.into(s, r / 5.0)
	var m := MeshInstance3D.new()
	m.mesh = s.mesh()
	m.material_override = Things.solid.duplicate()
	m.material_override.set_shader_parameter("tint", Color(1.4, 1.32, 1.2))
	m.position = at
	m.rotation = Vector3(0.35, 0.5, 0.2)
	return m
