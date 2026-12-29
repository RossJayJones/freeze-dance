extends "res://test/kit.gd"
## Test only: does anything get made ready in the middle of a game? A new shader stops the TV for half a second. Run it
## with empty caches, as after an install:
##   XDG_DATA_HOME=<empty folder> MESA_SHADER_CACHE_DISABLE=true godot --path . res://test/first.tscn -- level=medium
## It goes through every screen, and everything that can happen to a ball, and says which shaders were compiled where,
## and the longest frame. After the intro there should be none.
##
## That isn't the whole of it: the graphics driver makes its own version of a shader for each way it's drawn (one thing or
## a MultiMesh, which kinds of numbers the mesh has), when it first is. Godot can't see that. So this also keeps a list of
## what was really in front of the camera during the start-up, and complains about anything drawn in a new way later.

var known := {}
var longest := 0.0
var last := 0
var late := 0
var ways := {}           # how things have been drawn, up to the end of the start-up
var fresh := {}
var started := false


func _process(dt):
	super(dt)
	var t := Time.get_ticks_usec()
	if last:
		longest = maxf(longest, (t - last) / 1000.0)
	last = t


func _enter_tree():
	RenderingServer.frame_pre_draw.connect(_drawn)


func _exit_tree():
	RenderingServer.frame_pre_draw.disconnect(_drawn)


func _drawn():
	if main == null or not is_instance_valid(main.game) or main.game.cam == null or not main.game.is_inside_tree():
		return
	var g: Node3D = main.game
	var sides: Array = g.cam.get_frustum()
	for o: GeometryInstance3D in g.find_children("*", "GeometryInstance3D", true, false):
		if not o.is_visible_in_tree():
			continue
		var many := o is MultiMeshInstance3D
		var mesh: Mesh = o.multimesh.mesh if many else o.mesh
		if mesh == null or (many and o.multimesh.visible_instance_count == 0) or not _in_view(o, sides):
			continue
		var m: ShaderMaterial = o.material_override
		var way := "%s, %s, mesh format %s" % [m.shader.resource_path.get_file(), "many (%s%s)" % ["colours " if o.multimesh.use_colors else "", "custom" if o.multimesh.use_custom_data else ""] if many else "one",
			"%x" % mesh.surface_get_format(0) if mesh is ArrayMesh else mesh.get_class()]
		if not started:
			ways[way] = 1
		elif not ways.has(way):
			ways[way] = 1
			fresh[way] = "%s in %s" % [o.get_path().get_concatenated_names().right(60), g.where()]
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


func _ready():
	await open()
	started = true
	await wait(0.5)
	tell("start-up")
	check(late > 0, "the caches were empty")
	late = 0
	await tap(KEY_RIGHT)
	await wait(0.3)
	tell("title")
	await tap(KEY_ENTER)
	await wait(1.0)
	tell("golfers")
	await tap(KEY_ENTER)
	await wait(0.7)
	tell("a golfer picked, confetti")
	await wait(0.9)
	tell("the second player's golfers")
	await tap(KEY_ENTER)
	await until(func(): return game.scr == "courses")
	await wait(0.8)
	tell("courses")
	await tap(KEY_RIGHT)
	await tap(KEY_ENTER)
	await wait(1.5)
	tell("the hole comes up")
	await turn()
	await wait(0.5)
	tell("aim")
	await tap(KEY_ENTER)
	await wait(0.5)
	tell("club")
	await tap(KEY_ESCAPE)
	await shoot("right", "iron", 4)
	await wait(1.6)
	tell("the shot")
	await turn()
	tell("the frog")
	await shoot("right", "driver", 9)
	await until(func(): return game.holed.has(true), 20)
	await wait(1.5)
	tell("in the hole")
	await turn()
	await shoot("right", "driver", 9)
	await until(func(): return game.step == "holeEnd")
	await wait(2.5)
	tell("the hole's sheet")
	await begin_at(1, 2, [Vector2i(1, 1), Vector2i(3, 1)])
	await tap(KEY_ENTER)
	await wait(0.3)
	tell("another hole")
	await tap(KEY_ESCAPE)
	await shoot("down", "iron", 3)
	await turn()
	tell("into the trees")
	for at in [Vector2i(12, 1), Vector2i(9, 7)]:
		await begin_at(1, 2, [at])
		await wait(0.4)
		tell("at %s" % at)
	await begin_at(0, 1, [Vector2i(9, 2)])
	await tap(KEY_L)
	await wait(1.0)
	tell("the whole hole")
	await tap(KEY_L)
	await wait(0.6)
	await shoot("down", "putter", 1)
	await wait(2.5)
	tell("sand")
	game.holed = game.holed.map(func(_h): return true)
	game.hi = 2
	for p in game.n:
		game.score[p] = [1, 2, 3]
	game.hole_done()
	await wait(1.5)
	await tap(KEY_ENTER)
	await wait(3.0)
	tell("the prizes")
	game.home()
	await wait(1.0)
	tell("title again")
	check(late == 0, "nothing was compiled after the intro")
	check(fresh.is_empty(), "and everything had been drawn the same way before it: %d ways" % ways.size())
	finish()
