extends "res://test/kit.gd"
## Test only: the controller, a mouse, a finger, and Back from everywhere.   -- out=<folder>

const CROSS := JOY_BUTTON_A
const SQUARE := JOY_BUTTON_X

func middle(q: Vector2i) -> Vector2:
	return Vector2(Levels.OX + (q.x + 0.5) * 83, Levels.OY + (q.y + 0.5) * 83)


func at_scene(s: String, secs := 4.0) -> bool:
	return await until(func(): return game.scene == s and not game.busy and game.clock - game.scene_at > 0.5, secs)


func free_line() -> Array:                 # a square with open sea on every side and nothing near
	for x in range(2, 16):
		for y in range(2, 7):
			var q := Vector2i(x, y)
			var ok := true
			for i in range(-2, 3):
				for j in range(-1, 2):
					var p := q + Vector2i(i, j)
					ok = ok and (j != 0 or game.voyage.free_at(p) and game.voyage.near_to(p).is_empty()) and not game.voyage.beast_at(p) and not game.voyage.in_lane(p)
			if ok:
				return [q]
	return []


func _ready():
	await open({coins = 60})
	await wait(0.5)
	# ---- a controller
	await push(0, 0.9)
	await wait(0.05)
	await push(0, 0)
	check(game.title_sel == 1, "the stick picks My ship")
	await pad(JOY_BUTTON_DPAD_RIGHT)
	check(game.title_sel == 2, "the arrows on the pad pick the cog")
	await pad(CROSS)
	check(await at_scene("parent"), "and X opens the grown-ups' screen")
	await pad(SQUARE)
	check(await at_scene("title"), "square goes back")
	await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(CROSS)
	check(await at_scene("ship"), "My ship")
	await push(0.9, 0)
	await wait(1.0)
	await push(0, 0)
	check(game.hud.shop.at[0] >= 3, "holding the stick goes on along the row: %d" % game.hud.shop.at[0])
	await pad(SQUARE)
	await at_scene("title")
	await pad(CROSS)
	check(await at_scene("chart"), "the chart")
	var k: int = game.hud.chart.sel
	await pad(JOY_BUTTON_DPAD_DOWN)
	check(game.hud.chart.sel != k, "the pad picks another island")
	await pad(SQUARE)
	await at_scene("title")
	await play(0)
	await ready_()
	put(free_line()[0])
	var q: Vector2i = game.sail.square(game.ms())
	await push(0.9, 0.2)
	await wait(0.1)
	await push(0, 0)
	await still()
	check(game.sail.square(game.ms()) == q + Vector2i(1, 0), "a nudge of the stick is one square")
	await pad(JOY_BUTTON_DPAD_LEFT)
	await still()
	check(game.sail.square(game.ms()) == q, "and so is a press of the pad")
	await push(-0.9, 0)
	await wait(0.9)
	await push(0, 0)
	await still()
	check(game.sail.square(game.ms()).x <= q.x - 2, "holding it sails on")
	await pad(JOY_BUTTON_START)
	check(game.reading, "Start picks a word")
	await push(0.9, 0)
	await push(0, 0)
	check(game.word == 1, "the stick picks the next")
	await pad(SQUARE)
	check(not game.reading and game.scene == "play", "square stops reading")
	await pad(SQUARE)
	check(await at_scene("chart"), "and again goes to the chart")
	await pad(SQUARE)
	await at_scene("title")
	# ---- Back, as Android's own Back tells it, from everywhere
	for way_ in [["chart", func(): game.open_chart()], ["ship", func(): game.open_ship()], ["parent", func(): game.open_parents()]]:
		way_[1].call()
		await at_scene(way_[0])
		game.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
		check(await at_scene("title"), "Back from %s" % way_[0])
	# in the middle of things: the parrot flying, the chart sailing, treasure flying
	await play(0)
	await wait(2.4)
	await tap(KEY_ESCAPE)
	check(await at_scene("chart") and not game.hud.parrot.visible and game.later_.size() < 4, "Back while the parrot flies")
	await play(0)
	await ready_()
	await sail_to(game.V.clues[0].to)
	await wait(0.6)
	await tap(KEY_ESCAPE)
	check(await at_scene("chart") and get_tree().get_nodes_in_group("found").is_empty(), "Back while treasure is found")
	game.open_chart(0)
	await wait(1.2)
	await tap(KEY_ESCAPE)
	check(await at_scene("title"), "Back while the flag goes up")
	await wait(4)
	check(game.scene == "title", "and nothing pulls the player back")
	# ---- a mouse, and then a finger
	for touch in [false, true]:
		var who := "a finger" if touch else "the mouse"
		game.to_title()
		await wait(0.6)
		var b: Rect2 = game.hud.buttons[0].get_global_rect()
		await click(b.get_center() / 1.2, touch)
		check(await at_scene("chart"), "%s presses Play" % who)
		check(game.hud.back.visible, "    there's a button to go back")
		var c = game.hud.chart
		var o: Dictionary = c.map.isl[2]
		await click(Vector2(o.x, o.y), touch)
		check(await at_scene("play") and game.cur == 2, "    taps an island, and sails")
		await ready_()
		put(free_line()[0])
		q = game.sail.square(game.ms())
		await click(middle(q + Vector2i(2, 0)), touch)
		await still()
		check(game.sail.square(game.ms()) == q + Vector2i(2, 0), "    a tap on the sea sails there: %s" % (game.sail.square(game.ms()) - q))
		await press(middle(q + Vector2i(-1, 0)), true, touch)
		await wait(1.6)
		await press(middle(q + Vector2i(-1, 0)), false, touch)
		await still()
		check(game.sail.square(game.ms()) == q + Vector2i(-1, 0), "    and so does a longer press: %s" % (game.sail.square(game.ms()) - q))
		var w: Dictionary = game.hud.clue.words[1]
		var spot: Vector2 = game.hud.clue.top_of(1) + Vector2(0, 40)
		await click(spot, touch)
		check(game.reading and game.word == 1 and game.word_busy, "    a tap on a word sounds it out (%s) %s" % [w.word, [game.reading, game.word, game.word_busy, game.scene]])
		await until(func(): return not game.word_busy)
		await click(middle(q + Vector2i(1, 0)), touch)
		await still()
		check(not game.reading and game.sail.square(game.ms()) == q + Vector2i(1, 0), "    a tap on the sea stops reading, and sails: %s" % (game.sail.square(game.ms()) - q))
		if touch:
			await snap("touch")
		await click(game.hud.back.get_rect().get_center() / 1.2, touch)
		check(await at_scene("chart"), "    the back button goes to the chart")
		await click(game.hud.back.get_rect().get_center() / 1.2, touch)
		check(await at_scene("title"), "    and to the title")
		await click(game.hud.buttons[1].get_global_rect().get_center() / 1.2, touch)
		check(await at_scene("ship"), "    My ship")
		var id := 3 if touch else 2
		var t: Rect2 = game.hud.shop.tiles[0][id].panel.get_rect()
		var coins: int = game.save.coins
		await click(t.get_center() / 1.2, touch)
		check(game.save.coins == coins and game.hud.shop.at[0] == id, "    one tap tries a sail on")
		await wait(0.3)
		await click(t.get_center() / 1.2, touch)
		check(game.save.coins < coins and game.save.look.sail == game.hud.shop.tiles[0][id].id, "    another buys it")
		await click(game.hud.back.get_rect().get_center() / 1.2, touch)
		await at_scene("title")
		await click(game.hud.buttons[2].get_global_rect().get_center() / 1.2, touch)
		check(await at_scene("parent"), "    the grown-ups' screen")
		var y: float = game.hud.parents.inner.position.y
		await press(Vector2(1000, 700), true, touch)
		for i in 10:
			var e: InputEvent = InputEventScreenDrag.new() if touch else InputEventMouseMotion.new()
			e.position = get_viewport().get_final_transform() * (Vector2(1000, 700 - i * 30) * 1.2)
			if not touch:
				e.button_mask = MOUSE_BUTTON_MASK_LEFT
			Input.parse_input_event(e)
			await get_tree().process_frame
		await press(Vector2(1000, 430), false, touch)
		check(game.hud.parents.inner.position.y < y and game.scene == "parent", "    dragging moves the list, and starts nothing")
		await click(game.hud.back.get_rect().get_center() / 1.2 if game.hud.back.visible else Vector2(100, 700), touch)
		await at_scene("title")
	await tap(KEY_UP)
	check(not game.hud.back.visible, "the button goes when the remote is used")
	finish()
