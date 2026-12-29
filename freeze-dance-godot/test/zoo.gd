extends Node3D
## Test only: the dancers on show. -- out=<folder> who=biscuit,pip do=groove t=0.5,1 turn=0,90  A row for each dancer, or
## one dancer and many moves. The pictures go in out/zoo-*.png.

const Dancer := preload("res://scripts/dancer.gd")


func _ready():
	var opt := {who = "biscuit,stomper,beep,pip", do = "breathe", t = "0.5", turn = "0", out = OS.get_user_data_dir(), name = "zoo", frost = "0", h = "2.0"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		opt[kv[0]] = kv[1] if kv.size() > 1 else "1"
	RenderingServer.global_shader_parameter_set("ink_px", 1.5)
	var cam := Camera3D.new()
	cam.fov = 24
	add_child(cam)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("2f6fae")
	add_child(env)
	Dancer.mirrors = false
	var all := []
	var i := 0
	for w in opt.who.split(","):
		for d in opt.do.split(","):
			for t in opt.t.split(","):
				for r in opt.turn.split(","):
					var a := Dancer.new(w)
					add_child(a)
					all.append([a, d, t.to_float(), r.to_float()])
					i += 1
	var cols := mini(i, int(opt.get("cols", "6")))
	var rows := ceili(float(i) / cols)
	var gap := 1.45
	var h := rows * 2.05
	for n in all.size():
		var a: Node3D = all[n][0]
		a.position = Vector3((n % cols - (cols - 1) / 2.0) * gap, (rows - 1 - n / cols) * 2.05, 0)
		a.rotation_degrees.y = all[n][3]
		a.settle(all[n][1])
		a.dark.visible = false
		a.frost = opt.frost.to_float()
		a.frost_to = a.frost
		a.pulse = 0.8
		a.blink = 5.0
		for s in 40:
			a.step(0.02, all[n][2] - (39 - s) * 0.04)
	var dist := maxf(h, cols * gap * 9 / 16) / 2 / tan(deg_to_rad(12)) * 1.02
	cam.position = Vector3(0, h / 2 - 0.05 + dist * 0.06, dist)
	cam.look_at(Vector3(0, h / 2 - 0.05, 0))
	for s in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(opt.out.path_join(opt.name + ".png"))
	print("tris ", all.map(func(q): return q[0].body.mesh.surface_get_array_index_len(0) / 3))
	get_tree().quit()
