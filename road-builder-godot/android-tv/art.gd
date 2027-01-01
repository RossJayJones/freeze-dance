extends "res://test/kit.gd"
## Not part of the game: draws the launcher's pictures into this folder, from the game's own models.
## godot --path . res://android-tv/art.tscn   With out=<folder> they go there instead.
##
## The family's TV shows an app as a round icon, about 150 across: icon_front on icon_back, cut to the middle two thirds. So the whole
## bulldozer stands inside that circle, on a plain colour. Other launchers use the banner.

const TITLE := "Road builder"            # the app's own name is in export_presets.cfg, package/name
const Dozer := preload("res://scripts/dozer.gd")
const Fx := preload("res://scripts/fx.gd")
const Stage := preload("res://scripts/stage.gd")
const M := preload("res://scripts/models.gd")
const BIG := 1296                        # three times what's needed, and then made smaller

var at := "res://android-tv/"


func _ready():
	await open()
	at = opt.get("out", at) + ("/" if opt.has("out") else "")
	game.quality.use("full", "msaa=4,smooth=0")
	await _icon()
	await _banner()
	finish()


func _save(im: Image, name_: String, size: Vector2i):
	var o := im.duplicate()
	o.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	o.save_png(at + name_ + ".png")


# ---------------------------------------------------------------- the icon

func _icon():
	var im := await _photo()
	# into the middle of the circle: what's furthest out, all round, should be as far from the edge as can be
	var used := im.get_used_rect()
	print("      it covers %s of %d" % [used, BIG])
	var front := _centred(im, used, 0.605)
	var back := _plain()
	_save(front, "icon_front", Vector2i(432, 432))
	_save(back, "icon_back", Vector2i(432, 432))
	# the old kind of icon, for launchers that don't cut it: just the circle's middle
	_save(_middle(front, back), "icon", Vector2i(192, 192))


func _middle(front: Image, back: Image) -> Image:
	var whole := back.duplicate()
	whole.blend_rect(front, Rect2i(0, 0, BIG, BIG), Vector2i.ZERO)
	return whole.get_region(Rect2i(BIG / 6, BIG / 6, BIG * 2 / 3, BIG * 2 / 3))


## The bulldozer by itself, cut out
func _photo() -> Image:
	RenderingServer.global_shader_parameter_set("ink_px", 4.6)
	var vp := SubViewport.new()
	vp.size = Vector2i(BIG, BIG)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_8X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var cam := Camera3D.new()
	cam.fov = 22
	vp.add_child(cam)
	var d: Node3D = Dozer.new()
	vp.add_child(d)
	d.dress({paint = 0, hat = 0, horn = 0, road = 0})
	d.place(Vector3.ZERO, Vector2i(1, 0))
	d.posing = true
	d.show_off = -0.80
	d.yaw = -0.80
	d.look_at_us = 1.0
	d.wave = 9.0
	d.blink = 60.0                       # not caught with its eyes shut
	await wait(0.6)
	d.set_process(false)
	var mid := Vector3(0.05, 0.47, 0.0)
	cam.look_at_from_position(mid + Vector3(0.0, 0.62, 2.0).normalized() * float(opt.get("far", "5.3")), mid)
	for i in 4:
		await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	im.fix_alpha_edges()
	vp.queue_free()
	RenderingServer.global_shader_parameter_set("ink_px", 1.5)
	return im


## Cut out, with the circle round everything that's drawn in the middle of the picture, and so much of its width
func _centred(im: Image, used: Rect2i, share: float) -> Image:
	var pts := []
	for y in range(used.position.y, used.end.y, 3):
		var first := -1
		var last := -1
		for x in range(used.position.x, used.end.x, 2):
			if im.get_pixel(x, y).a > 0.5:
				first = x if first < 0 else first
				last = x
		if first >= 0:
			pts.append_array([Vector2(first, y), Vector2(last, y)])
	var c := Vector2(used.get_center())
	var step := 60.0
	var r := 0.0
	while step > 0.05:                   # creep towards whatever is furthest away
		var far := Vector2.ZERO
		r = 0.0
		for p in pts:
			if p.distance_to(c) > r:
				r = p.distance_to(c)
				far = p
		c = c.move_toward(far, step)
		step *= 0.93
	var k := share * BIG / (2.0 * r)
	var o := im.duplicate()
	o.resize(int(im.get_width() * k), int(im.get_height() * k), Image.INTERPOLATE_LANCZOS)
	var out := Image.create(BIG, BIG, false, Image.FORMAT_RGBA8)
	out.blit_rect(o, Rect2i(Vector2i.ZERO, o.get_size()), Vector2i(Vector2.ONE * BIG / 2 - c * k))
	return out


## One colour, a little lighter in the middle, and a flat shadow for it to stand on
func _plain() -> Image:
	var im := Image.create(BIG, BIG, false, Image.FORMAT_RGBA8)
	var a := Color(opt.get("light", "72b8b6"))
	var b := Color(opt.get("dark", "3a7f88"))
	for y in BIG:
		for x in BIG:
			var p := Vector2(x, y) / BIG - Vector2(0.5, 0.5)
			var col := a.lerp(b, smoothstep(0.05, 0.36, (p + Vector2(0.05, 0.08)).length()))
			var q := ((p - Vector2(0.0, 0.185)) / Vector2(0.29, 0.085)).length()
			col = col.darkened(0.38 * smoothstep(1.0, 0.80, q))
			im.set_pixel(x, y, col)
	return im


# ---------------------------------------------------------------- the banner

func _banner():
	await _scene()
	var im := await _shot(Rect2(0, 6, 1920, 290), 236)
	for w in [320, 480, 640]:
		_save(im, "banner_%d" % w, Vector2i(w, w * 9 / 16))
	if opt.has("out"):
		im.save_png(at + "banner_full.png")


## The window as it is, with the game's name over it
func _shot(where: Rect2, tall: int) -> Image:
	var over := Control.new()
	game.hud.add_child(over)
	game.hud.text(over, TITLE, tall, where, Color("fbf0d6"), 62)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	over.queue_free()
	return im


## The bulldozer at the end of the road it has laid, throwing up earth. In a wide picture the house is further along, clear of the name.
func _scene(wide := false):
	game.home(false)
	game.later.clear()
	game.hud.root.hide()
	var st: Node3D = game.stage
	var b := Board.new(1, false, 1)
	b.g.resize(b.cols * b.rows)
	var id := func(x, y): return b.id(Vector2i(x, y))
	b.start = id.call(10, 4)
	b.goal = id.call(10 if wide else 8, 0)
	b.side = "t"
	for q in [[3, 3, 1], [4, 1, 1], [9, 2, 2], [10, 2, 2], [8 if wide else 10, 0, 1]]:
		b.g[id.call(q[0], q[1])] = q[2]
	st.lay_out(b, b.g, 21)
	var way := [[10, 4], [9, 4], [8, 4], [7, 4], [6, 4], [6, 3], [6, 2], [7, 2], [7, 1]] + ([[8, 1], [9, 1], [10, 1], [10, 0]] if wide else [[7, 0], [8, 0]])
	for i in way.size() - 1:
		st.lay(id.call(way[i][0], way[i][1]), id.call(way[i + 1][0], way[i + 1][1]))
	for i in st.road:
		for k in 4:
			if st.road[i][k] != 0.0:
				st.road[i][k] = -999.0
	st.show_road()
	st.folk.clear()
	var d: Node3D = game.dozer
	d.place(st.spot(id.call(10, 4)), Vector2i(1, 0))
	d.show_off = null
	d.yaw = 0.0
	d.look_at_us = 0.55
	d.wave = 9.0
	d.blink = 60.0                       # not caught with its eyes shut
	d.posing = true
	await wait(0.6)
	d.set_process(false)
	var p: Vector3 = d.at
	seed(5)                              # the same earth every time
	for i in 26:
		var one: Array = [p + Vector3(0.62, 0.16, randf_range(-0.40, 0.40)), Vector3(randf_range(0.5, 1.6), randf_range(1.0, 2.6), randf_range(-0.7, 1.4))]
		game.fx.clods(one[0], Vector3(1, 0, 0), 1)
	await wait(0.16)
	st.see(Stage.eye(p + Vector3(2.12, 1.40, 2.22), p + Vector3(-0.02, 0.60, 0.0)), 34.0)
	st.env.environment.background_color = Color("8fc2bb")
