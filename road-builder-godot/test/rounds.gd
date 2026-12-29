extends "res://test/kit.gd"
## Test only: plays from the title with real key presses, through every size and mode, level after level to the house and "New road".
## Options: levels=<how many of each, 6>, speed=<4 is plenty>, level=<full|medium|low>, silent.

var seen := {}


func _ready():
	await open()
	var most := int(opt.get("levels", "6"))
	var names := ["grass", "rock", "water", "pit", "dragon", "lion", "boulder", "gate", "fence"]
	for m in 4:
		var s := m % 2
		var hard := m >= 2
		game.home(false)
		await wait(0.5)
		await tap(KEY_DOWN)                 # to the row of buttons, and along to Easy or Hard
		for i in 3:
			await tap(KEY_LEFT)
		if hard:
			await tap(KEY_RIGHT)
		await tap(KEY_UP)
		if game.sel != s:
			await tap(KEY_RIGHT)
		await tap(KEY_ENTER)
		check(game.scene == "play" and game.sel == s and game.hard == hard and game.level == 1, "%s %s, from the title" % ["big" if s else "little", "hard" if hard else "easy"])
		for l in range(1, most + 1):
			await wait(0.5)
			for t in game.board.g:
				seen[names[t]] = seen.get(names[t], 0) + 1
			for u in game.board.ups:
				seen[u[1]] = seen.get(u[1], 0) + 1
			var had: int = game.kept.gems
			var ok := await solve()
			if not ok or not game.won:
				check(false, "to the house: %s hard=%s level %d, stuck at %d of %s" % [s, hard, l, game.pos, game.board.g])
				await snap("stuck")
				return finish()
			var whole := _road_is_whole()
			var there := await until(func(): return game.scene == "end", 25.0)
			await wait(0.8)
			check(there and whole and game.kept.gems >= had + 2 and game.hats > 0, "level %d: house reached, road whole, %d gems, %d hats, %d sheep" % [game.level, game.kept.gems, game.hats, game.board.sheep.size()])
			await tap(KEY_ENTER)
			await wait(0.1)
			check(game.scene == "play" and game.level == l + 1 and game.pos == game.board.start and game.edges.is_empty(), "  and on to a new road (%s, level %d, at %d of %d, %s, %s)" % [game.scene, game.level, game.pos, game.board.start, game.bag, game.edges])
	print("      met on the way: ", seen)
	print("      memory %d MB, %d nodes" % [OS.get_static_memory_usage() / 1048576, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	finish()


## Every square driven over is joined to the one before, and the bulldozer stands where the rules say
func _road_is_whole() -> bool:
	for a in game.edges:
		for b in game.edges[a]:
			if not game.edges[b].has(a):
				return false
			if game.board.far(a, b) == 1 and not (game.stage.road.has(a) and game.stage.road.has(b)):
				return false
	return game.dozer.at.distance_to(game._ground(game.pos)) < 0.05
