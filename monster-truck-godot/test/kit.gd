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
var plain := false     # leave out the recorded lines, so that what is said can be compared as it was written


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
	main = load("res://main.tscn").instantiate()
	add_child(main)
	while main.game == null or main.game.speech == null:
		await get_tree().process_frame
	game = main.game
	ear = load("res://test/ear.gd").new()
	ear.plain = plain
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


func finish():
	for p in album:
		album[p].save_png(opt.get("out", OS.get_user_data_dir()).path_join(p + ".png"))
	if FileAccess.file_exists(Save.path):
		DirAccess.remove_absolute(Save.path)
	print("TEST DONE, %d failed" % bad)
	get_tree().quit(int(bad > 0))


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
	if opt.has("phone"):
		game.using(false, true)          # the keys these tests press would bring back the words for a remote


func pad(b: int):
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


func click(at: Vector2, down := true, up := true):
	for d in [true, false]:
		if (d and down) or (not d and up):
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


func put(x: float, y: float):
	hold([])
	game.sx = x
	game.sy = y
	game.vx = 0.0
	game.vy = 0.0
	game.vz = 0.0
	game.air = false
	game.sz = game.ground_h(x, y)
	game.prints = [null, null, null, null]


## Drive into a letter the way a player would. Starting place chosen so that no other letter is on the way.
func visit(l: Dictionary):
	var run := 330.0 if l.y < 1250 else -330.0   # from below, unless it's near the bottom wall
	# in layout 1 a ground letter lies right in front of the ramp under the floating one: come from the other side
	for o in game.letters:
		if o != l and not o.gone and absf(o.x - l.x) < 150 and (o.y - l.y) * run > 0:
			run = -run
	var from := Vector2(l.x, l.y + run)
	put(from.x, from.y)
	await wait(0.35)
	hold([KEY_UP if run > 0 else KEY_DOWN])
	var was: int = game.got
	var heard: int = ear.heard.size()
	await until(func(): return game.got != was or not l.away or l.gone or absf(game.sy - l.y) > 500 or (game.sy < l.y - 60 if run > 0 else game.sy > l.y + 60), 2.5)
	hold([])
	game.vx = 0.0      # or it could roll on into the next letter, which counts, and rightly
	game.vy = 0.0
	await until(func(): return not game.air, 2.0)
	await wait(0.4)
