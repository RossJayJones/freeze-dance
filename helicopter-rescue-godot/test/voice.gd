extends "res://test/kit.gd"
## Test only: a round with recordings. Give it clips=<file made by tools/voice.sh>, "main" if the optional lines were
## left out, and "silent" for a machine that has no voice of its own.

var main_only := false


func _ready():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("clips="):
			load("res://scripts/speech.gd").recorded = a.substr(6)
	await open()
	main_only = opt.has("main")
	print("      %d recorded lines" % ear.lines.size())
	await wait(0.5)
	await tap(KEY_RIGHT)
	await wait(1.2)
	await tap(KEY_LEFT)
	await wait(1.0)
	var t0: float = ear.clock
	await tap(KEY_ENTER)
	await until(func(): return game.need.size() > 0)
	await wait(0.2)
	print("      the first animal is called for at %.1f s" % (ear.clock - t0))
	# nobody flies: a hint, then over the animal "Press OK!"
	game.prompts = 3
	await until(func(): return game.need.size() == 2)
	await until(func(): return game.nags == 1, 25)
	print("      hint: " + ear.heard[-1])
	check(ear.heard[-1].begins_with("The " if main_only else "Use the arrows"), "the hint has a recording")
	await wait(0.5)
	await fly(game.need[0].x)
	await wait(0.3)
	check((ear.heard[-1] == "Press OK!") == main_only, "over the animal: " + ear.heard[-1])
	# a miss
	var n = game.need[0]
	await fly(n.x - 330 if n.x > 520 else n.x + 330)
	if game.nearest() == null:
		await tap(KEY_ENTER)
		await until(func(): return game.state == "fly")
		await wait(0.1)
		check(ear.heard[-1].begins_with("Get a bit closer!") and (ear.heard[-1] == "Get a bit closer!") == main_only, "a miss: " + ear.heard[-1])
	await wait(1.0)
	for i in 5:
		if not await until(func(): return game.need.size() > 0 and game.state == "fly"):
			break
		await fly(game.need[0].x)
		await tap(KEY_ENTER)
		await until(func(): return game.state == "carry")
		await wait(0.05)
		var first: bool = ear.heard[-1].begins_with("You've got")
		check(first == (i < 2 and not main_only), "picked up: " + ear.heard[-1])
		hold([KEY_RIGHT])
		await until(func(): return game.state == "deliver")
		hold([])
		await until(func(): return game.heli.cargo == null)
		await wait(0.05)
		check(ear.heard[-1].begins_with("You saved the"), ear.heard[-1])
		await until(func(): return game.state in ["fly", "party"])
		if i in [1, 2]:
			game.force_hz = game.theme.hazards[i - 1]
			game.hz_next = 0.0
			await fly(700, 250)
			await until(func(): return game.hz != null, 8)
			var h: int = game.hits
			await until(func():
				if game.hz == null or game.hits > h:
					return true
				var to: float = game.hz.here().y + game.hz.h.oy - 13
				hold([] if absf(game.y - to) < 14 else [KEY_DOWN if to > game.y else KEY_UP])
				return false)
			hold([])
			await wait(0.05)
			print("      bumped: " + ear.heard[-1])
			await until(func(): return game.hz == null, 12)
	await until(func(): return game.scene == "play" and game.round_n == 2, 25)
	await wait(4.0)
	var kinds := {}
	for l in ear.log_:
		kinds[l[1]] = kinds.get(l[1], 0) + 1
	print("      kinds: ", kinds)
	if ear.lines.size():
		check(kinds.keys() == ["line"], "only recordings were heard: nothing in another voice, and nothing left out")
	elif ear.voice.is_empty():
		check(kinds.keys() == [""] and not game.speech.busy(), "no voice at all: the game goes on without it")
	check(ear.clashes.is_empty(), "never two voices at once " + str(ear.clashes))
	print("      stopped early: ")
	for c in ear.cut:
		print("        " + c)
	finish()
