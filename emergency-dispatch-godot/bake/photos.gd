extends Node
## Takes the picture of each call, of the very place it's about, before anybody comes to help, and those of the duck and the frog.
## Run by tools/photos.sh. Not part of the game.

const Calls := preload("res://scripts/calls.gd")
const Pictures := preload("res://scripts/pictures.gd")
const Stage := preload("res://scripts/stage.gd")


func _ready():
	var page := SubViewport.new()
	page.size = Pictures.PHOTO * 3
	page.msaa_3d = Viewport.MSAA_4X
	page.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(page)
	var stage := Stage.new()
	page.add_child(stage)
	RenderingServer.directional_shadow_atlas_set_size(4096, true)
	RenderingServer.global_shader_parameter_set("ink_px", 2.2)
	for c in Calls.CALLS:
		stage.set_up(c.vehicle, c.place, c.rescue)
		stage.to("call")
		await get_tree().create_timer(5.5).timeout
		if c.place == "loose_dog":           # side on, in the middle of its round
			while absf(fposmod(stage.clock * 1.9, TAU) - 1.45) > 0.06:
				await get_tree().process_frame
		await _keep(page, c.place, Rect2i(Vector2i.ZERO, page.size), Pictures.PHOTO)
	for c in Calls.CHILDREN:
		stage.child = c.name
		stage.to("turn")
		await get_tree().create_timer(3.3).timeout
		var high := page.size.y * 84 / 100
		await _keep(page, c.name, Rect2i((page.size.x - high) / 2, page.size.y * 9 / 100, high, high), Vector2i(192, 192))
	get_tree().quit()


func _keep(page: SubViewport, name_: String, part: Rect2i, size: Vector2i):
	await RenderingServer.frame_post_draw
	var im := page.get_texture().get_image().get_region(part)
	im.convert(Image.FORMAT_RGB8)
	im.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	im.save_png("res://art/photos/%s.png" % name_)
	print("took ", name_)
