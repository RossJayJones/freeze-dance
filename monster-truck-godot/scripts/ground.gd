extends MeshInstance3D
## The dirt floor. A picture of clean dirt (art/dirt.webp, made by bake/dirt.gd) is copied into another on the graphics
## chip, and the truck's tyres then print into that, so tracks stay for the whole round and cost nothing to keep.

const Store := preload("res://scripts/store.gd")

const SIZE := Vector2(62.0, 38.6)

var px := 33.0     # pixels a metre
var every := 1     # frames between printings of the tracks: more is cheaper, as the whole picture is touched each time
var skipped := 0
var view := SubViewport.new()
var dirt := TextureRect.new()
var pen := Pen.new()


class Pen extends Node2D:
	var marks := []
	var tread: ImageTexture
	func _draw():
		for m in marks:
			draw_set_transform(m[0], m[1], Vector2.ONE)
			draw_texture_rect(tread, Rect2(-m[2] * 0.5, -m[3] * 0.5, m[2], m[3]), false, m[4])
		marks.clear()


func _ready():
	var m := PlaneMesh.new()
	m.size = SIZE
	mesh = m
	view.size = Vector2i(SIZE * px)
	view.disable_3d = true
	view.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(view)
	var im := Image.new()
	im.load_webp_from_buffer(Store.thing("dirt", func(): return FileAccess.get_file_as_bytes("res://art/dirt.webp")))
	im.generate_mipmaps()
	dirt.texture = ImageTexture.create_from_image(im)
	dirt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	dirt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dirt.stretch_mode = TextureRect.STRETCH_SCALE
	view.add_child(dirt)
	dirt.size = view.size
	pen.tread = _tread()
	view.add_child(pen)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/ground.gdshader")
	mat.set_shader_parameter("dirt", view.get_texture())
	material_override = mat
	fresh()


## A coarser picture for a slow machine
func sharpness(pixels: float):
	if pixels == px:
		return
	px = pixels
	view.size = Vector2i(SIZE * px)
	dirt.size = view.size
	fresh()


## Sweep the arena clean
func fresh():
	pen.marks.clear()
	dirt.visible = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	dirt.visible = false


## One short piece of tyre track, from a to b (metres on the floor)
func track(a: Vector2, b: Vector2, wide: float, alpha: float):
	var d := b - a
	pen.marks.append([((a + b) * 0.5 / SIZE + Vector2(0.5, 0.5)) * SIZE * px, d.angle(), (d.length() + 0.02) * px, wide * px, Color(1, 1, 1, alpha)])


func _process(_dt):
	skipped += 1
	if pen.marks and not dirt.visible and skipped >= every:
		skipped = 0
		pen.queue_redraw()
		view.render_target_update_mode = SubViewport.UPDATE_ONCE


## A strip of tyre print: chevron lugs pressed dark, with a pale lip on the side away from the sun
func _tread() -> ImageTexture:
	var im := Image.create(16, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 16:
			var e: float = absf(y - 15.5) / 15.5
			var c := Color(0.30, 0.17, 0.10, 0.62 if e < 0.86 else 0.0)
			if y > 28:
				c = Color(0.93, 0.74, 0.50, 0.5)
			elif int(x + absf(y - 15.5) * 0.5) % 8 < 3:
				c = Color(0.62, 0.40, 0.23, 0.55)
			im.set_pixel(x, y, c)
	return ImageTexture.create_from_image(im)
