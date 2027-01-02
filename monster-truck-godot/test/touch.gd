extends "res://test/kit.gd"
## Test only: a phone or tablet. Are the buttons big enough, apart, and clear of the camera and the corners? Then, with fingers
## only: a word, the quicksand, the tricks, a stunt job and the garage, with fingers that slide off, rest or get in each
## other's way, the back gesture, and being put away in mid-drive and mid-rescue.
## Give it a screen:  --windowed --resolution 2400x1080 ... -- phone=450 cut=90,0,0,0

const Jobs := preload("res://scripts/jobs.gd")
var mm := 1.0                            # units to a mm


## Where a place in the arena is on the screen
func on(x: float, y: float, up := 0.0) -> Vector2:
	return game.cam.unproject_position(Vector3((x - 1454.5) * 0.02, up, (y - 977) / 0.78 * 0.02))


func truck_at() -> Vector2:
	return game._on_truck()


func finger(at: Vector2):
	await touch(0, at, true)
	await wait(0.05)
	await touch(0, at, false)


func moving() -> bool:
	return Vector2(game.vx, game.vy).length() > 12.0


func stop():
	for i in 4:
		game._touch(i, Vector2.ZERO, false)
	put(1455, 1130)
	game.let_go()
	await wait(0.1)


func _ready():
	await open({show = {words = ["hat", "mud", "box"], n = 0.0, left = ["pig"]}, garage = {coins = 40.0}})
	if not game.screen.hand:
		print("give it phone=<dots to an inch>")
		get_tree().quit(1)
		return
	mm = opt.phone.to_float() / 25.4 / get_viewport().get_screen_transform().get_scale().x
	print("      %s, %.0f x %.0f mm, small=%s, safe %s, level %s" % [game.screen.size, game.screen.size.x / mm, game.screen.size.y / mm, game.screen.small, game.screen.safe, game.quality.level])
	await wait(0.6)
	await _menus()
	await _fingers()
	await _word()
	await _sand()
	await _jobs()
	await _garage()
	check(ear.clashes.is_empty(), "never two things said at once: %s" % [ear.clashes])
	check(ear.heard.all(func(h): return not "OK" in h), "nothing it said mentions OK")
	await finish()


## Every one big enough, clear of the edges, and apart from the others
func _buttons(what: String, all: Array, between := 3.0):
	var least := INF
	var apart := INF
	var clear := true
	for i in all.size():
		var r: Rect2 = all[i].get_global_rect()
		r = Rect2(r.get_center() - r.size / all[i].scale / 2, r.size / all[i].scale) if all[i].pivot_offset else r      # not as it swells
		least = minf(least, minf(r.size.x, r.size.y) / mm)
		clear = clear and game.screen.safe.grow(6).encloses(r)
		for j in i:
			var q: Rect2 = all[j].get_global_rect()
			q = Rect2(q.get_center() - q.size / all[j].scale / 2, q.size / all[j].scale) if all[j].pivot_offset else q
			var gap := Vector2(maxf(r.position.x - q.end.x, q.position.x - r.end.x), maxf(r.position.y - q.end.y, q.position.y - r.end.y))
			apart = minf(apart, maxf(gap.x, gap.y) / mm)
	check(least >= 8.9, "%s: the smallest is %.1f mm" % [what, least])
	check(clear, "  all clear of the camera, corners and edges")
	if all.size() > 1:
		check(apart >= between, "  at least %.1f mm apart" % apart)


func _menus():
	check(game.tapping and ear.heard[-1] == "Monster truck! Tap Play!", "touch is expected from the start: " + ear.heard[-1])
	_buttons("the title", game.hud.menus.title)
	await snap("t1_title")
	await finger(mid(game.hud.menus.title[0]))
	check(await until(func(): return game.scene == "play"), "a tap on Play")
	await wait(1.6)
	_buttons("play", [game.hud.back_btn, game.hud.trick])
	var b: Rect2 = game.hud.board.get_global_rect()
	check(b.position.x > game.hud.coins.get_global_rect().end.x and b.end.x < game.screen.size.x - game.screen.cut[2] and b.position.y >= game.screen.cut[1], "the word is clear of the coins and the camera")
	# nothing to read or reach is under anything
	for l in 3:
		game.lay_out(l, 0)
		await wait(0.9)
		for t in game.letters:
			var p: Vector2 = game.cam.unproject_position(t.node.global_position)
			var half: float = game.cam.unproject_position(t.node.global_position + Vector3(1.0, 0, 0) * 1.16 * game.tile_k).distance_to(p)
			var box := Rect2(p - Vector2.ONE * half, Vector2.ONE * half * 2)
			var free := game.screen.safe.encloses(box) as bool
			for c in [game.hud.board, game.hud.back_btn, game.hud.coins, game.hud.trick]:
				free = free and not c.get_global_rect().intersects(box)
			check(free, "  layout %d: %s is clear, and %.1f mm wide" % [l + 1, t.ch, half * 2 / mm])
	game.start_word(0, 0)
	await wait(1.2)


## How a finger drives, and what fingers mustn't do
func _fingers():
	await stop()
	game.told = false
	game.start_word(0, 0)
	var n: int = ear.heard.size()
	check(await until(func(): return ear.heard.slice(n).has("Tap where you want to drive!"), 12.0), "nobody drives: it says what to do")
	# held: it comes, follows, and stops when it's let go
	await stop()
	var at := on(2200, 1300)
	await touch(0, at, true)
	await wait(0.5)
	check(game.sx > 1500 and moving(), "it comes to a held finger")
	var to := on(1900, 700)
	for i in 10:
		await slide(0, at.lerp(to, i / 10.0), at.lerp(to, (i + 1) / 10.0))
		await wait(0.04)
	check(await until(func(): return Vector2(game.sx - 1900, (game.sy - 700) / 0.78).length() < 110, 6.0), "and follows as it slides: %d, %d" % [game.sx, game.sy])
	await touch(0, to, false)
	await wait(1.4)
	check(not moving() and game.target.is_empty(), "  and stops when it's let go")
	# let go on the way
	await stop()
	await touch(0, on(2500, 1130), true)
	await wait(0.7)
	await touch(0, on(2500, 1130), false)
	await wait(1.4)
	check(not moving() and game.sx < 2400, "let go on the way, it stops")
	# a tap sends it
	await stop()
	await finger(on(1100, 1400))
	check(await until(func(): return Vector2(game.sx - 1100, (game.sy - 1400) / 0.78).length() < 60, 6.0), "a tap sends it there")
	await wait(1.4)
	check(not moving(), "  and it stops")
	# taken by the truck itself, or just under it
	await stop()
	at = truck_at() + Vector2(0, 7.0 * mm)
	await touch(0, at, true)
	await wait(0.2)
	check(not moving(), "a finger just under the truck takes hold of it, and it stays")
	to = at + on(1900, 1130) - on(1455, 1130)
	for i in 10:
		await slide(0, at.lerp(to, i / 10.0), at.lerp(to, (i + 1) / 10.0))
		await wait(0.04)
	await wait(1.2)
	check(truck_at().distance_to(to) > 3.5 * mm and absf(game.sx - 1900) < 110, "  then leads it from there, without hiding it: %.1f mm away, at %d %d, truck %s finger %s" % [truck_at().distance_to(to) / mm, game.sx, game.sy, truck_at(), to])
	await touch(0, to, false)
	# the horn
	await stop()
	await wait(0.4)
	n = ear.heard.size()
	await finger(truck_at())
	await wait(0.8)
	check(ear.heard.slice(n).any(func(h): return h in ["hat", "hat."]) and not moving(), "a tap on the truck is the horn: %s" % [ear.heard.slice(n)])
	# a palm that was there first, or comes second
	await stop()
	var palm := Vector2(game.screen.size.x - 30, game.screen.size.y * 0.6)
	await touch(1, palm, true)
	await wait(0.1)
	await touch(0, on(1000, 1130), true)
	await wait(0.6)
	check(game.sx < 1400, "a palm resting first doesn't block a finger")
	await touch(0, on(1000, 1130), false)
	await wait(1.4)
	check(not moving(), "  and doesn't drive when the finger is lifted")
	await touch(1, palm, false)
	await stop()
	await touch(0, on(1000, 1130), true)
	await touch(1, palm, true)
	await wait(0.6)
	check(game.sx < 1400, "nor does one that comes second")
	await touch(1, palm, false)
	await wait(0.2)
	check(game.pilot == 0, "  or goes first")
	await touch(0, on(1000, 1130), false)
	# two fingers
	await stop()
	await touch(0, on(1000, 1130), true)
	await wait(0.3)
	await touch(1, on(2000, 1130), true)
	await wait(0.8)
	check(game.vx > 0, "of two fingers, the last one leads")
	await touch(1, on(2000, 1130), false)
	await wait(1.4)
	check(not moving(), "  and lifting it stops the truck, though the other is still down")
	await touch(0, on(1000, 1130), false)
	# off the edge of the screen: Android cancels it, or lifts it there
	await stop()
	await touch(0, on(2000, 1130), true)
	await wait(0.3)
	await slide(0, on(2000, 1130), Vector2(game.screen.size.x - 1, 500))
	await touch(0, Vector2(game.screen.size.x - 1, 500), false, true)
	await wait(1.4)
	check(not moving() and game.fingers.is_empty(), "a finger that slides off the screen leaves it standing")
	# put away in mid-drive
	await stop()
	await touch(0, on(2300, 1130), true)
	await wait(0.4)
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
	check(get_tree().paused and game.fingers.is_empty() and game.target.is_empty() and not game.sound.engine.playing, "put away in mid-drive: paused, quiet, and nothing held")
	var x: float = game.sx
	for i in 30:
		await get_tree().process_frame
	check(game.sx == x and not game.sound.engine.playing, "  and it stays so")
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_RESUMED)
	await wait(1.5)
	check(not get_tree().paused and not moving() and game.word == "hat" and game.scene == "play" and game.sound.engine.playing, "back again: the same word, standing still, with the engine on")
	# tricks
	await stop()
	await wait(0.3)
	game.shown = 0
	await finger(mid(game.hud.trick))
	check(not game.spin.is_empty(), "the button is a donut")
	await snap("t2_donut")
	await wait(1.6)
	await finger(mid(game.hud.trick))
	check(await until(func(): return not game.wheelie.is_empty(), 1.0), "  then a wheelie")
	check(await until(func(): return game.wheelie.is_empty(), 4.0), "  which comes down by itself")
	await wait(0.4)
	await finger(mid(game.hud.trick))
	check(await until(func(): return not game.flip.is_empty(), 1.0), "  then a flip")
	await wait(1.6)
	check(not moving() and game.target.is_empty(), "  and the truck doesn't drive to the button")


## A word, by taps on its letters alone. o is on a ramp.
func _word():
	game.start_word(0, 0)
	await wait(1.2)
	for i in game.word.length():
		var l = game.letters[i]
		if i == 0:
			put(l.x + 90, l.y + 60) if l.mode == "air" else put(1455, 1130)
		await wait(0.9 if i else 0.3)
		var p: Vector2 = game.cam.unproject_position(l.node.global_position)
		await finger(p + Vector2(0.9 * mm, -0.9 * mm))
		check(await until(func(): return game.got > i or game.scene != "play", 9.0), "a tap on %s%s is enough" % [l.ch, " in the air, from right beside the ramp" if l.mode == "air" and i == 0 else " in the air" if l.mode == "air" else ""])
		if i == 0:
			await snap("t3_word")
	check(await until(func(): return game.scene == "ready", 8.0), "the whole word, by finger")
	await wait(1.4)
	check(ear.heard.has("The big jump! Tap to go!"), "then: The big jump! Tap to go!")
	await finger(game.screen.size / 2)
	check(game.scene == "jump", "a tap jumps")
	await until(func(): return game.scene == "party")
	await wait(1.5)
	await finger(game.screen.size / 2)
	check(await until(func(): return game.scene == "play") and game.word == "mud", "and another goes on")
	# an air letter wherever it starts from
	var air = game.letters.filter(func(l): return l.mode == "air")
	await wait(1.0)
	if air.size():
		var l = air[0]
		for from in [[0, 260], [200, 0], [-60, -70], [0, 0]]:
			for other in game.letters:
				other.gone = other != l
			put(l.x + from[0], l.y + from[1])
			await wait(0.3)
			game.got = 0
			await touch(0, game.cam.unproject_position(l.node.global_position), true)
			check(await until(func(): return game.air and game.sz > 1.5, 7.0), "held on a letter above a ramp, from %s, it jumps" % [from])
			await touch(0, Vector2.ZERO, false)
			await until(func(): return not game.air, 4.0)
			await wait(0.3)


## Into the quicksand, hurry the crane, and be put away in the middle
func _sand():
	game.start_word(0, 0)
	await wait(1.0)
	var s = game.sand.at
	var coins: int = game.save.coins
	for round_ in 2:
		put(s.x + 300, s.y)
		await wait(0.3)
		var at := on(s.x, s.y)
		await touch(0, at, true)
		check(await until(func(): return game.sand.stuck, 5.0), "a finger on the quicksand leads it in")
		if round_ == 0:
			var t0: float = game.clock
			check(game.pilot == -1, "  and lets go of it there")
			await until(func(): return game.sand.t > 2.0)
			await touch(0, at, false)
			await finger(game.screen.size / 2)
			check(game.sand.stuck, "a tap hurries the crane")
			await snap("t4_sand")
			get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
			check(get_tree().paused and game.fingers.is_empty(), "put away in mid-rescue")
			for i in 20:
				await get_tree().process_frame
			get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_RESUMED)
			var secs := 0
			while game.sand.stuck and secs < 40:
				await finger(Vector2(game.screen.size.x * 0.6, game.screen.size.y * 0.7))
				await wait(0.25)
				secs += 1
			print("      tapped all along, it took %.1f s" % (game.clock - t0))
			check(not game.sand.stuck, "  and the rescue is finished afterwards")
			await wait(0.5)
			check(not moving(), "  and the taps haven't sent it anywhere")
		else:
			check(await until(func(): return not game.sand.stuck, 16.0), "held all the way, it's pulled out")
			await wait(1.5)
			check(not game.sand.stuck and not moving(), "  and isn't led straight back in")
			await touch(0, at, false)
	check(game.save.coins >= coins and game.word.length() > 0 and game.scene == "play", "no coins or word lost")
	# bash the wall
	var w = game.wall.at
	var smashed: int = game.wall.smashed
	put(w.x, w.y + 330 if w.y < 1000 else w.y - 330)
	await wait(0.3)
	var past: float = w.y - 250 if w.y < 1000 else w.y + 250
	await touch(0, on(w.x, clampf(past, 440, 1500)), true)
	check(await until(func(): return game.wall.smashed > smashed, 5.0), "a finger beyond the wall bashes through it")
	await touch(0, Vector2.ZERO, false)
	# the back gesture
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await wait(0.6)
	check(game.scene == "title", "the back gesture goes to the title")


func _jobs():
	await wait(0.5)
	await finger(mid(game.hud.menus.title[2]))
	check(await until(func(): return game.scene == "job" and game.stunts.phase == "do"), "a tap opens the stunt jobs")
	await wait(4.0)
	check(ear.heard[-1] == "Tap a word to hear its sounds.", "says: " + ear.heard[-1])
	var s = game.hud.sentence
	var b: Rect2 = s.board.get_global_rect()
	for i in Jobs.JOBS.size():
		game.stunts.open(i)
		await wait(0.3)
		b = s.board.get_global_rect()
		check(b.position.x > game.hud.coins.get_global_rect().end.x and b.end.x < game.screen.size.x - game.screen.cut[2], "  job %d fits beside the coins, at %.2f" % [i + 1, s.board.scale.x])
	game.stunts.open(0)
	await wait(1.6)
	await snap("t5_job")
	for i in 3:
		var w: Rect2 = s.words[i].rect
		await finger(s.board.get_global_transform() * (s.card.position + Vector2(w.get_center().x, s.card.size.y * [0.1, 0.5, 0.98][i])))
		check(game.stunts.picked == i, "a tap above, on or below a word sounds it: %d" % game.stunts.picked)
		await wait(0.2)
	await wait(1.0)
	await finger(on(1455, 1400))
	check(not game.stunts.helping(), "a tap on the ground closes the help")
	await until(func(): return not moving(), 4.0)
	for t in game.stunts.things:
		if t.right:
			await finger(game.cam.unproject_position(t.node.global_position + Vector3(0, 0.8, 0)))
			check(await until(func(): return game.stunts.phase == "won", 9.0), "a tap on the drum hits it")
			break
	await wait(2.5)
	await snap("t6_won")
	await until(func(): return not ear.busy(), 6.0)
	await finger(mid(s.card))
	check(await until(func(): return game.stunts.at == 1 and game.stunts.phase == "do", 4.0), "a tap on the finished sentence goes on")
	await finger(mid(game.hud.back_btn))
	await finger(mid(game.hud.back_btn))
	await wait(0.6)
	check(game.scene == "title", "the back button")


func _garage():
	var sh = game.hud.shelf
	await finger(mid(game.hud.menus.title[1]))
	check(await until(func(): return game.scene == "garage"), "a tap opens the garage")
	await wait(1.0)
	var all := []
	for r in sh.items:
		for it in r:
			if it[0].visible:
				all.append(it[0])
	_buttons("the garage", all + [game.hud.back_btn], 3.0 if game.screen.size.x / mm > 130 else 1.0)
	_buttons("  the arrows", sh.more.filter(func(m): return m.visible) + [game.hud.back_btn])
	for m in sh.more.filter(func(m): return m.visible):
		var apart := INF
		for p in all:
			var q: Rect2 = p.get_global_rect()
			var r: Rect2 = m.get_global_rect()
			apart = minf(apart, maxf(maxf(r.position.x - q.end.x, q.position.x - r.end.x), maxf(r.position.y - q.end.y, q.position.y - r.end.y)) / mm)
		check(apart >= 3.0, "  which are %.1f mm from the things" % apart)
	await snap("t7_garage")
	var coins: int = game.save.coins
	# dragging scrolls, and neither tries nor buys
	var from := mid(sh.items[1][3][0])
	var was := [game.row, game.col]
	await touch(0, from, true)
	for i in 12:
		await slide(0, from - Vector2(0, i * sh.pitch / 8.0), from - Vector2(0, (i + 1) * sh.pitch / 8.0))
	await touch(0, from - Vector2(0, sh.pitch * 1.5), false)
	await wait(0.6)
	check(sh.first > 0 and was == [game.row, game.col] and game.save.coins == coins, "dragging scrolls to row %d, and picks nothing" % (sh.first + 1))
	for i in 6:
		await finger(mid(sh.more[0]))
		await wait(0.1)
	check(sh.first == 0, "the arrow scrolls back")
	# a sideways slide over a thing isn't a tap
	from = mid(sh.items[0][1][0])
	await touch(0, from, true)
	await slide(0, from, from + Vector2(9 * mm, 0))
	await touch(0, from + Vector2(9 * mm, 0), false)
	check(was == [game.row, game.col], "a finger that slid picks nothing")
	# trying and buying
	await finger(mid(sh.items[0][1][0]))
	await finger(mid(sh.items[0][1][0]))
	await finger(mid(sh.items[0][1][0]))
	await wait(0.6)
	check([game.row, game.col] == [0, 1] and game.save.coins == coins and game.truck.pattern == "flames" and sh.buy.visible, "a tap tries the flames on, and more taps don't buy them")
	_buttons("  Buy", [sh.buy, game.hud.back_btn])
	await snap("t8_try")
	await finger(mid(sh.buy))
	await wait(0.6)
	check(game.save.coins == coins - 15 and game.save.look.pattern == "flames" and not sh.buy.visible, "the button buys them: %d coins left" % game.save.coins)
	await finger(mid(sh.board))
	await wait(0.3)
	check(game.save.coins == coins - 15, "  and only once")
	await finger(mid(sh.items[0][0][0]))
	await wait(0.4)
	check(game.save.look.pattern == "plain" and game.save.coins == coins - 15, "a tap puts on one that's theirs, for nothing")
	await finger(mid(sh.items[0][7][0]))
	await wait(0.4)
	await finger(mid(sh.buy))
	await wait(0.4)
	check(game.save.coins == coins - 15 and ear.heard[-1].to_lower().begins_with("spell more words to get this one"), "too dear: " + ear.heard[-1])
	await wait(0.6)
	await finger(mid(game.hud.back_btn))
	await wait(0.6)
	check(game.scene == "title" and game.save.look.pattern == "plain" and game.truck.pattern == "plain", "back to the title, as it was")
	await wait(0.3)
	# a remote's words come back with a remote, and go again
	await key(KEY_RIGHT, true)
	await key(KEY_RIGHT, false)
	await get_tree().process_frame
	check(not game.tapping, "an arrow key means a remote")
	await finger(Vector2(game.screen.size.x / 2, game.screen.size.y * 0.45))
	check(game.tapping, "and a touch a finger")
