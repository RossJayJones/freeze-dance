extends "res://test/kit.gd"
## Test only: what a frame costs at each level: the title, the garage, both sizes of map full of everything, driving, and the party.
## Options: only=<level>, out=<folder> for a picture of each


func _ready():
	await open()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var rid := get_viewport().get_viewport_rid()
	print("%-24s %8s %8s %8s %8s %6s %8s" % ["", "mean ms", "95th ms", "cpu ms", "gpu ms", "draws", "tris"])
	for l in ["full", "medium", "low"]:
		if opt.get("only", l) != l:
			continue
		for what in ["title", "garage", "little", "big", "hard", "driving", "party", "end"]:
			await _set_up(what)
			game.quality.use(l)
			RenderingServer.viewport_set_measure_render_time(rid, true)
			for i in 5:
				await get_tree().process_frame
			var times := []
			var cpu := 0.0
			var gpu := 0.0
			var draws := 0
			var tris := 0
			for f in 150:
				var t := Time.get_ticks_usec()
				await get_tree().process_frame
				times.append((Time.get_ticks_usec() - t) / 1000.0)
				cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid) / 150.0
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid) / 150.0
				draws = maxi(draws, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
				tris = maxi(tris, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
			var sum := 0.0
			for t in times:
				sum += t
			times.sort()
			print("%-24s %8.1f %8.1f %8.2f %8.1f %6d %7.1fk" % [l + " " + what, sum / 150.0, times[142], cpu, gpu, draws, tris / 1000.0])
			if opt.has("out"):
				await snap("%s-%s" % [l, what])
			hold([])
	finish()


func _set_up(what: String):
	match what:
		"title":
			game.home(false)
		"garage":
			game.garage(false)
		"little":
			await play_map(0, false, 5, "c")
		"big":
			await play_map(1, false, 4, "b")
		"hard":
			await play_map(1, true, 4, "e")
		"driving":
			await play_map(1, true, 4, "e")
			await wait(1.0)
			hold([KEYS[way(game.ups[0].i)]])
			return
		"party":
			await play_map(1, true, 4, "e")
			game.pos = game.board.start
			game.edges = {}
			game._join(game.board.start, game.board.goal)
			game.win()
			await wait(0.6)
			return
		"end":
			await until(func(): return game.scene == "end", 20)
	await wait(1.6)
