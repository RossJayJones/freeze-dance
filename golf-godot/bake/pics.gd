extends Node
## Photographs the voxel models for the flat parts of the screen: the golfers' faces, the balls, the clubs and the star.
## Run by tools/pics.sh, which saves them in art/pics. Not part of the game.

const Animals := preload("res://scripts/animals.gd")
const Rig := preload("res://scripts/rig.gd")
const Things := preload("res://scripts/things.gd")
const SIZE := 512
const CAPS := [[Color("d9483b"), Color("8e2a22")], [Color("4a86d6"), Color("23508f")]]

## Only the head, with its eyes
class Bust extends "res://scripts/rig.gd":
	func _bone(i: int, x: Transform3D):
		super(i, x if i in [Animals.HEAD, Animals.EYES] else Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -50, 0)))


func _ready():
	var vp := SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	for k in ["ball0", "ball1", "star", "putter", "iron", "driver", "wedge"]:
		var o := Things.node(("club_" + k) if k in Rig.CLUBS else k)
		vp.add_child(o)
		var b: AABB = o.mesh.get_aabb()
		cam.size = maxf(b.size.x, b.size.y) * 1.5
		var flat: bool = k == "star" or k in Rig.CLUBS
		cam.look_at_from_position(b.get_center() + (Vector3(-0.22, 0.22, 1) if flat else Vector3(-0.35, 0.5, 1)) * 5.0, b.get_center())
		await _shoot(vp, k, 160 if k in Rig.CLUBS else 128)
		o.queue_free()
	cam.size = 2.6
	for k in Animals.KINDS:
		for p in 2:
			var r := Bust.new(k)
			vp.add_child(r)
			r.set_process(false)
			r.shade.visible = false
			r.shut = false
			r.life = 1.0
			r.nod = Vector3(-10, -16, 0)
			r.colours(CAPS[p][0], CAPS[p][1])
			r._pose(1.0)
			cam.look_at_from_position(Vector3(0, 1.6, 5), Vector3(0, 1.2, 0))
			await _shoot(vp, k + str(p), 160)
			r.queue_free()
	# the club cards, made of the pictures just taken
	var Store := load("res://scripts/store.gd")
	Store.opened = true
	Store.things.clear()
	var hud: CanvasLayer = load("res://scripts/hud.gd").new()
	for k in ["putter", "iron", "driver"]:
		var flat := SubViewport.new()
		flat.size = Vector2i(690, 588)
		flat.transparent_bg = true
		flat.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(flat)
		var c := Control.new()
		c.scale = Vector2.ONE * 1.5
		flat.add_child(c)
		hud.card(c, load("res://scripts/levels.gd").CLUBS[k])
		for i in 4:
			await RenderingServer.frame_post_draw
		var im := flat.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		im.save_png("res://art/pics/card_%s.png" % k)
	hud.free()
	get_tree().quit()


## Cut out, put on a square, given the dark edge the other pictures have, and saved
func _shoot(vp: SubViewport, k: String, size: int):
	for i in 3:
		await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	var used := im.get_used_rect()
	im = im.get_region(used)
	var club: bool = k in Rig.CLUBS
	var edge := 5
	var room := Vector2(size, size * 194 / 158 if club else size) - Vector2.ONE * edge * 2
	var s := minf(room.x / used.size.x, room.y / used.size.y)
	im.resize(int(used.size.x * s), int(used.size.y * s), Image.INTERPOLATE_LANCZOS)
	var out := Image.create(int(room.x) + edge * 2, int(room.y) + edge * 2, false, Image.FORMAT_RGBA8)
	out.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), (out.get_size() - im.get_size()) / 2)
	var from: Image = out.duplicate()
	var ink := Color("2b1d16")
	for y in out.get_height():
		for x in out.get_width():
			var c := from.get_pixel(x, y)
			if c.a > 0.99:
				continue
			var near := 0.0
			for j in range(-edge, edge + 1):
				for i in range(-edge, edge + 1):
					var q := Vector2i(x + i, y + j)
					if q.x >= 0 and q.y >= 0 and q.x < out.get_width() and q.y < out.get_height():
						near = maxf(near, from.get_pixelv(q).a * clampf(edge - 0.3 - Vector2(i, j).length(), 0.0, 1.0))
			var e := Color(ink, near)
			out.set_pixel(x, y, e.blend(c))
	out.save_png("res://art/pics/%s.png" % k)
	print(k, " ", used.size)
