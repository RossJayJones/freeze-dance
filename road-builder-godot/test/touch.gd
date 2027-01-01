extends "res://test/kit.gd"
## Test only: a phone or tablet. Are the buttons big enough, apart, and clear of the camera and the corners? Then driving with fingers
## that slide, rest or get in each other's way, what's said, the back gesture, and being put away in the middle of a game.
## Give it a screen:  --windowed --resolution 2400x1080 ... -- phone=450 cut=90,0,0,0

const Lines := preload("res://scripts/lines.gd")
var mm := 1.0                            # units to a mm


func at() -> Vector2i:
	return game.board.at(game.pos)


func sq(i: int) -> Vector2:
	return game.stage.cam.unproject_position(game.stage.spot(i))


func ground(things := []):
	var b := Board.new(0, false, 1)
	b.g.resize(45)
	b.start = 20
	b.goal = 26
	b.side = "r"
	for t in things:
		b.g[t[0]] = t[1]
	game.board = b
	game.new_turn(false)
	game.stage.frame()
	game.stage.see(game.stage.home, 22.0)
	await wait(0.45)


func _ready():
	await open()
	if not game.screen.hand:
		print("give it phone=<dots to an inch>")
		get_tree().quit(1)
		return
	mm = opt.phone.to_float() / 25.4 / get_viewport().get_screen_transform().get_scale().x
	print("      %s, %.0f x %.0f mm, small=%s, safe %s" % [game.screen.size, game.screen.size.x / mm, game.screen.size.y / mm, game.screen.small, game.screen.safe])
	await wait(0.6)
	await _sizes()
	await _words()
	await _fingers()
	await _away()
	finish()


## Every one big enough, clear of the edges, and apart from the others
func _buttons(what: String, all: Array):
	var least := INF
	var apart := INF
	var clear := true
	for i in all.size():
		var r: Rect2 = all[i].get_global_rect()
		r.size /= all[i].scale if all[i].has_meta("tw") else Vector2.ONE      # not while it swells
		least = minf(least, minf(r.size.x, r.size.y) / mm)
		clear = clear and game.screen.safe.grow(1).encloses(r)
		for j in i:
			var q: Rect2 = all[j].get_global_rect()
			var gap := Vector2(maxf(r.position.x - q.end.x, q.position.x - r.end.x), maxf(r.position.y - q.end.y, q.position.y - r.end.y))
			apart = minf(apart, maxf(gap.x, gap.y) / mm)
	check(least >= 8.9, "%s: the smallest is %.1f mm" % [what, least])
	check(clear, "  all clear of the camera, corners and edges")
	if all.size() > 1:
		check(apart >= 0.6, "  at least %.1f mm apart" % apart)


func _sizes():
	_buttons("the title", game.hud.sizes + game.hud.modes)
	game.garage(false)
	await wait(0.1)
	_buttons("the garage", game.hud.rows.reduce(func(a, b): return a + b, []) + [game.hud.done])
	check(not game.hud.done.get_global_rect().intersects(game.hud.purse.get_global_rect()), "  Done is clear of the gems")
	await ground()
	_buttons("the way back", [game.hud.back])
	var under := 0
	for m in [0, 1]:
		await play_map(m, false, 4)
		await until(func(): return game.stage.cam_t >= game.stage.cam_dur)      # the camera has come down
		for i in game.g.size():
			for c in [game.hud.back, game.hud.pill, game.hud.purse, game.hud.bag]:
				if c.is_visible_in_tree() and c.get_global_rect().has_point(sq(i)):
					under += 1
					print("      ", game.board.at(i), " ", c.get_global_rect())
	check(under == 0, "no square's middle is under a counter or a button (%d are)" % under)
	check((sq(13) - sq(12)).length() / mm >= 6.0, "a square of the big map is %.1f mm wide" % ((sq(13) - sq(12)).length() / mm))
	var inside := true
	for i in game.g.size():
		if not game.screen.safe.has_point(sq(i)):
			inside = false
			print("      ", game.board.at(i), " ", sq(i))
	check(inside, "every square is where a finger can reach it")
	await play_map(1, true, 4)
	game._finish("Hooray!", "New road", "")
	_buttons("the end", [game.hud.end_ok])


func _words():
	game.home(false)
	await wait(0.5)
	check(game.tapping, "touch is expected from the start")
	var seen: String = game.hud.tip.text + game.hud.gtip.text
	await ground()
	game.nags = 0
	game.speech.until = 0
	game.last_in = game.clock - 15.0
	await wait(0.2)
	check(ear.heard[-1] == Lines.NAG_TAP, "the hint: " + ear.heard[-1])
	game.hats = 0
	game.turn_over()
	check(ear.heard[-1].ends_with(Lines.TRY_TAP[2]), ear.heard[-1])
	await wait(0.9)
	await click(game.screen.size / 2, true, true, true)
	await wait(0.1)
	check(game.scene == "play", "a tap starts the next builder's turn")
	await wait(0.5)
	game.pos = 25
	game.dozer.place(game.stage.spot(25))
	await click(sq(26), true, true, true)
	await until(func(): return game.scene == "end", 20)
	check(ear.heard[-1].ends_with(Lines.AGAIN_TAP), ear.heard[-1])
	await click(game.screen.size / 2, true, true, true)
	check(game.scene == "end", "an eager tap is ignored")
	var bad_words := RegEx.create_from_string("\\bOK\\b|[Aa]rrow|[Rr]emote")
	check(bad_words.search(seen + " ".join(ear.heard)) == null, "nothing shown or said about OK, arrows or a remote")


func _fingers():
	await ground()
	await wait(0.5)
	# press and hold, then slide to another way without letting go
	await touch(0, sq(24), true)
	await wait(1.1)
	var x := at().x
	check(x > 3 and at().y == 2, "pressing and holding keeps it going: at %s" % at())
	var up: Vector2 = game.stage.cam.unproject_position(game.stage.spot(game.pos) + Vector3(0, 0, -2))
	await slide(0, sq(24), up)
	await wait(0.7)
	check(at().y < 2, "sliding the finger turns it: at %s" % at())
	await touch(0, up, false)
	await until(still)
	var p: int = game.pos
	await wait(0.6)
	check(game.pos == p, "and letting go stops it")
	# a palm is resting already
	await ground()
	var palm := Vector2(game.screen.size.x * 0.6, game.screen.safe.end.y - 20)
	game._touch(5, palm, true)
	await until(still)
	p = game.pos
	await touch(1, sq(11), true)
	await wait(0.1)
	check(game.which == 1, "a finger takes over from a resting palm")
	await touch(1, sq(11), false)
	await until(still)
	p = game.pos
	await wait(0.9)
	check(game.pos == p and game.finger == null, "  and when it goes up, the palm doesn't drive")
	await touch(5, palm, false)
	# a hand at the very edge while driving
	await ground()
	await touch(0, sq(25), true)
	await touch(1, Vector2(3, game.screen.size.y / 2), true)
	check(game.which == 0, "a thumb on the very edge doesn't take over")
	await wait(0.8)
	check(at().x >= 4, "  it drives on: at %s" % at())
	await touch(1, Vector2(3, game.screen.size.y / 2), false)
	check(game.finger != null, "  nor does lifting the thumb stop it")
	await touch(0, sq(25), false)
	check(game.finger == null and game._way() == Vector2i.ZERO, "  lifting the finger does")
	# two fingers, and lifted in the other order
	await ground()
	await touch(0, sq(25), true)
	await touch(1, sq(2), true)
	await touch(0, sq(25), false)
	check(game.which == 1, "the newer of two fingers counts")
	await touch(1, sq(2), false)
	check(game.finger == null, "  and nothing is left held")
	# edges and corners
	for v in [Vector2(1, 1), Vector2(game.screen.size.x - 2, 1), Vector2(1, game.screen.size.y - 2), game.screen.size - Vector2(2, 2)]:
		await ground()
		p = game.pos
		await click(v, true, true, true)
		await until(still)
		check(game.scene == "play" and game.board.far(p, game.pos) <= 1, "a tap in the corner %s is one step at most" % v.round())
	# water, held
	await ground([[21, Board.WATER]])
	var had: int = game.hats
	await touch(0, sq(23), true)
	await wait(4.5)
	await until(still)
	check(game.hats == had - 1, "holding into water costs one hat: %d left" % game.hats)
	await slide(0, sq(23), sq(11))
	await wait(0.6)
	check(at().y < 2, "  and sliding another way sets off again")
	await touch(0, sq(11), false)
	# the system takes the finger away, as its own gestures do
	await ground()
	await touch(0, sq(25), true)
	await touch(0, sq(25), false, true)
	await until(still)
	p = game.pos
	await wait(0.8)
	check(game.pos == p and game.finger == null, "a touch the phone cancels is let go")


func _away():
	# the back gesture: a swipe from the edge, cancelled, then Back
	for from in ["play", "garage", "end"]:
		if from == "garage":
			game.home(false)
			game.garage(false)
		else:
			await ground()
			if from == "end":
				game._finish("Hooray!", "New road", "")
		await touch(0, Vector2(2, game.screen.size.y / 2), true)
		await slide(0, Vector2(2, game.screen.size.y / 2), Vector2(200, game.screen.size.y / 2))
		await touch(0, Vector2(200, game.screen.size.y / 2), false, true)
		game.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
		await wait(0.1)
		check(game.scene == "title" and game.finger == null, "the back gesture, from " + from)
	# a notification, or a call
	for what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		await ground()
		await wait(1.2)
		await touch(0, sq(25), true)
		await wait(0.2)
		game.notification(what)
		check(game.finger == null, "interrupted: the finger is let go")
		if what == NOTIFICATION_APPLICATION_PAUSED:
			check(get_tree().paused and not game.sound.music.playing and not game.sound.engine.playing, "  put away: paused, and no music or engine")
			check(game.sound.players.all(func(q): return not q.playing), "  nor anything else")
			var t: float = game.clock
			for i in 20:
				await get_tree().process_frame
			check(game.clock == t, "  and time stands still")
			game.notification(NOTIFICATION_APPLICATION_RESUMED)
			game.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
			await wait(0.6)
			check(not get_tree().paused and game.sound.music.playing and game.sound.engine.playing, "  back again: the music and the engine too")
		await until(still)
		var p: int = game.pos
		await slide(0, sq(25), sq(24))
		await wait(0.8)
		check(game.pos == p, "  and it doesn't drive by itself")
		await touch(0, sq(24), false)
	game.home(false)
	game.notification(NOTIFICATION_APPLICATION_PAUSED)
	game.notification(NOTIFICATION_APPLICATION_RESUMED)
	await wait(0.3)
	check(not game.sound.music.playing, "put away on the title: still quiet when it's back")
	# turned the other way up
	if opt.has("cut"):
		var was: Rect2 = game.hud.back.get_global_rect()
		game.screen.opt.cut = "0,0,90,0"
		await wait(0.8)
		await ground()
		check(game.hud.back.get_global_rect() != was and game.screen.safe.grow(1).encloses(game.hud.back.get_global_rect()), "turned the other way up, the buttons move clear of the camera")
		await snap("turned")
