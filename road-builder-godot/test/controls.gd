extends "res://test/kit.gd"
## Test only: the remote, a controller, a mouse and a finger; holding, queueing, every obstacle, dead ends, Back from everywhere, saving.

const Lines := preload("res://scripts/lines.gd")


func at() -> Vector2i:
	return game.board.at(game.pos)


## An empty map to try things on, with only what's asked for. [[square, what's on it], ...]
func ground(things := [], ups := [], gems := [], sheep := []):
	var b := Board.new(0, false, 1)
	b.g.resize(45)
	b.start = 18
	b.goal = 26
	b.side = "r"
	for t in things:
		b.g[t[0]] = t[1]
	b.ups = ups
	b.gems = gems
	b.sheep = sheep
	game.board = b
	game.new_turn(false)
	game.stage.frame()
	game.stage.see(game.stage.home, 22.0)
	await wait(0.45)


func moved(what: String, want: Vector2i):
	await until(still, 6.0)
	await wait(0.05)
	check(at() == want, "%s: at %s" % [what, at()])


func _ready():
	await open()
	await wait(0.6)
	await _menus()
	await _driving()
	await _obstacles()
	await _pointers()
	await _saving()
	finish()


func _menus():
	check(game.scene == "title", "the title")
	await tap(KEY_RIGHT)
	check(game.sel == 1 and ear.heard[-1] == "Big road", "right chooses the big road, and says so")
	await tap(KEY_RIGHT)
	check(game.sel == 0, "and round again to the little one")
	await tap(KEY_DOWN)
	await tap(KEY_RIGHT)
	check(game.kept.mode == 1 and ear.heard[-1] == "Hard. You need the power-ups!", "down and right: Hard")
	await tap(KEY_RIGHT)
	check(game.kept.mode == 1 and game.button == 2, "Music, still Hard")
	await tap(KEY_ENTER)
	check(not game.kept.music and ear.heard[-1] == "Music off", "OK turns the music off")
	await tap(KEY_ENTER)
	check(game.kept.music, "and on")
	await tap(KEY_RIGHT)
	await tap(KEY_ENTER)
	check(game.scene == "garage" and ear.heard[-1].begins_with("The garage!"), "OK on Garage")
	await tap(KEY_RIGHT)
	check(game.kept.look.paint == 0 and ear.heard[-1] == "Collect 10 gems for red paint.", "a locked gift says what it needs")
	await wait(0.5)
	await tap(KEY_ENTER)
	check(game.scene == "title", "OK leaves the garage")
	game.kept.gems = 200
	await tap(KEY_DOWN)
	for i in 3:
		await tap(KEY_RIGHT)
	await wait(0.4)
	await pad(JOY_BUTTON_A)
	check(game.scene == "garage", "a controller's button opens it too")
	for r in 4:
		var k: String = game.hud.kinds[r]
		for i in game.hud.rows[r].size() - 1:
			await tap(KEY_RIGHT)
			check(game.kept.look[k] == i + 1, "%s %d is on" % [k, i + 1])
		await tap(KEY_DOWN)
	check(game.hud.kinds[game.gr] == "voice" and ear.heard[-1] == "Voice. Voice 1", "the voice row")
	await tap(KEY_RIGHT)
	check(game.kept.voice == "two" and ear.heard[-1].begins_with("Hello, builder"), "the second voice says hello")
	key(KEY_UP, true)
	await wait(1.6)
	key(KEY_UP, false)
	check(game.gr == 0, "holding up runs along the rows")
	await wait(0.4)
	await pad(JOY_BUTTON_X)
	check(game.scene == "title", "the controller's Square is Back")
	game.kept.look = {paint = 0, hat = 0, horn = 0, road = 0}
	game.dress()
	game.kept.mode = 0


func _driving():
	await ground()
	await tap(KEY_RIGHT)
	await moved("right", Vector2i(1, 2))
	await tap(KEY_UP)
	await moved("up", Vector2i(1, 1))
	await tap(KEY_LEFT)
	await moved("left", Vector2i(0, 1))
	await tap(KEY_DOWN)
	await moved("down", Vector2i(0, 2))
	# the picture agrees: each arrow goes that way on the screen, more than any other
	for d in KEYS:
		await ground()
		await wait(0.8)
		game.pos = 22
		game.dozer.place(game.stage.spot(22))
		var a: Vector2 = game.stage.cam.unproject_position(game.dozer.at)
		await tap(KEYS[d])
		await until(still)
		await wait(0.05)
		var v: Vector2 = game.stage.cam.unproject_position(game.dozer.at) - a
		check(v.normalized().dot(Vector2(d)) > 0.93, "%s goes %s on the screen" % [d, v.round()])
	await ground()
	key(KEY_LEFT, true)
	await wait(0.4)
	key(KEY_LEFT, false)
	await moved("off the edge of the map", Vector2i(0, 2))
	await tap(KEY_RIGHT)
	await tap(KEY_UP, 0.02)
	await moved("one more press is remembered", Vector2i(1, 1))
	await ground()
	var t: float = game.clock
	key(KEY_RIGHT, true)
	await until(func(): return at().x == 6)
	print("      six squares of holding took %.2f s" % (game.clock - t))
	key(KEY_RIGHT, false)
	await until(still)
	var x := at().x
	await wait(0.6)
	check(at().x == x and x <= 7, "letting go stops it")
	await ground()
	stick(0.9, 0.1)
	await wait(0.2)
	stick(0.0, 0.0)
	await moved("the stick", Vector2i(1, 2))
	stick(0.4, 0.0)
	await wait(0.3)
	stick(0.0, 0.0)
	await moved("  a slight nudge does nothing", Vector2i(1, 2))
	await pad(JOY_BUTTON_DPAD_DOWN)
	await moved("the D-pad", Vector2i(1, 3))
	await ground([], [], [], [20])
	await tap(KEY_ENTER)
	await wait(1.4)
	check(game.board.far(game.sheep[0].i, game.pos) >= 3, "OK honks, and the sheep moves off, to %d squares away" % game.board.far(game.sheep[0].i, game.pos))
	var n: int = ear.heard.size()
	game.speech.until = 0
	game.last_in = game.clock - 15.0
	await wait(0.2)
	check(ear.heard.size() == n + 1 and ear.heard[-1].begins_with("Use the arrows"), "a hint after a quarter of a minute")
	for i in 2:
		game.speech.until = 0
		game.last_in = game.clock - 15.0
		await wait(0.2)
	check(ear.heard.size() == n + 2, "but only two of them")


func _obstacles():
	for t in [[Board.ROCK, 0, "a rock"], [Board.FENCE, 0, "a hedge"], [Board.GATE, 0, "a locked gate"], [Board.WATER, 1, "water"], [Board.PIT, 1, "a hole"], [Board.DRAGON, 1, "a dragon"], [Board.LION, 1, "a lion"]]:
		await ground([[19, t[0]]])
		await tap(KEY_RIGHT)
		await until(still)
		check(game.hats == 5 - t[1] and at() == Vector2i(0, 2) and game.g[19] == t[0], "%s: still on the first square, %d hats" % [t[2], game.hats])
		if t[1]:
			await tap(KEY_RIGHT)
			await until(still)
			check(game.hats == 3, "  and again")
			key(KEY_RIGHT, true)
			await wait(4.5)
			check(game.hats == 2, "  holding the arrow costs one hat, not all of them")
			key(KEY_RIGHT, false)
	for t in [[Board.ROCK, "hammer"], [Board.WATER, "bridge"], [Board.PIT, "dirt"], [Board.GATE, "key"]]:
		await ground([[20, t[0]]], [[19, t[1]]])
		await tap(KEY_RIGHT)
		await until(still)
		check(game.bag == [t[1]] and ear.heard[-1] == Lines.GOT[t[1]], "%s: %s" % [t[1], ear.heard[-1]])
		await tap(KEY_RIGHT)
		await until(still)
		await wait(0.1)
		check(at() == Vector2i(2, 2) and game.bag.is_empty() and game.hats == 5, "  and over it goes")
	await ground([], [[19, "hat"]], [[20, 1]])
	await tap(KEY_RIGHT)
	await until(still)
	check(game.hats == 6, "an extra hat")
	await wait(1.2)
	var had: int = game.kept.gems
	await tap(KEY_RIGHT)
	await wait(1.6)
	check(game.kept.gems == had + 1, "a gem")
	# boulders
	await ground([[19, Board.BOULDER]])
	await tap(KEY_RIGHT)
	await until(still)
	check(game.g[20] == Board.BOULDER and at() == Vector2i(1, 2), "a boulder rolls on")
	for t in [Board.WATER, Board.PIT]:
		await ground([[19, Board.BOULDER], [20, t]])
		await tap(KEY_RIGHT)
		await until(still)
		await wait(0.4)
		await tap(KEY_RIGHT)
		await until(still)
		check(at() == Vector2i(2, 2) and game.hats == 5, "a boulder fills %s" % ("water" if t == Board.WATER else "a hole"))
	await ground([[19, Board.BOULDER], [20, Board.ROCK]])
	await tap(KEY_RIGHT)
	await until(still)
	check(at() == Vector2i(0, 2) and game.g[19] == Board.BOULDER, "a boulder against a rock stays")
	await ground([], [], [], [19])
	await tap(KEY_RIGHT)
	await until(still)
	check(at() == Vector2i(0, 2) and game.hats == 5, "a sheep in the way: baa")
	await wait(1.0)
	check(game.sheep[0].i != 19, "  and it trots off")
	# a rabbit hole
	await ground()
	game.board.port_of = {19: 34, 34: 19}
	game.board.ports = [[19, 34]]
	game.new_turn(false)
	await wait(0.4)
	await tap(KEY_RIGHT)
	await until(still)
	await wait(0.1)
	check(game.pos == 34, "down one rabbit hole and up the other")
	# a dead end: shut in by water, every hat goes, and the next builder has a turn on the same map
	await ground([[19, Board.WATER], [9, Board.ROCK], [27, Board.ROCK]])
	for i in 5:
		await tap(KEY_RIGHT)
		await until(func(): return still() or game.scene == "end")
	check(game.scene == "end" and not game.won and ear.heard[-1].begins_with("Great try, builder!"), "out of hats: " + ear.heard[-1])
	await tap(KEY_ENTER)
	check(game.scene == "end", "an eager OK is ignored")
	await wait(0.8)
	await tap(KEY_ENTER)
	await wait(0.5)
	check(game.scene == "play" and game.hats == 5 and game.g[19] == Board.WATER and ear.heard[-1].begins_with("Next builder!"), "the next builder: " + ear.heard[-1])


func _pointers():
	for finger in [false, true]:
		var who := "a finger" if finger else "the mouse"
		game.home(false)
		await wait(0.5)
		await click(mid(game.hud.sizes[1]), true, true, finger)
		check(game.scene == "play" and game.sel == 1, who + ": the big road")
		await wait(0.5)
		await click(mid(game.hud.back), true, true, finger)
		check(game.scene == "title", "  the arrow in the corner")
		await wait(0.5)
		await click(mid(game.hud.modes[3]), true, true, finger)
		check(game.scene == "garage", "  the garage")
		await wait(0.5)
		await click(mid(game.hud.rows[0][1]), true, true, finger)
		check(game.kept.look.paint == 1, "  red paint")
		await click(mid(game.hud.done), true, true, finger)
		check(game.scene == "title", "  Done")
		await wait(0.5)
		await click(mid(game.hud.modes[0]), true, true, finger)
		check(game.kept.mode == 0, "  Easy")
		await wait(0.5)
		await ground()
		await wait(0.8)
		var to := func(i): return game.stage.cam.unproject_position(game.stage.spot(i))
		await click(to.call(19), true, true, finger)
		await moved("  a tap to the right of the bulldozer", Vector2i(1, 2))
		await click(to.call(24), true, false, finger)
		await wait(2.4)
		await click(to.call(24), false, true, finger)
		await moved("  held on a square", Vector2i(6, 2))
		await click(to.call(26), true, false, finger)
		await until(func(): return game.won, 4)
		await click(to.call(26), false, true, finger)
		check(game.won, "  and to the house")
		await until(func(): return game.scene == "end", 15)
		await wait(0.9)
		await click(mid(game.hud.end_ok), true, true, finger)
		check(game.scene == "play" and game.level > 1, "  New road")
		game.level = 1


func _saving():
	# Back from every place
	await tap(KEY_ESCAPE)
	check(game.scene == "title", "Back from a map")
	await ground([[19, Board.WATER]])
	await tap(KEY_RIGHT)
	await wait(0.4)
	await tap(KEY_ESCAPE)
	await wait(3.0)
	check(game.scene == "title", "Back in the middle of a fall")
	await ground()
	game.pos = 25
	game.dozer.place(game.stage.spot(25))
	await tap(KEY_RIGHT)
	await wait(2.2)
	check(game.won, "at the house")
	await tap(KEY_ESCAPE)
	await wait(4.0)
	check(game.scene == "title", "Back in the middle of the party")
	await ground()
	game.hats = 0
	game.turn_over()
	await wait(0.5)
	game.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	check(game.scene == "title", "Android's Back from \"Great try!\"")
	game.garage()
	await wait(0.2)
	game.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	check(game.scene == "title", "and from the garage")
	# what's kept
	game.kept.gems = 9
	game.kept.look = {paint = 0, hat = 0, horn = 0, road = 0}
	game.dress()
	await ground([], [], [[19, 0]])
	await tap(KEY_RIGHT)
	await wait(1.8)
	check(game.kept.gems == 10 and game.kept.look.paint == 1 and ear.heard[-1] == "10 gems! You got red paint!", "the tenth gem: " + ear.heard[-1])
	game.kept.mode = 1
	game.kept.music = false
	Save.write(game.kept)
	var was: Dictionary = game.kept.duplicate(true)
	var worst := 0                       # saving happens on a spare thread: the last thing said must be what's kept
	for i in 300:
		was.gems = i
		var from := Time.get_ticks_usec()
		Save.write(was)
		worst = maxi(worst, Time.get_ticks_usec() - from)
		if i % 40 == 0:
			await get_tree().process_frame
	Save.finish()
	check(JSON.parse_string(FileAccess.get_file_as_string(Save.path)).gems == 299, "300 saves, one after another, and the last is kept (longest wait %d us)" % worst)
	was = game.kept.duplicate(true)
	Save.write(was)
	main.queue_free()
	await wait(0.3)
	await start()
	check(JSON.stringify(game.kept) == JSON.stringify(was), "started again, it's all remembered: %s" % game.kept)
	for junk in ["", "{", "[1]", "{\"gems\":\"x\",\"look\":{\"paint\":99,\"hat\":4},\"mode\":7,\"voice\":3}"]:
		var f := FileAccess.open(Save.path, FileAccess.WRITE)
		f.store_string(junk)
		f.close()
		var d := Save.read()
		check(d.gems == 0 and d.look.hat == 0 and d.look.paint == 0 and d.mode in [0, 1], "a damaged file is no trouble: " + junk)
