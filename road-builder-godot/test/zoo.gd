extends Node3D
## Test only: shows every model, for a look at them. Options: only=<a,b> out=<folder> low (from a low angle) k=<zoom>
const Actor := preload("res://scripts/actor.gd")
const ALL := ["dozer", "hat:0", "hat:1", "hat:2", "hat:3", "hat:4", "car", "family:0", "family:1", "rock_a", "rock_b", "rubble", "boulder", "island", "filled", "bridge", "hedge", "hedge_join", "gate", "gate_open", "mound:0", "rabbit", "sheep", "dragon", "lion", "gem", "medal:bridge", "medal:dirt", "medal:hammer", "medal:key", "medal:hat", "house", "fir", "oak", "bush", "fence", "cone", "sign_dig", "barrier", "tuft", "daisy", "pot", "brush", "pencil"]

func _ready():
	var opt := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		opt[kv[0]] = kv[1] if kv.size() > 1 else "1"
	RenderingServer.global_shader_parameter_set("ink_px", 1.5)
	var list: Array = opt.only.split(",") if opt.has("only") else ALL
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 24
	var bg := WorldEnvironment.new()
	bg.environment = Environment.new()
	bg.environment.background_mode = Environment.BG_COLOR
	bg.environment.background_color = Color("a3a95c")
	add_child(bg)
	var w := ceili(sqrt(list.size() * 1.9))
	var total := 0
	for i in list.size():
		var a := Actor.new(list[i])
		add_child(a)
		a.position = Vector3((i % w) * 1.5, 0.36 if list[i] == "boulder" else 0.0, i / w * 1.6)
		for q in 3:
			a.mat.set_shader_parameter("paint", PackedVector3Array([Vector3(0.91, 0.70, 0.23), Vector3(0.725, 0.52, 0.14), Vector3(0.97, 0.86, 0.55)]))
		if list[i] in ["dragon", "lion"]:
			a.bone(4, Actor.NONE)
			a.send()
		if list[i] == "dozer" and opt.has("turn"):
			a.rotation.y = deg_to_rad(float(opt.turn))
		var t: int = a.body.mesh.surface_get_array_index_len(0) / 3
		total += t
		print(list[i], " ", t)
	print("all ", total)
	var h := ceili(list.size() / float(w))
	var mid := Vector3((w - 1) * 0.75, 0.2, (h - 1) * 0.8)
	var far := maxf(w * 1.5 / 16.0 * 9.0, h * 1.6 * 0.95) / 2.0 / tan(deg_to_rad(12)) * 1.05 / float(opt.get("k", "1"))
	var tilt := deg_to_rad(float(opt.get("tilt", "57")))
	cam.position = mid + Vector3(0, sin(tilt), cos(tilt)) * far
	cam.look_at(mid)
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(opt.get("out", "user://") + "/zoo.png")
	get_tree().quit()
