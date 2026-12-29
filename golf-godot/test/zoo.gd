extends Node3D
## Test only: a contact sheet of the golfers. -- out=<file.png>

const Rig := preload("res://scripts/rig.gd")

func _ready():
	var out := "/tmp/zoo.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 27
	var tris := 0
	var rigs := []
	for r in 4:
		for c in 7:
			var g := Rig.new(["fox", "bear", "rabbit", "penguin"][r])
			add_child(g)
			g.floor_y = 0.001
			g.club = ["iron", "iron", "driver", "wedge", "putter", "iron", "iron"][c]
			g.stand(Vector3(c * 1.7 - 5.1, 0, r * 2.6 - 3.7), [0.0, 1.57, -1.57, 3.14, 0.5, 0.0, 0.0][c], c == 2)
			g.colours(Color("d9483b") if r % 2 == 0 else Color("4a86d6"), Color("8e2a22") if r % 2 == 0 else Color("23508f"))
			rigs.append([g, c])
			tris = g.body.mesh.surface_get_array_index_len(0) / 3
		print(rigs[-1][0].kind, " ", tris, " triangles")
	var f := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(30, 30)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("8db957")
	p.material = m
	f.mesh = p
	add_child(f)
	cam.look_at_from_position(Vector3(0, 18, 11.5), Vector3(0, 0.3, 0))
	for x in rigs:
		if x[1] == 5: x[0].cheer()
		if x[1] == 6: x[0].shrug()
	await get_tree().create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
