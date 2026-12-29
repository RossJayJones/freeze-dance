extends "res://test/kit.gd"
## Test only: the same views at each quality level, as pictures and as uncapped times.
## godot --path . res://test/levels.tscn -- out=/tmp [only=low] [tweak=...]

const VIEWS := ["title", "play", "ready", "garage", "trophy"]


func _ready():
	await open({show = {words = ["cat", "dog", "sun"], n = 0.0, left = []}, garage = {coins = 12.0, own = {pattern = ["flames"]}, look = {pattern = "flames"}}})
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	await get_tree().create_timer(1.5).timeout
	for v in VIEWS:
		match v:
			"play": game.start_word(0, 0)
			"ready": game.finale()
			"garage":
				game.home()
				game.open_garage()
			"trophy":
				game.home()
				game.trophy()
				await get_tree().create_timer(4.0).timeout
		await get_tree().create_timer(3.5).timeout
		for l in game.quality.LEVELS:
			if opt.has("only") and opt.only != l:
				continue
			game.quality.use(l, opt.get("tweak", "") + ",gpu=1")
			await get_tree().create_timer(0.6).timeout
			var t := Time.get_ticks_usec()
			var gpu := 0.0
			for i in 120:
				await get_tree().process_frame
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
			print("%-6s %-7s %5.1f ms a frame, gpu %4.1f, %d draws, %dk triangles" % [v, l, (Time.get_ticks_usec() - t) / 120000.0, gpu / 120,
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(opt.get("out", OS.get_user_data_dir()).path_join("%s-%s.png" % [v, l]))
	await finish()
