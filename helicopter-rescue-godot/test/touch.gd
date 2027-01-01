extends "res://test/kit.gd"
## Test only: a phone or tablet. Are the buttons big enough, apart, and clear of the camera and the corners? Then whole rescues
## with fingers only, fingers that slide off, rest or get in each other's way, what's said, the back gesture, and being put
## away in mid-flight. Give it a screen:  --windowed --resolution 2400x1080 ... -- phone=450 cut=90,0,0,0

const Lines := preload("res://scripts/lines.gd")
var mm := 1.0                            # units to a mm


## Where a place on the stage is on the screen
func on(px: float, py: float) -> Vector2:
	return game.cam.unproject_position(game.spot(px, py))


func finger_tap(at: Vector2):
	await touch(0, at, true)
	await wait(0.05)
	await touch(0, at, false)


func still() -> bool:
	return absf(game.v) < 3.0 and absf(game.vy) < 3.0


## In the air with nothing in the way, and at least one animal waiting
func play_(x := 800.0):
	for i in 12:
		game._touch(i, Vector2.ZERO, false)
	if game.scene != "title":
		game.home(false)
	await wait(0.5)
	await finger_tap(mid(game.hud.play))
	await until(func(): return game.need.size() > 0)
	game.hz_next = game.clock + 999.0
	game.x = x
	game.v = 0.0
	await wait(1.0)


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
	await _round()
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
		if all[i].has_meta("tw"):        # not while it swells
			r = Rect2(r.get_center() - r.size / all[i].scale / 2, r.size / all[i].scale)
		least = minf(least, minf(r.size.x, r.size.y) / mm)
		clear = clear and game.screen.safe.grow(1).encloses(r)
		for j in i:
			var q: Rect2 = all[j].get_global_rect()
			var gap := Vector2(maxf(r.position.x - q.end.x, q.position.x - r.end.x), maxf(r.position.y - q.end.y, q.position.y - r.end.y))
			apart = minf(apart, maxf(gap.x, gap.y) / mm)
	check(least >= 8.9, "%s: the smallest is %.1f mm" % [what, least])
	check(clear, "  all clear of the camera, corners and edges")
	if all.size() > 1:
		check(apart >= 3.0, "  at least %.1f mm apart" % apart)


func _sizes():
	check(game.tapping and game.hud.tip.text == "Tap to play", "touch is expected from the start")
	_buttons("the title", [game.hud.play, game.hud.music])
	check(game.hud.tip.get_global_rect().size.y / mm > 3.0 and game.screen.safe.grow(1).encloses(Rect2(mid(game.hud.tip), Vector2.ONE * game.hud.tip.size.y / 2)), "  the words under them")
	await snap("title")
	await finger_tap(mid(game.hud.music))
	check(not game.music_on, "a tap turns the music off")
	await snap("title-music")
	await finger_tap(mid(game.hud.music))
	check(game.music_on, "  and on")
	# what's drawn reaches every edge, and a place on the screen is where the game thinks it is
	check(game._under(on(400, 500)).distance_to(Vector2(400, 500)) < 2.0, "a finger points at what's under it")
	var a: Vector2 = game._stage(Vector2.ZERO, game.WIDE)
	var b: Vector2 = game._stage(game.screen.size, game.WIDE)
	check(a.x <= 1 and b.x >= 1599 and a.y <= 1 and b.y >= 899, "the whole stage is in sight: %s to %s" % [a.round(), b.round()])


## A whole round, with one finger: a tap sends it there, a held finger leads it, and a tap on the animal does the rest
func _round():
	await wait(0.5)
	ear.heard.clear()
	await finger_tap(mid(game.hud.play))
	check(game.scene == "play" and ear.heard[-1] == Lines.FLY_TAP, "Play: " + ear.heard[-1])
	_buttons("the way back", [game.hud.back])
	var k: String = game.place.key
	var inside := true
	for i in 5:
		await until(func(): return game.need.size() > 0 and game.state == "fly")
		game.hz_next = game.clock + 999.0           # a bump is tried below
		var n = game.need[0]
		inside = inside and game.screen.safe.has_point(on(n.x, n.top)) and game.screen.safe.has_point(on(n.x, 800))
		if i == 0:
			await until(func(): return game.nags == 1, 25)
			check(ear.heard[-1] == Lines.FLY_NAG_TAP, "nobody flies: " + ear.heard[-1])
			await snap("nag")
		if i % 2 == 0:
			await finger_tap(on(n.x, 760))          # the animal itself, from wherever it is
			if game.state == "fly":
				check(await until(func(): return absf(game.x - n.x) < 60 and still(), 8), "a tap on a far animal flies there")
		else:
			var from := on(game.x, game.y)          # drag the helicopter there, without hurrying
			var to := on(n.x, 260)
			await touch(0, from, true)
			for j in 15:
				await slide(0, from, from.lerp(to, (j + 1) / 15.0))
				await wait(0.05)
			check(await until(func(): return absf(game.x - n.x) < 60 and still(), 8), "dragged, it follows the finger")
			await touch(0, to, false)
			check(game.state == "fly", "  and letting go doesn't let the line down: %s, %d from it, dizzy %.1f" % [game.state, game.x - n.x, game.dizzy - game.clock])
		await wait(0.3)
		if i == 0:
			check(game.hud.caption.text == "Tap the animal!" and ear.heard.has(Lines.PRESS_TAP), "over it: " + ear.heard[-1])
			await snap("near")
			var b: Rect2 = game.hud.bubbles[n.bubble].get_global_rect()
			var tip: Vector2 = game.cam.unproject_position(game.mark.position)
			check(game.mark.visible and game.hud.bubbles[n.bubble].visible and tip.x + 40 * 1.2 < b.position.x, "the arrow and the bubble are clear of each other, by %d" % (b.position.x - tip.x - 48))
			check(b.end.x < game.screen.safe.end.x, "  and the bubble is all in sight")
		if i == 2:
			await finger_tap(on(game.x, game.y))    # the helicopter will do as well
		else:
			await finger_tap(on(n.x + 60, 800))     # not very exactly
		check(game.state == "drop" and game.lock != null, "a tap lets the line down to the animal")
		if i == 0:
			await until(func(): return game.heli.length > 300)
			await snap("line")
		await until(func(): return game.state == "carry")
		if i == 0:
			await wait(0.5)
			await snap("carry")
		if i % 2 == 0:
			await finger_tap(on(1400, 700))         # the shelter
		else:
			await touch(0, on(1450, 800), true)     # or held, low down
		check(await until(func(): return game.state == "deliver", 8), "  and carries it to the shelter")
		if i == 0:
			await wait(1.25)
			await snap("lower")
		await touch(0, on(1450, 800), false)
		await until(func(): return game.state in ["fly", "party"])
		if i < 4:
			await wait(0.6)
			check(still(), "  then it waits: %d, %d, bumps %d, %s" % [game.v, game.vy, game.hits, game.state])
		if i == 2:
			game.hz_next = 0.0
			await until(func(): return game.bang.visible, 8)
			await wait(0.5)
			var v: Vector2 = game.cam.unproject_position(game.bang.position)
			check(game.screen.safe.encloses(Rect2(v, Vector2.ZERO).grow(80)) and not game.hud.back.get_global_rect().grow(70).has_point(v), "the warning is clear of the camera, the edge and the way back: %s" % v)
			await snap("warning")
			game.warn = {}
	check(inside, "every animal is where a finger can reach it")
	check(game.state == "party", "five safe: the party")
	await wait(1.5)
	await snap("party")
	check(await until(func(): return game.place.key != k and game.state == "fly", 25), "and the next place")
	var bad_words := RegEx.create_from_string("\\bOK\\b|[Aa]rrow|[Rr]emote|[Pp]ress")
	check(bad_words.search(" ".join(ear.heard)) == null, "nothing is said about OK, arrows or a remote")
	var all := {}
	for l in Lines.every():
		all[l] = 1
	check(ear.heard.all(func(l): return all.has(l)), "every line is in lines.gd")
	await finger_tap(mid(game.hud.back))
	check(game.scene == "title", "the way back")


func _fingers():
	# held, and let go of in the middle
	await play_(300)
	await touch(0, on(1300, 300), true)
	await wait(1.0)
	check(game.v > 400 and game.y > 200, "held, it comes to the finger: %d, %d" % [game.v, game.vy])
	await touch(0, on(1300, 300), false)
	await until(still)
	check(game.x < 1100, "let go of, it stops: at %d" % game.x)
	# a finger that slides off the screen
	await touch(0, on(600, 300), true)
	for i in 8:
		await slide(0, on(600, 300), on(600, 300).lerp(Vector2(0, 700), (i + 1) / 8.0))
	await touch(0, Vector2(0, 700), false)
	await until(still)
	var x: float = game.x
	await wait(1.0)
	check(game.x > 400 and absf(game.x - x) < 5 and game.pilot == -1, "slid off the edge, it stops: at %d" % game.x)
	# a palm is resting already
	await play_(800)
	var palm := Vector2(game.screen.size.x * 0.8, game.screen.size.y - 90)
	await touch(5, palm, true)
	await until(func(): return game.x > 900)
	await touch(0, on(300, 300), true)
	check(game.pilot == 0 and await until(func(): return game.x < 400, 6), "a finger takes over from a resting palm")
	await touch(0, on(300, 300), false)
	await until(still)
	x = game.x
	await slide(5, palm, palm + Vector2(2, 1) * mm)      # a palm is never quite still
	await wait(1.0)
	check(absf(game.x - x) < 5, "  and when it goes up, the palm doesn't fly")
	await touch(5, palm, false)
	# a palm that comes down while a finger is leading it
	await play_(300)
	var at := on(500, 300)
	await touch(0, at, true)
	await touch(5, palm, true)
	for i in 10:
		await slide(0, at, at + Vector2(10, 0) * mm * (i + 1) / 10.0)
		await wait(0.03)
	check(game.pilot == 0, "a palm that comes down later loses it as soon as the finger moves")
	await touch(5, palm, false)
	check(game.pilot == 0, "  and lifting the palm changes nothing")
	await touch(0, at, false)
	check(game.pilot == -1 and game.target_x == null and game.fingers.is_empty(), "  nothing is left held")
	# a thumb on the very edge
	await touch(0, on(900, 300), true)
	await touch(1, Vector2(3, game.screen.size.y / 2), true)
	check(game.pilot == 0, "a thumb on the very edge doesn't take over")
	await touch(1, Vector2(3, game.screen.size.y / 2), false)
	check(game.pilot == 0, "  nor does lifting it stop anything")
	await touch(0, on(900, 300), false)
	# one thumb flies and the other taps the animal
	await play_(800)
	var n = game.need[0]
	game.x = n.x
	await touch(0, on(n.x, 260), true)
	await wait(0.3)
	await touch(1, on(n.x, 760), true)
	check(game.state == "drop" and game.lock != null, "two thumbs: one flies, and the other lets the line down")
	await touch(1, on(n.x, 760), false)
	await touch(0, on(n.x, 260), false)
	await until(func(): return game.state == "carry")
	await wait(0.8)
	check(still() and absf(game.x - n.x) < 20, "  and it waits with the animal")
	# the bubble stands for the animal, even at its far end
	await play_(800)
	n = game.need[0]
	game.x = n.x - 500.0 if n.x > 800 else n.x + 500.0
	await wait(0.2)
	var b: Rect2 = game.hud.bubbles[n.bubble].get_global_rect()
	await finger_tap(Vector2(b.end.x - 8, b.get_center().y))
	check(await until(func(): return absf(game.x - n.x) < 20 and still(), 8), "a tap on the bubble flies to the animal")
	await wait(0.4)
	b = game.hud.bubbles[n.bubble].get_global_rect()
	await finger_tap(Vector2(b.end.x - 8, b.get_center().y))
	check(game.state == "drop" and game.lock != null, "  and another lets the line down")
	await until(func(): return game.state == "carry")
	# a bump takes the helicopter away from the finger only for a moment
	await play_(300)
	await touch(0, on(1100, 300), true)
	await wait(0.3)
	game.dizzy = game.clock + 1.0
	game.target_x = null
	check(await until(func(): return absf(game.x - 1100) < 25, 8), "after a bump it comes back to a finger that's still there")
	await touch(0, on(1100, 300), false)
	# taken away by the system, as its own gestures do
	await touch(0, on(200, 300), true)
	await touch(0, on(200, 300), false, true)
	x = game.x
	await wait(1.0)
	check(absf(game.x - x) < 15, "a touch the phone cancels goes nowhere")
	# the helicopter under the way back
	await play_(150)
	await finger_tap(on(game.x + 25, game.y + 25))
	check(game.scene == "play" and game.state == "drop", "a tap on the helicopter, when it's at the way back, doesn't leave")
	await until(func(): return game.state == "fly")
	# edges and corners
	for v in [Vector2(game.screen.size.x - 2, 1), Vector2(1, game.screen.size.y - 2), game.screen.size - Vector2(2, 2)]:
		await finger_tap(v)
		await wait(0.1)
		check(game.scene == "play", "a tap in the corner %s does no harm" % v.round())


func _away():
	# the back gesture: a swipe from the edge, cancelled, then Back
	for from in ["fly", "carry"]:
		await play_(800)
		if from == "carry":
			var n = game.need[0]
			game.x = n.x
			await wait(0.1)
			await finger_tap(on(n.x, 760))
			await until(func(): return game.state == "carry")
		var edge := Vector2(2, game.screen.size.y / 2)
		await touch(0, edge, true)
		await slide(0, edge, Vector2(200, edge.y))
		await touch(0, Vector2(200, edge.y), false, true)
		game.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
		await wait(0.1)
		check(game.scene == "title" and game.pilot == -1 and game.target_x == null, "the back gesture, from " + from)
	# a notification, or a call
	for what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		await play_(800)
		var n = game.need[0]
		game.x = n.x
		await wait(0.1)
		await finger_tap(on(n.x, 760))
		await until(func(): return game.state == "carry")
		game.saved = 2
		await wait(0.3)
		await touch(0, on(200 if n.x > 600 else 1100, 300), true)
		await wait(0.4)
		check(absf(game.v) > 50, "in mid-flight, with an animal")
		game.notification(what)
		check(game.pilot == -1 and game.target_x == null, "interrupted: the finger is let go")
		if what == NOTIFICATION_APPLICATION_PAUSED:
			check(get_tree().paused and not game.sound.music.playing and not game.sound.rotor.playing, "  put away: paused, and no music or rotor")
			check(game.sound.players.all(func(q): return not q.playing) and not game.speech.busy(), "  nor anything else")
			var t: float = game.clock
			for i in 20:
				await get_tree().process_frame
			check(game.clock == t, "  and time stands still")
			game.notification(NOTIFICATION_APPLICATION_RESUMED)
			game.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
			await wait(0.6)
			check(not get_tree().paused and game.sound.music.playing and game.sound.rotor.playing, "  back again: the music and the rotor too")
		await until(still)
		var x: float = game.x
		await slide(0, on(800, 300), on(1000, 300))
		await wait(0.8)
		check(absf(game.x - x) < 5, "  it doesn't fly by itself")
		check(game.scene == "play" and game.state == "carry" and game.heli.cargo != null and game.saved == 2, "  and nothing is lost: still carrying, two saved")
		await touch(0, on(800, 300), false)
		await finger_tap(on(1400, 700))
		check(await until(func(): return game.saved == 3, 10), "  and the rescue goes on")
	game.home(false)
	game.notification(NOTIFICATION_APPLICATION_PAUSED)
	game.notification(NOTIFICATION_APPLICATION_RESUMED)
	await wait(0.6)
	check(not game.sound.music.playing and not game.sound.rotor.playing, "put away on the title: still quiet when it's back")
	# turned the other way up
	if opt.has("cut") and opt.cut != "0,0,0,0":
		await play_()
		var was: Rect2 = game.hud.back.get_global_rect()
		var c: PackedStringArray = opt.cut.split(",")
		game.screen.opt.cut = ",".join([c[2], c[1], c[0], c[3]])
		await wait(0.8)
		check(game.hud.back.get_global_rect() != was and game.screen.safe.grow(1).encloses(game.hud.back.get_global_rect()), "turned the other way up, the buttons move clear of the camera")
		await snap("turned")
