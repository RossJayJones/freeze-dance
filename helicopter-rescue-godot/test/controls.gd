extends "res://test/kit.gd"
## Test only: the remote, a controller, a mouse and a finger; Back from everywhere; missing; and the hints.


func ready_to_fly():
	if game.scene == "title":
		await wait(0.5)
		await tap(KEY_ENTER)
	await until(func(): return game.need.size() > 0)


func _ready():
	await open()
	# ---------------- the title
	check(game.scene == "title" and game.sel == 0, "title, with Play picked")
	await wait(0.5)
	await tap(KEY_RIGHT)
	check(game.sel == 1 and ear.heard[-1] == "Music on", "right picks Music and says so")
	await tap(KEY_ENTER)
	check(not game.music_on and ear.heard[-1] == "Music off", "OK turns it off")
	await snap("title-music")
	await tap(KEY_ENTER)
	await tap(KEY_DOWN)
	check(game.sel == 0 and game.music_on and ear.heard[-1] == "Play", "down picks Play")
	await tap(KEY_ENTER)
	await tap(KEY_ENTER)
	check(game.scene == "play" and game.state == "fly", "OK plays, and an eager second press does nothing")
	await tap(KEY_ESCAPE)
	check(game.scene == "title" and game.later.is_empty() and game.speech.now == "", "Back goes to the title, quietly")
	# ---------------- the remote
	await ready_to_fly()
	var x0: float = game.x
	await tap(KEY_RIGHT, 0.05)
	await wait(0.6)
	check(game.x > x0 + 20 and game.x < x0 + 140, "a quick tap is a nudge: %d" % (game.x - x0))
	hold([KEY_RIGHT])
	await wait(1.4)
	check(game.v > 480, "held, it gets to full speed: %d" % game.v)
	hold([])
	await wait(1.2)
	check(game.v == 0.0, "let go, it stops")
	hold([KEY_DOWN])
	await wait(1.6)
	check(game.y == game.YMAX, "down as far as it goes")
	hold([KEY_UP])
	await wait(1.8)
	check(game.y == game.YMIN, "and up")
	hold([KEY_LEFT])
	await wait(4.0)
	check(game.x == game.XMIN and game.heli.face == -1.0, "and to the left edge")
	game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(game.held.is_empty(), "keys are let go of when the game loses the screen")
	hold([])
	# ---------------- a miss
	var n = game.need[0]
	for m in game.need:
		if m.x > n.x:
			n = m
	await fly(n.x - 320 if n.x > 500 else n.x + 320)
	if game.nearest() == null:
		await tap(KEY_ENTER)
		check(game.state == "drop", "OK away from everyone lets the line down")
		await until(func(): return game.state == "fly")
		await wait(0.4)
		await snap("miss")
		check(ear.heard[-1].begins_with("Get a bit closer! The "), ear.heard[-1])
		check(game.way.visible, "with an arrow that shows the way")
		await wait(3.2)
		check(not game.way.visible, "for a while")
	# ---------------- the hints, when nobody does anything
	ear.heard.clear()
	game.last_in = game.clock
	await until(func(): return game.nags == 1, 25)
	check(game.nags == 1 and ear.heard.any(func(l): return l.begins_with("Use the arrows")), "nobody flies: " + str(ear.heard))
	await until(func(): return game.nags == 3, 60)
	await wait(18.0)
	check(game.nags == 3, "three hints and no more")
	await tap(KEY_UP)
	check(game.nags == 0, "until somebody presses something")
	# ---------------- carrying
	await fly(game.need[0].x)
	await tap(KEY_ENTER)
	await until(func(): return game.state == "carry")
	await wait(3.6)
	await tap(KEY_ENTER)
	check(ear.heard[-1] == "Fly to the shelter!" and game.state == "carry", "OK while carrying: " + ear.heard[-1])
	game.last_in = game.clock
	await until(func(): return game.nags == 1, 25)
	check(ear.heard[-1] == "Fly right, to the shelter!", "nobody flies while carrying: " + ear.heard[-1])
	# ---------------- Back from everywhere
	await tap(KEY_ESCAPE)
	check(game.scene == "title", "Back while carrying")
	for st in ["drop", "grab", "deliver", "hop", "party", "fade"]:
		await ready_to_fly()
		if st in ["party", "fade"]:
			game.saved = 4
		await fly(game.need[0].x)
		await tap(KEY_ENTER)
		if st == "drop":
			await wait(0.5)
		elif st == "grab":
			await until(func(): return game.need.size() == 0 or game.heli.cargo)
		else:
			await until(func(): return game.state == "carry")
			hold([KEY_RIGHT])
			await until(func(): return game.state == "deliver")
			hold([])
			if st == "deliver":
				await wait(0.7)
			else:
				await until(func(): return game.heli.cargo == null)
				await wait(0.3)
				if st == "party":
					await until(func(): return game.state == "party")
					await wait(1.0)
				elif st == "fade":
					await until(func(): return game.hud.fade.visible, 20)
		await tap(KEY_ESCAPE)
		await wait(0.2)
		check(game.scene == "title" and game.friends.is_empty() and game.need.is_empty() and not game.hud.fade.visible, "Back during " + st)
		await wait(1.0)
		check(game.scene == "title" and game.heli.cargo != null and game.hud.title.visible, "  and nothing follows it home")
	# ---------------- a controller
	await wait(0.5)
	await pad(JOY_BUTTON_DPAD_RIGHT)
	check(game.sel == 1, "controller: D-pad picks Music")
	await stick(-1, 0)
	await stick(0, 0)
	check(game.sel == 0, "controller: the stick picks Play")
	await pad(JOY_BUTTON_A)
	check(game.scene == "play" and game.hud.pad_key.visible, "controller: A plays, and Back shows its button")
	await until(func(): return game.need.size() > 0)
	await pad(JOY_BUTTON_DPAD_RIGHT, true, false)
	await wait(0.8)
	check(game.v > 300, "controller: D-pad flies")
	await pad(JOY_BUTTON_DPAD_RIGHT, false, true)
	await wait(1.0)
	check(game.v == 0.0, "  and stops")
	if Input.get_connected_joypads().is_empty():
		print("      (no controller here, so flying with the stick is checked by its sums only)")
	await pad(JOY_BUTTON_B)
	check(game.state == "drop", "controller: B lets the line down")
	await until(func(): return game.state in ["fly", "carry"])
	await snap("pad")
	await pad(JOY_BUTTON_X)
	check(game.scene == "title", "controller: square goes back")
	# ---------------- a mouse
	await wait(0.5)
	await click(Vector2(1290, 880))
	check(not game.music_on, "mouse: Music")
	await click(Vector2(1290, 880))
	await click(Vector2(760, 860))
	check(game.scene == "play", "mouse: Play")
	await until(func(): return game.need.size() > 0)
	n = game.need[0]
	await click(Vector2(n.x * 1.2, 500))
	check(await until(func(): return absf(game.x - n.x) < 90 and game.v == 0.0, 8), "mouse: it flies to where it's clicked: %d, %d" % [game.x, n.x])
	await click(game.cam.unproject_position(game.spot(n.x, 770)))
	check(game.state == "drop" and game.lock != null, "mouse: a click on the animal lets the line down")
	await until(func(): return game.state == "carry")
	# ---------------- a finger, dragged
	await click(Vector2(900, 400), true, false, true)
	for i in 12:
		var e := InputEventMouseMotion.new()
		e.position = Vector2(900 + i * 60, 400)
		e.global_position = e.position
		e.relative = Vector2(60, 0)
		e.device = InputEvent.DEVICE_ID_EMULATION
		Input.parse_input_event(e)
		await wait(0.05)
	await click(Vector2(1580, 400), false, true, true)
	check(await until(func(): return game.state == "deliver", 8), "finger: drag it to the shelter")
	await snap("finger")
	check(game.hud.back.scale.x > 1.5, "  with a bigger way back")
	await until(func(): return game.state == "fly")
	await click(Vector2(55, 55), true, true, true)
	check(game.scene == "title", "finger: the way back")
	await wait(0.5)
	check(game.hud.tip.text == "Tap to play", "  and the title says tap")
	# every line it said is one that can be recorded
	var all := {}
	for l in game.Lines.every():
		all[l] = 1
	check(ear.heard.all(func(l): return all.has(l)), "every line is in lines.gd")
	finish()
