extends Node
## Test only: what the tests share. Starts the real game, presses real keys, and keeps pictures.
## Options after "--": out=<folder> level=<full|medium|low> size=<1920x1080>, and each test's own.

var main: Node
var game: Node
var ear: Node
var opt := {}
var album := {}
var held := []
var bad := 0
var touched := 0                         # frames in which the vehicle was in the same place as a car
var moved := {}                          # cars that have pulled aside, to see that they stay there
var back_again := 0
var page: SubViewport
var skip_to := -1                        # to_choose() goes to this call of the list


func open(skip := true):
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		opt[kv[0]] = kv[1] if kv.size() > 1 else "1"
	main = load("res://main.tscn").instantiate()
	if opt.has("size"):                  # exactly that big, whatever a tiling desktop makes of the window
		page = SubViewport.new()
		page.size = Vector2i(int(opt.size.get_slice("x", 0)), int(opt.size.get_slice("x", 1)))
		page.size_2d_override = Vector2i(Vector2(page.size) * maxf(1600.0 / page.size.x, 900.0 / page.size.y))      # as the real window does
		page.size_2d_override_stretch = true
		page.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(page)
		page.add_child(main)
	else:
		add_child(main)
	while main.game == null or main.game.speech == null or main.game.show_ == null:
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


func _input(e: InputEvent):
	if page:
		page.push_input(e)


func check(ok: bool, what: String):
	print(("ok    " if ok else "FAIL  ") + what)
	bad += int(not ok)


## Every frame of every drive: does the vehicle ever touch a car, and does a car ever come back?
func _process(_dt):
	if not is_instance_valid(game) or game.stage == null or game.scr != "drive":
		moved.clear()
		return
	var t: Node = game.stage                 # as they're drawn, in metres
	var v: Node3D = t.vehicles[t.kind]
	for l in game.drive.lots:
		for c in l.cars:
			var n: Node3D = t.cars[c.id]
			var apart := absf(n.position.z - v.position.z)
			var ends: float = (t.Plan.long(c.kind) + t.Plan.long(t.kind)) / 2
			if absf(n.position.x - v.position.x) < ends and apart < t.Plan.wide(c.kind) + t.Plan.wide(t.kind):
				touched += 1
				if touched == 1:
					print("touches: %s at %s, vehicle at %s" % [c.kind, n.position, v.position])
			if moved.get(c.id, 0.0) > apart + 0.001:
				back_again += 1
			moved[c.id] = apart


## Everything that was said must be in the list of recordings to make, and in phrases.json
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
	check(touched == 0, "the vehicle never touched a car")
	check(back_again == 0, "no car that had pulled aside came back")
	all_listed()
	for p in album:
		album[p].save_png(opt.get("out", OS.get_user_data_dir()).path_join(p + ".png"))
	game.silence()
	game.process_mode = Node.PROCESS_MODE_DISABLED
	await wait(0.3)
	print("TEST DONE, %d failed" % bad)
	get_tree().quit(int(bad > 0))


func wait(s: float):
	await get_tree().create_timer(s).timeout


func snap(name_: String):
	await RenderingServer.frame_post_draw
	album[name_] = (page if page else get_viewport()).get_texture().get_image()   # saved at the end, so the game isn't held up


func key(k: int, down: bool, echo := false):
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	e.echo = echo
	Input.parse_input_event(e)


func tap(k: int, secs := 0.1):
	key(k, true)
	await wait(secs)
	key(k, false)
	await wait(0.05)


func pad(b: int, secs := 0.1):
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await wait(secs if down else 0.05)


func push(x: float, y: float):
	for a in [[JOY_AXIS_LEFT_X, x], [JOY_AXIS_LEFT_Y, y]]:
		var e := InputEventJoypadMotion.new()
		e.axis = a[0]
		e.axis_value = a[1]
		Input.parse_input_event(e)
	await wait(0.05)


func until(what: Callable, secs := 12.0) -> bool:
	var t := 0.0
	while not what.call():
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > secs:
			return false
	return true


func scene(s: String, secs := 20.0) -> bool:
	return await until(func(): return game.scr == s, secs)


## From the title to the three vehicles, by OK alone
func to_choose():
	await until(func(): return game.scr == "title")
	await wait(0.5)
	for i in 4:                              # whose turn, the phone, the picture, the vehicles
		await tap(KEY_ENTER)
		if i == 0 and skip_to >= 0:
			game.nth = skip_to
			game.deck = game.Calls.CALLS.duplicate()
		await wait(0.5)


## What the phone said. (A Node's own `call` is something else)
func the_call() -> Dictionary:
	return game.get("call")


## Arrows, until the vehicle that can help is picked out, or else this one
func choose(which := -1):
	var i: int = game.Calls.VEHICLES.find(the_call().vehicle) if which < 0 else which
	while game.stage.picked != i:
		await tap(KEY_RIGHT)
	await wait(0.3)


func to_drive():
	await to_choose()
	await choose()
	await tap(KEY_ENTER)
	await scene("drive")


## Through the traffic, a second of siren at a time. How many times it had to wait
func clear_the_way() -> int:
	var n := 0
	while game.scr == "drive" and n < 9:
		if await waiting():
			n += 1
			await wait(0.3)
			await tap(KEY_ENTER, 1.0)
	return n


func waiting(secs := 15.0) -> bool:
	return await until(func(): return game.drive.waiting or game.scr != "drive", secs) and game.scr == "drive"


func gone() -> int:
	return game.drive.lots.filter(func(l): return l.gone).size()
