extends "res://test/kit.gd"
func n() -> Array:
	for i in 3: await get_tree().process_frame
	return [int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))]
func tree(o: Node, name_: String, depth: int):
	for c in o.get_children():
		if not (c is CanvasItem or c is Node3D or c is CanvasLayer) or not c.visible: continue
		var a = await n()
		c.visible = false
		var b = await n()
		c.visible = true
		var d := [a[0] - b[0], a[1] - b[1]]
		if d[0] > 3 or d[1] > 2500:
			var s = c.get_script()
			print("  ".repeat(depth), name_, "/", c.name, " ", c.get_class(), " ", s.resource_path.get_file() if s else "", " ", c.get("id") if c.get("id") else "", " ", d)
			if depth < 3: await tree(c, "", depth + 1)
func _ready():
	await open({coins = 23, done = [], owned = [], look = {}})
	game.quality.use("medium")
	game.open_chart()
	await wait(2.5)
	print("chart ", await n())
	await tree(game, "", 0)
	game.open_ship()
	await wait(1.0)
	print("ship ", await n())
	await tree(game, "", 0)
	await play(7)
	await ready_()
	await wait(0.6)
	get_tree().paused = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	print("play ", await n())
	await tree(game, "", 0)
	get_tree().paused = false
	finish()
