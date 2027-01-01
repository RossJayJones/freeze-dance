extends "res://test/kit.gd"
## Test only: with empty caches, does anything freeze the picture after the intro? Lists every frame over 40 ms, from the
## title to the trophy and the garage, with where it fell. (Give Godot an empty XDG_DATA_HOME, and turn off the driver's own cache.)

var last := 0
var on := false
var frames := 0
var worst := 0.0


func _process(_dt):
	var now := Time.get_ticks_usec()
	var ms := (now - last) / 1000.0
	last = now
	if on:
		frames += 1
		worst = maxf(worst, ms)
		if ms > 40:
			print("%5.0f ms in %s, %.1f s after it began" % [ms, game.scene, game.since])


func _ready():
	await open({show = {words = ["frog", "his", "in"], n = 0.0, left = []}, garage = {coins = 999.0}})
	await wait(0.6)
	on = true
	await tap(KEY_ENTER)
	await wait(2.0)
	await tap(KEY_C)
	await wait(1.5)
	await tap(KEY_F)
	await wait(1.5)
	for i in game.word.length():
		await visit(game.letters[i])
	await until(func(): return game.scene == "ready")
	await wait(1.0)
	await tap(KEY_ENTER)
	await until(func(): return game.scene == "party")
	await wait(2.0)
	game.save.n = 3
	game.trophy()
	await until(func(): return game.scene == "done")
	await wait(0.6)
	await tap(KEY_RIGHT)
	await tap(KEY_ENTER)
	for k in [KEY_RIGHT, KEY_RIGHT, KEY_DOWN, KEY_RIGHT, KEY_DOWN, KEY_RIGHT, KEY_ENTER]:
		await tap(k)
		await wait(0.5)
	# everything there is, tried on, and then each new thing worn in the arena
	var shop: Array = game.Looks.SHOP
	for r in shop.size():
		for c in shop[r][1].size():
			game.look_at_item(r, c)
			await wait(0.3)
	await tap(KEY_ESCAPE)
	await tap(KEY_ESCAPE)
	for r in shop.size():
		for it in shop[r][1]:
			if it[2] < 20:
				continue
			game.save.look = game.Looks.FIRST.duplicate()
			game.save.look[shop[r][0]] = it[0]
			game.home()
			game.save.n = 0
			game.start_word(1, 0)
			await wait(1.3)
			put(1000, 1180)
			hold([KEY_RIGHT])
			await wait(0.5)
			await tap(KEY_ENTER)
			await wait(0.3)
			hold([])
	# and from here on, as much as it can wear
	game.save.look = {pattern = "dragon", paint = "gold", rims = "spikes", top = "crown", trail = "rainbow"}
	game.home()
	# three stunt jobs: one that's hit, one that's fetched after a wrong one, and one that's flattened
	await until(func(): return game.scene == "title")
	await tap(KEY_RIGHT)
	await tap(KEY_RIGHT)
	await tap(KEY_ENTER)
	await until(func(): return game.scene == "job")
	for i in [0, 1, 3]:
		if i:
			game.stunts.open(i)
		await wait(2.0)
		await tap(KEY_ENTER)
		await wait(1.0)
		await tap(KEY_UP)
		var ts: Array = game.stunts.things.duplicate()
		ts.reverse()
		for o in ts:
			put(o.x, o.y + (-300.0 if o.y > 1250 else 300.0))
			await wait(0.2)
			hold([KEY_DOWN if o.y > 1250 else KEY_UP])
			await until(func(): return o.gone or o.up >= 0.0, 2.5)
			hold([])
			await wait(0.6)
		check(game.stunts.phase == "won", "stunt job %d done" % (i + 1))
		await wait(2.5)
	# the quicksand, then the busiest moment there is: the wall, the celebration and the confetti together
	game.home()
	game.start_word(1, 0)
	await wait(2.5)
	put(game.sand.at.x + 280, game.sand.at.y)
	hold([KEY_LEFT])
	await until(func(): return game.sand.stuck, 3.0)
	hold([])
	await until(func(): return not game.sand.stuck, 10.0)
	check(game.truck.mud == 1.0, "pulled out by the crane, and muddy")
	hold([KEY_RIGHT])
	await wait(1.0)
	hold([])
	await until(func(): return not game.sand.crane.visible, 5.0)
	game.home()
	game.start_jobs()
	await wait(1.0)
	game.stunts.open(0)
	await wait(1.5)
	for o in game.stunts.things:
		if o.right:
			o.node.position = Vector3(game.metres(2150, 1290).x, 0, game.metres(2150, 1290).y)
			o.x = 2150.0
			o.y = 1290.0
	put(1800, 1290)
	hold([KEY_RIGHT])
	await until(func(): return game.stunts.phase == "won", 3.0)
	put(2250, 1290)
	game.vx = 690.0
	await until(func(): return game.wall.smashed > 0, 2.0)
	hold([])
	check(game.wall.smashed > 0 and game.stunts.phase == "won", "the wall in the middle of a celebration")
	await wait(3.0)
	await until(func(): return game.wall.standing() > 5, 12.0)
	await wait(2.0)
	on = false
	print("%d frames, longest %.0f ms" % [frames, worst])
	await finish()
