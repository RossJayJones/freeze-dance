extends "res://test/kit.gd"
## Test only: what a frame costs at each level, on each kind of screen.  -- only=<level> out=<folder>


func _ready():
	await open()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var rid := get_viewport().get_viewport_rid()
	print("%-18s %8s %8s %8s %8s %6s %8s" % ["", "mean ms", "95th ms", "script", "gpu ms", "draws", "tris"])
	for l in ["full", "medium", "low"]:
		if opt.get("only", l) != l:
			continue
		game.quality.use(l)
		RenderingServer.viewport_set_measure_render_time(rid, true)
		for what in ["pick", "dance", "freeze", "bow"]:
			game.home()
			if what != "pick":
				game.modes()
				game.mode = 1
				game.begin()
				if what == "freeze":
					game.freeze()
				elif what == "bow":
					game.finale()
			await wait(1.8)
			var times := []
			var cpu := 0.0
			var gpu := 0.0
			var draws := 0
			var tris := 0
			for f in 150:
				var t := Time.get_ticks_usec()
				await get_tree().process_frame
				times.append((Time.get_ticks_usec() - t) / 1000.0)
				t = Time.get_ticks_usec()
				game._process(0.0)
				cpu += (Time.get_ticks_usec() - t) / 150000.0
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid) / 150.0
				draws = maxi(draws, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
				tris = maxi(tris, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
			var sum := 0.0
			for t in times:
				sum += t
			times.sort()
			print("%-18s %8.1f %8.1f %8.2f %8.1f %6d %7.1fk" % [l + " " + what, sum / 150.0, times[142], cpu, gpu, draws, tris / 1000.0])
			if opt.has("out"):
				await snap("%s-%s" % [l, what])
	finish()
