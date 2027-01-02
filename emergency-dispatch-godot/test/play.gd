extends "res://test/kit.gd"
## Test only: the whole game with real keys. In three parts that can run side by side.   -- part=call|siren|odd out=<folder>

func _ready():
	await open()
	match opt.get("part", "call"):
		"call": await _call()
		"siren": await _siren()
		"odd": await _odd()
	finish()


## The frame round the vehicle that's picked out, and the vehicle itself, keep 5% from the edges
func _inside():
	var st: Node = game.stage
	var d: Dictionary = st.Plan.KINDS[st.WHO[st.picked]]
	var size: Vector2 = game.screen.size
	var box := Rect2(size / 2, Vector2.ZERO)
	var f: MeshInstance3D = st.frames[st.picked]
	for i in 8:
		box = box.expand(st.cam.unproject_position(f.to_global(f.mesh.get_aabb().get_endpoint(i))))
		box = box.expand(st.cam.unproject_position(st.vehicles[st.WHO[st.picked]].to_global(Vector3(d.nose if i & 1 else d.tail, 3.2 if i & 2 else 0.0, d.wide * (1 if i & 4 else -1)))))
	check(Rect2(Vector2.ZERO, size).grow_individual(-size.x * 0.05, -size.y * 0.05, -size.x * 0.05, -size.y * 0.05).encloses(box), "the %s and its frame keep clear of the edges: %d%% to %d%%" % [st.WHO[st.picked], box.position.x / size.x * 100, box.end.x / size.x * 100])


## Two whole games: every call, every wrong vehicle, and the turns
func _call():
	check(game.scr == "title" and game.music.playing == "town", "it starts on the title, with music")
	await wait(0.5)
	var order := []
	var turns := []
	var wrong_ones := {}
	for g in 2:
		await tap(KEY_ENTER)
		check(game.scr == "turn", "---- game %d: OK starts, with whose turn it is" % (g + 1))
		check(game.deck.size() == 5 and game.Calls.CALLS.all(func(c): return game.deck.has(c)), "all five calls are in it")
		check(range(1, 5).all(func(i): return game.deck[i].vehicle != game.deck[i - 1].vehicle), "and never the same vehicle twice running")
		for n in 5:
			if not await scene("turn", 15):
				check(false, "the next turn comes by itself: it's still on " + game.scr)
				return
			turns.append(game.stage.child)
			check(ear.said(game.stage.child.capitalize() + "'s turn", ear.heard.size() - 1) and game.stage.mascots[game.stage.child].visible, "the %s's turn, said and shown" % game.stage.child)
			if g == 1:
				await wait(0.5)
				await tap(KEY_ENTER)
			check(await scene("ring", 9), "the phone rings")
			check(game.show_.child.visible, "with a small picture of the one whose turn it is")
			if g == 1:
				await wait(0.5)
				await tap(KEY_ENTER)
			check(await scene("call", 9), "it's answered")
			var c: Dictionary = the_call()
			order.append(c.place)
			check(c == game.deck[n] and ear.said(c.say.get_slice("! ", 0).trim_suffix("!"), ear.heard.size() - 1) and game.stage.places[c.place].visible, "%s: shown and said" % c.place)
			check(await scene("choose", 9), "then come the vehicles")
			await wait(0.5)
			if g == 0 and n == 0:
				await _arrows()
			if g == 0:
				for wrong in 3:
					if game.Calls.VEHICLES[wrong] == c.vehicle:
						continue
					await choose(wrong)
					await wait(0.3)
					var from: int = ear.heard.size()
					await tap(KEY_ENTER)
					check(game.scr == "choose" and game.stage.fool == wrong and ear.said("banana", from), "the %s, which can't help, falls over a banana" % game.Calls.VEHICLES[wrong])
					wrong_ones[game.Calls.VEHICLES[wrong]] = 1
					await tap(KEY_RIGHT)
					check(game.stage.picked == wrong, "nothing else happens meanwhile")
					await wait(1.9)
					check(game.scr == "choose" and not game.siren.on, "and it's time to try again")
			await choose()
			await tap(KEY_ENTER)
			check(await scene("drive") and game.stage.kind == c.vehicle, "the %s sets off" % c.vehicle)
			await waiting()
			key(KEY_ENTER, true)
			await wait(0.3)
			check(game.siren.on and game.siren.players[0].stream == game.sound.sfx["siren_" + game.Plan.KINDS[c.vehicle].siren], "and sounds its own siren")
			await wait(0.5)
			key(KEY_ENTER, false)
			var waits: int = 1 + await clear_the_way()
			check(waits == 3, "it waited behind the traffic %d times" % waits)
			check(game.scr == "rescue" and not game.siren.on, "and got there")
			check(await scene("end", 15), "%s: done" % c.rescue)
			check(game.drive.fires.all(func(f): return f.size == 0.0) and ear.said("Hooray", ear.heard.size() - 1), "with a cheer")
			if g == 1:
				await wait(0.5)
				await tap(KEY_ENTER)
				check(game.scr == "end", "an early OK doesn't skip the cheer")
				await wait(1.5)
				await tap(KEY_ENTER)
		check(await scene("party", 15) and game.music.playing == "party", "after five calls, the celebration, with its own music")
		await wait(1.0)
		await tap(KEY_ENTER)
		check(game.scr == "party" and not game.show_.round_.visible, "which an early OK doesn't skip")
		await wait(3.0)
		check(game.show_.round_.visible, "and then the button to play again")
	check(wrong_ones.size() == 3, "every vehicle was wrong once: %s" % [wrong_ones.keys()])
	check(range(1, 10).all(func(i): return turns[i] != turns[i - 1]) and turns[5] == "frog", "they took turns, and the other one began the second game: %s" % [turns])
	check(order.slice(0, 5) != order.slice(5), "in another order: %s" % [order])
	await tap(KEY_ENTER)
	check(game.scr == "turn" and game.stage.child == "duck", "and the third game is the duck's again")
	await tap(KEY_ESCAPE)
	check(game.scr == "title", "Back goes to the title")
	await wait(0.5)
	await tap(KEY_ENTER)
	check(game.stage.child == "duck", "a call that's left halfway is still the same child's turn")


func _arrows():
	check(game.stage.picked == 1, "the one in the middle is picked out")
	for w in [[KEY_RIGHT, 2, "yelp"], [KEY_RIGHT, 0, "wail"], [KEY_LEFT, 2, "yelp"], [KEY_LEFT, 1, "hilo"]]:
		await tap(w[0])
		check(game.stage.picked == w[1] and game.siren.on and game.siren.players[0].stream == game.sound.sfx["siren_" + w[2]], "an arrow moves to %s, with its own siren, %s" % [game.Calls.VEHICLES[w[1]], w[2]])
		await wait(0.7)
		_inside()
	await wait(0.8)
	check(not game.siren.on, "which is a short one")


func _siren():
	await to_choose()
	await choose()
	print("---- OK held from the choice right through")
	key(KEY_ENTER, true)
	await scene("drive")
	await wait(1.0)
	for i in 20:
		key(KEY_ENTER, true, true)        # repeats, as from a keyboard
		await wait(0.05)
	check(not game.siren.on and gone() == 0, "the OK that picked the vehicle doesn't sound the siren")
	check(await waiting(), "and the vehicle waits behind the traffic")
	var at: float = game.drive.at
	check(game.drive.next_lot().rear - at >= game.drive.GAP - 1.0, "%d units behind it" % (game.drive.next_lot().rear - at))
	check(not game.show_.hint.visible, "no reminder yet")
	await wait(3.2)
	check(game.show_.hint.visible, "after 3 s a picture of the OK button shows")
	await wait(5.0)
	check(game.drive.at == at and gone() == 0, "without a siren nothing moves, for as long as it takes")
	key(KEY_ENTER, false)
	await wait(0.2)

	print("---- a long hold")
	var t0: float = game.clock
	key(KEY_ENTER, true)
	await get_tree().process_frame
	await get_tree().process_frame
	check(game.siren.on and not game.show_.hint.visible, "let go and pressed again, it sounds at once, and the reminder goes")
	var l: Dictionary = game.drive.lots[0]
	check(l.gone and l.cars[0].t > 0.0, "and the nearest car is already moving")
	await until(func(): return not game.siren.on, 5)
	var long: float = game.clock - t0
	check(long > 2.8 and long <= 3.02, "held on, it stops after %.2f s" % long)
	await wait(1.5)
	check(not game.siren.on and not game.siren.players[0].playing, "and stays quiet, though OK is still down")
	key(KEY_ENTER, false)
	await waiting()
	await wait(0.2)

	print("---- quick taps")
	var n := gone()
	t0 = game.clock
	await tap(KEY_ENTER, 0.06)
	check(game.siren.on and gone() == n + 1, "a tap clears the next lot")
	await until(func(): return not game.siren.on, 5)
	check(absf(game.clock - t0 - 0.6) < 0.06, "and sounds for %.2f s" % (game.clock - t0))
	check(game.drive.lots.slice(0, n + 1).all(func(x): return x.cars.all(func(c): return c.t > 0.0)), "every car that began to move goes on moving after the siren")
	check(await scene("rescue", 20), "all clear, and there")
	await tap(KEY_ENTER)
	check(not game.siren.on and game.scr == "rescue", "OK does nothing during the rescue")
	await scene("end")
	await wait(0.2)

	print("---- a remote that says OK was let go the moment it was pressed")
	await wait(0.4)
	await tap(KEY_ESCAPE)
	await to_drive()
	await waiting()
	n = gone()
	t0 = game.clock
	key(KEY_ENTER, true)
	key(KEY_ENTER, false)
	await wait(0.1)
	check(game.siren.on and gone() == n + 1, "a remote that lets go at once still clears a lot")
	await until(func(): return not game.siren.on, 5)
	check(absf(game.clock - t0 - 1.5) < 0.06, "and sounds longer, %.2f s, as nobody can tell how long it's really held" % (game.clock - t0))

	print("---- siren pressed before any car is near, and a remote that taps by itself while held")
	await wait(0.4)
	await tap(KEY_ESCAPE)
	await to_drive()
	await tap(KEY_ENTER)
	check(gone() == 1, "a tap at the very start clears the first lot, which is in sight")
	await wait(0.7)
	await tap(KEY_ENTER)
	check(gone() == 1 and game.drive.owed, "a second one, with no car in sight, is owed")
	await until(func(): return gone() == 2, 5)
	check(game.drive.lots[1].rear - game.drive.at > 700, "and clears the next lot as soon as it can be seen")
	t0 = game.clock
	var most := 0.0
	var run := 0.0
	while game.clock - t0 < 5.0:
		key(KEY_ENTER, true)
		key(KEY_ENTER, false)
		for i in 6:
			await get_tree().process_frame
			most = maxf(most, game.siren.t)
	check(most > 2.5 and most <= 3.02, "a stream of taps makes bursts of %.2f s at most" % most)
	check(await scene("rescue", 20), "and gets there")


func _odd():
	print("---- Back from everywhere")
	var places := 0                          # a rescue of every kind
	for s in ["turn", "ring", "call", "choose", "silly", "drive", "siren", "clear", "rescue", "rescue", "rescue", "rescue", "rescue", "end", "party"]:
		await until(func(): return game.scr == "title")
		await wait(0.5)
		for w in ["turn", "ring", "call", "choose"]:
			await tap(KEY_ENTER)
			if w == "turn":
				game.deck = game.Calls.CALLS.duplicate()
				game.nth = 4 if s == "party" else places % 5
				places += int(s == "rescue")
			if w == s:
				break
			await wait(0.5)
		if s == "silly":
			await choose((game.Calls.VEHICLES.find(the_call().vehicle) + 1) % 3)
			await tap(KEY_ENTER)
		if s in ["drive", "siren", "clear", "rescue", "end", "party"]:
			await choose()
			await tap(KEY_ENTER)
			await scene("drive")
			await wait(0.5)
			if s == "siren":
				key(KEY_ENTER, true)
				await wait(0.4)
			if s == "clear":                 # nothing left in the way: on its own, it would get there
				while not game.drive.next_lot().is_empty():
					await tap(KEY_ENTER)
					await wait(0.3)
			if s in ["rescue", "end", "party"]:
				while game.scr == "drive":
					await tap(KEY_ENTER)
					await wait(0.5)
				await wait(1.5)
			if s in ["end", "party"]:
				await scene(s, 40)
				await wait(0.3)
		var was: String = game.scr
		check(was == {silly = "choose", siren = "drive", clear = "drive"}.get(s, s), "on %s%s" % [s, ", " + the_call().rescue if s == "rescue" else ""])
		if s == "drive":
			game.notification(NOTIFICATION_WM_GO_BACK_REQUEST)      # as Android sends it
			await wait(0.1)
		else:
			await tap(KEY_ESCAPE)
		check(game.scr == "title" and not game.siren.on and game.music.playing == "town", "Back goes to the title, and the siren's quiet")
		key(KEY_ENTER, false)
		await wait(9.0 if s in ["clear", "rescue"] else 2.5)      # longer than what was going on would have taken
		check(game.scr == "title", "and nothing left over moves it on")
	check(not game.back(), "on the title, Back leaves the game")

	print("---- a controller")
	await pad(JOY_BUTTON_A)
	check(game.scr == "turn", "cross is OK")
	await pad(JOY_BUTTON_X)
	check(game.scr == "title", "square is Back")
	await wait(0.5)
	for i in 4:
		await pad(JOY_BUTTON_START)
		await wait(0.5)
	check(game.scr == "choose", "Start is OK")
	await push(1, 0)
	await push(0.9, 0.1)
	check(game.stage.picked == 2, "the stick moves one on, once")
	await push(0, 0)
	await pad(JOY_BUTTON_DPAD_LEFT)
	await pad(JOY_BUTTON_DPAD_LEFT)
	check(game.stage.picked == 0, "and so does the D-pad")
	await choose()
	await pad(JOY_BUTTON_A)
	await scene("drive")
	await pad(JOY_BUTTON_A, 1.0)
	check(gone() >= 1, "cross sounds the siren")
	game.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not game.siren.on and not game.ok_down, "losing the screen lets go of everything")
	await tap(KEY_ESCAPE)

	print("---- mashing")
	seed(5)
	var seen := {}
	var t0: float = game.clock
	var keys := [KEY_ENTER, KEY_ENTER, KEY_ENTER, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]
	while game.clock - t0 < 420.0:
		var k: int = keys.pick_random()
		key(k, true)
		await wait(randf_range(0.0, 0.12))
		if randf() < 0.3:
			key(keys.pick_random(), true)
		key(k, false)
		if randf() < 0.05:
			for j in keys:
				key(j, false)
		await wait(randf_range(0.0, 0.15))
		seen[game.scr] = seen.get(game.scr, 0) + 1
	check(seen.has("party") and game.turn >= 5, "seven minutes of mashing does %d calls, and gets to the celebration: %s" % [game.turn, seen])
