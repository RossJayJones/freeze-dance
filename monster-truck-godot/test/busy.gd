extends "res://test/kit.gd"
## Test only: frame times standing still, then with everything happening at once: the wall, a celebration, confetti and
## fireworks. Run it with nothing else going on.  -- level=medium [dressed]   (dressed: in all the heaviest things from the garage)


func _ready():
	await open({show = {words = ["mud", "hat", "box"], n = 0.0, left = []}})
	if opt.has("dressed"):
		game.save.look = {pattern = "dragon", paint = "gold", rims = "spikes", top = "crown", trail = "rainbow"}
		game.home()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	game.start_word(1, 0)
	await wait(4.0)
	for i in 3:
		await times("standing in the arena", 1.5)
	game.home()
	game.start_jobs()
	await wait(1.0)
	game.stunts.open(0)
	await wait(3.0)
	for round_ in 3:
		if game.get("wall"):
			game.wall.place(3)
			put(2050, 1450)
			game.vx = 520.0
			game.vy = -500.0
		for i in 3:
			game.salute()
		game.fx.confetti(Vector3(10, 9, 6), Vector3(9, 2, 6), 90)
		game.fx.stars(Vector3(10, 2, 6), 20)
		game.start_flip()
		await times("everything at once", 1.6)
	await finish()


func times(what: String, secs: float):
	var all := []
	var gpu := 0.0
	var draws := 0.0
	var cpu := 0.0
	var last := Time.get_ticks_usec()
	var end := last + int(secs * 1e6)
	while last < end:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		all.append((now - last) / 1000.0)
		last = now
		cpu += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
		draws = maxf(draws, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	all.sort()
	print("%-22s middle %.1f ms, 95th %.1f, longest %.1f, scripts %.1f, gpu %.1f, %d draws" % [what, all[all.size() / 2], all[int(all.size() * 0.95)], all[-1], cpu / all.size(), gpu / all.size(), draws])
