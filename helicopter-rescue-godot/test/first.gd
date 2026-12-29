extends "res://test/kit.gd"
## Test only: does anything freeze the picture the first time it happens? A round, a bump, a party and the next place, with
## every frame over 45 ms listed. Delete Godot's shader cache first for the worst case.

var last := 0
var on := false
var note := ""


func _process(_dt):
	var t := Time.get_ticks_usec()
	if on and last and t - last > 45000:
		print("      %4d ms at %.2f s: %s-%s, %d draws %s" % [(t - last) / 1000, game.clock, game.scene, game.state,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), ear.heard[-1] if ear.heard else ""])
	last = t


func _ready():
	await open(false)
	while not main.intro.going:
		await get_tree().process_frame
	on = true
	print("      the intro starts")
	await main.playing
	print("      the title, at %.2f" % game.clock)
	await wait(1.5)
	await tap(KEY_ENTER)
	print("      play, at %.2f" % game.clock)
	for i in 2:
		var k: String = game.place.key
		for j in 5:
			check(await rescue(), "%s, rescue %d, at %.2f" % [k, j + 1, game.clock])
			if j == 1:
				game.hz_next = 0.0
				await fly(700, 250)
				await until(func(): return game.hz != null, 8)
				await until(func():
					if game.hz == null or game.hz.hit:
						return true
					var to: float = game.hz.here().y + game.hz.h.oy - 13
					hold([] if absf(game.y - to) < 14 else [KEY_DOWN if to > game.y else KEY_UP])
					return false)
				hold([])
		await until(func(): return game.place.key != k and game.state == "fly", 20)
	await wait(3)
	finish()
