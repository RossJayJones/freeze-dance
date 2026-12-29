extends Node
## Draws the arena's dirt into art/dirt.webp. It needs a screen, unlike bake.gd, so it's only run by hand after changing
## dirt.gdshader:  godot --path . res://bake/dirt.tscn   and then tools/bake.sh

const SIZE := Vector2(62.0, 38.6)   # metres, as in ground.gd


func _ready():
	var v := SubViewport.new()
	v.size = Vector2i(SIZE * 33.0)
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	var r := ColorRect.new()
	r.size = v.size
	r.material = ShaderMaterial.new()
	r.material.shader = load("res://bake/dirt.gdshader")
	r.material.set_shader_parameter("size", SIZE)
	v.add_child(r)
	add_child(v)
	for i in 3:
		await RenderingServer.frame_post_draw
	var im := v.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.save_webp(ProjectSettings.globalize_path("res://art/dirt.webp"), true, 0.9)
	get_tree().quit()
