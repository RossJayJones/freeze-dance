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
	if FileAccess.file_exists(Save.path):
		DirAccess.remove_absolute(Save.path)
	print("TEST DONE, %d failed" % bad)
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


## Fly there with the arrows, as somebody would, keeping out of the way of nothing. False if it took too long
func fly(x: float, y := -1.0, near := 60.0, secs := 15.0) -> bool:
	var t := 0.0
	while t < secs:
		var ks := []
		var ahead: float = game.x + game.v * 0.16
		if absf(x - ahead) > near:
			ks.append(KEY_RIGHT if x > ahead else KEY_LEFT)
		if y > 0 and absf(y - game.y) > 25:
			ks.append(KEY_DOWN if y > game.y else KEY_UP)
		hold(ks)
		if ks.is_empty() and absf(game.v) < 60:
			return true
		await get_tree().process_frame
		t += get_process_delta_time()
	hold([])
	return false


## Rescue whoever is nearest, from finding them to the shelter. False if anything took too long
func rescue(pictures := "") -> bool:
	if not await until(func(): return game.need.size() > 0 and game.state == "fly"):
		return false
	var n = game.need[0]
	if not await fly(n.x):
		return false
	hold([])
	if pictures:
		await wait(0.3)
		await snap(pictures + "-near")
	await tap(KEY_ENTER)
	if pictures:
		await until(func(): return game.heli.length > 300)
		await snap(pictures + "-line")
	if not await until(func(): return game.state == "carry"):
		return false
	if pictures:
		await fly(700, 250)
		await snap(pictures + "-carry")
	hold([KEY_RIGHT])
	if not await until(func(): return game.state == "deliver"):
		hold([])
		return false
	hold([])
	if pictures:
		await wait(1.25)
		await snap(pictures + "-lower")
		await until(func(): return game.heli.cargo == null)
		await wait(0.35)
		await snap(pictures + "-hop")
	return await until(func(): return game.state in ["fly", "party"])
