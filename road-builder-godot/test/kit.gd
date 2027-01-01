extends Node
## Test only: what the tests share. Starts the real game with a save file of its own, presses real keys, and keeps pictures.
## Options after "--": out=<folder> level=<full|medium|low> speed=<how many times faster>, and each test's own.

const Save := preload("res://scripts/save.gd")
var main: Node
var game: Node
var ear: Node
var opt := {}
var album := {}
var held := []
var bad := 0
const Board := preload("res://scripts/board.gd")
const KEYS := {Vector2i(1, 0): KEY_RIGHT, Vector2i(-1, 0): KEY_LEFT, Vector2i(0, 1): KEY_DOWN, Vector2i(0, -1): KEY_UP}


func open(skip := true):
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		opt[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Save.path = "user://test-%s.json" % name.to_lower()
	if FileAccess.file_exists(Save.path):
		DirAccess.remove_absolute(Save.path)
	await start(skip)
	Engine.time_scale = float(opt.get("speed", "1"))


func start(skip := true):
	main = load("res://main.tscn").instantiate()
	add_child(main)
	while main.game == null or main.game.speech == null:
		await get_tree().process_frame
	game = main.game
	ear = load("res://test/ear.gd").new()
	game.add_child(ear)
	ear.spoke.connect(func(s): game.sound.duck = s)
	game.speech.queue_free()
	game.speech = ear
	if skip:
		while not main.intro.going:
			await get_tree().process_frame
		main.intro.skip()
		await main.playing


func check(ok: bool, what: String):
	print(("ok    " if ok else "FAIL  ") + what)
	bad += int(not ok)


func finish():
	for p in album:
		album[p].save_png(opt.get("out", OS.get_user_data_dir()).path_join(p + ".png"))
	Save.finish()
	if FileAccess.file_exists(Save.path):
		DirAccess.remove_absolute(Save.path)
	print("TEST DONE, %d failed" % bad)
	Engine.time_scale = 1.0
	get_tree().quit(int(bad > 0))


## Seconds of the game's own time
func wait(s: float):
	await get_tree().create_timer(s).timeout


func snap(name_: String):
	if opt.has("phone"):
		game._used(false, true)          # the keys these tests press would bring back the words for a remote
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


func pad(b: int, down := true, up := true):
	for d in [true, false]:
		if (d and down) or (not d and up):
			var e := InputEventJoypadButton.new()
			e.button_index = b
			e.pressed = d
			Input.parse_input_event(e)
			await get_tree().process_frame
			await get_tree().process_frame


func stick(x: float, y: float):
	for a in [[JOY_AXIS_LEFT_X, x], [JOY_AXIS_LEFT_Y, y]]:
		var e := InputEventJoypadMotion.new()
		e.axis = a[0]
		e.axis_value = a[1]
		Input.parse_input_event(e)
	await get_tree().process_frame


## With the mouse, or a finger, in the units of screen.gd
func click(at: Vector2, down := true, up := true, finger := false):
	for d in [true, false]:
		if (d and down) or (not d and up):
			if finger:
				await touch(0, at, d)
				continue
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.position = dots(at)
			e.global_position = e.position
			e.pressed = d
			Input.parse_input_event(e)
			await get_tree().process_frame
			await get_tree().process_frame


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


## Start a map: which size, whether it's Hard, its level, and a seed
func play_map(size_: int, hard: bool, level: int, seed_ := ""):
	game.quality.opt.seed = seed_
	game.ahead = {}
	game.sel = size_
	game.kept.mode = int(hard)
	game.begin(level)
	await get_tree().process_frame


## Which way to press next to get to square `to` by the shortest way over open ground, counting where rabbit holes come out. Things that
## there's a power-up for are open too. ZERO if there's no way.
func way(to: int) -> Vector2i:
	var b: Board = game.board
	var ok := _held() + [Board.GRASS]
	var first := {game.pos: Vector2i.ZERO}
	var q := [game.pos]
	while q:
		var a: int = q.pop_front()
		for n in b.beside(a):
			if not ok.has(int(game.g[n])):
				continue
			var d: Vector2i = first[a] if first[a] != Vector2i.ZERO else b.at(n) - b.at(a)
			if n == to:
				return d
			var out: int = b.port_of.get(n, n)
			if not first.has(out):
				first[out] = d
				q.append(out)
	return Vector2i.ZERO


func still() -> bool:
	return not game.busy and game.scene == "play"


## Press an arrow once, and wait for whatever it does to be over
func step(d: Vector2i) -> bool:
	await tap(KEYS[d])
	return await until(func(): return not game.busy or game.scene != "play" or game.won, 8.0)


## Drive to a square with real key presses. False if it can't be done
func go(to: int, most := 160) -> bool:
	for i in most:
		if game.pos == to or game.won or game.scene != "play":
			return true
		if not await until(still, 8.0):
			return game.won or game.scene != "play"
		var d := way(to)
		if d == Vector2i.ZERO:
			return false
		await step(d)
	return false


## Finish a map: collect power-ups until there's a way to the house, then go there. True once it's there.
func solve() -> bool:
	for i in 16:
		if game.won:
			return true
		await until(still)
		if way(game.board.goal) != Vector2i.ZERO:
			await go(game.board.goal)
			continue
		var got := false
		for u in game.ups:
			if way(u.i) != Vector2i.ZERO and u.kind != "medal:hat":
				got = await go(u.i)
				break
		if not got:                      # one spent on something that wasn't in the way comes back after a moment
			await wait(1.8)
	return game.won


func _held() -> Array:
	return Board.FIX.keys().filter(func(t): return game.bag.has(Board.FIX[t]))
