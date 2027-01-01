extends "res://test/events.gd"
## Test only: does anything get made ready in the middle of a game? A new shader stops the TV for half a second. Run it
## with empty caches, as after an install:
##   XDG_DATA_HOME=<empty folder> MESA_SHADER_CACHE_DISABLE=true godot --path . res://test/first.tscn -- level=medium
## It goes through every screen, and everything that can happen in a voyage, and says which shaders were compiled where,
## and the longest frame. After the intro there should be none.
##
## That isn't the whole of it: the graphics driver makes its own version of a shader for each way it's drawn (one thing or
## a MultiMesh, which kinds of numbers the mesh has, what sort of picture it's drawn into), when it first is. Godot can't
## see that. So this also keeps a list of what was really in front of a camera during the start-up, and which sorts of flat
## things were on the screen, and complains about anything drawn in a new way later.

var known := {}
var longest := 0.0
var last := 0
var late := 0
var ways := {}                           # how things have been drawn, up to the end of the start-up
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
	if main == null or not is_instance_valid(main.game) or main.game.cam == null or not main.game.is_inside_tree():
		return
	_look(main.game, get_viewport(), 1.0)


## Everything under a node, with the viewport it's drawn into and how much of it can be seen through
func _look(n: Node, vp: Viewport, seen: float):
	if n is SubViewport:
		if n.render_target_update_mode == SubViewport.UPDATE_DISABLED:
			return
		vp = n                           # drawn even if the screen it's for is hidden
		seen = 1.0
	elif n is CanvasLayer:
		if not n.visible:
			return
		seen = 1.0
	elif n is Node3D:
		if not n.visible:
			return
		if n is GeometryInstance3D:
			_solid(n, vp)
	elif n is CanvasItem:
		seen *= n.modulate.a
		if not n.visible or seen < 0.01:
			for p in n.find_children("*", "SubViewport", true, false):
				_look(p, vp, 1.0)
			return
		if seen * n.self_modulate.a >= 0.01:
			_flat(n, vp)
	for c in n.get_children(true):
		_look(c, vp, seen)


func _solid(o: GeometryInstance3D, vp: Viewport):
	var cam := vp.get_camera_3d()
	if cam == null:
		return
	var many := o is MultiMeshInstance3D
	var mesh: Mesh = o.multimesh.mesh if many else o.mesh
	if mesh == null or (many and o.multimesh.visible_instance_count == 0) or not _in_view(o, cam.get_frustum()):
		return
	var m: ShaderMaterial = o.material_override
	_way("%s, %s, mesh format %s, into %s" % [m.shader.resource_path.get_file(), "many" if many else "one",
		"%x" % mesh.surface_get_format(0) if mesh is ArrayMesh else mesh.get_class(), _into(vp)], o)


func _flat(o: CanvasItem, vp: Viewport):
	if o.get_class() in ["Control", "Node2D"] and o.draw.get_connections().is_empty() and not (o.get_script() and o.has_method("_draw")):
		return                           # only holds other things
	if o is Label and o.text.is_empty() or o is TextureRect and o.texture == null:
		return
	var m := o.material
	var how := "plain"
	if m is ShaderMaterial:
		how = m.shader.resource_path.get_file()
	elif m is CanvasItemMaterial:
		how = "blend %d" % m.blend_mode
	var what := o.get_class()
	if what == "Control":                # it draws itself, and any of these may be something new
		what += " " + o.draw.get_connections()[0].callable.get_method() if o.draw.get_connections() else " with _draw"
	elif o is Label:
		what += " with an outline" if o.get_theme_constant("outline_size") > 0 else ""
	_way("flat: %s, %s, into %s" % [what, how, _into(vp)], o)


func _into(vp: Viewport) -> String:
	return "the screen" if vp == get_viewport() else "a picture (smooth %d%s%s)" % [vp.msaa_3d, ", see-through" if vp.transparent_bg else "", ", flat" if vp.disable_3d else ""]


func _way(way: String, o: Node):
	if ways.has(way):
		return
	ways[way] = 1
	if started:
		fresh[way] = "%s in %s" % [str(o.get_path()).right(70), main.game.scene]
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
	await open({coins = 200})
	started = true
	await wait(0.6)
	tell("start-up")
	check(late > 0, "the caches were empty")
	late = 0
	await tap(KEY_DOWN)
	await tap(KEY_UP)
	await wait(0.4)
	tell("title")
	await tap(KEY_ENTER)
	await until(func(): return game.scene == "chart" and not game.busy)
	await tap(KEY_RIGHT)
	await wait(0.5)
	tell("chart")
	await play(game.LV.voyages.size() - 1)
	tell("into a voyage")
	await ready_()
	await wait(0.5)
	tell("the parrot and its clue")
	var home_: Vector2i = game.sail.square(game.ms())
	for w in ["shark", "crocodile", "kraken"]:
		await hit(w)
		tell("into the " + w)
	for w in ["shark", "crocodile", "kraken"]:
		await shoot(w)
		tell("the cannon at the " + w)
	put(home_)                           # they leave it outside the sea
	await tap(KEY_ENTER)
	for i in game.hud.clue.words.size():
		await tap(KEY_ENTER)
		await until(func(): return not game.word_busy, 12)
		await tap(KEY_RIGHT)
	await wait(1.0)
	await tap(KEY_ESCAPE)
	tell("help with every word")
	for i in game.V.clues.size():
		var c: Dictionary = game.V.clues[i]
		await until(func(): return game.clue_i == i and game.up and not game.showing, 30)
		if c.last:
			await wait(1.5)
			tell("the clouds part")
		if i == 1:                       # the wrong island first
			await sail_to(range(game.voyage.isl.size()).filter(func(n): return n != c.to and not game.voyage.isl[n].cloud)[0])
			await wait(2.0)
			tell("the wrong island")
		if not await sail_to(c.to, true):
			check(false, "sailed to clue %d's island, from %s: %s" % [i + 1, game.sail.square(game.ms()), way(c.to)])
		if not c.last:
			await wait(1.5)
			tell("treasure %d" % (i + 1))
	await wait(4.0)
	tell("the chest and its coins")
	await until(func(): return game.scene == "chart" and not game.busy, 25)
	await until(func(): return not game.hud.chart.sailing, 15)
	await wait(0.4)
	tell("the chart, with a flag")
	await tap(KEY_ESCAPE)
	await wait(0.6)
	await tap(KEY_DOWN)
	await tap(KEY_ENTER)
	await wait(1.0)
	tell("my ship")
	for row in 3:
		var n: int = game.hud.shop.tiles[row].size()
		for i in n - 1:
			await tap(KEY_RIGHT)
			await wait(0.15)
		await tap(KEY_ENTER)             # the last one is bought and put on
		await wait(1.2)
		tell("the %s" % ["sails", "flags", "paint"][row])
		await tap(KEY_DOWN)
	await tap(KEY_ESCAPE)
	await wait(0.6)
	tell("the title with the new ship")
	game.open_parents()
	await wait(0.6)
	await tap(KEY_DOWN)
	await tap(KEY_RIGHT)
	await tap(KEY_DOWN)
	await wait(0.4)
	tell("the grown-ups' screen")
	await tap(KEY_ESCAPE)
	await wait(0.4)
	# the whole shark, and a voyage for every sort of island
	game.save.shark = "a"
	for k in game.LV.voyages.size():
		game.set_up(k)
		game._show("play")
		await wait(1.0)
	tell("every voyage, with the whole shark")
	# a finger, and then a controller, bring a way back
	game.to_title()
	await wait(0.4)
	await tap(KEY_ENTER)
	await until(func(): return game.scene == "chart" and not game.busy)
	await click(Vector2(800, 860), true)
	await wait(0.4)
	tell("a finger")
	await play(0)
	await ready_()
	await click(game.hud.px(Vector2(800, 300)) + game.hud.pages.play.position / 1.2, true)
	await wait(2.5)
	tell("a finger sends the ship off")
	await tap(KEY_ESCAPE)
	await until(func(): return game.scene == "chart" and not game.busy)
	await pad(JOY_BUTTON_DPAD_LEFT)
	await wait(0.4)
	tell("a controller")
	check(late == 0, "nothing was compiled after the intro")
	check(fresh.is_empty(), "and everything had been drawn the same way before it: %d ways" % ways.size())
	opt.unlisted = 1
	finish()
