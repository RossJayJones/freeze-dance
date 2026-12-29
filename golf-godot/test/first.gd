extends "res://test/kit.gd"
## Test only: with empty caches, does anything freeze the picture after the intro? Lists every frame over 40 ms, from the
## title to the end of a round, with where it fell. (Give Godot an empty XDG_DATA_HOME, and turn off the driver's own cache.)

var last := 0
var on := false
var frames := 0
var worst := 0.0


func _process(dt):
	super(dt)
	var now := Time.get_ticks_usec()
	var ms := (now - last) / 1000.0
	last = now
	if on:
		frames += 1
		worst = maxf(worst, ms)
		if ms > 40:
			print("%5.0f ms in %s, %.1f s after the last press" % [ms, game.where(), game.clock - game.last_in])


func _ready():
	await open()
	await wait(0.6)
	on = true
	await tap(KEY_RIGHT)
	await tap(KEY_ENTER)
	await wait(1.0)
	await tap(KEY_ENTER)
	await wait(1.6)
	await tap(KEY_ENTER)
	await until(func(): return game.scr == "courses")
	await wait(1.0)
	await tap(KEY_RIGHT)
	await tap(KEY_ENTER)
	await turn()
	await shoot("right", "iron", 4)
	await wait(1.0)
	await turn()
	await shoot("right", "driver", 9)
	await wait(1.0)
	await turn()
	await shoot("right", "driver", 9)
	await until(func(): return game.step == "holeEnd")
	await wait(2.5)
	await tap(KEY_ENTER)
	await turn()
	game.holed = [true, true]
	game.hi = 2
	for p in 2:
		game.score[p] = [1, 2, 3]
	game.hole_done()
	await wait(1.5)
	await tap(KEY_ENTER)
	await wait(4.0)
	on = false
	print("%d frames, longest %.0f ms" % [frames, worst])
	finish()
