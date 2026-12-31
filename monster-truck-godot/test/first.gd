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
	await open({show = {words = ["frog", "his", "in"], n = 0.0, left = []}})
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
	on = false
	print("%d frames, longest %.0f ms" % [frames, worst])
	await finish()
