extends "res://test/kit.gd"
## Test only: a phone or tablet. Is everything that's pressed big enough, apart, and clear of the camera and the corners? Then a whole
## voyage with fingers alone, and fingers that slide, rest or get in each other's way, the back gesture, and being put away at sea.
## Give it a screen:  --windowed --resolution 2400x1080 ... -- phone=450 cut=90,0,0,0      [v=<voyage>]

const Lines := preload("res://scripts/lines.gd")
var mm := 1.0                            # units to a mm


func at() -> Vector2i:
	return game.sail.square(game.ms())


## Where a square of the sea is on the screen
func sq(q: Vector2i) -> Vector2:
	return game.hud.pages.play.position + game.hud.px(Vector2(Levels.OX + (q.x + 0.5) * 83, Levels.OY + (q.y + 0.5) * 83)) * 1.2


func isle(k: int) -> Vector2:
	var t: Array = game.voyage.isl[k].t
	return (sq(t[0]) + sq(t[-1])) / 2


func finger(p: Vector2, secs := 0.05):
	await touch(0, p, true)
	await wait(secs)
	await touch(0, p, false)


func page(p: Vector2) -> Vector2:          # a spot on a page that's kept in the middle
	return game.hud.pages.title.get_global_transform() * (p * 1.2)


func scene(s: String, secs := 5.0) -> bool:
	return await until(func(): return game.scene == s and not game.busy and game.clock - game.scene_at > 0.5, secs)


## Open sea, with room to go up, down and along
func open_sea() -> Vector2i:
	var best := Vector2i(4, 3)
	var most := -1
	for x in range(3, 14):
		for y in range(2, 6):
			var n := 0
			for i in range(-3, 4):
				for j in range(-2, 3):
					var p := Vector2i(x + i, y + j)
					n += int(game.voyage.free_at(p) and not game.voyage.beast_at(p) and not game.voyage.in_lane(p)) * (5 if i == 0 or j == 0 else 1)
			if n > most:
				most = n
				best = Vector2i(x, y)
	return best


func _ready():
	await open({coins = 60})
	if not game.screen.hand:
		print("give it phone=<dots to an inch>")
		get_tree().quit(1)
		return
	mm = game.screen.mm
	print("      %s, %.0f x %.0f mm, small=%s, safe %s" % [game.screen.size, game.screen.size.x / mm, game.screen.size.y / mm, game.screen.small, game.screen.safe])
	await wait(1.0)
	await _menus()
	await _voyage()
	await _fingers()
	await _away()
	finish()


## Where a button is when it isn't swelling
func _rest(c: Control) -> Rect2:
	var r := c.get_global_rect()
	return Rect2(r.get_center() - r.size / c.scale / 2, r.size / c.scale)


## Every one big enough, clear of the edges, and apart from the others
func _buttons(what: String, all: Array, gap_ := 0.6, big := 8.9):
	var least := INF
	var apart := INF
	var clear := true
	for i in all.size():
		var r := _rest(all[i])
		least = minf(least, minf(r.size.x, r.size.y) / mm)
		clear = clear and game.screen.safe.grow(1).encloses(r)
		for j in i:
			var q := _rest(all[j])
			apart = minf(apart, maxf(maxf(r.position.x - q.end.x, q.position.x - r.end.x), maxf(r.position.y - q.end.y, q.position.y - r.end.y)) / mm)
	check(least >= big, "%s: the smallest is %.1f mm" % [what, least])
	check(clear, "  all clear of the camera, corners and edges")
	if all.size() > 1:
		check(apart >= gap_, "  at least %.1f mm apart" % apart)


func _menus():
	check(game.tapping, "touch is expected from the start")
	_buttons("the title", game.hud.buttons)
	await snap("1-title")
	# My ship
	await finger(mid(game.hud.buttons[1]))
	check(await scene("ship"), "My ship, by finger")
	var shop = game.hud.shop
	var all: Array = [game.hud.back]
	for r in shop.tiles:
		all += r.map(func(t): return t.panel)
	_buttons("My ship", all, 0.5)
	var coins: int = game.save.coins
	var tile: Panel = shop.tiles[2][1].panel
	await finger(mid(tile))
	check(game.save.coins == coins and shop.at[2] == 1 and not shop.small.text.contains("OK"), "  a tap tries it on: " + shop.small.text)
	await wait(0.4)
	await snap("2-ship")
	await finger(mid(tile))
	check(game.save.coins < coins, "  another buys it")
	await finger(mid(game.hud.back))
	check(await scene("title"), "  and the arrow goes back")
	# the grown-ups
	await finger(mid(game.hud.buttons[2]))
	check(await scene("parent"), "the grown-ups' screen")
	var par = game.hud.parents
	_buttons("  its buttons", [game.hud.back] + par.items[0].filter(func(i): return i.act != null).map(func(i): return i.panel), 0.5)
	var ends: float = par.items[0][-1].panel.get_global_rect().end.y
	check(ends <= game.screen.safe.end.y + 1, "  all on the screen")
	check(not par.info.get_global_rect().intersects(game.hud.back.get_global_rect()), "  and the words are clear of the way back")
	await snap("3-parents")
	var music: String = game.save.music
	var button = func(what): return mid(par.items[0].filter(func(i): return i.act is String and i.act == what)[0].panel)
	await finger(button.call("music"))
	check(game.save.music != music, "  a tap changes the music: " + game.save.music)
	while game.save.music != music:
		await finger(button.call("music"))
	await finger(button.call("reset"))
	await snap("4-sure")
	check(par.items[0].all(func(i): return not (i.words.text if i.words else "").contains("OK")) and game.save.coins > 0, "  Start again asks first")
	par._disarm()
	var list: Vector2 = par.frame.get_global_rect().get_center()
	var y: float = par.inner.position.y
	await touch(0, list, true)
	for i in 12:
		await slide(0, list - Vector2(0, i * 30), list - Vector2(0, (i + 1) * 30))
	await touch(0, list - Vector2(0, 360), false)
	check(par.inner.position.y < y - 200 and game.scene == "parent", "  the list slides, and nothing starts")
	await wait(0.1)
	list = par.items[1].filter(func(i): return i.act is int).map(func(i): return mid(i.panel)).filter(func(p): return par.frame.get_global_rect().grow(-3 * mm).has_point(p))[0]
	await touch(0, list, true)
	await slide(0, list, list + Vector2(4, 1.5 * mm))
	await touch(0, list + Vector2(4, 1.5 * mm), false)
	check(await scene("play"), "  a tap that wobbles starts a voyage")
	await finger(mid(game.hud.back))
	check(await scene("chart"), "  and back to the chart")
	await until(func(): return not game.hud.chart.sailing)
	# the chart
	var c = game.hud.chart
	var near := INF
	for i in c.map.isl.size():
		var p := page(Vector2(c.map.isl[i].x, c.map.isl[i].y))
		check(game.screen.safe.has_point(p) and not game.hud.back.get_global_rect().grow(0.5 * mm).has_point(p), "  island %d can be reached" % (i + 1))
		for j in i:
			near = minf(near, p.distance_to(page(Vector2(c.map.isl[j].x, c.map.isl[j].y))) / mm)
	check(near >= 10.0, "  the chart's islands are %.0f mm apart" % near)
	await wait(1.0)
	await snap("5-chart")


## From the chart to the X without a key
func _voyage():
	var v := int(opt.get("v", str(game.LV.voyages.size() - 1)))
	var o: Dictionary = game.hud.chart.map.isl[v]
	await finger(page(Vector2(o.x, o.y)))
	check(await scene("play") and game.cur == v, "a tap on the chart sails to voyage %d" % (v + 1))
	check(await ready_(), "the clue comes")
	await wait(0.5)
	# what's over what
	var hud = game.hud
	_buttons("the way back", [hud.back])
	var over := 0
	var out := 0
	for x in Levels.COLS:
		for y in Levels.ROWS:
			var p := sq(Vector2i(x, y))
			out += int(not game.screen.safe.has_point(p))
			for c in [hud.back, hud.tray]:
				over += int(c.get_global_rect().has_point(p))
			over += int(p.y / 1.2 > hud.clue.top)
	check(over == 0, "no square is under a button, the tray or the clue (%d are)" % over)
	check(out == 0, "and a finger can reach them all (%d it can't)" % out)
	var wide := (sq(Vector2i(1, 0)) - sq(Vector2i(0, 0))).x / mm
	check(wide >= (4.5 if game.screen.small else 8.0), "a square is %.1f mm wide" % wide)
	check(hud.tray.get_global_rect().end.y / 1.2 <= hud.clue.top and game.screen.safe.grow(1).encloses(hud.tray.get_global_rect()), "the tray is clear of the clue and the camera")
	var bad_pick := 0
	for k in game.voyage.isl.size():          # a tap a little off an island still means that one
		for off in [Vector2(3, 0), Vector2(-3, 0), Vector2(0, 2.5)]:
			game._send(hud.sea_at((isle(k) + off * mm) / 1.2), false)
			bad_pick += int(game.trip.get("isle", k) != k)
			game._no_trip()
	check(bad_pick == 0, "3 mm off an island is still that island (%d weren't)" % bad_pick)
	game.sail.halt(game.ms())
	for i in game.V.clues.size():
		var c: Dictionary = game.V.clues[i]
		await ready_()
		await wait(0.3)
		var least := INF
		var fits := true
		for w in hud.clue.plan.words:
			var r: Rect2 = w.at
			r.position = (r.position + Vector2(hud.clue.left, hud.clue.top + 6)) * 1.2
			fits = fits and game.screen.safe.grow(2).encloses(r)
			least = minf(least, r.size.y / mm)
		check(fits, "clue %d is on the map and clear of the camera: %s" % [i + 1, c.text])
		await snap("6-clue-%d" % (i + 1))
		if i == 0:
			var n := said.size()
			await finger((hud.clue.top_of(1) + Vector2(0, 40)) * 1.2)
			check(game.reading and game.word == 1, "  a tap on a word sounds it out")
			await wait(0.3)
			await snap("7-word")
			await until(func(): return not game.word_busy)
			check(said.size() > n, "  aloud")
			n = said.size()
			game.leave_words()
			await finger((hud.parrot.perch + Vector2(85, 90)) * 1.2)
			check(said.size() == n + 1 and said[-1][0] == Lines.READ, "  a tap on the parrot: " + said[-1][0])
			var wrong := range(game.voyage.isl.size()).filter(func(k): return k != c.to and not game.voyage.isl[k].cloud)
			n = said.size()
			await go(wrong[0])
			await wait(0.4)
			check(said.slice(n).any(func(s): return s[0].contains("Read the clue again")), "  the wrong island says so")
			n = said.size()
			await finger(isle(wrong[0]))
			await wait(0.4)
			check(said.size() > n or c.to in game.voyage.near_to(at()), "  and again when it's tapped again")
		check(await go(c.to), "  tap the island, and the ship sails there")
		if i == 0:
			await wait(0.8)
			await snap("8-found")
	check(await scene("chart", 20), "the treasure is found, all by finger")
	check(game.save.done.has(game.LV.voyages[v].title), "  with its flag")
	var words := RegEx.create_from_string("\\bOK\\b|[Aa]rrow|[Rr]emote|[Pp]ress ")
	check(words.search(" ".join(said.map(func(s): return s[0]))) == null, "nothing was said about OK or arrows")


func go(k: int) -> bool:
	for tries in 6:                           # a shark may splash it back
		await finger(isle(k))
		if tries == 0 and game.trip:
			check(game.hud.aim.visible, "  a ring shows where it's going")
			await wait(0.2)
			await snap("9-ring")
		await until(func(): return game.trip.is_empty(), 20)
		await still()
		if k in game.voyage.near_to(at()):
			check(not game.hud.aim.visible, "  and goes when it's there")
			return true
		await wait(1.0)
	return false


func begin() -> Vector2i:
	game.start_voyage(0)
	await scene("play")
	await ready_()
	await wait(0.2)
	var q := open_sea()
	put(q)
	return q


func stays(what: String, secs := 1.0):
	await still()
	var p := at()
	await wait(secs)
	check(at() == p and game.sail.g == null, what)


func _fingers():
	var q := await begin()
	var far := Vector2i(0 if q.x > 8 else 17, q.y)
	# a slow press is still a tap
	await touch(0, sq(q + Vector2i(2, 0)), true)
	await wait(0.6)
	await touch(0, sq(q + Vector2i(2, 0)), false)
	await until(func(): return game.trip.is_empty(), 6)
	await still()
	check(at().distance_to(q + Vector2i(2, 0)) < 1.1, "a slow press on the sea sails there: %s" % (at() - q))
	# sliding: it follows, and stops when let go
	put(q)
	await touch(0, sq(q), true)
	for i in 8:
		await slide(0, sq(q), sq(q).lerp(sq(q + Vector2i(0, -2)), (i + 1) / 8.0))
	await wait(0.25)
	check(at() != q or game.sail.g != null, "the ship follows a finger that slides")
	await slide(0, sq(q), sq(far))
	await wait(0.5)
	await touch(0, sq(far), false)
	check(game.trip.is_empty() and game.finger.is_empty(), "  and letting go ends it")
	await stays("  and it stops")
	check(absi(at().x - far.x) > 1, "  long before the far side")
	# sliding off the screen
	put(q)
	await touch(0, sq(q + Vector2i(1, 0)), true)
	await slide(0, sq(q), Vector2(game.screen.size.x - 1, sq(q).y))
	await wait(0.3)
	await touch(0, Vector2(game.screen.size.x - 1, sq(q).y), false)
	await stays("sliding off the edge stops it")
	# the phone takes the finger away
	put(q)
	await touch(0, sq(far), true)
	await touch(0, sq(far), false, true)
	await stays("a touch the phone cancels is undone")
	# a palm
	put(q)
	var palm := sq(q + Vector2i(-2, 1))
	await touch(5, palm, true)
	await until(func(): return game.trip.is_empty(), 8)
	await stays("a resting palm doesn't keep it sailing")
	put(q)
	await touch(1, sq(q + Vector2i(2, 0)), true)
	check(game.which == 1, "  a finger takes over from it")
	await touch(1, sq(q + Vector2i(2, 0)), false)
	await until(func(): return game.trip.is_empty(), 6)
	await still()
	check(at().distance_to(q + Vector2i(2, 0)) < 1.1, "  and sails where it tapped")
	await touch(5, palm, false)
	await stays("  lifting the palm does nothing")
	# a thumb on the edge
	put(q)
	await touch(1, Vector2(3, sq(q).y), true)
	check(game.which != 1 and game.trip.is_empty(), "a thumb on the very edge doesn't count")
	await finger(sq(q + Vector2i(2, 0)))
	await until(func(): return game.trip.is_empty(), 6)
	check(at() != q, "  and doesn't get in the way")
	await touch(1, Vector2(3, sq(q).y), false)
	# two fingers, lifted in the other order
	put(q)
	await touch(0, sq(q + Vector2i(-2, 0)), true)
	await touch(1, sq(q + Vector2i(2, 0)), true)
	await touch(0, sq(q + Vector2i(-2, 0)), false)
	check(game.which == 1, "the newer of two fingers counts")
	await touch(1, sq(q + Vector2i(2, 0)), false)
	check(game.finger.is_empty(), "  and none is left held")
	await until(func(): return game.trip.is_empty(), 6)
	await stays("  it comes to rest")
	# an arrow key takes over
	put(q)
	await finger(sq(far))
	await wait(0.1)
	await tap(KEY_LEFT if far.x > q.x else KEY_RIGHT)
	check(game.trip.is_empty(), "a key ends a trip")
	await still()
	# a hint when nothing is done
	game._used(true, false)
	game.nags = 0
	game.idle = game.clock - 15.0
	await wait(0.3)
	check(said[-1][0] == Lines.PICK_TAP, "the hint: " + said[-1][0])
	# blank paper and an eager second tap
	put(q)
	await finger(Vector2(game.screen.safe.end.x - 5, (game.hud.clue.top + 20) * 1.2))
	await stays("a tap on the map's edge does nothing", 0.3)


func _away():
	for from in ["play", "chart", "ship", "parent"]:
		match from:
			"play": await begin()
			"chart": game.open_chart()
			"ship": game.open_ship()
			"parent": game.open_parents()
		await scene(from)
		var m: float = game.screen.size.y / 2
		await touch(0, Vector2(2, m), true)
		await slide(0, Vector2(2, m), Vector2(200, m))
		await touch(0, Vector2(200, m), false, true)
		game.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
		check(await scene("chart" if from == "play" else "title") and game.finger.is_empty(), "the back gesture, from " + from)
	for what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		var q := await begin()
		await touch(0, sq(Vector2i(0 if q.x > 8 else 17, q.y)), true)
		await wait(0.15)
		var i: int = game.clue_i
		game.notification(what)
		check(game.finger.is_empty() and game.trip.is_empty(), "interrupted while sailing: the finger is let go")
		if what == NOTIFICATION_APPLICATION_PAUSED:
			check(get_tree().paused and not game.sound.music.playing, "  put away: paused, and no music")
			var t: float = game.clock
			for n in 20:
				await get_tree().process_frame
			check(game.clock == t, "  and time stands still")
			game.notification(NOTIFICATION_APPLICATION_RESUMED)
			game.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
			await wait(0.6)
			check(not get_tree().paused and game.sound.music.playing, "  back again: the music too")
		await stays("  it doesn't sail by itself")
		check(game.scene == "play" and game.clue_i == i and game.up, "  the voyage is as it was")
		await touch(0, sq(q), false)
	game.to_title()
	await scene("title")
	game.notification(NOTIFICATION_APPLICATION_PAUSED)
	game.notification(NOTIFICATION_APPLICATION_RESUMED)
	await wait(0.2)
	check(not get_tree().paused, "put away on the title, and back")
	if opt.has("cut"):
		await begin()
		var was: Rect2 = game.hud.back.get_global_rect()
		var c: PackedStringArray = opt.cut.split(",")
		game.screen.opt.cut = ",".join([c[2], c[1], c[0], c[3]])
		await wait(0.8)
		check(game.hud.back.get_global_rect() != was and game.screen.safe.grow(1).encloses(game.hud.back.get_global_rect()) and game.screen.safe.grow(1).encloses(game.hud.tray.get_global_rect()), "turned the other way up, the buttons move clear of the camera")
		await snap("turned")
