extends "res://test/kit.gd"
## Test only: a phone or a tablet. Are the buttons big enough, apart, and clear of the camera and the corners? Can every square that
## has to be counted be seen? Then a whole round with a finger alone, fingers that slide off, rest or get in each other's way, what's
## said, the back gesture, and being put away in the middle of a shot.
## Give it a screen:  --windowed --resolution 2400x1080 ... -- phone=450 cut=90,0,0,0 [course=1] [only=gaps|trails|sizes|round|words|fingers|away]

var mm := 1.0                            # units to a mm
var red := INF                           # the closest any button has been to the red one, in mm
var seen := {}                           # everything written on the screen


func _process(dt):
	super(dt)
	if is_instance_valid(game) and game.scr != "boot" and game.hud:
		for l: Label in game.hud.root.find_children("*", "Label", true, false):
			if l.is_visible_in_tree():
				seen[l.text] = 1


func _ready():
	await open()
	if not game.screen.hand:
		print("give it phone=<dots to an inch>")
		get_tree().quit(1)
		return
	mm = opt.phone.to_float() / 25.4 / get_viewport().get_screen_transform().get_scale().x
	print("      %s, %.0f x %.0f mm, small=%s, safe %s" % [game.screen.size, game.screen.size.x / mm, game.screen.size.y / mm, game.screen.small, game.screen.safe])
	check(ear.heard[0][0] == "Counting golf! Tap to play.", "it opens with: " + ear.heard[0][0])
	for part in ["gaps", "trails", "sizes", "round", "words", "fingers", "away"]:
		if opt.get("only", part) == part:
			print("---- ", part)
			await call("_" + part)
	finish()


func here(c: Control) -> Rect2:
	return c.get_global_transform() * Rect2(Vector2.ZERO, c.size)


## How far apart two buttons must be, in mm. A wrong tap on the red one can't be undone.
func _room(a: String, b: String) -> float:
	return 4.5 if "hit" in [a, b] else 3.0


## Every one big enough, clear of the edges, and apart from the others
func _buttons(where: String):
	var all: Array = game.hud.spots.filter(func(s): return is_instance_valid(s[1]) and s[1].is_visible_in_tree())
	var least := INF
	var tight := ["", INF]                   # the two that are closest
	var fine := true
	for i in all.size():
		var r: Rect2 = here(all[i][1]) if all[i][0] != "say" else game.hud.bub_at()
		if all[i][0] != "say":               # the bubble only says it again, and so does the mole under it
			least = minf(least, minf(r.size.x, r.size.y) / mm)
			if not game.screen.safe.grow(3).encloses(r):
				fine = false
				print("      ", all[i][0], " isn't clear of the edges: ", r)
		for j in i:
			var q: Rect2 = here(all[j][1]) if all[j][0] != "say" else game.hud.bub_at()
			var gap := maxf(maxf(r.position.x - q.end.x, q.position.x - r.end.x), maxf(r.position.y - q.end.y, q.position.y - r.end.y)) / mm
			var two := "%s and %s" % [all[j][0], all[i][0]]
			if gap < _room(all[i][0], all[j][0]):
				fine = false
				print("      too close: %s, %.1f mm" % [two, gap])
			if gap < tight[1]:
				tight = [two, gap]
			if "hit" in [all[i][0], all[j][0]]:
				red = minf(red, gap)
	check(least >= 9.0 and fine, "%s: %s, the smallest is %.1f mm%s" % [where, all.map(func(s): return s[0]), least, "" if tight[1] == INF else ", the closest are %s, %.1f mm" % tight])


func square(c: Vector2i) -> Rect2:
	var r := Rect2(game.cam.unproject_position(Vector3(c.x - 0.45, 0, c.y - 0.45)), Vector2.ZERO)
	for o in [[0.45, -0.45], [-0.45, 0.45], [0.45, 0.45]]:
		r = r.expand(game.cam.unproject_position(Vector3(c.x + o[0], 0, c.y + o[1])))
	return r


## The squares a child may want to count: none under anything, and all where a finger can reach
func _squares(where: String):
	var b: Vector2i = game.pos[game.turn]
	var cells := {}
	if game.step == "num":
		for i in range(0, game.far + 1):
			cells[game.trail_at(i)] = 1
	else:
		var d: Vector2i = game.g.H - b
		for i in range(0, absi(d.x) + 1):
			cells[b + Vector2i(i * signi(d.x), 0)] = 1
			cells[b + Vector2i(i * signi(d.x), d.y)] = 1
		for i in range(0, absi(d.y) + 1):
			cells[b + Vector2i(0, i * signi(d.y))] = 1
			cells[b + Vector2i(d.x, i * signi(d.y))] = 1
	var over: Array = [game.hud.back_btn, game.hud.holes, game.hud.look, game.hud.go, game.hud.hit_it, game.hud.plus, game.hud.minus] + game.hud.pills + game.hud.cards.map(func(c): return c[0])
	over = over.filter(func(c): return c.is_visible_in_tree()).map(func(c): return [c, here(c)])
	if game.hud.bub.visible:
		over.append([game.hud.bub, game.hud.bub_at()])
	var least := INF
	var hidden := []
	for c in cells:
		var r := square(c)
		least = minf(least, r.size.x / 0.9 / mm)
		if not game.screen.safe.encloses(r):
			hidden.append([c, "the edge"])
		for o in over:
			if o[1].intersects(r):
				hidden.append([c, o[0].get_index(), o[1], r])
	check(hidden.is_empty() and least >= 4.8, "%s, %s: %d squares to count, all in view, %.1f mm wide at least %s" % [game.g.title, where, cells.size(), least, hidden if hidden else ""])


func settle():
	await wait(game.SETTLE + 0.25)


## Every screen with buttons, without the long way round every hole
func _gaps():
	await settle()
	_buttons("the title")
	game.players = 2
	game.to_golfers(0)
	await settle()
	_buttons("the golfers")
	game.to_courses()
	await settle()
	_buttons("the courses")
	var three: String = game.LV.text
	var first: int = three.find("\n## Course:")
	var fourth := three.substr(first, three.find("\n## Course:", first + 5) - first).replace("Daisy Meadow", "Muddy Meadow")
	game._use_levels(game._read(three + "\n" + fourth))
	check(game.LV.courses.size() == 4, "a fourth course")
	game.to_courses()
	await settle()
	_buttons("four courses")
	await snap("g-four")
	game._use_levels(game._read(three))
	for h in 3:
		var S: Vector2i = game.LV.courses[h].holes[1].S
		game.home()
		await settle()
		await begin_at(h, 1, [S, S])
		await wait(1.2)
		_buttons("aiming")
		await snap("g-aim-%d" % h)
		game.aim_ok()
		await wait(1.0)
		_buttons("the clubs")
		await snap("g-club-%d" % h)
		game.csel_club = 2
		game.club_ok()
		await wait(1.0)
		_buttons("counting")
		await snap("g-num-%d" % h)
		game.home()
		await settle()
		_buttons("the title, with a game to carry on")
	print("      the nearest button to the red one: %.1f mm" % red)


func _sizes():
	await settle()
	_buttons("the title")
	game.players = 2
	game.to_golfers(0)
	await settle()
	_buttons("the golfers")
	game.to_courses()
	await settle()
	_buttons("the courses")
	for c in 3:
		for h in 3:
			for who in [1, 2]:
				var S: Vector2i = game.LV.courses[c].holes[h].S
				await begin_at(c, h, [S, S].slice(0, who), {score = [[1, 2, 3].slice(0, h) + [5], [1, 2, 3].slice(0, h) + [4]].slice(0, who)})
				await wait(1.2)
				_squares("aiming, %d" % who)
				if h == 0:
					_buttons("aiming")
				if who == 1:
					await snap("aim-%d%d" % [c, h])
				game.aim_ok()
				await wait(1.0)
				_squares("picking a club, %d" % who)
				if h == 0:
					_buttons("the clubs")
				if who == 2:
					await snap("club-%d%d" % [c, h])
				game.csel_club = 2
				game.club_ok()
				await wait(1.0)
				_squares("counting, %d" % who)
				if h == 0:
					_buttons("counting")
				game.num_set(game.far)
				await wait(1.2)
				await snap("num-%d%d-%d" % [c, h, who])
	game.home()


## From every other square of every hole, every way: the whole trail is in view, and well away from the red button. size is how
## wide the smallest square is.
func _trails():
	var tried := 0
	var bad_ := bad
	var near := INF
	var size := INF
	var all := 0.0
	var button := Rect2(game.hud.hit_it.position, game.hud.hit_it.size)
	for c in 3:
		for h in 3:
			await begin_at(c, h, [game.LV.courses[c].holes[h].S])
			for y in range(0, game.g.h, 2):
				for x in range(0, game.g.w, 2):
					for d in game.Levels.DIRS:
						game.pos[0] = Vector2i(x, y)
						game.aim = d
						game.far = mini(10, game.edge_n(game.pos[0], d))
						if game.far == 0:
							continue
						var v: Vector3 = game.trail_cam(1, Vector3())
						game.cam_set(v)
						tried += 1
						all += v.z
						for i in range(0, game.far + 1):
							var t: Vector2i = game.trail_at(i)
							var p: Vector2 = game.on_page(Vector3(t.x, 0, t.y))
							if not game.screen.safe.grow(-40).has_point(p) or v.z < 0.7:
								check(false, "%s from %s %s: %s at zoom %.2f" % [game.g.title, game.pos[0], d, p, v.z])
							var r := square(t)
							size = minf(size, r.size.x / 0.9 / mm)
							var off := maxf(maxf(r.position.x - button.end.x, button.position.x - r.end.x), maxf(r.position.y - button.end.y, button.position.y - r.end.y)) / mm
							near = minf(near, off)
	check(bad == bad_, "%d trails from everywhere on every hole are in view, the smallest square %.2f mm, zoom %.4f on average" % [tried, size, all / tried])
	check(near >= 4.5, "and no square to count is nearer the red button than %.1f mm" % near)
	game.home()


## A shot with a finger
func finger_shot(d: String, club: String, n: int):
	await wait(0.5)
	await settle()
	if game.aim != d:
		await poke(page(game.pos[game.turn] + game.Levels.DIRS[d] * 2))
		check(game.aim == d and game.step == "aim", "a tap points the arrow %s" % d)
	await poke(place("go"))
	await settle()
	if game.step == "club":
		await poke(place("card%d" % game.Levels.BAG.find(club)))
		await settle()
	check(game.step == "num", "counting, with the %s" % game.club.n)
	if n > game.near:
		await poke(page(game.trail_at(n)))
	check(game.num == n, "a tap on square %d counts to it: %d" % [n, game.num])
	await wait(0.3)
	await poke(place("hit"))
	check(game.step == "busy", "the red button hits")


func _round():
	game.home()
	await settle()
	await poke(place("menu0" if game.items[0] == "one" else "menu1"))
	await settle()
	check(game.scr == "golfers", "a tap on 1 player")
	await snap("p-golfers")
	await poke(place("frame2"))
	await until(func(): return game.scr == "courses")
	check(game.who[0] == "rabbit", "a tap picks the rabbit")
	await settle()
	await snap("p-courses")
	await poke(place("frame%s" % opt.get("course", "0")))
	for h in 3:
		await until(func(): return game.step == "intro" and game.hi == h)
		await wait(1.0)
		await settle()
		await poke(game.screen.size / 2)
		check(game.step == "aim", "a tap skips the look round")
		var way: Array = plan(game.g, game.g.S)
		for s in way:
			await finger_shot(s[0], s[1], s[2])
			await wait(1.3)
			if h == 0:
				await snap("p-shot")
			await turn()
		check(game.step == "holeEnd" and game.holed[0], "%s is done with a finger" % game.g.title)
		await wait(1.4)
		_buttons("the sheet")
		await snap("p-sheet-%d" % h)
		await poke(place("next"))
	check(game.step == "roundEnd", "the prizes")
	await wait(2.0)
	_buttons("the prizes")
	await snap("p-prizes")
	await poke(place("next"))
	check(game.scr == "title", "and back to the title")


func _words():
	var from: int = ear.heard.size()
	await begin_at(0, 0, [Vector2i(2, 2)])
	await settle()
	await wait(0.8)
	await poke(place("look"))
	await wait(1.0)
	check(game.step == "look", "the eye shows the whole hole")
	await snap("p-look")
	await poke(game.screen.size / 2)
	check(game.step == "aim", "and a tap ends it")
	await settle()
	for k in [1, 2]:
		game.last_in = game.clock - 21.0
		ear.until = 0
		await wait(0.1)
	check(ear.heard[-1][0].ends_with("To see the whole hole, tap the eye."), ear.heard[-1][0])
	await poke(place("go"))
	await settle()
	game.last_in = game.clock - 21.0
	ear.until = 0
	await wait(0.1)
	check(ear.heard[-1][0] == "Tap the club you want.", ear.heard[-1][0])
	await poke(place("card1"))
	check(ear.heard[-1][0] == "Iron! Count the squares to the flag! Then tap the red button to hit.", ear.heard[-1][0])
	await settle()
	game.last_in = game.clock - 21.0
	ear.until = 0
	await wait(0.1)
	check("Tap a square to count to it. Then tap the red button to hit." in ear.heard[-1][0], ear.heard[-1][0])
	await wait(0.5)
	await snap("p-hint")
	var no := RegEx.create_from_string("(Press|press|Hold|hold|Then press) OK|Use the arrows|Use left|OK to play|[Rr]emote")
	var said: Array = ear.words(from)
	check(no.search(" ".join(said)) == null, "nothing said about OK or arrow keys")
	check(no.search(" ".join(game.hud.root.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree()).map(func(l): return l.text))) == null, "nor written")
	game.home()
	await settle()
	check(not "OK to play" in game.hud.tip.text, "the title says: " + game.hud.tip.text)


## Counting on a long row, with the iron: 3 to 6
func counting():
	await begin_at(0, 0, [Vector2i(2, 2)])
	game.club = game.Levels.CLUBS.iron
	game.aim = "right"
	game.to_num("")
	await settle()


func _fingers():
	# ---- sliding off
	await counting()
	var hit := place("hit")
	var off := page(Vector2i(5, 0))
	await touch(0, hit, true)
	check(game.step == "num", "the red button waits until the finger is lifted")
	await slide(0, hit, off)
	await touch(0, off, false)
	check(game.step == "num", "sliding off it is a way out")
	await touch(0, off, true)
	await slide(0, off, hit)
	await touch(0, hit, false)
	check(game.step == "num", "and sliding on to it doesn't hit either")
	await touch(0, hit, true)
	await touch(0, hit, false, true)
	check(game.step == "num", "nor a touch that the phone takes away")
	# ---- two fingers
	await touch(0, hit, true)
	await touch(1, off, true)
	await touch(0, hit, false)
	check(game.step == "num", "a second finger elsewhere calls the hit off")
	await touch(1, off, false)
	check(game.step == "num" and game.finger.is_empty(), "  and nothing is left held")
	await touch(0, hit, true)
	await touch(1, Vector2(2, game.screen.size.y / 2), true)
	await touch(0, hit, false)
	check(game.step == "busy" and game.score[0][0] == 1, "a thumb on the very edge doesn't get in the way")
	await touch(1, Vector2(2, game.screen.size.y / 2), false)
	await turn()
	await counting()
	game.score[0][0] = 0
	await touch(0, hit, true)
	await touch(1, hit + Vector2(20, 10), true)
	await touch(1, hit + Vector2(20, 10), false)
	await touch(0, hit, false)
	for i in 4:
		await poke(hit)
	await wait(0.3)
	check(game.score[0][0] == 1, "two fingers and a lot of taps on the red button are one shot: %d" % game.score[0][0])
	await turn()
	# ---- a palm
	await counting()
	var palm := Vector2(game.screen.size.x * 0.5, game.screen.safe.end.y - 30)
	await touch(5, palm, true)
	await wait(1.0)
	check(game.step == "num" and game.num == 3, "a resting palm does nothing")
	await poke(place("plus"))
	check(game.num == 4, "  and a finger still works: %d" % game.num)
	await touch(5, palm, false)
	check(game.step == "num" and game.num == 4, "  nor does lifting the palm do anything")
	await poke(place("minus"))
	await poke(place("minus"))
	check(game.num == 3, "one less, and never below the club's least")
	# ---- counting isn't fussy
	await poke(page(Vector2i(6, 0)))
	check(game.num == 4, "a tap well above the row counts to the square level with it: %d" % game.num)
	var a := page(Vector2i(5, 2))
	await touch(0, a, true)
	for x in [6, 7, 8, 9, 10]:
		await slide(0, a, page(Vector2i(x, 2)))
		a = page(Vector2i(x, 2))
	check(game.num == 6, "the count follows a sliding finger, as far as the club goes: %d" % game.num)
	await slide(0, a, page(Vector2i(7, 2)))
	check(game.num == 5, "  and back again: %d" % game.num)
	await touch(0, page(Vector2i(7, 2)), false)
	check(game.num == 5 and game.step == "num", "  and lifting it doesn't hit")
	await poke(page(Vector2i(7, 2)))
	await poke(page(Vector2i(2, 2)))
	await poke(game.on_page(game.cast[game.crew[0]].position + Vector3(0, 0.4, 0)))
	check(game.step == "num", "tapping the last square, the ball or the golfer doesn't hit")
	for v in [Vector2(1, 1), Vector2(game.screen.size.x - 2, 1), Vector2(1, game.screen.size.y - 2), game.screen.size - Vector2(2, 2)]:
		await poke(v)
		check(game.step == "num" and game.scr == "play", "nor a corner, %s" % v.round())
	# ---- just missing a button
	var was: int = game.num
	var h := here(game.hud.hit_it)
	for v in [Vector2(h.position.x - 4 * mm, h.get_center().y), Vector2(h.get_center().x, h.position.y - 4 * mm), (here(game.hud.plus).end + here(game.hud.minus).position) / 2]:
		await poke(v)
		check(game.num == was and game.step == "num", "a tap just beside a button, %s, does nothing" % v.round())
	# ---- aiming
	await begin_at(0, 0, [Vector2i(5, 2)])
	await settle()
	for d in [["up", Vector2(60, -300)], ["down", Vector2(-80, 200)], ["left", Vector2(-300, 90)], ["right", Vector2(350, -100)]]:
		game.aim = "left" if d[0] == "right" else "right"
		var b: Vector2 = game.on_page(game.balls[0].position)
		await touch(0, b + Vector2(150, 30), true)
		await slide(0, b + Vector2(150, 30), b + Vector2(150, 30) + d[1])
		await touch(0, b + Vector2(150, 30) + d[1], false)
		check(game.aim == d[0] and game.step == "aim", "a sloppy swipe %s points the arrow, and no more" % d[0])
	await touch(0, place("go"), true)
	await touch(1, page(Vector2i(5, 1)), true)
	await touch(0, place("go"), false)
	check(game.step == "aim", "the green button is called off by another finger")
	await touch(1, page(Vector2i(5, 1)), false)
	# ---- an eager second tap
	game.set_aim("right")
	await settle()
	var go := place("go")
	await poke(go)
	await poke(go)
	await poke(go)
	check(game.step == "club", "three quick taps go on one step: %s" % game.step)
	await settle()
	await touch(0, place("card2"), true)
	await slide(0, place("card2"), game.screen.size / 2)
	await touch(0, game.screen.size / 2, false)
	check(game.step == "club", "sliding off a club picks none")
	await poke(place("card2"))
	check(game.step == "num" and game.club.k == "driver", "one tap picks one")
	# ---- the back button
	await settle()
	var back := place("back")
	await touch(0, back, true)
	await slide(0, back, back + Vector2(400, 200))
	await touch(0, back + Vector2(400, 200), false)
	check(game.step == "num", "sliding off the back button stays")
	await poke(back)
	check(game.step == "club", "and a tap goes back one step")


func _away():
	# ---- the back gesture: a swipe from the edge, taken away by the phone, then Back
	var steps := ["num", "club", "aim", "title"]
	await counting()
	for i in 3:
		await touch(0, Vector2(2, game.screen.size.y / 2), true)
		await slide(0, Vector2(2, game.screen.size.y / 2), Vector2(260, game.screen.size.y / 2))
		await touch(0, Vector2(260, game.screen.size.y / 2), false, true)
		check(game.where() == steps[i], "the swipe itself does nothing: %s" % game.where())
		game.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
		await wait(0.2)
		check(game.where() == steps[i + 1] and game.finger.is_empty(), "the back gesture, from %s to %s" % [steps[i], game.where()])
	check(game.items[0] == "resume", "and the round is kept")
	for s in ["golfers", "courses"]:
		game.players = 1
		game.to_golfers(0)
		if s == "courses":
			await game.to_courses()
		await settle()
		game.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
		check(game.scr == ("title" if s == "golfers" else "golfers"), "the back gesture, from the %s" % s)
	# ---- put away with a finger on the red button
	for what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		await counting()
		var hit := place("hit")
		await touch(0, hit, true)
		game.notification(what)
		check(game.finger.is_empty() and game.hud.hit_it.self_modulate == Color.WHITE, "interrupted: the finger is let go")
		if what == NOTIFICATION_APPLICATION_PAUSED:
			game.notification(NOTIFICATION_APPLICATION_RESUMED)
			game.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
		await touch(0, hit, false)
		check(game.step == "num" and game.score[0][0] == 0, "  and lifting it afterwards doesn't hit")
	# ---- put away in the middle of a shot
	await counting()
	await poke(page(Vector2i(8, 2)))
	await poke(place("hit"))
	await until(func(): return game.marks.badges.size() >= 2)
	game.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	game.notification(NOTIFICATION_APPLICATION_PAUSED)
	check(get_tree().paused and game.sound.players.all(func(q): return not q.playing) and not ear.busy(), "put away in mid-air: paused, and quiet")
	var at: Vector3 = game.balls[0].position
	var t: float = game.clock
	var n: int = ear.heard.size()
	var until_ := Time.get_ticks_msec() + 2500
	while Time.get_ticks_msec() < until_:
		await get_tree().process_frame
	check(game.clock == t and game.balls[0].position == at and ear.heard.size() == n, "  time stands still, the ball hangs, and nobody speaks")
	check(FileAccess.file_exists(Save.path) and JSON.parse_string(FileAccess.get_file_as_string(Save.path)).has("round"), "  and the round is safe if the phone closes the game")
	game.notification(NOTIFICATION_APPLICATION_RESUMED)
	game.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	check(not get_tree().paused, "back again")
	await until(func(): return game.step == "holeEnd", 20)
	check(game.holed[0] and game.score[0][0] == 1, "  and the shot goes on into the hole")
	# ---- a phone that turns out to be slow
	if not opt.has("level"):
		check(game.quality.steps, "it may go down a level by itself (now on %s)" % game.quality.level)
		game.quality.use("full")             # a slow computer may have gone down already
		game.quality.rough = 5
		await begin_at(0, 0, [Vector2i(2, 2)])
		check(game.quality.level == "medium" and game.step == "aim", "after slow seconds, the next hole is on %s" % game.quality.level)
		game.quality.use("full")
	# ---- turned the other way up
	if opt.has("cut"):
		await begin_at(0, 1, [Vector2i(1, 2)])
		await wait(0.6)
		var was := here(game.hud.back_btn)
		var c: PackedStringArray = opt.cut.split(",")
		game.screen.opt.cut = "%s,%s,%s,%s" % [c[2], c[1], c[0], c[3]]
		await wait(1.2)
		await wait(0.5)
		_buttons("the other way up")
		_squares("the other way up")
		check(here(game.hud.back_btn) != was, "the buttons move clear of the camera")
		await snap("p-turned")
