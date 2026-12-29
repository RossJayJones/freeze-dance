extends "res://test/kit.gd"
## Test only: what a frame costs at each level, on each screen and in the busy moments.   -- [v=<voyage>] [only=<level>]


func _ready():
	await open({coins = 23, done = [], owned = [], look = {}})
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	print("%-24s %8s %8s %8s %8s %6s %8s" % ["", "mean ms", "95th ms", "cpu ms", "gpu ms", "draws", "tris"])
	for l in ["full", "medium", "low"]:
		if opt.get("only", l) != l:
			continue
		game.to_title()
		game.quality.use(l)
		await wait(1.0)
		await _time(l + " title")
		game.open_chart()
		await wait(2.5)
		await _time(l + " chart")
		game.open_ship()
		await wait(1.0)
		await _time(l + " my ship")
		await play(int(opt.get("v", "7")))
		await ready_()
		await wait(0.5)
		await _time(l + " voyage")
		game.deliver(game.V.clues.size() - 1)
		await until(func(): return game.voyage.shown)
		await _time(l + " clouds part")
		await ready_()
		await sail_to(game.voyage.x_isle())
		await wait(0.9)
		await _time(l + " chest")
		await until(func(): return game.scene == "chart" and not game.busy)
	finish()


func _time(what: String):
	var rids := [get_viewport().get_viewport_rid()]
	for v in get_tree().root.find_children("*", "SubViewport", true, false):
		rids.append(v.get_viewport_rid())
	for r in rids:
		RenderingServer.viewport_set_measure_render_time(r, true)
	var times := []
	var cpu := 0.0
	var gpu := 0.0
	var draws := 0
	var tris := 0
	for f in 150:
		var t := Time.get_ticks_usec()
		await get_tree().process_frame
		times.append((Time.get_ticks_usec() - t) / 1000.0)
		for r in rids:
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(r) / 150.0
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(r) / 150.0
		draws = maxi(draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		tris = maxi(tris, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	var sum := 0.0
	for t in times:
		sum += t
	times.sort()
	print("%-24s %8.1f %8.1f %8.2f %8.2f %6d %7.1fk" % [what, sum / 150.0, times[142], cpu, gpu, draws, tris / 1000.0])
