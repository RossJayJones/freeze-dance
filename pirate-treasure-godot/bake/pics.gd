extends Node
## Photographs the 3D models for the flat parts of the screen: the treasure in the tray, the coins, and what the shop sells.
## Run by tools/pics.sh, which saves them in art/pics. Not part of the game.

const World := preload("res://scripts/world.gd")
const Art := preload("res://scripts/art.gd")
const Sea := preload("res://scripts/sea_art.gd")
const Kit := preload("res://scripts/kit.gd")
const Thing := preload("res://scripts/thing.gd")
const Paper := preload("res://scripts/paper.gd")
const Shop := preload("res://scripts/shop_list.gd")

var vp := SubViewport.new()
var cam := Camera3D.new()


func _ready():
	RenderingServer.global_shader_parameter_set("paper", Paper.grain())
	RenderingServer.global_shader_parameter_set("grain", 0.0016)
	RenderingServer.global_shader_parameter_set("ink_px", 0.1)
	vp.size = Vector2i(1024, 1024)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	cam.fov = 4.0
	vp.add_child(cam)
	for id in ["pot", "cup", "bag", "box", "coins", "coin"]:
		await _take(id, Art.make.bind(id), World.lean(), 160 if id != "coin" else 90, 1.25)
	await _take("purse", _purse, World.lean(), 110, 1.0)
	for id in Shop.ITEMS.sail:
		await _take("sail_" + id, Sea.sail_tall.bind(id), World.flat().rotated(Vector3.UP, PI), 200, 1.0, true)
	for id in Shop.ITEMS.flag:
		await _take("flag_" + id, Sea.flag.bind(id), World.flat(), 170, 1.0)
	for id in Shop.ITEMS.hull:
		await _take("hull_" + id, Sea.hull.bind(id), World.flat().rotated(Vector3.UP, -PI / 2), 200, 1.0)
	get_tree().quit()


static func _purse() -> Kit:
	var k := Kit.new()
	for c in [[-12, 10, 13, 0], [12, 10, 13, 0], [0, -8, 15, 6]]:
		Art._coin(k, c[0], c[1], c[3], c[2])
	return k


## Straight down as in the game, or from the front, cut out and saved
func _take(id: String, make: Callable, stand: Basis, wide: int, fat: float, front := false):
	var t := Thing.new("pic " + id, make, [], stand, 1.0, false)
	t.mat.set_shader_parameter(&"fat", fat)
	vp.add_child(t)
	var box: AABB = t.body.transform * t.body.mesh.get_aabb()
	var mid := box.get_center()
	var from := Vector3(-0.10, 0.25, 1) if front else Vector3(0, 1, 0.5)
	cam.look_at_from_position(mid + from.normalized() * box.get_longest_axis_size() * 21.0, mid, Vector3.UP if front else Vector3(0, 0, -1))
	for i in 3:
		await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	im = im.get_region(im.get_used_rect().grow(4).intersection(Rect2i(0, 0, 1024, 1024)))
	im.fix_alpha_edges()
	im.resize(wide, maxi(1, wide * im.get_height() / im.get_width()), Image.INTERPOLATE_LANCZOS)
	im.save_png("res://art/pics/%s.png" % id)
	print(id, " ", im.get_size())
	t.free()
