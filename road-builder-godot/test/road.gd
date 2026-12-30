extends "res://test/kit.gd"
## Test only: one road from the intro to the house and on to the next, a picture of every screen on the way. For looking
## through what test/pack.sh runs.


func _ready():
	await open(false)
	while not main.intro.going:
		await get_tree().process_frame
	await wait(1.2)
	await snap("01-intro")
	await main.playing
	await wait(1.0)
	await snap("02-title")
	game.kept.gems = 38
	game.hud.show_gems(38)
	await tap(KEY_DOWN)
	for i in 3:
		await tap(KEY_RIGHT)
	await tap(KEY_ENTER)
	await wait(1.2)
	await snap("03-garage")
	await tap(KEY_ESCAPE)
	await wait(0.8)
	await play_map(1, true, 4, "e")
	await wait(1.2)
	await snap("04-start")
	var n := [5]
	var going := [true]
	var shots := func():
		while going[0]:
			await wait(1.5)
			if going[0] and n[0] < 13:
				await snap("%02d-road" % n[0])
				n[0] += 1
	shots.call()
	check(await solve(), "driven to the house")
	going[0] = false
	await wait(1.0)
	await snap("14-car")
	await until(func(): return game.scene == "end", 25)
	await wait(1.5)
	await snap("15-hooray")
	await tap(KEY_ENTER)
	await wait(1.2)
	check(game.scene == "play" and game.level == 5, "and a new road")
	await snap("16-next")
	game.hats = 0
	game.turn_over()
	await wait(2.0)
	await snap("17-great-try")
	check(not load("res://scripts/store.gd").things.is_empty() and load("res://scripts/store.gd").from_file, "everything came from the baked file")
	finish()
