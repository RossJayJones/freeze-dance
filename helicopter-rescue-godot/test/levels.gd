extends "res://test/kit.gd"
## Test only: what a frame costs at each level, in each place: with two animals waiting and one on the line, something
## flying past, and in the middle of a party. Options: gpu (time the graphics chip too), only=<level>


func _ready():
	await open()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	print("%-28s %8s %8s %8s %8s %6s %8s" % ["", "mean ms", "95th ms", "cpu ms", "gpu ms", "draws", "tris"])
	for l in ["full", "medium", "low"]:
		if opt.get("only", l) != l:
			continue
		game.quality.use(l)
		RenderingServer.viewport_set_measure_render_time(rid, true)
		for i in game.order.size():
			game.turn = i
			game.put_up(game.order[i])
			for what in ["flying", "party"]:
				await _set_up(what)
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
				print("%-28s %8.1f %8.1f %8.2f %8.1f %6d %7.1fk" % ["%s %s %s" % [l, game.order[i], what], sum / 150.0, times[142], cpu, gpu, draws, tris / 1000.0])
				if opt.has("out"):
					await snap("%s-%s-%s" % [l, game.order[i], what])
	finish()


func _set_up(what: String):
	game.begin()
	game.later.clear()
	game.clock += 2.0
	for j in 2:
		game.spawn()
	await wait(0.3)
	if what == "flying":
		var c: Node3D = game.Creature.new(game.queue.pop_back())
		game.add_child(c)
		game.heli.take(c, Vector3.ZERO)
		game.heli.grabbing = {}
		game.heli.length = 70.0
		game.state = "carry"
		game.x = 700.0
		game._enter({k = game.theme.hazards[-1], dir = 1.0, y = 160.0})
		game.hz.t = game.hz.secs * 0.35
		game.saved = 1
	else:
		for j in 5:
			var c: Node3D = game.Creature.new(game.theme.animals[j])
			game.friends.append(c)
			game.add_child(c)
			var at: Array = game._slot(game.SLOTS[j])
			c.position = at[0]
			c.size = at[1]
		game.x = 1200.0
		game.party()
	await wait(1.2)
