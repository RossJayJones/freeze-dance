extends Node
## Test only: what the tests share. Starts the real game with a save file of its own, presses real keys, and keeps pictures.
## Options after "--": out=<folder> level=<full|medium|low> speed=<how many times faster>, and each test's own.

const Save := preload("res://scripts/save.gd")
var main: Node
var game: Node
var ear: Node
var opt := {}
var album := {}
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
	ear.spoke.connect(game._talking)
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


## With the mouse, or a finger, on the 1920 x 1080 screen
func click(at: Vector2, down := true, up := true, finger := false):
	for d in [true, false]:
		if (d and down) or (not d and up):
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.position = at
			e.global_position = at
			e.pressed = d
			if finger:
				e.device = InputEvent.DEVICE_ID_EMULATION
			Input.parse_input_event(e)
			await get_tree().process_frame
			await get_tree().process_frame


func until(what: Callable, secs := 12.0) -> bool:
	var t := 0.0
	while not what.call():
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > secs:
			return false
	return true
