extends Node
## Photographs the models for the flat parts of the screen: the counters, the garage's gifts and the two sizes of map. Run by
## tools/pics.sh, which saves them in art/pics. Not part of the game.

const Actor := preload("res://scripts/actor.gd")
const Board := preload("res://scripts/board.gd")
const Folk := preload("res://scripts/folk.gd")
const Kit := preload("res://scripts/kit.gd")
const Looks := preload("res://scripts/looks.gd")
const M := preload("res://scripts/models.gd")
const Stage := preload("res://scripts/stage.gd")
const Store := preload("res://scripts/store.gd")
var vp := SubViewport.new()
var cam := Camera3D.new()
var only := []


func _ready():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.substr(5).split(",")
	RenderingServer.global_shader_parameter_set("ink_px", 1.5)
	vp.size = Vector2i(768, 768)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_8X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	cam.fov = 14
	vp.add_child(cam)
	for k in ["bridge", "dirt", "hammer", "key"]:
		await _model("medal_" + k, "medal:" + k, Vector3(0, 0.62, 1), 184)
	await _model("gem", "gem", Vector3(0, 0.55, 1), 160)
	await _model("hat", "medal:hat", Vector3(0.1, 0.5, 1), 128, func(a): a.body.mesh = _bare_hat())
	for i in 7:
		await _model("paint_%d" % i, "pot", Vector3(0, 0.62, 1), 184, func(a): a.body.mesh = _paint(i))
	for i in 5:
		await _head(i)
	for i in 5:
		await _model("horn_%d" % i, "sounder:%d" % i, Vector3(0.05, 0.16, 1), 184)
	for i in 4:
		await _road(i)
	for i in 2:
		await _size(i)
	get_tree().quit()


func _want(k: String) -> bool:
	return only.is_empty() or only.has(k)


func _bare_hat() -> Mesh:
	var k := Kit.new()
	k.xf = Transform3D(Basis(Vector3.UP, -0.75), Vector3.ZERO)
	k.ink(M.MUST, 3.4)
	k.ball(Vector3(0, 3, 0), Vector3(14.6, 13, 14), 20, 12)
	k.lathe(Vector3.ZERO, [Vector2(0, 0.6), Vector2(17.4, 0.6), Vector2(17.4, 3.0), Vector2(13, 4)], 24, false)
	k.box(Vector3(13, 1.8, 0), Vector3(14, 2.2, 20), 1.0)
	k.ink("f8dc8c", 0.0)
	for z in [-5.5, 0.0, 5.5]:
		k.pipe([Vector3(11, 11, z * 0.8), Vector3(6, 14.6, z), Vector3(0, 16.0, z), Vector3(-7, 14.4, z)], 1.3, 6)
	return k.meshes()[0]


func _paint(i: int) -> Mesh:
	var k := M.pot(Looks.PAINTS[i][0])
	if i == Looks.RAINBOW:               # six colours poured together
		var cs := ["cf4a2f", "e0822e", "e8b33a", "6f9a4e", "3f7fa6", "86689f"]
		for j in 6:
			k.ink(cs[j], 0.0)
			k.lathe(Vector3.ZERO, [Vector2(21.3 - j * 3.5, 34.7 + j * 0.05), Vector2(maxf(0.0, 17.8 - j * 3.5), 34.7 + j * 0.05)], 24, false)
			k.lathe(Vector3.ZERO, [Vector2(25.2, 8.0 + j * 2.7), Vector2(25.2, 10.7 + j * 2.7)], 24, false)
	return k.meshes()[0]


func _model(name_: String, id: String, look: Vector3, size: int, change = null):
	if not _want(name_):
		return
	var a := Actor.new(id, false)
	vp.add_child(a)
	if change:
		change.call(a)
	if name_ == "gem":
		a.mat.set_shader_parameter("paint", PackedVector3Array([Vector3.ONE, Vector3.ONE, Vector3.ONE]))
	var b: AABB = a.body.mesh.get_aabb()
	b = AABB(b.position * 0.01, b.size * 0.01)
	var far := b.size.length() / 2.0 / sin(deg_to_rad(7)) * 1.1
	cam.look_at_from_position(b.get_center() + look.normalized() * far, b.get_center())
	await _shoot(name_, Vector2i(size, size), a)


func _head(i: int):
	if not _want("hat_%d" % i):
		return
	var a := Actor.new("dozer", false)
	vp.add_child(a)
	for b in 13:
		a.bone(b, Actor.NONE)
	for b in [M.HEAD, M.EYES]:
		a.bone(b, Transform3D.IDENTITY)
	a.send()
	var h := Actor.new("hat:%d" % i, false)
	a.add_child(h)
	a.rotation.y = -PI / 2 + 0.55
	var mid := a.basis * Vector3(-0.17, 0.84 if i in [0, 4] else 0.92, 0)
	cam.look_at_from_position(mid + Vector3(0, 0.5, 2.7), mid)
	await _shoot("hat_%d" % i, Vector2i(184, 184), a)


func _road(i: int):
	if not _want("road_%d" % i):
		return
	var s := Stage.new()
	vp.add_child(s)
	s.build()
	s.cam.current = false
	cam.current = true
	s.workshop.visible = false
	s.house.visible = false
	for j in 2:
		s.many.grass.add(Transform3D(Basis.IDENTITY, Vector3(j, 0, 0)), Stage.GREENS[j])
		s.many.road_straight.add(Transform3D(Basis.IDENTITY, Vector3(j, 0, 0)), Color(0, 0, 0, 0))
	s.set_style(i)
	cam.look_at_from_position(Vector3(0.5, 5.6, 3.2) , Vector3(0.5, 0, 0.02))
	await _shoot("road_%d" % i, Vector2i(184, 184), s, true)


## A small map of each size, on its board
func _size(i: int):
	if not _want("size_%d" % i):
		return
	var s := Stage.new()
	vp.add_child(s)
	s.build()
	var z: Dictionary = Board.SIZES[i]
	var b := Board.new(i, false, 1)
	b.g.resize(z.cols * z.rows)
	b.side = "r"
	var w: int = z.cols
	b.start = (z.rows / 2) * w
	b.goal = w + w - 1
	for q in ([[w + 2, 1], [w * 3 + 5, 1], [w * 2 + 5, 2], [w * 2 + 6, 2], [w * 4 + 2, 1], [w * 4 + 7, 2]] if i == 0 else [[w + 2, 1], [w * 4 + 3, 1], [w * 2 + 5, 2], [w * 2 + 6, 2], [w * 3 + 6, 2], [w * 5 + 8, 1], [w * 3 + 9, 3], [w * 2 + 9, 1], [w * 4 + 1, 2], [w * 5 + 1, 2]]):
		b.g[q[0]] = q[1]
	s.lay_out(b, b.g, 4)
	for t in s.tables:
		t.visible = false
	for k in ["pot", "brush", "pencil"]:
		s.many[k].visible = false
	var at := b.start
	var way := [1, 1, 1] + ([-w] if i == 0 else [-w, -w]) + ([1, 1, 1, 1, 1] if i == 0 else [1, 1, 1, 1, 1, 1, 1, 1])
	for d in way:
		if at + d < b.g.size():
			s.lay(at, at + d)
			at += d
	for r in s.road:
		for k in 4:
			if s.road[r][k] != 0.0:
				s.road[r][k] = -999.0
	s.show_road()
	s.env.environment = null
	cam.current = true
	var tall: float = z.cols * 0.78
	cam.look_at_from_position(Vector3(0, 6.4, 5.2) * z.cols * 0.72, Vector3(0, 0, 0.15))
	await _shoot("size_%d" % i, Vector2i(620, 420), s)


## Cut out, made to fit, and saved
func _shoot(name_: String, size: Vector2i, what: Node, whole := false):
	for i in 4:
		await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	var used := im.get_used_rect()
	if whole:                            # a square from the middle
		used = Rect2i(150, 150, 468, 468)
	im = im.get_region(used)
	var s := minf((size.x - 4.0) / used.size.x, (size.y - 4.0) / used.size.y)
	im.resize(int(used.size.x * s), int(used.size.y * s), Image.INTERPOLATE_LANCZOS)
	var out := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	out.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), (size - im.get_size()) / 2)
	out.save_png("res://art/pics/%s.png" % name_)
	print(name_, " ", used)
	what.queue_free()
	await get_tree().process_frame
