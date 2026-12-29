extends Node3D
## Test only: a place by itself, as the camera sees it.  -- theme=forest out=/tmp [x=3] [zoom=1]

const Actor := preload("res://scripts/actor.gd")
const Scenery := preload("res://scripts/scenery.gd")


func _ready():
	var opt := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		opt[kv[0]] = kv[1] if kv.size() > 1 else "1"
	get_window().size = Vector2i(1600, 900)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var cam := Camera3D.new()
	cam.fov = rad_to_deg(2 * atan(9.0 / 30.0))
	cam.near = 2
	cam.far = 260
	add_child(cam)
	for key in opt.get("theme", "forest,winter,desert,christmas").split(","):
		var t := Time.get_ticks_msec()
		var hold := Node3D.new()
		add_child(hold)
		var m: Array = Scenery.new().land(key)
		for i in 2:
			if m[i]:
				var o := MeshInstance3D.new()
				o.mesh = m[i]
				var mat := ShaderMaterial.new()
				mat.shader = load("res://shaders/%s.gdshader" % ["paint", "halo"][i])
				o.material_override = mat
				hold.add_child(o)
		RenderingServer.global_shader_parameter_set("sun_tint", Scenery.LIGHT[key][0])
		RenderingServer.global_shader_parameter_set("shade_tint", Scenery.LIGHT[key][1])
		RenderingServer.global_shader_parameter_set("fall_tint", Scenery.LIGHT[key][2])
		var s := Actor.new("shelter_" + key, Scenery.shelter.bind(key), 0.02)
		s.transform = Scenery.home_at()
		s.fall(Vector3(-0.35, 0, -0.2))
		for i in range(5, 9):
			s.bone(i, Actor.NONE)
		s.push()
		hold.add_child(s)
		var f := Actor.new("front_" + key, Scenery.front.bind(key), 0.02)
		hold.add_child(f)
		f.fall(Vector3(-0.35, 0, -0.2))
		var c := Actor.new("clouds_" + key, Scenery.clouds.bind(key), 1.0, false)
		for i in 3:
			var w: float = [260, 190, 230][i]
			c.bone(i, Transform3D(Basis.from_scale(Vector3.ONE * w / 100.0 * 0.02 * 100 / 30.0), Scenery.place([330, 960, 1450][i], [150, 230, 370][i], 70)))
		c.push()
		hold.add_child(c)
		print("%s: land %d triangles, shelter %d, front %d, clouds %d, made in %d ms" % [key, m[0].surface_get_array_index_len(0) / 3, s.body.mesh.surface_get_array_index_len(0) / 3, f.body.mesh.surface_get_array_index_len(0) / 3, c.body.mesh.surface_get_array_index_len(0) / 3, Time.get_ticks_msec() - t])
		var z := float(opt.get("zoom", "1"))
		cam.position = Vector3(float(opt.get("x", "0")), 7.6, 30)
		cam.rotation = Vector3(0, atan(cam.position.x / 30.0), 0)
		if z != 1:
			cam.position = Vector3(12, 5, 12)
			cam.rotation = Vector3.ZERO
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(opt.get("out", "/tmp").path_join("place-%s.png" % key))
		hold.free()
	get_tree().quit()
