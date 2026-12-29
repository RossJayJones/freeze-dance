extends "res://test/kit.gd"
## Test only: plays every hole of every course to the end with real keys, by the shortest way.
## -- out=<folder> [level=low] [players=2] [course=1] [fast=3]

func _ready():
	var two := "players=2" in OS.get_cmdline_user_args()
	await open()
	Engine.time_scale = float(opt.get("fast", "1"))
	for c in (range(3) if not opt.has("course") else [int(opt.course)]):
		await until(func(): return game.scr == "title")
		await wait(0.5)
		if two:
			await tap(KEY_RIGHT)
		await tap(KEY_ENTER)
		await until(func(): return game.scr == "golfers")
		await wait(0.5)
		while game.gsel != c:
			await tap(KEY_RIGHT)
		await tap(KEY_ENTER)
		if two:
			await wait(1.4)
			await tap(KEY_ENTER)
		await until(func(): return game.scr == "courses")
		await wait(0.5)
		while game.csel != c:
			await tap(KEY_RIGHT)
		await tap(KEY_ENTER)
		for h in 3:
			await until(func(): return game.step == "aim", 30.0)
			if h == 0:
				check(game.crew[0] == game.Animals.KINDS[c], "playing as " + game.crew[0])
			await snap("c%d-h%d-1aim" % [c, h])
			var ways := [plan(game.g, game.g.S), plan(game.g, game.g.S)]
			check(ways[0].size() == game.g.least, "%s can be done in %d" % [game.g.title, game.g.least])
			var n := 0
			while game.step == "aim":
				var s: Array = ways[game.turn].pop_front()
				if n == 0:
					var g_: int = game.gen
					get_tree().create_timer(2.6).timeout.connect(func():
						if game.gen == g_ or true:
							snap("c%d-h%d-2shot" % [c, h]))
				await shot_checked(s[0], s[1], s[2])
				await turn()
				n += 1
			check(game.step == "holeEnd", "%s finished" % game.g.title)
			await wait(1.2)
			await snap("c%d-h%d-3sheet" % [c, h])
			await tap(KEY_ENTER)
		await until(func(): return game.step == "roundEnd")
		await wait(1.6)
		await snap("c%d-end" % c)
		check(not game.save.d.has("round"), "nothing left over to carry on with")
		await tap(KEY_ENTER)
	finish()
