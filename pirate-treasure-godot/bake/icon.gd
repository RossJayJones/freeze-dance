extends Node3D
## Paints the launcher's pictures: the banner and the icon, each a scene of its own like a page of a pop-up book. Run by
## tools/icon.sh, which scales them down into android-tv/. Not part of the game.

const Facts := preload("res://scripts/facts.gd")
const World := preload("res://scripts/world.gd")
const Art := preload("res://scripts/art.gd")
const Sea := preload("res://scripts/sea_art.gd")
const Kit := preload("res://scripts/kit.gd")
const Thing := preload("res://scripts/thing.gd")
const Paper := preload("res://scripts/paper.gd")

var stage: Node3D
var vp: SubViewport


func put(id: String, make: Callable, at: Vector3, basis_ := Basis.IDENTITY, size := 1.0, life := [], casts := false) -> Thing:
	var t := Thing.new(id, make, life, basis_, size, casts)
	t.position = at
	t.both(&"phase", 0.9)
	stage.add_child(t)
	return t


static func puffy(seed_: int) -> Kit:
	var k := Kit.new()
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	k.ink("fffaf0", 4)
	for i in 6:
		k.ball(-90 + i * 36, -14 * sin(i * 0.63) - r.randf() * 14, 32 + 18 * sin(i * 0.63), 26 + 16 * sin(i * 0.63), 0, 14)
	return k


func ship(at: Vector3, turn: float, size: float, tilt := 0.0) -> Node3D:
	var o := Node3D.new()
	o.position = at
	o.basis = Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, tilt)
	o.scale = Vector3.ONE * size
	stage.add_child(o)
	for p in [["hull_red_tall", Sea.hull.bind("red", true)], ["sail_star_tall", Sea.sail_tall.bind("star")], ["flag_star_tall", Sea.flag_tall.bind("heart")]]:
		var t := Thing.new(p[0], p[1], Facts.ship_life(), World.flat(), 1.0, false)
		t.both(&"phase", 0.9)
		o.add_child(t)
	return o


func _ready():
	RenderingServer.global_shader_parameter_set("paper", Paper.grain())
	RenderingServer.global_shader_parameter_set("paint", Paper.paint())
	RenderingServer.global_shader_parameter_set("sun_tint", Vector3(1.10, 1.03, 0.92))
	RenderingServer.global_shader_parameter_set("shade_tint", Vector3(0.78, 0.72, 0.80))
	RenderingServer.global_shader_parameter_set("grain", 0.0016)
	var out: String = OS.get_cmdline_user_args()[0]
	await banner(out)
	await icon(out)
	get_tree().quit()


func open(w: int, h: int, sky: Array):
	vp = SubViewport.new()
	vp.size = Vector2i(w, h)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	stage = Node3D.new()
	vp.add_child(stage)
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.background_canvas_max_layer = -10
	var we := WorldEnvironment.new()
	we.environment = env
	stage.add_child(we)
	var back := CanvasLayer.new()
	back.layer = -20
	vp.add_child(back)
	var g := Gradient.new()
	g.colors = PackedColorArray(sky)
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = Vector2(0, 1)
	var tr := TextureRect.new()
	tr.texture = gt
	tr.size = Vector2(w, h)
	back.add_child(tr)


func camera(from: Vector3, to: Vector3, fov: float):
	var c := Camera3D.new()
	c.fov = fov
	stage.add_child(c)
	c.look_at_from_position(from, to)
	c.current = true


func shoot(file: String):
	for i in 6:
		await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.save_png(file)
	vp.queue_free()


func sea(near: float, wide: float, rows: Array):
	for i in rows.size():
		var r: Array = rows[i]
		put("wave%d_%d" % [i, int(near * 100)], Sea.wave.bind(wide, r[1], r[2], r[3], r[4], r[5]), Vector3(r[6] if r.size() > 6 else 0.0, r[7] if r.size() > 7 else 0.0, r[0]))


func isle(at: Vector3, size: float):
	# the treasure island: sand, its hill, and the X
	var k := func() -> Kit:
		var o := Kit.new()
		o.ink("e6cf8e", 4)
		o.ball(0, 30, 190, 40, -10, 60)
		o.add(Art.make("hill"), 0, 6, 0, 1.0)
		o.add(Art.make("xmark"), 0, -58, 42, 1.0)
		o.add(Art.make("palm"), -118, 12, 34, 1.15)
		o.add(Art.make("rock"), 128, 14, 34, 0.62)
		return o
	put("page_isle", k, at, Basis.IDENTITY, size)


func title(words: String, size: int, at: Vector2, lean := -1.6):
	var top := CanvasLayer.new()
	vp.add_child(top)
	var f := load("res://scripts/ui.gd").bold()
	for pass_ in [[Vector2(0.03, 0.085), "2b1d16", 0.30], [Vector2.ZERO, "2b1d16", 0.27], [Vector2.ZERO, "fbf0d6", 0.0]]:
		var l := Label.new()
		l.add_theme_font_override("font", f)
		l.add_theme_font_size_override("font_size", size)
		l.add_theme_color_override("font_color", Color(pass_[1]))
		l.add_theme_color_override("font_outline_color", Color(pass_[1]))
		l.add_theme_constant_override("outline_size", int(size * pass_[2]))
		l.text = words
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(vp.size.x, size * 1.3)
		l.pivot_offset = l.size / 2
		l.position = at + pass_[0] * size
		l.rotation_degrees = lean
		top.add_child(l)


func parrot(at: Vector3, size: float, turn := 0.0, left := false):
	var life := Facts.parrot_life(false)
	if left:                              # what the parts turn about is the other way round too
		for i in 8:
			life[0][i].x = -life[0][i].x
	var t := put("parrot_left" if left else "parrot", func(): return Sea.parrot().mirror() if left else Sea.parrot(), at, Basis(Vector3.UP, turn), size, life)
	t.move(Facts.CARRY, Vector3.ZERO, 1.0)
	return t


## Water thrown up by the bow: cut-out tongues of spray, each curling over, with a few drops
func spray(at: Vector3, size: float, turn := 0.0):
	put("spray", func() -> Kit:
		var k := Kit.new()
		k.lit = false
		for layer in [[Kit.INK, 2.6, 0.0], ["f4faf5", 0.0, 3.0], ["b5dfdb", -9.0, 5.0]]:
			k.ink(layer[0], 0)
			for t in [[-52, 62, -34, 26], [-22, 92, -30, 27], [14, 78, 22, 25], [44, 56, 32, 23], [72, 34, 26, 18]]:
				var pts := []
				for i in 9:
					var f := i / 8.0
					pts.append(Vector2(t[0] - t[3] * (1 - f) + t[2] * f * f - layer[1] * (1 - f * 0.5), 14 - t[1] * f - layer[1] * f))
				for i in range(8, -1, -1):
					var f := i / 8.0
					pts.append(Vector2(t[0] + t[3] * (1 - f * f) + t[2] * f * f + layer[1] * (1 - f * 0.5), 14 - t[1] * pow(f, 1.25) - layer[1] * f))
				k.prism(pts, layer[2], layer[2] + 1.5)
			for d in [[-78, -62, 7], [-46, -92, 5], [2, -96, 6], [40, -88, 7], [88, -46, 6]]:
				if layer[1] >= 0:
					k.prism(Kit.ring(d[0], d[1], d[2] + layer[1], d[2] + layer[1], 0, 14), layer[2], layer[2] + 1.5)
		return k, at, Basis(Vector3.UP, turn), size)


func banner(out: String):
	open(2560, 1440, [Color("3f97a4"), Color("9fd0c0"), Color("fbe6b0")])
	camera(Vector3(0, 0.55, 5.6), Vector3(0, 1.36, 0), 38)
	put("sun", Sea.sunburst, Vector3(-1.5, 1.9, -5), Basis.IDENTITY, 1.75)
	put("puffy2", puffy.bind(5), Vector3(4.7, 1.55, -4), Basis.IDENTITY, 0.8)
	isle(Vector3(1.72, 0.40, -0.9), 0.92)
	ship(Vector3(-0.92, 0.30, 0.3), 2.62, 1.58, 0.07)
	parrot(Vector3(-1.48, 1.27, 1.72), 1.0, 0.0, true)
	spray(Vector3(-1.52, 0.22, 1.72), 0.62)
	sea(1.0, 1700, [[-2.4, 34, 210, "5f9fa3", "a9d8d0", 0.1, 0, 0.10], [-0.3, 40, 250, "4a9096", "bfe6de", 0.55, 0, 0.05], [1.75, 40, 330, "357f88", "e6f3f0", 0.05, 0, 0.02], [2.5, 36, 290, "266a75", "e6f3f0", 0.7, 0, -0.16]])
	title("Pirate", 300, Vector2(560, 90))
	title("Treasure", 300, Vector2(560, 400), -1.6)
	await shoot(out + "/banner.png")


## The icon. TVs cut it to a circle, and an adaptive icon shows only its middle two thirds, so the picture is painted half
## as big again as what's seen, with the whole ship inside the circle and nothing much behind it.
func icon(out: String):
	open(2592, 2592, [Color("14707f"), Color("1f8c98"), Color("58b9b4")])
	camera(Vector3(0, 0.75, 6.4), Vector3(0, 1.33, 0), 42.5)
	ship(Vector3(0.10, 0.10, 0.2), 2.62, 1.52, 0.07)
	parrot(Vector3(-0.50, 1.02, 1.56), 0.88, 0.0, true)
	sea(3.0, 1700, [[-1.0, 34, 330, "2f7f8b", "9fd6cf", 0.55, 0, 0.12], [1.9, 34, 330, "1d5f70", "f1faf6", 0.10, 0, 0.12], [2.4, 30, 300, "154b5c", "bfe6de", 0.6, 0, -0.06]])
	await shoot(out + "/icon.png")
