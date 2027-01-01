extends "res://test/kit.gd"
## Test only: what the quicksand and the wall cost to work out, by themselves, however busy the computer is.


func _ready():
	await open({show = {words = ["mud", "hat", "box"], n = 0.0, left = []}})
	game.start_word(1, 0)
	await wait(3.0)
	each("quicksand, nobody in it", game.sand)
	each("wall, standing", game.wall)
	put(game.wall.at.x - 60, game.wall.at.y)
	game.vx = 690.0
	await until(func(): return game.wall.smashed > 0, 2.0)
	var t := Time.get_ticks_usec()
	for i in 60:
		game.wall._process(0.016)
	print("wall, all blocks flying: %.3f ms a frame" % ((Time.get_ticks_usec() - t) / 60000.0))
	# the rescue: what it adds to the picture, and to work out
	put(1400, 1180)
	await wait(2.0)
	var calm := drawn()
	put(game.sand.at.x + 280, game.sand.at.y)
	hold([KEY_LEFT])
	await until(func(): return game.sand.stuck, 3.0)
	hold([])
	var most := [0, 0, 0.0]
	var spent := 0
	var n := 0
	while game.sand.stuck:
		await get_tree().process_frame
		var d := drawn()
		if d[0] > most[0]:
			most = [d[0], d[1], game.sand.t]
		var t1 := Time.get_ticks_usec()
		game.sand._process(0.0)
		spent += Time.get_ticks_usec() - t1
		n += 1
	print("before the rescue: %d triangles in %d draw calls; at most in it: %d in %d, at %.1f s" % (calm + most))
	print("quicksand and crane in the rescue: %.3f ms a frame" % (spent / 1000.0 / n))
	await finish()


func drawn() -> Array:
	return [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]


func each(what: String, n: Node):
	var t := Time.get_ticks_usec()
	for i in 200:
		n._process(0.016)
	print("%s: %.3f ms a frame" % [what, (Time.get_ticks_usec() - t) / 200000.0])
