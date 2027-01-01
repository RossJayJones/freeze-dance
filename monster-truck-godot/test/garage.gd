extends "res://test/kit.gd"
## Test only: the garage, with the keys, a mouse and a finger, and what's kept from one run to the next. -- out=<folder>


func _ready():
	plain = true
	# a damaged save must never stop the game
	Save.path = "user://test-%s.json" % name.to_lower()
	for junk in ['{"show', '[]', '{"show":{"words":["mud","xyz","cat"],"n":1,"left":[]},"garage":{"coins":-5,"own":{"paint":["gold"]},"look":{"paint":"blue","pattern":7}}}', '{"show":5,"garage":{"coins":1e300,"own":3,"look":[]}}']:
		var f := FileAccess.open(Save.path, FileAccess.WRITE)
		f.store_string(junk)
		f.close()
		var s = Save.new()
		check(s.words.size() == 3 and s.words[0] == "mud" and s.coins in [0, 99999] and s.look == {pattern = "plain", paint = "red", rims = "yellow", top = "none", trail = "none"}, "a damaged save is put right: %s" % junk.left(30))
	await open({show = {words = ["cat", "dog", "sun"], n = 1.0, left = ["pig"]}, garage = {coins = 22.0, own = {}, look = {}}})
	await wait(0.5)
	await tap(KEY_RIGHT)
	await tap(KEY_ENTER)
	await wait(0.5)
	check(game.scene == "garage" and ear.heard[-1] == "The garage! Pick something for your truck!", "opens, and says: " + ear.heard[-1])
	check(game.truck.pattern == "plain", "wearing the plain red one")
	await tap(KEY_RIGHT)
	await wait(0.4)
	check(ear.heard[-1] == "Flames!" and game.truck.pattern == "flames" and game.save.look.pattern == "plain", "flames are tried on, not bought")
	await tap(KEY_ENTER)
	await wait(0.3)
	check(ear.heard[-1] == "You got flames!" and game.save.coins == 7 and game.save.look.pattern == "flames", "OK buys them: 7 coins left")
	await snap("g_bought")
	await wait(0.5)
	await tap(KEY_ENTER)
	check(ear.heard[-1] == "Flames! Looking good!" and game.save.coins == 7, "OK again: " + ear.heard[-1])
	await tap(KEY_RIGHT)
	await wait(0.4)
	await tap(KEY_ENTER)
	await wait(0.2)
	check(ear.heard[-1] == "Spell more words to get this one!" and game.hud.shelf.note.text == "8 more coins" and game.save.coins == 7, "too dear: " + game.hud.shelf.note.text)
	await wait(0.4)
	await snap("g_too_dear")
	await tap(KEY_DOWN)
	check(game.row == 1 and game.col == 0 and game.truck.pattern == "flames", "down a row goes to what's worn, and the untaken lightning comes off")
	for i in 9:
		await tap(KEY_RIGHT)
	check(game.col == 7, "stops at the end of the row")
	await wait(0.5)
	check(ear.heard[-1] == "Gold!", "going past quickly says only the last: " + ear.heard[-1])
	await tap(KEY_LEFT)
	await tap(KEY_LEFT)
	await tap(KEY_ENTER)
	check(game.save.look.paint == "black" and game.save.coins == 2, "black is bought, 2 coins left")
	await tap(KEY_DOWN)
	await tap(KEY_RIGHT)
	await tap(KEY_ENTER)
	check(game.hud.shelf.note.text == "3 more coins" and game.save.look.rims == "yellow", "silver wheels: " + game.hud.shelf.note.text)
	await wait(0.8)
	await snap("g_rims")
	await tap(KEY_ESCAPE)
	check(game.scene == "title" and game.truck.paint.get_shader_parameter("tint")[5].is_equal_approx(Vector3(0xef, 0xa8, 0x27) / 255.0), "Back to the title, without the wheels that weren't bought")
	await wait(0.5)
	await snap("g_title_black")
	await close()
	await start()
	check(game.save.coins == 2 and game.save.look == {pattern = "flames", paint = "black", rims = "yellow", top = "none", trail = "none"} and game.truck.pattern == "flames", "opened again: still black with flames, 2 coins")
	check(game.word == "dog" and game.save.n == 1, "and still on the second word, dog")
	# with a mouse
	await wait(0.4)
	var b: Control = game.hud.menus.title[1]
	await click(b.get_global_rect().get_center())
	check(game.scene == "garage" and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "a click on Garage opens it")
	await wait(0.3)
	var red: Control = game.hud.shelf.items[1][0][0]
	await click(red.get_global_rect().get_center())
	check(game.row == 1 and game.col == 0 and game.save.look.paint == "black", "one click tries red on")
	await click(red.get_global_rect().get_center())
	check(game.save.look.paint == "red" and ear.heard[-1] == "Red on!", "another puts it on: " + ear.heard[-1])
	await click(game.hud.back_btn.get_global_rect().get_center())
	check(game.scene == "title", "the arrow goes back")
	await wait(0.4)
	await click(game.hud.menus.title[0].get_global_rect().get_center())
	check(game.scene == "play", "a click on Play plays")
	game.start_word(0, 0)          # d on the ground at the right, o on ramp 1, g on a wreck
	await wait(1.8)
	var there: Vector2 = game.cam.unproject_position(Vector3((2390 - 1454.5) * 0.02, 0, (1340 - 977) / 0.78 * 0.02))
	await click(there, true, false)
	check(await until(func(): return game.got == 1, 6.0), "the truck drives to the mouse, and takes d")
	await click(there, false, true)
	await wait(1.4)
	var n: int = ear.heard.size()
	await click(game.cam.unproject_position(game.truck.position + Vector3(0, 1.5, 0)))
	await wait(0.8)
	check(ear.heard.slice(n) == ["dog."], "a click on the truck is the horn: %s" % [ear.heard.slice(n)])
	game.finale()
	await wait(0.9)
	var e := InputEventMouseButton.new()   # as Godot passes on a finger
	e.device = InputEvent.DEVICE_ID_EMULATION
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = Vector2(900, 700)
	e.pressed = true
	game._pointer(e)
	check(game.scene == "jump", "a tap jumps")
	await until(func(): return game.scene == "party")
	await wait(1.5)
	game._pointer(e)
	check(await until(func(): return game.scene == "play"), "and another goes on")
	game.finale()
	await wait(0.8)
	check(ear.heard[-1] == "The big jump! Tap to go!", "after a finger it says: " + ear.heard[-1])
	await snap("g_tap")
	await close()
	await old_save()
	await every_new_thing()
	await finish()


## What's in the garage, as [row, column, item]
func things() -> Array:
	var out := []
	for r in game.Looks.SHOP.size():
		for c in game.Looks.SHOP[r][1].size():
			out.append([r, c, game.Looks.SHOP[r][1][c]])
	return out


## A save from version 8, which knew of only three rows, with everything in them bought
func old_save():
	var own := {pattern = ["plain", "flames", "lightning", "stripes", "stars"], paint = ["red", "blue", "green", "orange", "purple", "black"], rims = ["yellow", "silver", "red", "blue"]}
	await open({show = {words = ["cat", "dog", "sun"], n = 2.0, left = ["pig"]}, job = 3.0, garage = {coins = 10.0, own = own, look = {pattern = "stars", paint = "purple", rims = "blue"}}})
	var s = game.save
	check(s.coins == 10 and s.job == 3 and s.word() == "sun", "a version 8 save: its coins, its job and its word")
	check(own.keys().all(func(p): return s.own[p] == own[p]) and s.own.top == ["none"] and s.own.trail == ["none"], "all that was bought is still theirs, and nothing more: %s" % [s.own])
	check(s.look == {pattern = "stars", paint = "purple", rims = "blue", top = "none", trail = "none"} and game.truck.pattern == "stars" and game.truck.hat == null, "and it wears the same")
	s.write()
	var again = Save.new()
	check(again.own == s.own and again.look == s.look and again.coins == 10, "and again after saving")
	await close()


## Walk the shelf with the arrows alone: try, fail to afford, buy and wear each new thing
func every_new_thing():
	await open({show = {words = ["cat", "dog", "sun"], n = 0.0, left = ["pig"]}, garage = {coins = 9.0}})
	await wait(0.5)
	await tap(KEY_RIGHT)
	await tap(KEY_ENTER)
	await wait(0.5)
	var shelf = game.hud.shelf
	var fresh := things().filter(func(t): return t[2][2] >= 20 or t[2][0] == "pink")
	check(fresh.size() == 13, "%d new things" % fresh.size())
	for t in fresh:
		var it: Array = t[2]
		var part: String = game.Looks.SHOP[t[0]][0]
		while game.row != t[0]:
			await tap(KEY_DOWN if game.row < t[0] else KEY_UP)
		while game.col != t[1]:
			await tap(KEY_RIGHT if game.col < t[1] else KEY_LEFT)
		var panel: Control = shelf.items[t[0]][t[1]][0]
		check(panel.is_visible_in_tree() and panel.position.y >= 690 and panel.position.y < 950, "%s: in view on the shelf" % it[1])
		await wait(0.35)
		game.save.coins = it[2] - 1
		var n: int = ear.heard.size()
		await tap(KEY_ENTER)
		check(game.truck.look[part] == it[0] and game.save.look[part] != it[0] and not it[0] in game.save.own[part] and shelf.note.text == "1 more coin" and ear.heard.slice(n) == ["Spell more words to get this one!"], "  tried on, but one coin short")
		await wait(0.45)
		game.save.coins = it[2] + 3
		game.look_at_item(t[0], t[1], false)
		check(shelf.bar.visible and is_equal_approx(shelf.fill.size.x, 428.0), "  the bar is full when there are enough")
		await tap(KEY_ENTER)
		check(game.save.coins == 3 and game.save.look[part] == it[0] and it[0] in game.save.own[part] and not shelf.bar.visible and ear.heard[-1] == "You got %s!" % it[1].to_lower(), "  bought: %s" % ear.heard[-1])
		var on_disk = Save.new()
		check(on_disk.coins == 3 and on_disk.look == game.save.look and on_disk.own == game.save.own, "  and kept")
		await wait(0.45)
	check(things().all(func(t): return t[2][2] < 1000 and shelf.items[t[0]][t[1]][1].size.x >= 50 + game.hud.loud.get_string_size(str(t[2][2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x), "every price fits its tag")
	check(game.truck.hat != null and game.truck.wings.size() == 2, "a dragon with a crown, wings and all")
	# the mouse can reach the hidden rows
	await click(shelf.more[0].get_global_rect().get_center())
	check(game.row == 3, "the arrow above the shelf goes up a row: %d" % game.row)
	game.look_at_item(0, 0)
	check(not shelf.more[0].visible and shelf.more[1].visible and not shelf.items[4][0][0].visible, "at the top there's only more below")
	# taking things off
	for part in ["top", "trail"]:
		var r := 3 if part == "top" else 4
		game.look_at_item(r, 0, false)
		await wait(0.1)
		await tap(KEY_ENTER)
		check(game.save.look[part] == "none" and ear.heard[-1] == game.Looks.SHOP[r][1][0][1] + "!", "off again: " + ear.heard[-1])
		await wait(0.45)
	check(game.truck.hat == null, "nothing on the roof")
	game.save.look.top = "crown"
	game.save.look.trail = "rainbow"
	game.save.write()
	await close()
	await start()
	check(game.save.look == {pattern = "dragon", paint = "gold", rims = "glow", top = "crown", trail = "rainbow"} and game.truck.look == game.save.look and game.truck.hat != null, "opened again, and still dressed up: %s" % [game.save.look])
	# what it has on makes no difference to how it drives: the same pushes, by the same clock
	var far := []
	for look in [game.Looks.FIRST, game.save.look]:
		game.start_word(1, 0)
		await wait(2.0)
		game.set_process(false)
		game.truck.wear(look)
		put(1000, 1180)
		hold([KEY_RIGHT])
		await wait(0.1)
		for i in 60:
			game.drive(1.0 / 60)
		far.append([snappedf(game.sx, 0.1), snappedf(game.sy, 0.1)])
		hold([])
		await wait(0.1)
		game.set_process(true)
	check(far[0] == far[1] and far[0][0] > 1200, "and it drives the same in everything: %s" % [far])
