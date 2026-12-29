extends "res://test/kit.gd"
## Test only: the same views at each quality level, as pictures and as uncapped times.
## godot --path . res://test/levels.tscn -- out=/tmp [only=low] [tweak=...]

const VIEWS := ["title", "golfers", "courses", "aim", "club", "count", "big", "sheet", "end"]


func _ready():
	await open()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	await wait(1.5)
	for v in VIEWS:
		match v:
			"golfers": game.to_golfers(0)
			"courses": game.to_courses()
			"aim": await begin_at(1, 1, [Vector2i(3, 9), Vector2i(3, 9)])
			"club": await tap(KEY_ENTER)
			"count":
				await tap(KEY_RIGHT)
				await tap(KEY_ENTER)
				for i in 3:
					await tap(KEY_UP)
			"big": await begin_at(2, 2, [Vector2i(3, 1), Vector2i(10, 6)])
			"sheet":
				await begin_at(2, 2, [Vector2i(13, 8), Vector2i(13, 6)], {holed = [false, true], score = [[2, 3, 0], [2, 3, 1]]})
				await tap(KEY_DOWN)
				await shoot("down", "putter", 1)
				await until(func(): return game.step == "holeEnd")
			"end":
				await wait(0.5)
				await tap(KEY_ENTER)
		await wait(3.0)
		for l in game.quality.LEVELS:
			if opt.has("only") and opt.only != l:
				continue
			game.quality.use(l, opt.get("tweak", "") + ",gpu=1")
			await wait(0.6)
			var t := Time.get_ticks_usec()
			var gpu := 0.0
			for i in 120:
				await get_tree().process_frame
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
			print("%-7s %-7s %5.1f ms a frame, gpu %4.1f, %d draws, %dk triangles" % [v, l, (Time.get_ticks_usec() - t) / 120000.0, gpu / 120,
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
			await snap("%s-%s" % [v, l])
	finish()
