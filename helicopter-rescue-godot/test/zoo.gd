extends Node3D
## Test only: every animal in a row of pictures, worried and then happy, to hold against the web version's drawings.
## godot --path . res://test/zoo.tscn -- out=/tmp [turn=0.5]

const Actor := preload("res://scripts/actor.gd")
const Animals := preload("res://scripts/animals.gd")
var opt := {}


func _ready():
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		opt[kv[0]] = kv[1] if kv.size() > 1 else "1"
	RenderingServer.set_default_clear_color(Color("b5a35c"))
	get_window().size = Vector2i(1600, 900)
	var cam := Camera3D.new()
	cam.fov = 10.0
	var far := 4.5 / tan(deg_to_rad(5.0))
	cam.position = Vector3(8, -4.5, far)
	add_child(cam)
	var all := []
	var i := 0
	var ids := Animals.WHO.keys()
	if opt.has("only"):
		get_viewport().msaa_3d = Viewport.MSAA_4X
		ids = opt.only.split(",")
		cam.position = Vector3(8, -4.5, far) / float(opt.get("zoom", "3"))
	var tris := 0
	for id in ids:
		var t := Time.get_ticks_msec()
		var a := Actor.new(id, Animals.make.bind(id), 0.019)
		a.position = Vector3(1.05 + (i % int(opt.get("row", "7"))) * 2.285, -1.05 - (i / int(opt.get("row", "7"))) * 2.25, 0)
		a.rotation.y = float(opt.get("turn", "0"))
		add_child(a)
		var m: ArrayMesh = a.body.mesh
		var k: int = m.surface_get_array_index_len(0) / 3
		tris += k
		print("%s %d triangles, shadow %d, made in %d ms" % [id, k, a.dark.mesh.surface_get_array_index_len(0) / 3, Time.get_ticks_msec() - t])
		all.append(a)
		i += 1
	print("average ", tris / ids.size())
	for how in ["worried", "happy"]:
		for a in all:
			a.dark.visible = false
			a.bone(Animals.EYES, Transform3D.IDENTITY if how == "worried" else Actor.NONE)
			a.bone(Animals.PUPILS, Transform3D.IDENTITY if how == "worried" else Actor.NONE)
			a.bone(Animals.WORRY, Transform3D.IDENTITY if how == "worried" else Actor.NONE)
			a.bone(Animals.JOY, Transform3D.IDENTITY if how == "happy" else Actor.NONE)
			a.push()
		for f in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(opt.get("out", "/tmp").path_join("zoo-%s.png" % how))
	get_tree().quit()
