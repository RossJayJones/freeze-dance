extends "res://test/kit.gd"
## Test only: does anything freeze the picture the first time it happens? Every frame over 45 ms is listed, from the intro through
## the garage, a map of each kind, every fall and a party. Delete Godot's shader cache first for the worst case.

var last := 0
var on := false
var worst := 0


func _process(_dt):
	var t := Time.get_ticks_usec()
	if on and last and t - last > 45000:
		worst = maxi(worst, (t - last) / 1000)
		print("      %4d ms at %.2f s: %s, %d draws %s" % [(t - last) / 1000, game.clock, game.scene,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), ear.heard[-1] if ear.heard else ""])
	last = t


func _ready():
	await open(false)
	while not main.intro.going:
		await get_tree().process_frame
	on = true
	print("      the intro starts")
	await main.playing
	print("      the title")
	await wait(1.0)
	game.kept.gems = 200
	game.garage()
	print("      the garage")
	for r in 4:
		for i in 6:
			await tap(KEY_RIGHT)
		await tap(KEY_DOWN)
	await wait(0.5)
	await tap(KEY_ESCAPE)
	for m in [[0, false, 5, "c"], [1, true, 4, "e"], [0, true, 3, "d"]]:
		await play_map(m[0], m[1], m[2], m[3])
		print("      map ", m)
		await wait(1.5)
		await solve()
		await until(func(): return game.scene == "end", 25)
		await wait(1.5)
	await play_map(0, false, 5, "c")
	await wait(1.0)
	var b: Board = game.board
	for t in [Board.WATER, Board.PIT, Board.DRAGON, Board.LION, Board.ROCK]:
		for i in b.g.size():
			if b.g[i] == t:
				var n = b.beside(i).filter(func(q): return b.g[q] == Board.GRASS)
				if n.is_empty():
					continue
				game.bag = []
				game.hats = 5
				game.pos = n[0]
				game.dozer.place(game.stage.spot(n[0]))
				await tap(KEYS[b.at(i) - b.at(n[0])])
				await until(still)
				break
	game.turn_over()
	await wait(2.0)
	check(worst < 100, "nothing stops the picture for a tenth of a second (worst %d ms)" % worst)
	finish()
