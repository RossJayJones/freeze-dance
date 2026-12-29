extends "res://test/kit.gd"
## Not part of the game: draws the launcher's pictures into this folder, from the game itself.
## godot --path . res://android-tv/art.tscn


func _ready():
	await open()
	var at := "res://android-tv/"
	game.hud.root.hide()
	game.set_process(false)
	var over := Control.new()
	game.hud.add_child(over)
	for wide in [true, false]:
		game.heli.at = Vector2(830 if wide else 800, 250 if wide else 300)
		game.heli.deep = 0.0
		game.heli.extra_yaw = -0.35
		game.heli.length = 60.0 if wide else 34.0
		for i in 40:
			game.heli.step(0.016)
		game.look = Vector3(4.3 if wide else 0.2, 9.0 if wide else 9.4, 10.2 if wide else 9.4)
		var c: Camera3D = game.cam
		var eye := Vector3(game.look.x, 8.2, 24)
		c.position = eye
		c.size = game.look.z * c.near / eye.z
		c.frustum_offset = Vector2(0, game.look.y - eye.y) * c.near / eye.z
		if wide:
			var l: Label = game.hud.text(over, "Helicopter\nRescue", 190, Rect2(985, 60, 900, 520), Color("fbf0d6"), 52)
			l.rotation_degrees = -3
			l.add_theme_constant_override("line_spacing", -30)
			var three: Label = game.hud.text(over, "3D", 290, Rect2(1180, 580, 560, 340), Color("e8b33a"), 60)
			three.rotation_degrees = -3
		else:
			over.hide()
		await wait(0.1)
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		if wide:
			im.resize(320, 180, Image.INTERPOLATE_LANCZOS)
			im.save_png(at + "banner.png")
		else:
			im = im.get_region(Rect2i(420, 0, 1080, 1080))
			var icon := im.get_region(Rect2i(60, 90, 960, 960))
			icon.resize(192, 192, Image.INTERPOLATE_LANCZOS)
			icon.save_png(at + "icon.png")
			im.resize(432, 432, Image.INTERPOLATE_LANCZOS)
			im.save_png(at + "icon_wide.png")
	finish()
