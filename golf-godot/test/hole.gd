extends Node3D
## Test only: pictures of holes from the play camera. -- out=<folder> yaw= pitch= fov=
const Course := preload("res://scripts/course.gd")
const Levels := preload("res://scripts/levels.gd")
const Rig := preload("res://scripts/rig.gd")

func _ready():
	var opt := {out = "/tmp", yaw = "0", pitch = "58", fov = "20", only = ""}
	for a in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var L := Levels.parse(FileAccess.get_file_as_string("res://levels.md"))
	print(L.problems)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = float(opt.fov)
	cam.far = 200
	var n := 0
	for c in L.courses:
		for g in c.holes:
			n += 1
			if opt.only and not str(n) in opt.only.split(","):
				continue
			var t := Time.get_ticks_msec()
			var made := Course.prepare(g)
			print(g.title, " least ", g.least, " par ", g.par, " ms ", Time.get_ticks_msec() - t, " ground ", made.ground.surface_get_array_index_len(0) / 3, " land ", made.land.surface_get_array_index_len(0) / 3, " trees ", made.plan.trees.size())
			var o := Course.new(g)
			add_child(o)
			var a := Rig.new(["fox", "bear", "rabbit", "penguin"][n % 4])
			add_child(a)
			a.stand(Vector3(g.S.x - 0.55, 0, g.S.y - 0.52), PI / 2, false)
			a.floor_y = 0.001
			var mid := Vector3((g.w - 1) / 2.0, 0, (g.h - 1) / 2.0)
			var wide := maxf(16.0, maxf(g.w + 4.4, (g.h + 3.6) * 0.848 * 16 / 9))
			var d := wide / (16.0 / 9.0) / 2.0 / tan(deg_to_rad(cam.fov / 2))
			var b := Basis(Vector3.UP, deg_to_rad(float(opt.yaw))) * Basis(Vector3.RIGHT, deg_to_rad(-float(opt.pitch)))
			cam.transform = Transform3D(b, mid + b.z * d)
			await get_tree().create_timer(0.3).timeout
			await RenderingServer.frame_post_draw
			print("  tris ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			get_viewport().get_texture().get_image().save_png(opt.out + "/hole%d.png" % n)
			o.queue_free()
			a.queue_free()
			await get_tree().process_frame
	get_tree().quit()
