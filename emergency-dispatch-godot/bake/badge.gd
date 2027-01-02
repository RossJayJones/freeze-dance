extends Node
## Takes the banner and the icons for the TV's home screen (android-tv/*.png) in the game's own 3D: the fire engine, seen from low
## down, in front of its station. See "Icons" in AGENTS.md. Run by tools/badge.sh. Not part of the game.

const Plan := preload("res://scripts/plan.gd")
const Show := preload("res://scripts/show.gd")
const Stage := preload("res://scripts/stage.gd")
const Vehicle := preload("res://scripts/vehicle.gd")

var page := SubViewport.new()
var stage := Stage.new()


func _ready():
	page.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	page.msaa_3d = Viewport.MSAA_4X
	add_child(page)
	page.add_child(stage)
	RenderingServer.directional_shadow_atlas_set_size(4096, true)
	RenderingServer.global_shader_parameter_set("ink_px", 2.6)
	stage.to("title")
	stage.sun.light_energy = 0.66            # stronger than in the yard
	var v: Node3D = stage.vehicles.fire
	var all := Vehicle.make("fire", true)    # seen from where the game never does
	for i in 2:
		v.skins[i].mesh = all[i]
	# the big one's middle two thirds are all that Android shows, so the engine fills that
	await _picture(Vector2i(1296, 1296), Vector3(3.9, 0.7, 11.8), Vector3(1.30, 1.62, 0.2), 47.0, [["icon_wide", 432, 432], ["icon", 192, 192]])
	var words := Label.new()
	words.add_theme_font_override("font", _font())
	words.add_theme_font_size_override("font_size", 142)
	words.add_theme_color_override("font_color", Show.CREAM)
	words.add_theme_color_override("font_outline_color", Show.INK)
	words.add_theme_constant_override("outline_size", 38)
	words.text = "Emergency Dispatch"
	words.size = Vector2(1280, 190)
	words.position = Vector2(0, 18)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(words)
	await _picture(Vector2i(1280, 720), Vector3(1.2, 0.9, 13.0), Vector3(0.45, 2.45, 0.2), 29.0, [["banner", 640, 360]])
	get_tree().quit()


func _font() -> FontFile:
	var f := FontFile.new()
	f.data = FileAccess.get_file_as_bytes("res://fonts/LilitaOne-Regular.woff2")
	return f


func _picture(size: Vector2i, from: Vector3, at: Vector3, fov: float, sizes: Array):
	page.size = size
	var o := Plan.STATION + Plan.TITLE
	var cam := Camera3D.new()
	cam.near = 0.3
	cam.far = 260.0
	cam.fov = fov
	page.add_child(cam)
	cam.look_at_from_position(o + from, o + at)
	cam.current = true
	await get_tree().create_timer(1.0).timeout
	while stage.vehicles.fire.beat[0] < 0.97:          # the red lamp at its brightest
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := page.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	for s in sizes:
		var small: Image = im.duplicate()
		if s[0] == "icon":                   # tighter: a launcher cuts the edges off the wide one by itself
			small = im.get_region(Rect2i(size.x * 15 / 100, size.y * 15 / 100, size.x * 70 / 100, size.y * 70 / 100))
		small.resize(s[1], s[2], Image.INTERPOLATE_LANCZOS)
		small.save_png("res://android-tv/%s.png" % s[0])
	print("drew ", sizes[0][0])
