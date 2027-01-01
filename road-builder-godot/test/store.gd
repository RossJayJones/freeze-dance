extends "res://test/kit.gd"
## Test only: clean pictures for the Play Store, without the big words in front. Give it a screen, and a folder:
##   --windowed --resolution 2400x1080 ... -- out=<folder> level=full phone=450


func _ready():
	await open(false)
	await until(func(): return main.intro.going, 60)
	await wait(0.2)
	await snap("0-intro")
	main.intro.skip()
	await main.playing
	game.kept.gems = 95
	game.home(false)
	await wait(1.0)
	await snap("1-title")
	game.kept.look = {paint = 0, hat = 0, horn = 0, road = 0}
	game.dress()
	await _road("2-driving", 0, false, 3, "s2", 5)
	await _road("3-big-road", 1, false, 4, "q", 9)
	game.kept.look = {paint = 2, hat = 2, horn = 0, road = 2}
	game.dress()
	await _road("4-hard", 1, true, 4, "q", 7)
	game.kept.look = {paint = 1, hat = 1, horn = 1, road = 1}
	game.dress()
	await play_map(0, false, 4, "w")
	await wait(1.0)
	await solve()
	await until(func(): return game.scene == "end", 25)
	await wait(1.2)
	await snap("5-hooray")
	game.home(false)
	game.garage(false)
	await wait(1.0)
	await snap("6-garage")
	finish()


func _road(name_: String, size_: int, hard: bool, level: int, seed_: String, steps: int):
	await play_map(size_, hard, level, seed_)
	await wait(1.2)
	for i in steps:
		await until(still)
		var d := way(game.board.goal)
		if d == Vector2i.ZERO:
			for u in game.ups:
				d = way(u.i)
				if d != Vector2i.ZERO:
					break
		if d == Vector2i.ZERO or game.board.id(game.board.at(game.pos) + d) == game.board.goal:
			break
		await step(d)
	await until(func(): return game.hud.caption.modulate.a == 0.0)
	await wait(0.3)
	await snap(name_)
