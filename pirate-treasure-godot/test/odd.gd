extends "res://test/kit.gd"
## Test only: broken, missing and new levels files, GitHub being there or not, damaged saves, the shop, and the
## grown-ups' screen. It asks a little server that it runs itself, never GitHub.   -- out=<folder>

const GameScript := preload("res://scripts/game.gd")
var server := TCPServer.new()
var answer := {}                         # {code, body} or {} to say nothing
var asked := []


func _process(_dt):
	if server.is_listening() and server.is_connection_available():
		_serve(server.take_connection())


func _serve(c: StreamPeerTCP):
	var got := ""
	while not "\r\n\r\n" in got:
		c.poll()
		if c.get_available_bytes() > 0:
			got += c.get_string_from_utf8() if false else c.get_utf8_string(c.get_available_bytes())
		await get_tree().process_frame
	asked.append(got.split("\r\n")[0])
	if answer.is_empty():
		await get_tree().create_timer(8.0).timeout
		return
	var b: PackedByteArray = answer.body.to_utf8_buffer()
	c.put_data(("HTTP/1.1 %d X\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % [answer.code, answer.get("size", b.size())]).to_utf8_buffer() + b)
	await get_tree().create_timer(1.0).timeout


func checked():
	await until(func(): return not game.checking, 8)
	await wait(0.1)


func problems() -> String:
	return "\n".join(game.problems())


func pick(words: String):
	var p = game.hud.parents
	for i in p.items[0].size():
		var w = p.items[0][i].words
		if w and w.text.begins_with(words):
			while p.col != 0:
				await tap(KEY_LEFT)
			while p.at[0] != i:
				await tap(KEY_DOWN if i > p.at[0] else KEY_UP)
			await tap(KEY_ENTER)
			await get_tree().process_frame
			return
	check(false, "there's a button %s" % words)


func info() -> String:
	return game.hud.parents.info.text


func _ready():
	server.listen(8765 + randi() % 900, "127.0.0.1")
	GameScript.url = "http://127.0.0.1:%d/levels.md" % server.get_local_port()
	opt.github = "1"
	var real := FileAccess.get_file_as_string("res://levels.md")
	# ---- offline
	answer = {code = 404, body = "no"}
	await open()
	await checked()
	check(asked.size() == 1 and asked[0].begins_with("GET /levels.md?t="), "asked for the file, with nothing else: %s" % asked[0])
	check(game.LV.src == "built-in" and game.LV.voyages.size() == 8 and "404" in game.note, "404: the file in the game is used. %s" % game.note)
	await tap(KEY_RIGHT)
	await tap(KEY_ENTER)
	await wait(0.6)
	check("the file built into the app" in info() and "404" in info(), "    and the grown-ups' screen says so")
	answer = {}
	await pick("Check for new")
	check(game.checking and game.check_says == "Checking…", "a silent server: it says that it's checking")
	await checked()
	check("no answer within 4 seconds" in game.check_says or "4 seconds" in game.note, "    and gives up: %s" % game.check_says)
	# ---- a file that's no use
	answer = {code = 200, body = "hello"}
	await pick("Check for new")
	await checked()
	check(game.LV.src == "built-in" and "couldn't be used" in problems(), "a file without voyages isn't used: %s" % game.check_says)
	answer = {code = 200, body = "<html>", size = 900000}
	await pick("Check for new")
	await checked()
	check(game.LV.src == "built-in", "nor one that's far too big: %s" % game.check_says)
	# ---- new levels, with something wrong in one
	var fresh := "## Special words\nthe, is, OS.execute\n## Words\npot, box, on, in, hill, tub, pig, hen, crab\n## Sea: New Bay\n## Voyage: New trip\nIslands: pig in tub, hen, crab, X\n- The pot is in the tub. → pig in tub\n- The box is on the hill! → X\n## Voyage: Bad trip\nIslands: cow\n- The pot is on the cow. → cow\n"
	answer = {code = 200, body = fresh}
	await pick("Check for new")
	await checked()
	check(game.LV.src == "github" and game.LV.voyages.size() == 1 and "Got new levels" in game.check_says, "new levels from GitHub: %s" % game.check_says)
	check("cow" in problems() and "1 of 2 voyages can be played" in info(), "    with the bad voyage left out, and told: %s" % game.problems()[0])
	await wait(0.2)
	await snap("parents-problems")
	check(game.save.levels == fresh, "    and kept")
	await tap(KEY_ESCAPE)
	await wait(0.4)
	check(game.hud.warn.visible, "    the cog on the title has a mark on it")
	await snap("title-warn")
	await play(0)
	check(game.V.title == "New trip", "    and can be played")
	await ready_()
	# ---- newer ones while playing wait
	answer = {code = 200, body = real}
	game.check_levels()
	await checked()
	check(game.V.title == "New trip" and not game.next_lv.is_empty(), "levels that come during a voyage wait")
	await tap(KEY_ESCAPE)
	await until(func(): return game.scene == "chart" and not game.busy)
	check(game.LV.voyages.size() == 8 and game.hud.chart.map.order.size() == 8 and game.next_lv.is_empty(), "    until the chart")
	await tap(KEY_ESCAPE)
	await wait(0.4)
	# ---- the kept copy, with nobody answering
	answer = {code = 500, body = ""}
	game.save.levels = fresh
	game.save.write()
	await close()
	await start()
	await checked()
	check(game.LV.src == "saved" and game.LV.voyages.size() == 1, "offline later: the kept copy")
	game.save.levels = "rubbish"
	game.save.write()
	await close()
	await start()
	check(game.LV.src == "built-in", "a damaged kept copy: the file in the game")
	await checked()
	await close()
	GameScript.bundled = "res://none.md"
	await start()
	await checked()
	check(game.LV.src == "emergency" and game.LV.voyages.size() == 1, "no file at all: the one voyage in the code")
	await play(0)
	check(await ready_(), "    which can be played")
	await close()
	GameScript.bundled = "res://levels.md"
	# ---- damaged saves
	GameScript.live = false
	opt.erase("github")
	for bad_ in ["", "{", "[]", "null", "{\"coins\":\"lots\",\"done\":7,\"owned\":[1,{}],\"look\":{\"sail\":\"none\",\"hull\":3},\"voyage\":-4,\"music\":\"loud\",\"levels\":5}", "{\"coins\":-5,\"voyage\":99,\"look\":[]}"]:
		await open(bad_)
		var s = game.save
		check(s.coins >= 0 and s.look.sail == "star" and s.look.hull == "red" and game.cur == 0, "a damaged save starts afresh: %s" % bad_.left(40))
		await close()
	# ---- saving is done on a spare thread, and never holds up the picture
	await open()
	var worst := 0
	for i in 300:
		game.save.coins = i
		var t := Time.get_ticks_usec()
		game.save.write()
		worst = maxi(worst, Time.get_ticks_usec() - t)
		if i % 20 == 0:
			await get_tree().process_frame
	game.save.finish()
	check(Save.new().coins == 299, "300 saves at once end with the last one kept, and hold up the picture for %.1f ms at most" % (worst / 1000.0))
	await close()
	# ---- the shop, with keys
	await open({coins = 19})
	await wait(0.4)
	await tap(KEY_DOWN)
	await tap(KEY_ENTER)
	await wait(0.6)
	for i in 5:
		await tap(KEY_RIGHT)
	check(said[-1][0] == "Rainbow sail. 20 coins.", "its price is said: %s" % said[-1][0])
	await tap(KEY_ENTER)
	check(game.save.coins == 19 and game.save.look.sail == "star" and "That needs 20 coins." in said[-1][0], "19 coins won't buy it: %s" % said[-1][0])
	await tap(KEY_DOWN)
	check(said[-1][0] == "Flags!", "down to the flags")
	for i in 2:
		await tap(KEY_RIGHT)
	await tap(KEY_ENTER)
	await wait(0.4)
	await snap("shop-bought")
	check(game.save.coins == 13 and game.save.look.flag == "star" and said[-1][0].begins_with("You got the "), "a flag for 6: %s" % said[-1][0])
	await tap(KEY_ENTER)
	check(game.save.coins == 13 and said[-1][0] == "Your ship has it on!", "    not twice")
	await tap(KEY_LEFT)
	await tap(KEY_LEFT)
	await tap(KEY_ENTER)
	check(game.save.look.flag == "pennant" and game.save.coins == 13, "the old one goes back on for nothing")
	await tap(KEY_ESCAPE)
	await wait(0.4)
	# ---- the grown-ups' screen
	game.save.done["Pig in the tub"] = 1
	game.open_parents()
	await wait(0.4)
	await pick("Music")
	check(game.save.music != "normal", "music: %s" % game.save.music)
	await pick("Sharks")
	check(game.save.shark == "a", "sharks from above")
	await pick("Start again")
	await tap(KEY_ENTER)
	check(game.save.coins == 13, "Start again: a second press straight away doesn't count")
	await wait(0.2)
	await snap("parents-sure")
	await tap(KEY_DOWN)
	await tap(KEY_UP)
	await wait(0.8)
	await tap(KEY_ENTER)
	check(game.save.coins == 13, "    nor after moving away")
	await wait(8.3)
	await tap(KEY_ENTER)
	check(game.save.coins == 13, "    nor after 8 seconds")
	await wait(0.9)
	await tap(KEY_ENTER)
	check(game.save.coins == 0 and game.save.done.is_empty() and game.save.owned.size() == 0 and "Done." in game.hud.parents.says, "    but a second one on purpose clears everything")
	await tap(KEY_RIGHT)
	while game.hud.parents.at[1] < 2:
		await tap(KEY_DOWN)
	await tap(KEY_ENTER)
	check(await until(func(): return game.scene == "play" and not game.busy, 4) and game.cur == 2, "a voyage starts from the list")
	finish()
