extends "res://test/kit.gd"
## Test only: does anything get made ready in the middle of a game? A new shader stops the TV for half a second. Run it
## with empty caches, as after an install:
##   XDG_DATA_HOME=<empty folder> MESA_SHADER_CACHE_DISABLE=true godot --path . res://test/first.tscn -- level=medium
## It goes through every screen, and everything that can happen on the road, and says which shaders were compiled where, and
## the longest frame. After the start-up there should be none.
##
## That isn't the whole of it: the graphics driver makes its own version of a shader for each way it's drawn (one thing or
## a MultiMesh, which kinds of numbers the mesh has), when it first is. Godot can't see that. So this also keeps a list of
## what was really in front of the camera during the start-up, and complains about anything drawn in a new way later.

const Looks := preload("res://scripts/looks.gd")
var known := {}
var longest := 0.0
var last := 0
var late := 0
var ways := {}           # how things have been drawn, up to the end of the start-up
var fresh := {}
var started := false


func _process(_dt):
	var t := Time.get_ticks_usec()
	if last:
		longest = maxf(longest, (t - last) / 1000.0)
	last = t


func _enter_tree():
	RenderingServer.frame_pre_draw.connect(_drawn)


func _exit_tree():
	RenderingServer.frame_pre_draw.disconnect(_drawn)


func _drawn():
	if main == null or not is_instance_valid(main.game) or not main.game.is_inside_tree() or not main.game.stage.cam.is_inside_tree():
		return
	var g: Node3D = main.game
	var sides: Array = g.stage.cam.get_frustum()
	for o: GeometryInstance3D in g.find_children("*", "GeometryInstance3D", true, false):
		if not o.is_visible_in_tree() or o.layers == 0:
			continue
		var many := o is MultiMeshInstance3D
		var mesh: Mesh = o.multimesh.mesh if many else o.mesh
		if mesh == null or (many and o.multimesh.visible_instance_count == 0) or not _in_view(o, sides):
			continue
		var m: ShaderMaterial = o.material_override
		_way("%s, %s, mesh format %s" % [m.shader.resource_path.get_file(), "many (%s%s)" % ["colours " if o.multimesh.use_colors else "", "custom" if o.multimesh.use_custom_data else ""] if many else "one",
			"%x" % mesh.surface_get_format(0) if mesh is ArrayMesh else mesh.get_class()], o)
	for o: CanvasItem in main.find_children("*", "CanvasItem", true, false):       # words and buttons, by shader and kind
		if o.is_visible_in_tree():
			var m := o.material as ShaderMaterial
			_way("2D %s%s" % [o.get_class(), ", " + m.shader.resource_path.get_file() if m else ""], o)


func _way(way: String, o: Node):
	if not started:
		ways[way] = 1
	elif not ways.has(way):
		ways[way] = 1
		fresh[way] = "%s in %s" % [o.get_path().get_concatenated_names().right(60), game.scene]
		print("DRAWN IN A NEW WAY: ", way, ": ", fresh[way])


static func _in_view(o: GeometryInstance3D, sides: Array) -> bool:
	var box: AABB = o.global_transform * (o.custom_aabb if o.custom_aabb.has_volume() else o.get_aabb())
	for p: Plane in sides:
		var out := true
		for i in 8:
			out = out and p.is_point_over(box.get_endpoint(i))
		if out:
			return false
	return true


## Godot keeps every shader it compiles in a file of its own
func _made(dir := "user://shader_cache") -> Array:
	var out := []
	var d := DirAccess.open(dir)
	if d:
		for f in (d.get_files() if not dir.ends_with("EGL") else []):
			if not known.has(dir + f):
				known[dir + f] = 1
				out.append(dir.trim_prefix("user://shader_cache/").left(60) + "/" + f)
		for s in d.get_directories():
			out += _made(dir + "/" + s)
	return out


func tell(what: String):
	var m := _made()
	late += m.size()
	print("%-34s %2d shaders compiled, longest frame %6.1f ms  %s" % [what, m.size(), longest, m if m and what != "start-up" else ""])
	longest = 0.0


## A small map with only these on it: [[square, kind]], [[square, power-up]], [[square, colour]], [square]
func ground(things := [], ups := [], gems := [], sheep := []):
	var b := Board.new(0, false, 1)
	b.g.resize(45)
	b.start = 18
	b.goal = 26
	b.side = "r"
	for t in things:
		b.g[t[0]] = t[1]
	b.ups = ups
	b.gems = gems
	b.sheep = sheep
	game.board = b
	game.new_turn(false)
	game.stage.frame()
	game.stage.see(game.stage.home, 22.0)
	await wait(0.45)


func right(n := 1):
	for i in n:
		await tap(KEY_RIGHT)
		await until(func(): return still() or game.scene == "end" or game.won, 8.0)
	await wait(0.6)


func _ready():
	await open(false)
	while not main.intro.going:
		await get_tree().process_frame
	started = true                       # all that's made ready must be, before the monkey moves
	tell("start-up")
	check(late > 0, "the caches were empty")
	late = 0
	await main.playing
	await wait(0.8)
	tell("the intro")
	game.kept.gems = 200
	for k in [KEY_RIGHT, KEY_DOWN, KEY_RIGHT, KEY_RIGHT, KEY_ENTER, KEY_ENTER, KEY_RIGHT]:
		await tap(k)
		await wait(0.2)
	tell("title")
	await tap(KEY_ENTER)
	await wait(0.6)
	for r in 5:
		for i in 7:
			await tap(KEY_RIGHT)
		tell("the garage, row %d" % (r + 1))
		await tap(KEY_DOWN)
	await tap(KEY_ESCAPE)
	await wait(0.6)
	await pad(JOY_BUTTON_DPAD_RIGHT)
	await wait(0.4)
	tell("title, with a controller")
	for side in ["r", "t", "b"]:                  # the ending, with the house on each side
		for i in 60:
			await play_map(1, side != "b", 4, "%s%d" % [side, i])
			if game.board.side == side:
				break
		tell("a map, the house at " + side)
		await solve()
		tell("to the house")
		await until(func(): return game.scene == "end", 25)
		await wait(2.5)
		tell("the car, and hooray")
	await tap(KEY_ENTER)
	await wait(1.2)
	tell("New road")
	for style in Looks.ALL.road.size():           # each kind of road, with a bend and a fall
		game.kept.look.road = style
		game.dress()
		await ground([[20, Board.WATER]])
		for k in [KEY_RIGHT, KEY_DOWN, KEY_RIGHT, KEY_UP, KEY_LEFT]:
			await tap(k)
			await until(still)
		tell("road %d, bends and a splash" % style)
	for t in [["a rock", Board.ROCK], ["a hole", Board.PIT], ["a dragon", Board.DRAGON], ["a lion", Board.LION], ["a hedge", Board.FENCE], ["a gate", Board.GATE]]:
		await ground([[19, t[1]]])
		await right()
		tell(t[0])
	for t in [[Board.WATER, "bridge"], [Board.PIT, "dirt"], [Board.ROCK, "hammer"], [Board.GATE, "key"]]:
		await ground([[20, t[0]]], [[19, t[1]]])
		await right(3)
		tell("power-up: " + t[1])
	await ground([], [[19, "hat"]], [[20, 1]])
	await right(2)
	tell("a hat and a gem")
	for t in [Board.GRASS, Board.WATER, Board.PIT, Board.ROCK]:
		await ground([[19, Board.BOULDER], [20, t]])
		await right(2)
		tell("a boulder onto %d" % t)
	await ground([], [], [], [19, 29])
	await right()
	await tap(KEY_ENTER)
	await wait(1.0)
	tell("sheep, and the horn")
	await ground()
	game.board.port_of = {19: 34, 34: 19}
	game.board.ports = [[19, 34]]
	game.new_turn(false)
	await wait(0.4)
	await right()
	tell("rabbit holes")
	for n in [9, 39, 169]:
		game.kept.gems = n
		await ground([], [], [[19, 1]])
		await right()
		await wait(1.6)
		tell("gift number %d" % (n / 10 + 1))
	await ground([[19, Board.WATER], [9, Board.ROCK], [27, Board.ROCK]])
	await right(5)
	await until(func(): return game.scene == "end")
	await wait(1.5)
	tell("Great try")
	await tap(KEY_ENTER)
	await wait(1.0)
	tell("the next builder")
	await tap(KEY_ESCAPE)
	await wait(5.0)
	tell("title again")
	check(late == 0, "nothing was compiled after the start-up")
	check(fresh.is_empty(), "and everything had been drawn the same way before it: %d ways" % ways.size())
	finish()
