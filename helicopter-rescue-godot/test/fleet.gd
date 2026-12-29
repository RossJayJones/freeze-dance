extends "res://test/zoo.gd"
## Test only: the helicopter and everything that flies, to hold against the web version's drawings.  -- out=/tmp [turn=0.5]

const Machines := preload("res://scripts/machines.gd")


func _ready():
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		opt[kv[0]] = kv[1] if kv.size() > 1 else "1"
	RenderingServer.set_default_clear_color(Color("9cbea9"))
	get_window().size = Vector2i(1600, 900)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var cam := Camera3D.new()
	cam.fov = 20
	cam.position = Vector3(8, -4.5, 4.5 / tan(deg_to_rad(10)))
	add_child(cam)
	var i := 0
	if opt.has("at"):       # close up on one: at=<which> 
		var w := int(opt.at)
		cam.position = Vector3(1.6 + (w % 4) * 4.0, -1.1 - (w / 4) * 2.35, 8)
	for m in [["cloud", 220, 150, 1.32], ["eagle", 220, 140, 1.23], ["geese", 240, 160, 1.42], ["snowcloud", 220, 150, 1.32], ["flurry", 160, 160, 1.25], ["devil", 160, 180, 1.06], ["buzzard", 220, 140, 1.23],
			["weed", 160, 160, 0.94], ["balloons", 200, 210, 1.0], ["santa", 300, 150, 1.2], ["helicopter", 260, 170, 1.0], ["warning", 150, 150, 1.0], ["arrow", 80, 104, 1.0], ["line", 40, 40, 1.0]]:
		var make: Callable = {snowcloud = Machines.cloud.bind(true), cloud = Machines.cloud.bind(false)}.get(m[0], Callable(Machines, m[0]))
		var a := Actor.new(m[0], make, 0.01 * m[3])
		a.position = Vector3(0.2 + (i % 4) * 4.0, -0.2 - (i / 4) * 2.35, 0)
		var hold := Node3D.new()
		hold.position = a.position + Vector3(m[1], -m[2], 0) * 0.005 * m[3]
		add_child(hold)
		a.position = Vector3(m[1], -m[2], 0) * -0.005 * m[3]
		hold.add_child(a)
		hold.rotation.y = float(opt.get("turn", "0"))
		if m[0] == "line":
			for b in 9:
				a.bone(b, Transform3D(Basis.IDENTITY, Vector3(sin(b * 0.4) * 10, -b * 12, 0)))
			a.bone(9, Transform3D(Basis.IDENTITY, Vector3(sin(8 * 0.4) * 10, -8 * 12, 0)))
			a.push()
		print("%s %d triangles" % [m[0], a.body.mesh.surface_get_array_index_len(0) / 3])
		i += 1
	for f in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(opt.get("out", "/tmp").path_join("fleet.png"))
	get_tree().quit()
