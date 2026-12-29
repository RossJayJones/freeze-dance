extends "res://bake/pics.gd"
## Photographs the pictures the TV's home screen shows: the banner and the app's icons. Run by tools/badge.sh, which
## saves them in android-tv/. Not part of the game.

const Course := preload("res://scripts/course.gd")
const Game := preload("res://scripts/game.gd")
const Hud := preload("res://scripts/hud.gd")


func _ready():
	await _picture(Vector2i(320, 180), "banner", Vector3(7.1, 2.0, 7.4), Vector3(7.02, 0.95, 2.0), 25.0)
	await _picture(Vector2i(192, 192), "icon", Vector3(6.1, 1.5, 7.0), Vector3(6.02, 0.80, 2.0), 17.0)
	await _picture(Vector2i(432, 432), "icon_wide", Vector3(6.1, 1.5, 7.0), Vector3(6.02, 0.80, 2.0), 25.0)
	get_tree().quit()


func _picture(size: Vector2i, name_: String, from: Vector3, to: Vector3, fov: float):
	var vp := SubViewport.new()
	vp.size = size * 3
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("8cc6cb")
	vp.add_child(env)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.fov = fov
	cam.look_at_from_position(from, to)
	var park := Course.new(Game.PARK)
	vp.add_child(park)
	park.flag.position = Vector3(8.25 if name_ == "banner" else 6.95, 0, 1.2)
	park.cloth.rotation.y = 0.35
	var ball := Things.node("ball0")
	vp.add_child(ball)
	ball.position = Vector3(6.72, 0.165, 2.75)
	var who := [["fox", 5.9, 0.3, 2.1]] if name_ != "banner" else [["fox", 5.55, 0.3, 2.1], ["bear", 6.55, 0.12, 1.75], ["penguin", 7.5, -0.2, 1.9]]
	if name_ == "banner":
		ball.position = Vector3(6.12, 0.165, 2.7)
	for w in who:
		var r := Rig.new(w[0])
		vp.add_child(r)
		r.stand(Vector3(w[1], 0, w[3]), w[2], false)
		r.floor_y = 0.001
		r.life = 1.0
		var c := int(w[0] == "bear")
		r.colours(CAPS[c][0], CAPS[c][1])
	for i in 12:
		await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	if name_ == "banner":
		# the name, in the game's own lettering
		var words := SubViewport.new()
		words.size = vp.size
		words.transparent_bg = true
		words.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(words)
		var hud := Hud.new()
		var l := Label.new()
		words.add_child(l)
		hud.dress(l, 142, Hud.CREAM, 34)
		l.text = "Counting golf"
		l.size = Vector2(960, 170)
		l.position = Vector2(0, 2)
		for i in 3:
			await RenderingServer.frame_post_draw
		var t := words.get_texture().get_image()
		t.convert(Image.FORMAT_RGBA8)
		im.blend_rect(t, Rect2i(Vector2i.ZERO, t.get_size()), Vector2i.ZERO)
		hud.free()
	im.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	im.convert(Image.FORMAT_RGB8)
	im.save_png("res://android-tv/%s.png" % name_)
	vp.queue_free()
