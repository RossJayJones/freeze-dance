extends Node
## Test only: what the tests share. Starts the real game with a save file of its own, presses real keys, and keeps pictures.
## Options after "--": out=<folder> level=<full|medium|low>, and each test's own.

const Save := preload("res://scripts/save.gd")
var main: Node
var game: Node
var ear: Node
var opt := {}
var album := {}
var held := []
var bad := 0
var cold := {}                          # writing that the start-up didn't get ready


func open(save = null, skip := true):
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		opt[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Save.path = "user://test-%s.json" % name.to_lower()
	if save is Dictionary:
		var f := FileAccess.open(Save.path, FileAccess.WRITE)
		f.store_string(JSON.stringify(save))
		f.close()
	elif save == null and FileAccess.file_exists(Save.path):
		DirAccess.remove_absolute(Save.path)
	await start(skip)


func start(skip := true):
	load("res://scripts/game.gd").live = false          # never fetch the courses
	main = load("res://main.tscn").instantiate()
	add_child(main)
	while main.game == null or main.game.speech == null:
		await get_tree().process_frame
	game = main.game
	ear = load("res://test/ear.gd").new()
	add_child(ear)
	game.speech = ear
	if skip:
		while not main.intro.going:
			await get_tree().process_frame
		main.intro.skip()
		await main.playing


func close():
	hold([])
	main.queue_free()
	ear.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func check(ok: bool, what: String):
	print(("ok    " if ok else "FAIL  ") + what)
	bad += int(not ok)


## Every letter on the screen must be in hud.gd's LETTERS, or the TV stops for a moment to draw it
func _process(_dt):
	if not is_instance_valid(game) or game.scr == "boot" or game.hud == null:
		return
	for l: Label in game.hud.root.find_children("*", "Label", true, false):
		if not l.is_visible_in_tree() or l.text.is_empty():
			continue
		var size: int = l.get_theme_font_size("font_size")
		var line: int = l.get_theme_constant("outline_size")
		var has := ""
		for s in game.hud.LETTERS + (game.hud.TAP_LETTERS if game.tapping else []):
			if s[0] == size and (s[1] == line or line == 0):
				has += s[2]
		for c in l.text:
			if c != " " and not c in has:
				cold["%d/%d %s" % [size, line, c]] = l.text


## Everything that was said must be covered by the list of recordings to make
func all_listed():
	var S: GDScript = load("res://scripts/speech.gd")
	var have := {}
	for l in FileAccess.get_file_as_string("res://bake/lines.txt").split("\n", false):
		have[S.key(l)] = 1
	var gone := {}
	for w in ear.words():
		if S.parts(w, have).is_empty():
			gone[w] = 1
	check(gone.is_empty(), "everything said is in bake/lines.txt %s" % [gone.keys()])


func finish():
	if opt.has("pack"):
		var S: GDScript = load("res://scripts/store.gd")
		var there: Dictionary = load("res://baked/things.res").get_meta("things")
		check(not FileAccess.file_exists("res://scripts/game.gd") and S.from_file, "this is the exported game, with what was baked")
		check(S.things.keys().all(func(k): return there.has(k)), "and nothing was missing from it %s" % [S.things.keys().filter(func(k): return not there.has(k))])
	check(cold.is_empty(), "every letter shown was got ready at the start %s" % [cold])
	if ear.get("heard") and not opt.has("from"):
		all_listed()
	for p in album:
		album[p].save_jpg(opt.get("out", OS.get_user_data_dir()).path_join(p + ".jpg"), 0.88)
	if FileAccess.file_exists(Save.path):
		DirAccess.remove_absolute(Save.path)
	print("TEST DONE, %d failed" % bad)
	get_tree().quit(int(bad > 0))


func wait(s: float):
	await get_tree().create_timer(s).timeout


func snap(name_: String):
	if opt.has("phone") and not game.tapping:
		game._using(false, true)          # the keys some tests press brought back the words for a remote
		await wait(0.4)
	await RenderingServer.frame_post_draw
	album[name_] = get_viewport().get_texture().get_image()   # saved at the end, so the game isn't held up


func key(k: int, down: bool):
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)


func tap(k: int, secs := 0.06):
	key(k, true)
	await wait(secs)
	key(k, false)
	await wait(0.05)


func pad(b: int):
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


func click(at: Vector2, down := true, up := true):
	at = get_viewport().get_final_transform() * at          # from the units of screen.gd to the window
	for d in [true, false]:
		if (d and down) or (not d and up):
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.position = at
			e.global_position = at
			e.pressed = d
			Input.parse_input_event(e)
			await get_tree().process_frame
			await get_tree().process_frame


func hold(ks: Array):
	for k in held:
		if not k in ks:
			key(k, false)
	for k in ks:
		if not k in held:
			key(k, true)
	held = ks


func until(what: Callable, secs := 12.0) -> bool:
	var t := 0.0
	while not what.call():
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > secs:
			return false
	return true


## A pad's stick, pushed one way
func push(x: float, y: float):
	for a in [[JOY_AXIS_LEFT_X, x], [JOY_AXIS_LEFT_Y, y]]:
		var e := InputEventJoypadMotion.new()
		e.axis = a[0]
		e.axis_value = a[1]
		Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame


## Where a square of the course is on the screen
func page(c: Vector2i) -> Vector2:
	return game.cam.unproject_position(Vector3(c.x, 0, c.y))


const WAYS := {up = KEY_UP, down = KEY_DOWN, left = KEY_LEFT, right = KEY_RIGHT}


## Wait for a player's turn, or the end of the hole
func turn(secs := 40.0) -> bool:
	return await until(func(): return game.step in ["aim", "holeEnd", "roundEnd"], secs)


## Play a shot with real keys. club is ignored in the sand, where the wedge is the only one. n: how many squares to count to
func shoot(d: String, club: String, n: int):
	if game.aim != d:
		await tap(WAYS[d])
	await wait(0.1)
	await tap(KEY_ENTER)
	if game.step == "club":
		await wait(0.35)
		var want: int = game.Levels.BAG.find(club)
		while game.csel_club != want:
			await tap(KEY_RIGHT if want > game.csel_club else KEY_LEFT)
			await wait(0.1)
		await tap(KEY_ENTER)
	await wait(0.3)
	var more: int = WAYS[d]
	var less: int = {KEY_UP: KEY_DOWN, KEY_DOWN: KEY_UP, KEY_LEFT: KEY_RIGHT, KEY_RIGHT: KEY_LEFT}[more]
	var guard := 0
	while game.step == "num" and game.num != n and guard < 12:
		await tap(more if n > game.num else less)
		await wait(0.12)
		guard += 1
	await tap(KEY_ENTER)


## The shortest way to finish from a square: [[direction, club, count], ...]. safe: keep off sand
func plan(g: Dictionary, from: Vector2i) -> Array:
	var L: GDScript = game.Levels
	var seen := {from: []}
	var front := [from]
	while front.size():
		var next := []
		for p in front:
			for c in L.clubs_at(g, p):
				for d in L.DIRS:
					for n in range(L.CLUBS[c].lo, L.CLUBS[c].hi + 1):
						var r: Dictionary = L.shot(g, p, d, L.CLUBS[c], n)
						if r.how == "water" or seen.has(r.p):
							continue
						# only counts a player can really choose: never past the edge
						var edge := 0
						while edge < 10 and L.cell(g, p + L.DIRS[d] * (edge + 1)) != "":
							edge += 1
						if n > edge:
							continue
						seen[r.p] = seen[p] + [[d, c, n]]
						if r.how == "hole":
							return seen[r.p]
						next.append(r.p)
		front = next
	return []


## Take a shot, and check what's said and shown against the rules. Returns what the rules say
func shot_checked(d: String, club: String, n: int) -> Dictionary:
	var L: GDScript = game.Levels
	var p: int = game.turn
	var from: Vector2i = game.pos[p]
	var before: int = game.score[p][game.hi]
	var sand: bool = game.in_sand(from)
	var c: Dictionary = L.CLUBS.wedge if sand else L.CLUBS[club]
	var hole_: Dictionary = game.g
	await shoot(d, club, n)
	var k: int = game.num
	var r: Dictionary = L.shot(hole_, from, d, c, k)
	var at: int = ear.heard.size()
	var most := 0
	while game.step == "busy":
		most = maxi(most, game.marks.badges.size())
		await get_tree().process_frame
	var numbers := []
	for w in ear.words(at - 1):
		if w.is_valid_int():
			numbers.append(int(w))
	var want: int = r.k - 1 if r.why == "edge" and not c.roll else r.k
	# the last thing said while choosing may be a number too: the count for the shot is the last run from 1
	var run := numbers.slice(maxi(0, numbers.size() - want)) if want else []
	check(run == range(1, want + 1) and most == want, "%s, %s %s %d from %s: %d squares, said %s, shown %d, %s%s" % [hole_.title, c.n, d, k, from, r.k, run, most, r.how, " (" + r.why + ")" if r.why else ""])
	var end: Vector2i = from if r.how == "water" else r.p
	if game.step == "aim":
		check(game.pos[p] == end and game.score[p][game.hi] == before + 1, "    the ball is on %s and the shot was counted" % end)
	return r


## Put balls anywhere, by leaving a round there and carrying on with it from the title
func begin_at(ci: int, hi: int, at: Array, opts := {}):
	var c: Dictionary = game.LV.courses[ci]
	var n := at.size()
	var s := {v = 1, title = c.title, n = n, hi = hi, score = [], stars = [1, 0, 1].slice(0, hi), who = ["fox", "bear"].slice(0, n), mid = true,
		pos = at.map(func(p): return [p.x, p.y]), holed = [false, false].slice(0, n), shots = [[], []].slice(0, n), turn = 0}
	for p in n:
		s.score.append([2, 3, 2].slice(0, hi) + [0])
	s.merge(opts, true)
	game.save.d.round = JSON.parse_string(JSON.stringify(s))
	game.home()
	await wait(0.5)
	check(game.items[0] == "resume", "the title offers to carry on")
	if game.tapping:
		await wait(0.3)
		await poke(place("menu0"))
		await until(func(): return game.step == "intro")
		await wait(0.8)
		await poke(game.screen.size / 2)
	else:
		await tap(KEY_ENTER)
		await until(func(): return game.step == "intro")
		await wait(0.6)
		await tap(KEY_ENTER)          # skip the look round
	check(game.step == "aim", "carried on, on %s, hole %d" % [c.title, hi + 1])
	await wait(0.6)


func stick_to(d: String):
	var v: Vector2i = game.Levels.DIRS[d]
	await push(v.x, v.y)
	await wait(0.08)
	await push(0, 0)
	await wait(0.08)


func touch(i: int, at: Vector2, down: bool, canceled := false):
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = get_viewport().get_final_transform() * at
	e.pressed = down
	e.canceled = canceled
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame


func slide(i: int, from: Vector2, to: Vector2):
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = get_viewport().get_final_transform() * to
	e.relative = get_viewport().get_final_transform() * to - get_viewport().get_final_transform() * from
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame


## A tap with a finger
func poke(at: Vector2):
	await touch(0, at, true)
	await touch(0, at, false)


## The middle of something on the flat screen, by its name in hud.spots
func place(what: String) -> Vector2:
	for s in game.hud.spots:
		if s[0] == what and is_instance_valid(s[1]) and s[1].is_visible_in_tree():
			return s[1].get_global_transform() * (s[1].size / 2)
	check(false, "there's a %s to press" % what)
	return Vector2(-9, -9)
