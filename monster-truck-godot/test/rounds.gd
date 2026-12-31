extends "res://test/kit.gd"
## Test only: every word, layout and order; every letter, right and wrong; Back from every screen; hints; the controller.
## godot --path . --fixed-fps 60 res://test/rounds.tscn -- out=<folder> level=low    (runs as fast as it can; words=is,frog for only those rounds, words=none for all but the rounds)


func _ready():
	plain = true
	await open()
	await wait(0.5)
	if opt.get("words") != "none":
		await every_round()
	if opt.get("words", "none") != "none":
		await finish()
		return
	await flips()
	await hints()
	await backs()
	await controller()
	await finish()


func every_round():
	var n := 0
	var all := 0
	var words: Array = game.Save.Pictures.WORDS
	# every word in every layout; and between the words of each length, every order too
	for name_ in (Array(opt.words.split(",")) if opt.has("words") else words):
		var size: int = name_.length()
		var same := words.filter(func(w): return w.length() == size)
		var orders := 24 if size == 4 else 6
		for l in 3:
			for o in orders:
				if o % mini(same.size(), 6) != (same.find(name_) + l) % mini(same.size(), 6):
					continue
				all += 1
				game.save.words = [name_, "cat", "dog"]
				game.save.n = 0
				game.start_word(l, o)
				await wait(1.6)
				var fine := true
				for i in size:
					for j in range(size - 1, i, -1):      # every later letter first: it must stay
						var other: Dictionary = game.letters[j]
						var before: int = ear.heard.size()
						await visit(other)
						if game.got != i or other.gone or not game.speech.SOUNDS[other.ch] in ear.heard.slice(before):
							fine = false
							check(false, "%s, layout %d, order %d: %s (%s) before its turn: got %d, gone %s, heard %s" % [name_, l, o, other.ch, other.mode, game.got, other.gone, ear.heard.slice(before)])
					var was: String = game.letters[i].mode
					await visit(game.letters[i])
					if game.got != i + 1:
						fine = false
						check(false, "%s, layout %d, order %d: %s (%s) isn't taken: got %d" % [name_, l, o, game.letters[i].ch, was, game.got])
				if not await until(func(): return game.scene == "ready", 6.0):
					fine = false
					check(false, "%s, layout %d, order %d: no big jump" % [name_, l, o])
				n += int(fine)
	check(n == all, "%d of %d rounds spelled" % [n, all])


## Is any of the truck hidden behind a letter while it flips past one?
func flips():
	game.save.words = ["dog", "cat", "pig"]
	game.start_word(0, 1)       # g floats over the right-hand... first ramp
	await wait(2.0)
	for l in game.letters:
		if l.mode != "air":
			continue
		for dir in [KEY_UP, KEY_RIGHT]:
			put(l.x - (300.0 if dir == KEY_RIGHT else 0.0), l.y + (270.0 if dir == KEY_UP else 0.0))
			await wait(0.4)
			hold([dir])
			await until(func(): return game.air and game.sz > 70, 2.0)
			await tap(KEY_T, 0.03)
			var least := 99.0
			for i in 30:
				await get_tree().process_frame
				if i % 7 == 3 and dir == KEY_UP:
					await snap("r_flip%d" % (i / 7))
				var eye: Vector3 = -game.cam.basis.z
				if game.flip:
					least = minf(least, (l.node.global_position - (game.truck.position + Vector3(0, 1.8, 0))).dot(eye))
			check(least > 1.4, "in a flip the letter is %.1f m further away than the truck" % least)
			hold([])
			await wait(1.4)


func hints():
	game.start_word(2, 0)
	await wait(4.0)
	var n: int = ear.heard.size()
	game.last_in = game.clock - 20.0
	game.nag_at = game.last_in
	await wait(0.4)
	check(ear.heard.slice(n) == ["dog."], "first hint: %s" % [ear.heard.slice(n)])
	n = ear.heard.size()
	game.nag_at -= 20.0
	await wait(1.0 if false else 4.6)
	check(ear.heard.slice(n) == ["duh", "aw", "guh", "dog."], "second hint: %s" % [ear.heard.slice(n)])
	n = ear.heard.size()
	game.nag_at -= 20.0
	await wait(0.8)
	await snap("r_hint_air")
	check(ear.heard.slice(n) == ["Drive up the ramp, and jump!"] and game.arrow.visible, "third, for a floating letter: %s, with an arrow" % [ear.heard.slice(n)])
	await visit(game.letters[0])
	await wait(1.2)
	game.last_in -= 20.0
	game.nag = 2
	game.nag_at = game.clock - 20.0
	n = ear.heard.size()
	await wait(3.0)
	check(ear.heard.slice(n) == ["Listen.", "aw", "Can you find it?"], "and otherwise: %s" % [ear.heard.slice(n)])


func backs():
	for s in ["play", "cut", "ready", "jump", "party", "trophy", "done", "garage"]:
		game.home()
		game.save.words = ["cat", "dog", "sun"]
		game.save.n = 2 if s in ["trophy", "done"] else 0
		await wait(0.5)
		match s:
			"garage": game.choose(1); game.pressed()
			"trophy", "done":
				game.save.n = 3
				game.trophy()
				if s == "done":
					await until(func(): return game.scene == "done")
			_:
				game.start_word()
				await wait(0.6)
				if s == "cut":
					game.curtain(game.start_word)
				elif s != "play":
					game.finale()
					if s != "ready":
						await wait(0.8)
						game.launch()
						if s == "party":
							await until(func(): return game.scene == "party")
		await wait(0.2)
		var was: String = game.scene
		if s in ["cut", "party", "garage"]:
			game.notification(NOTIFICATION_WM_GO_BACK_REQUEST)     # as the TV's remote does
		else:
			await tap(KEY_ESCAPE)
		await wait(1.2)
		check(was == s and game.scene == "title" and game.hud.title.visible and game.hud.fade.modulate.a < 0.01 and not game.hud.cards.visible and not game.hud.shelf.visible, "Back from %s: %s" % [was, game.scene])


func controller():
	await wait(0.4)
	await pad(JOY_BUTTON_DPAD_RIGHT)
	check(game.sel == 1, "controller: the D-pad moves between buttons")
	await pad(JOY_BUTTON_DPAD_LEFT)
	await wait(0.4)
	await pad(JOY_BUTTON_A)
	check(game.scene == "play" and game.hud.pads.visible, "cross plays, and the trick pictures show")
	await wait(1.8)
	await pad(JOY_BUTTON_B)
	check(not game.spin.is_empty(), "circle spins")
	await wait(1.4)
	await pad(JOY_BUTTON_Y)
	check(not game.wheelie.is_empty(), "triangle wheelies")
	await wait(1.6)
	for d in [1.0, 0.0]:
		var e := InputEventJoypadMotion.new()
		e.axis = JOY_AXIS_TRIGGER_RIGHT
		e.axis_value = d
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame
	check(not game.flip.is_empty(), "R2 flips")
	await wait(1.4)
	await tap(KEY_LEFT)
	check(not game.hud.pads.visible, "the pictures go when the remote is used")
	await pad(JOY_BUTTON_X)
	check(game.scene == "title", "square goes back")
	await wait(0.5)
	await pad(JOY_BUTTON_RIGHT_SHOULDER)
	check(game.scene == "title", "R1 isn't OK")
	await pad(JOY_BUTTON_B)
	check(game.scene == "play", "but circle is")
