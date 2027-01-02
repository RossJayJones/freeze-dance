extends Node
## Draws the banner and the icons for the TV's home screen (android-tv/*.png), out of the game's own pictures. Run by
## tools/badge.sh. Not part of the game. They're stand-ins: stage 3 is to draw a proper one (see "Icons" in AGENTS.md).

const Pictures := preload("res://scripts/pictures.gd")
const Show := preload("res://scripts/show.gd")
const Truck := preload("res://scripts/truck.gd")


func _ready():
	await _picture("banner", Vector2i(1280, 720), func(n: Node2D):
		_street(n, 1280, 720, 500)
		_truck(n, Vector2(640, 668), 1.9)
		var s := Show.new()
		s.font.data = FileAccess.get_file_as_bytes("res://fonts/LilitaOne-Regular.woff2")
		s.write(n, Label.new(), "Emergency Dispatch", 138, Rect2(0, 22, 1280, 170), 34)
		s.free(), [["banner", 640, 360]])
	# the big one's middle two thirds are all that Android shows, so the cab fills that
	await _picture("icon_wide", Vector2i(864, 864), func(n: Node2D):
		_street(n, 864, 864, 560)
		_truck(n, Vector2(196, 700), 2.05), [["icon_wide", 432, 432], ["icon", 192, 192]])
	get_tree().quit()


func _street(n: Node2D, wide: float, high: float, road: float):
	n.draw.connect(func():
		n.draw_rect(Rect2(0, 0, wide, road), Color("a7dcec"))
		var sun := Vector2(wide * 0.5, road * 0.72)
		for i in 12:                     # rays behind it
			var a := i * TAU / 12 + 0.1
			n.draw_colored_polygon(PackedVector2Array([sun, sun + Vector2.from_angle(a) * 1400, sun + Vector2.from_angle(a + 0.26) * 1400]), Color("c9ebf5"))
		n.draw_rect(Rect2(0, road, wide, high), Color("6f7480"))
		n.draw_rect(Rect2(0, road - 30, wide, 30), Color("8fcb6a"))
		n.draw_rect(Rect2(0, road, wide, 12), Color("2b1d16")))


func _truck(n: Node2D, at: Vector2, k: float):
	var t := Truck.new("fire")
	t.position = at
	t.scale = Vector2.ONE * k
	t.lit = true
	t.set_process(false)
	t._shine()
	n.add_child(t)


func _picture(name_: String, size: Vector2i, make: Callable, sizes: Array):
	var vp := SubViewport.new()
	vp.size = size
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var n := Node2D.new()
	vp.add_child(n)
	make.call(n)
	for i in 4:
		await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	for s in sizes:
		var small: Image = im.duplicate()
		if s[0] == "icon":               # tighter: a launcher cuts the edges off the wide one by itself
			small = im.get_region(Rect2i(size.x * 15 / 100, size.y * 15 / 100, size.x * 70 / 100, size.y * 70 / 100))
		small.resize(s[1], s[2], Image.INTERPOLATE_LANCZOS)
		small.save_png("res://android-tv/%s.png" % s[0])
	vp.queue_free()
	print("drew ", name_)
