extends Node
## Test only: what the tests share. Starts the real game with a save file of its own, presses real keys, and keeps pictures.
## Options after "--": out=<folder> level=<full|medium|low>, and each test's own.

const Save := preload("res://scripts/save.gd")
const Levels := preload("res://scripts/levels.gd")
const Speech := preload("res://scripts/speech.gd")
const ARROW := {L = KEY_LEFT, R = KEY_RIGHT, U = KEY_UP, D = KEY_DOWN}
var main: Node
var game: Node
var opt := {}
var album := {}
var bad := 0
var said := []                           # every line, with when: [text, clock, screen]


func open(save = null, skip := true):
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		opt[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Save.path = "user://test-%s.json" % name.to_lower()
	if save is Dictionary:
		var f := FileAccess.open(Save.path, FileAccess.WRITE)
		f.store_string(JSON.stringify(save))
		f.close()
	elif save is String:
		FileAccess.open(Save.path, FileAccess.WRITE).store_string(save)
	elif FileAccess.file_exists(Save.path):
		DirAccess.remove_absolute(Save.path)
	await start(skip)


## The same again, with whatever was saved
func start(skip := true):
	if not opt.has("github"):
		load("res://scripts/game.gd").live = false
	main = load("res://main.tscn").instantiate()
	add_child(main)
	while main.game == null or main.game.speech == null:
		await get_tree().process_frame
	game = main.game
	game.speech.began.connect(func(_k, what, _s): said.append([what, game.clock, game.scene]))
	if skip:
		while not main.intro.going:
			await get_tree().process_frame
		main.intro.skip()
		await main.playing


func close():
	for k in ARROW.values():
		key(k, false)
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func check(ok: bool, what: String):
	if not ok or not opt.has("quiet"):
		print(("ok    " if ok else "FAIL  ") + what)
	bad += int(not ok)


## Everything that was said must be in the list of recordings to make
func all_listed():
	var have := {}
	for l in FileAccess.get_file_as_string("res://bake/lines.txt").split("\n", false):
		have[Speech.key(l)] = 1
	var gone := {}
	for s in said:
		# lines said together come as one, for the machine's voice
		var rest: String = Speech.key(s[0])
		while rest and not s[0].to_lower() in game.Lines.SOUNDS and not s[0] in game.Lines.SOUNDS.values():
			var best := ""
			for l in have:
				if (rest == l or rest.begins_with(l + " ")) and l.length() > best.length():
					best = l
			if best.is_empty():
				gone[s[0]] = 1
				break
			rest = rest.substr(best.length()).strip_edges()
	check(gone.is_empty(), "everything said is in bake/lines.txt %s" % [gone.keys()])


func finish():
	Engine.time_scale = 1.0
	var slow := ["art", "sea_art", "kit", "paper"].filter(func(f): return ResourceLoader.has_cached("res://scripts/%s.gd" % f))
	check(game.Store.missed.is_empty(), "nothing was missing from baked/ %s" % [game.Store.missed])
	check(not game.Store.from_file or slow.is_empty(), "no drawing script was loaded %s" % [slow])
	if not opt.has("unlisted"):
		all_listed()
	for p in album:
		album[p].save_jpg(opt.get("out", OS.get_user_data_dir()).path_join(p + ".jpg"), 0.9)
	if FileAccess.file_exists(Save.path):
		DirAccess.remove_absolute(Save.path)
	print("TEST DONE, %d failed" % bad)
	get_tree().quit(int(bad > 0))


func wait(s: float):
	await get_tree().create_timer(s).timeout


func snap(name_: String):
	if opt.has("phone"):
		game._used(true, false)          # the keys these tests press would bring back the words for a remote
	await RenderingServer.frame_post_draw
	album[name_] = get_viewport().get_texture().get_image()


func key(k: int, down: bool, echo := false):
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	e.echo = echo
	Input.parse_input_event(e)


func tap(k: int, secs := 0.05):
	key(k, true)
	await wait(secs)
	key(k, false)
	await wait(0.04)


func pad(b: int, secs := 0.0):
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		if secs > 0.0 and down:
			await wait(secs)
		await get_tree().process_frame
		await get_tree().process_frame


func push(x: float, y: float):
	for a in [[JOY_AXIS_LEFT_X, x], [JOY_AXIS_LEFT_Y, y]]:
		var e := InputEventJoypadMotion.new()
		e.axis = a[0]
		e.axis_value = a[1]
		Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame


## A mouse, or with touch a finger, at a place on the screen, in units of 1/1.2: 1600 x 900 on a TV
func press(at: Vector2, down: bool, by_finger := false):
	if by_finger:
		await touch(0, at * 1.2, down)
		return
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = dots(at * 1.2)
	e.global_position = e.position
	e.pressed = down
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame


func click(at: Vector2, by_finger := false, secs := 0.05):
	await press(at, true, by_finger)
	await wait(secs)
	await press(at, false, by_finger)


## Input is given in the window's own dots, so a finger's place is turned into those
func dots(at: Vector2) -> Vector2:
	return get_viewport().get_screen_transform() * at


## The middle of a button, as it's seen
func mid(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


func touch(i: int, at: Vector2, down: bool, canceled := false):
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = dots(at)
	e.pressed = down
	e.canceled = canceled
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame


func slide(i: int, from: Vector2, at: Vector2):
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = dots(at)
	e.relative = dots(at) - dots(from)
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame


func until(what: Callable, secs := 15.0) -> bool:
	var t := 0.0
	while not what.call():
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > secs:
			return false
	return true


func ready_() -> bool:
	return await until(func(): return game.scene == "play" and game.up and not game.showing and not game.busy, 25)


## The shortest way by sea from the ship to beside an island, keeping off the hazards. safe: off a shark's whole lane too
func way(to: int, safe := true) -> Array:
	var goal := {}
	for t in game.voyage.isl[to].t:
		for d in ARROW:
			goal[t + game.Sailing.DIRS[d]] = 1
	return route(goal, safe)


func route(goal: Dictionary, safe := true) -> Array:
	var from: Vector2i = game.sail.square(game.ms())
	var seen := {from: []}
	var q := [from]
	while q:
		var p: Vector2i = q.pop_front()
		if goal.has(p) and game.voyage.free_at(p):
			return seen[p]
		for d in ARROW:
			var n: Vector2i = p + game.Sailing.DIRS[d]
			if seen.has(n) or not game.voyage.free_at(n) or game.voyage.beast_at(n) or (safe and game.voyage.in_lane(n)):
				continue
			seen[n] = seen[p] + [d]
			q.append(n)
	return [] if safe == false else await_route(goal)


func await_route(goal: Dictionary) -> Array:
	return route(goal, false)


func still() -> bool:
	return await until(func(): return game.sail.g == null and game.slide.is_empty() and game.ms() >= game.stun, 6)


## Sail to an island with real arrow keys, a tap for each square, or holding an arrow along each straight run
func sail_to(k: int, holding := false) -> bool:
	for guard in 60:
		await still()
		if k in game.voyage.near_to(game.sail.square(game.ms())):
			return true
		var w := way(k)
		if w.is_empty():
			await wait(0.3)
			continue
		var d: String = w[0]
		var n := 1
		while holding and n < w.size() and w[n] == d:
			n += 1
		if n > 1:
			var end: Vector2i = game.sail.square(game.ms()) + game.Sailing.DIRS[d] * n
			key(ARROW[d], true)
			await until(func(): return game.sail.square(game.ms()) == end or game.ms() < game.stun or game.showing, 8)
			key(ARROW[d], false)
		else:
			await tap(ARROW[d])
	return false


## Put the ship on a square, as if it had sailed there
func put(at: Vector2i, ang := 90.0):
	game.sail.halt(game.ms())
	game.sail.spot = at
	game.sail.ang = ang
	game.sail.want = ang
	game.sail.queued = ""


## From the title into a voyage
func play(k: int):
	if game.scene != "chart":
		if game.scene != "title":
			game.to_title()
		await wait(0.4)
		await tap(KEY_ENTER)
		await until(func(): return game.scene == "chart" and not game.busy)
	await wait(0.3)
	game.hud.chart.focus(k, false)
	await tap(KEY_ENTER)
	await until(func(): return game.scene == "play" and not game.busy)
