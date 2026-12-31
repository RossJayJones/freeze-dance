extends Node
## Not part of the game: draws the launcher's banner and icons, posed and lit for a quick look from the sofa.
## godot --path . res://android-tv/art.tscn -- out=<folder>      without out=, they go into android-tv/

const Actor := preload("res://scripts/actor.gd")
const Creature := preload("res://scripts/creature.gd")
const Machines := preload("res://scripts/machine_facts.gd")
const Pictures := preload("res://scripts/pictures.gd")
const Place := preload("res://scripts/place.gd")
const U := 0.02
const HOOK := 30.0

## at: the helicopter's middle.  yaw, bank, nose: degrees, turned towards us, leaning over, nose down.  lean: the animal's swing.  line: its length in
## pixels, and which way it hangs.  eye, to, fov: the camera.  blades: how long the rotor is, of its
## real length.  back: where the forest is put; without it there's nothing behind.
const SHOTS := {
	banner = {size = Vector2i(2560, 1440), at = Vector3(-0.8, 0.02, 0), yaw = 42.0, bank = -14.0, nose = 9.0, spin = 0.45, line = 104.0, hang = Vector3(1.0, 0.2, 0.35),
		who = "bunny", arm = 0.84, low = 0.0, lean = 46.0, big = 1.15, eye = Vector3(0, -1.5, 7.6), to = Vector3(0.1, 0.0, 0), fov = 36.0, back = Vector3(5.8, -7.0, -14), fat = 1.6},
	icon = {size = Vector2i(1728, 1728), at = Vector3(-0.12, 0.84, 0), yaw = 46.0, bank = -10.0, nose = 5.0, spin = 0.75, blades = 0.66, line = 0.0, hang = Vector3(0.25, -1, 0.5),
		who = "bunny", arm = 0.82, low = 0.0, lean = 14.0, big = 1.36, eye = Vector3(0, -1.5, 11.0), to = Vector3(0.0, -0.1, 0), fov = 42.0, fat = 2.3}}

## What's behind the icon: plain, so that the helicopter stands out from across the room. 432 across, of which launchers show
## a circle 288 across in the middle.
const BEHIND := """<svg xmlns="http://www.w3.org/2000/svg" width="432" height="432" viewBox="0 0 432 432">
<rect width="432" height="432" fill="#3f8a8c"/><circle cx="216" cy="200" r="112" fill="#f5c65c"/>
<path d="M0 306Q110 268 216 292T432 286V432H0Z" fill="#5f9150"/></svg>"""


func _ready():
	var out := "res://android-tv/"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4) + "/"
	RenderingServer.global_shader_parameter_set("ink_px", 1.0)
	Actor.shadows = false
	var pics := {}
	for k in SHOTS:
		var v := _shot(SHOTS[k], k == "banner")
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		pics[k] = v.get_texture().get_image()
		pics[k].convert(Image.FORMAT_RGB8 if k == "banner" else Image.FORMAT_RGBA8)
		v.queue_free()
	for w in [320, 480, 640]:
		_save(pics.banner, w, w * 9 / 16, out + "banner_%d.png" % w)
	# the icon is in two layers, and the launcher cuts its own shape, here a circle, out of the middle two thirds
	var back := Image.new()
	back.load_svg_from_string(BEHIND, 4.0)
	back.convert(Image.FORMAT_RGBA8)
	pics.icon.fix_alpha_edges()
	_save(pics.icon, 432, 432, out + "icon_front.png")
	_save(back, 432, 432, out + "icon_back.png")
	back.blend_rect(pics.icon, Rect2i(0, 0, 1728, 1728), Vector2i.ZERO)
	_save(back.get_region(Rect2i(288, 288, 1152, 1152)), 192, 192, out + "icon.png")
	get_tree().quit()


func _save(im: Image, w: int, h: int, path: String):
	var i: Image = im.duplicate()
	i.resize(w, h, Image.INTERPOLATE_LANCZOS)
	i.save_png(path)


func _shot(s: Dictionary, title: bool) -> SubViewport:
	var v := SubViewport.new()
	v.size = s.size
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.transparent_bg = not s.has("back")
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	var w := Node3D.new()
	v.add_child(w)
	var cam := Camera3D.new()
	cam.fov = s.fov
	cam.far = 400
	w.add_child(cam)
	cam.look_at_from_position(s.eye, s.to)
	var place: Node3D = Place.new("forest")
	w.add_child(place)
	place.light()
	if s.has("back"):
		place.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(-8.3)), s.back)
	else:
		place.visible = false
	RenderingServer.global_shader_parameter_set("shade_tint", Vector3(0.70, 0.60, 0.64))
	# the helicopter
	var turn := Basis(Vector3.UP, deg_to_rad(-s.yaw)) * Basis(Vector3.RIGHT, deg_to_rad(s.bank)) * Basis(Vector3.BACK, deg_to_rad(-s.nose))
	var body := Actor.new("helicopter", Actor.Store.maker("machines", "helicopter"), U, false)
	body.mat.set_shader_parameter("fat", s.fat)
	body.transform = Transform3D(turn, s.at - turn * (Vector3(130, -85, 0) * U))
	w.add_child(body)
	body.bone(1, Actor.about(Machines.MAST.x, Machines.MAST.y, Basis(Vector3.UP, s.spin) * Basis.from_scale(Vector3(s.get("blades", 1.0), 1, 1))))
	body.bone(3, Actor.about(Machines.PILOT.x, 104, Basis(Vector3.UP, deg_to_rad(s.yaw))))
	body.bone(5, Actor.NONE)
	body.bone(6, Actor.NONE)
	body.push()
	# the line, and whoever is on it
	var down: Vector3 = s.hang.normalized()
	var rope := Actor.new("line", Actor.Store.maker("machines", "line"), U, false)
	rope.mat.set_shader_parameter("fat", s.fat)
	var lie := Basis(-down.cross(Vector3.BACK).normalized(), -down, Vector3.ZERO)
	lie.z = lie.x.cross(lie.y)
	rope.transform = Transform3D(lie, s.at + turn * Vector3(0, -0.96, 0))
	w.add_child(rope)
	for i in 9:
		rope.bone(i, Transform3D(Basis.IDENTITY, Vector3(0, -s.line / 8.0 * i, 0)))
	rope.bone(9, Transform3D(Basis.IDENTITY, Vector3(0, -s.line, 0)))
	rope.push()
	var c: Node3D = Creature.new(s.who, s.big)
	c.a.mat.set_shader_parameter("fat", s.fat / s.big * 1.1)
	c.who = c.who.duplicate(true)
	c.who.hang[1] *= s.arm
	c.rig = c.rig.duplicate(true)
	c.rig.grip[1] = s.low
	c.smile()
	c.wave = true
	c.hanging = 1.0
	c.look = Vector2(-0.2, 0)
	for i in 20:
		c.step(0.1)
	c.warp = 0.0
	c.step(0.01)
	var b := Basis(Vector3.BACK, deg_to_rad(s.lean))
	c.transform = Transform3D(b * Basis.from_scale(Vector3.ONE * s.big), rope.transform * (Vector3(0, -s.line - HOOK, 0) * U) - b * c.grip())
	w.add_child(c)
	if title:
		var l := Label.new()
		l.text = "Helicopter Rescue"
		l.add_theme_font_override("font", Pictures.face("res://fonts/LilitaOne-Regular.woff2"))
		l.add_theme_font_size_override("font_size", 268)
		l.add_theme_color_override("font_color", Color("fbf0d6"))
		l.add_theme_color_override("font_outline_color", Color("2b1d16"))
		l.add_theme_constant_override("outline_size", 84)
		l.add_theme_color_override("font_shadow_color", Color("2b1d16"))
		l.add_theme_constant_override("shadow_offset_x", 9)
		l.add_theme_constant_override("shadow_offset_y", 18)
		l.add_theme_constant_override("shadow_outline_size", 84)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(0, 40)
		l.size = Vector2(2560, 330)
		l.pivot_offset = Vector2(1280, 165)
		l.rotation_degrees = -1.5
		v.add_child(l)
	return v
