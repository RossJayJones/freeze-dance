extends "res://test/kit.gd"
## Test only: pictures of every screen. at=<comma-separated names> to take only some.


func want(k: String) -> bool:
	return not opt.has("at") or (opt.at as String).split(",").has(k)


func _ready():
	await open()
	await wait(0.6)
	if want("title"):
		await snap("title")
		await tap(KEY_DOWN)
		await tap(KEY_RIGHT)
		await wait(0.4)
		await snap("title2")
		await tap(KEY_UP)
	if want("garage"):
		game.kept.gems = 95
		game.home(false)
		game.garage()
		await wait(1.0)
		await wait(0.5)
		await snap("garage")
		await tap(KEY_DOWN)
		await tap(KEY_RIGHT)
		await tap(KEY_RIGHT)
		await tap(KEY_DOWN)
		await tap(KEY_DOWN)
		await tap(KEY_RIGHT)
		await wait(0.5)
		await snap("garage2")
		game.home(false)
	for m in [["easy1", 0, false, 1, "a"], ["easy5", 0, false, 5, "c"], ["big4", 1, false, 4, "b"], ["hard3", 0, true, 3, "d"], ["hard4", 1, true, 4, "e"]]:
		if not want(m[0]):
			continue
		await play_map(m[1], m[2], m[3], opt.get("seed", m[4]))
		await wait(1.6)
		await snap(m[0])
		for i in 4:
			var d := way(game.board.goal)
			if d == Vector2i.ZERO and game.ups:
				d = way(game.ups[0].i)
			if d != Vector2i.ZERO:
				if i == 3:
					key(KEYS[d], true)
					await wait(0.15)
					await snap(m[0] + "-drive")
					key(KEYS[d], false)
				else:
					await step(d)
		await wait(1.0)
	if want("win"):
		await play_map(0, false, 4, opt.get("seed", "w"))
		await wait(1.2)
		print("solved ", await solve())
		await wait(0.5)
		await snap("win1")
		await until(func(): return game.car_t > game.car_path.size() * 0.5)
		await snap("win2")
		await until(func(): return not game.stage.people.is_empty())
		await wait(1.0)
		await snap("win3")
		await until(func(): return game.scene == "end")
		await wait(1.0)
		await snap("win4")
	for side in ["t", "b"]:                 # the party at a house in the back row and the front
		if want("side-" + side):
			for i in 60:
				await play_map(1, side == "t", 4, "%s%d" % [side, i])
				if game.board.side == side:
					break
			await solve()
			await until(func(): return game.scene == "end")
			await wait(1.0)
			await snap("side-" + side)
	if want("gift"):                        # the tenth gem, late in a long road
		await play_map(1, false, 4, opt.get("seed", "g"))
		game.kept.gems = 39
		game.kept.look = {paint = 1, hat = 1, horn = 1, road = 0}
		game.dress()
		await wait(1.0)
		var q = game.gems.filter(func(f): return way(f.i) != Vector2i.ZERO)
		q.sort_custom(func(a, b): return a.i % 12 > b.i % 12)
		await go(q[0].i)
		await until(func(): return game.kept.gems % 10 == 0)
		await wait(0.45)
		await snap("gift")
	if want("oops"):
		await play_map(0, false, 5, opt.get("seed", "c"))
		await wait(1.0)
		var b: Board = game.board
		for t in [[Board.WATER, "water", 0.45], [Board.PIT, "pit", 0.45], [Board.DRAGON, "dragon", 0.42], [Board.LION, "lion", 0.42], [Board.ROCK, "rock", 0.12]]:
			for i in b.g.size():
				if b.g[i] == t[0]:
					var n = b.beside(i).filter(func(q): return b.g[q] == Board.GRASS)
					if n.is_empty():
						continue
					game.bag = []
					game.hats = 5
					game.pos = n[0]
					game.dozer.place(game.stage.spot(n[0]))
					await tap(KEYS[b.at(i) - b.at(n[0])])
					await wait(t[2] + 0.05)
					await snap("oops-" + t[1])
					await until(still)
					await wait(0.4)
					break
		game.hats = 0
		game.turn_over()
		await wait(1.2)
		await snap("try")
	finish()
