extends "res://test/kit.gd"
## The remote, a controller, a mouse and a finger, and Back from every screen, all with real events.


func on(s: String, what: String):
	check(game.scene == s, what + " -> " + game.scene)


func to(s: String):                      # get to a screen by the quickest way
	if game.scene != "pick":
		await tap(KEY_ESCAPE)
	await wait(0.5)
	if s == "pick":
		return
	await tap(KEY_ENTER)
	await wait(0.5)
	if s == "mode":
		return
	if s in ["ex", "rest"]:
		await tap(KEY_RIGHT)
		await tap(KEY_RIGHT)
	await tap(KEY_ENTER)
	await wait(0.5)
	match s:
		"freeze": game.freeze()
		"rest": game.rest()
		"bow": game.finale()
		"sleep": game.sleep()
	await wait(0.3)


func _ready():
	await open(false)
	await until(func(): return main.intro.going)
	await wait(0.4)
	check(game.scene == "boot", "the intro shows")
	await tap(KEY_RIGHT)
	check(main.intro.showing and game.sel == 0, "the intro keeps the arrows")
	await tap(KEY_ENTER)
	await main.playing
	await wait(0.2)
	on("pick", "OK skips the intro")
	# the remote
	await tap(KEY_LEFT)
	check(game.sel == 3, "left from the first dancer comes round to the last")
	await tap(KEY_RIGHT)
	check(game.sel == 0 and ear.heard[-1] == "Biscuit!", "and right back again, saying the name")
	await tap(KEY_DOWN)
	check(game.row == 1 and ear.heard[-1] == "Party tunes!", "down goes to the music")
	await tap(KEY_RIGHT)
	check(game.ours and ear.heard[-1] == "Grown-ups: press OK to add music.", "right to our music, which has nothing in it")
	await tap(KEY_UP)
	check(game.row == 0, "up goes back to the dancers")
	await tap(KEY_DOWN)
	await tap(KEY_LEFT)
	check(not game.ours, "left to the party tunes")
	await tap(KEY_RIGHT)
	await tap(KEY_UP)
	await wait(0.4)
	await tap(KEY_ENTER)
	await wait(0.5)
	on("mode", "OK")
	check(ear.heard[-1] == "What shall we play?", "and it asks what to play")
	await tap(KEY_LEFT)
	check(game.mode == 0, "left stops at the first")
	for i in 3:
		await tap(KEY_RIGHT)
	check(game.mode == 2, "right stops at the last")
	await tap(KEY_LEFT)
	await tap(KEY_ENTER)
	await wait(0.2)
	on("dance", "OK on the DJ")
	check(game.sound.playing and not game.songs.playing, "with no songs of our own, the party tune plays")
	await tap(KEY_ENTER)
	on("dance", "a press too soon does nothing")
	await wait(0.8)
	await tap(KEY_ENTER)
	on("freeze", "OK stops the music")
	await wait(0.8)
	await tap(KEY_ENTER)
	on("dance", "OK starts it again")
	check(game.round_n == 1, "and that's a star")
	# held down, a key is still one press
	await wait(0.8)
	for i in 8:
		var e := InputEventKey.new()
		e.keycode = KEY_ENTER
		e.pressed = true
		e.echo = i > 0
		Input.parse_input_event(e)
		await wait(0.12)
	key(KEY_ENTER, false)
	on("freeze", "OK held down is one press")
	await wait(0.8)
	on("freeze", "still")
	# Back, from everywhere, by key, controller, notification and mouse
	for how in ["key", "pad", "tv", "mouse"]:
		for s in ["mode", "dance", "freeze", "ex", "rest", "bow", "sleep"]:
			await to("pick")
			await to(s)
			var there: bool = game.scene == s
			match how:
				"key": await tap(KEY_ESCAPE)
				"pad": await pad(JOY_BUTTON_X)
				"tv": get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
				"mouse": await click(Vector2(60, 56))
			await wait(0.1)
			check(there and game.scene == "pick" and not game.sound.playing, "Back (%s) from %s" % [how, s])
	# a wobble, and Back in the middle of one
	await to("freeze")
	await wait(0.6)
	await tap(KEY_ENTER)
	check(game.hero.wobble > 0.0, "OK in a freeze is a wobble")
	await wait(0.8)
	await tap(KEY_ENTER)
	check(game.scene == "freeze" and game.hero.wobble > 0.0, "OK in a wobble does nothing")
	await until(func(): return game.scene == "dance", 8)
	on("dance", "and then the dance goes on")
	await to("pick")
	# a controller
	await pad(JOY_BUTTON_DPAD_RIGHT)
	check(game.sel == 1 and game.hud.pad_key.visible, "the controller's cross")
	await stick(0.9, 0.0)
	check(game.sel == 2, "its stick")
	await wait(0.5)
	check(game.sel == 2, "held, it moves once")
	await stick(0.0, 0.0)
	await stick(-0.8, 0.1)
	await stick(0.0, 0.0)
	check(game.sel == 1, "and back")
	await wait(0.4)
	for b in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_Y, JOY_BUTTON_START]:
		await pad(b)
		check(game.scene == "mode", "button %d is OK" % b)
		await pad(JOY_BUTTON_X)
		check(game.scene == "pick", "and square is Back")
		await wait(0.5)
	# a mouse
	await click(Vector2(1610, 600))
	check(game.sel == 3 and game.scene == "mode", "clicking a dancer picks it")
	check(not game.hud.pad_key.visible, "the controller's button goes away")
	await wait(0.5)
	await click(Vector2(960, 700))
	check(game.scene == "dance" and game.mode == 1, "clicking the button plays DJ")
	await wait(0.8)
	await click(Vector2(960, 700))
	on("freeze", "a click stops the music")
	await wait(0.8)
	await click(Vector2(960, 700))
	on("dance", "and starts it")
	await to("pick")
	# a finger
	await click(Vector2(310, 600), true, true, true)
	check(game.sel == 0 and game.scene == "mode" and game.hud.back.scale.x > 1.2, "a tap on a dancer, and a bigger way back")
	await wait(0.5)
	await click(Vector2(1610, 700), true, true, true)
	on("ex", "a tap on the stopwatch")
	await wait(0.5)
	await click(Vector2(70, 60), true, true, true)
	on("pick", "a tap on the way back")
	await wait(0.5)
	await click(Vector2(810, 980), true, true, true)
	check(game.row == 1 and not game.ours, "a tap on the party tunes")
	# the app goes to the background
	await to("dance")
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
	await wait(0.1)
	check(game.scene == "pick" and not game.sound.playing, "leaving the app stops everything")
	# remembered
	await tap(KEY_RIGHT)
	var was: int = game.sel
	await tap(KEY_DOWN)
	await tap(KEY_RIGHT)
	main.queue_free()
	await wait(0.2)
	await start()
	check(game.sel == was and game.ours, "the dancer and the music are remembered")
	var f := FileAccess.open(Save.path, FileAccess.WRITE)
	f.store_string("{\"dancer\": \"x\", \"ours\": 7")
	f.close()
	var s := Save.read()
	check(s.dancer == 0 and not s.ours, "a damaged save is ignored")
	finish()
