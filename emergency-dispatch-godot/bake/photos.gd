extends Node
## Takes the picture of each call, of the very place it's about, before anybody comes to help. Run by tools/photos.sh. Not part
## of the game.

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
		stage.set_up(c.vehicle, c.place)
		stage.to("call")
		await get_tree().create_timer(5.5).timeout
		await RenderingServer.frame_post_draw
		var im := page.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(Pictures.PHOTO.x, Pictures.PHOTO.y, Image.INTERPOLATE_LANCZOS)
		im.save_png("res://art/photos/%s.png" % c.place)
		print("took ", c.place)
	get_tree().quit()
