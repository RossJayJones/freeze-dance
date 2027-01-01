extends "res://android-tv/art.gd"
## Not part of the game: draws the Play Store's pictures into this folder, from the game's own models, like the app's own icon
## and banner. Google cuts the icon's corners itself, so it's a full square.
## godot --path . res://store/art.tscn   on a 1920 x 1080 screen, or in a window of that size. With out=<folder> they go there instead.


func _ready():
	at = "res://store/"
	await open()
	at = opt.get("out", at) + ("/" if opt.has("out") else "")
	if get_window().size != Vector2i(1920, 1080):
		print("FAIL  the window has to be 1920 x 1080, and it's ", get_window().size)
		get_tree().quit(1)
		return
	game.quality.use("full", "msaa=4,smooth=0")
	# the same as the app's icon, and a little bigger: 32-bit
	var im := await _photo()
	var whole := _middle(_centred(im, im.get_used_rect(), 0.63), _plain())
	whole.convert(Image.FORMAT_RGBA8)
	_save(whole, "icon-512", Vector2i(512, 512))
	# the same as the app's banner: 24-bit
	await _scene()
	_save(await _shot(Rect2(0, 6, 1920, 290), 236), "tv-banner-1280x720", Vector2i(1280, 720))
	# wider, from further back, with the name and the bulldozer well inside the edges
	game.dozer.set_process(true)
	game.fx.clear()
	await _scene(true)
	for t in game.stage.tables:          # only sky behind: Google asks for no dark grey, as its own pages are
		t.visible = false
	var p: Vector3 = game.dozer.at
	game.stage.see(Stage.eye(p + Vector3(2.72, 1.78, 2.92), p + Vector3(0.16, 0.74, 0.0)), 36.0)
	var wide := await _shot(Rect2(0, 118, 1920, 250), 214)
	_save(wide.get_region(Rect2i(0, 71, 1920, 938)), "feature-1024x500", Vector2i(1024, 500))
	finish()
