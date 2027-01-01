extends "res://test/kit.gd"
## Test only: a whole show and a visit to the garage at a gentle pace, with everything said listed. "silent": with no machine's voice, as on a
## computer without one.  -- out=<folder> level=medium [silent]


func _ready():
	await open({show = {words = ["mud", "hat", "box"], n = 0.0, left = []}, garage = {coins = 20.0}})
	var t0: float = ear.clock
	var last := [""]
	for e in ear.log_:
		print("%6.2f  %-6s %-44s %.2f s" % [e[0] - t0, e[1], e[2], e[3]])
	ear.began.connect(func(kind, what, secs): print("%6.2f  %-6s %-44s %.2f s   (%s)" % [ear.clock - t0, kind, what, secs, game.scene]))
	await wait(3.0)
	for w in 3:
		if w == 0:
			await tap(KEY_ENTER)
		await until(func(): return game.scene == "play")
		await wait(4.0)
		await tap(KEY_ENTER)
		await wait(2.0)
		if w == 1:
			for i in 3:
				game.last_in = game.clock - 20.0
				game.nag_at = game.last_in
				await wait(0.1)
				await until(func(): return not ear.busy())
		for i in game.word.length():
			await visit(game.letters[i])
		await until(func(): return game.scene == "ready")
		await wait(3.2)
		await tap(KEY_ENTER)
		await until(func(): return game.scene == "party")
	await until(func(): return game.scene == "done", 20.0)
	await wait(2.6)
	await tap(KEY_RIGHT)
	await wait(1.5)
	await tap(KEY_ENTER)
	await wait(3.6)
	for r in game.hud.shelf.items.size():
		for c in game.hud.shelf.items[r].size():
			game.save.coins = 999
			game.look_at_item(r, c)
			await wait(1.7)
			if c == 1:
				await tap(KEY_ENTER)
				await wait(1.7)
				await tap(KEY_ENTER)
				await wait(3.0)
	game.save.coins = 0
	game.look_at_item(0, 2)
	await wait(1.6)
	await tap(KEY_ENTER)
	await wait(2.6)
	await tap(KEY_ESCAPE)
	await wait(1.0)
	check(ear.clashes.is_empty(), "never two things at once: %s" % [ear.clashes])
	check(ear.cut.is_empty(), "no line cut short: %s" % [ear.cut])
	# a new thing's name is said by the machine until somebody has recorded it
	var waiting := []
	for part in game.Looks.SHOP:
		for it in part[1]:
			if ear.parts(it[1] + "!").is_empty():
				waiting.append(it[1])
	print("      not recorded yet: %s" % [waiting])
	var rest: Array = ear.log_.filter(func(e): return e[1] == "text" and not waiting.any(func(w): return e[2].begins_with(w)))
	check(rest.is_empty(), "nothing else left to the machine's voice: %s" % [rest])
	await finish()
