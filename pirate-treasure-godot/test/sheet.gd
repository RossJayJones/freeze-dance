extends Node3D
## Test only: every drawing side by side under the game's own camera.   ... res://test/sheet.tscn -- out=<file> page=<n>

const Facts := preload("res://scripts/facts.gd")
const Store := preload("res://scripts/store.gd")
const World := preload("res://scripts/world.gd")
const Art := preload("res://scripts/art.gd")
const Sea := preload("res://scripts/sea_art.gd")
const Thing := preload("res://scripts/thing.gd")
const Paper := preload("res://scripts/paper.gd")


func isle(w: int, place: String, i: float, j: float, animal := "", up := Vector2.ZERO, size := 1.0, big := false):
	var t := Thing.new("isle_%d_%s_%d" % [w, place, int(big)], Sea.island.bind(w, place, big), Facts.water_life(), World.flat())
	t.position = World.sq(i + (w - 1) / 2.0, j)
	t.ground(World.LAND)
	add_child(t)
	if animal:
		var a := Thing.new(animal, Art.make.bind(animal), Facts.life(animal), World.lean(), size)
		a.position = t.position + Vector3(up.x / 128, World.LAND, 0) + World.lean() * Vector3(0, up.y / 128, 0.1) + (Vector3(0, .27, .25) if place == 'tub' else Vector3(0, 0, 0.27))
		a.ground(World.LAND)
		add_child(a)


func _ready():
	var opt := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		opt[kv[0]] = kv[1]
	RenderingServer.global_shader_parameter_set("paper", Paper.grain())
	RenderingServer.global_shader_parameter_set("paint", Paper.paint())
	add_child(World.camera())
	var m := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(40, 24)
	m.mesh = q
	m.position = World.at(800, 450)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/sea.gdshader")
	m.material_override = mat
	add_child(m)
	if opt.get("page", "1") == "3":
		# every animal in every place, small and then big, with the top row where the top row really is
		var Isles := load("res://scripts/isles.gd")
		var j := int(opt.get("from", "0"))
		var i := 0.0
		for big in [false, true]:
			for place in ["tub", "mud", "hut", "rock", ""]:
				for a in ["pig", "dog", "cat", "hen", "frog", "crab"]:
					var o := {x = false, place = place, animal = a, big = big}
					var w: int = load("res://scripts/levels.gd").width(o)
					if i + w > 18:
						i = 0
						j += 1
					var n: Node3D = Isles.whole(o)
					n.position = World.sq(i + (w - 1) / 2.0, j)
					add_child(n)
					i += w
	elif opt.get("page", "1") == "1":
		isle(2, "tub", 0, 0, "pig_bath", Vector2(0, 12), 1)
		isle(2, "hut", 3, 0, "cat", Vector2(30, 66), 1.12)
		isle(1, "rock", 6, 0, "frog", Vector2(-4, 74), 1.25)
		isle(2, "mud", 8, 0, "dog_mud", Vector2.ZERO, 0.8)
		isle(1, "", 11, 0, "hen", Vector2.ZERO, 1.7)
		isle(1, "", 13, 0, "crab", Vector2.ZERO, 1.45)
		isle(1, "", 15, 0, "pig")
		isle(2, "hill", 0, 2)
		var x := Thing.new("xmark", Art.make.bind("xmark"), [], World.lean(), 0.95)
		x.position = World.sq(0.5, 2) + Vector3(0, World.LAND, 0.32) + World.lean() * Vector3(0, 0.46, 0.33)
		add_child(x)
		isle(2, "tub", 3, 2)
		isle(2, "hut", 6, 2)
		isle(1, "rock", 9, 2)
		isle(2, "mud", 11, 2)
		isle(1, "sand", 14, 2)
		isle(1, "palm", 16, 2)
		isle(2, "decoy_palm", 0, 4)
		isle(2, "decoy_rocks", 3, 4)
		isle(1, "", 6, 4, "dog", Vector2.ZERO, 0.95)
		isle(1, "", 8, 4, "cat", Vector2.ZERO, 1.5)
		isle(1, "", 10, 4, "frog", Vector2.ZERO, 1.6)
		isle(2, "", 12, 4, "pig", Vector2.ZERO, 1.3, true)
		isle(2, "tub", 15, 4, "cat", Vector2(0, 12), 1.45)
		isle(2, "hut", 0, 6, "pig", Vector2(0, 90), 0.72)
		isle(1, "rock", 3, 6, "dog", Vector2(-2, 78), 0.68)
		isle(2, "mud", 5, 6, "pig", Vector2.ZERO, 0.9)
		isle(1, "rock", 8, 6, "hen", Vector2(-4, 74), 1.2)
		isle(1, "rock", 10, 6, "cat", Vector2(-4, 74), 1.12)
		isle(2, "tub", 12, 6, "frog", Vector2(0, 8), 1.6)
		isle(2, "hut", 15, 6, "hen", Vector2(30, 66), 1.2)
	else:
		var n := 0
		var sails: Array = Sea.SAILS.keys()
		for s in sails:
			ship(s, Sea.FLAGS.keys()[n % 5], Sea.HULLS.keys()[n % 5], 1 + n * 2.4, 1, n * 90)
			n += 1
		var put := func(id: String, i: float, j: float, stand: Basis, life := [], up := 0.0):
			var t := Thing.new(id, Callable(Sea, id), life, stand)
			t.position = World.sq(i, j, up)
			add_child(t)
		put.call("fin", 1, 3, World.flat(), Facts.beast_life("fin"))
		put.call("shark", 3, 3, World.flat(), Facts.beast_life("shark"))
		put.call("croc", 5.5, 3, World.flat(), Facts.beast_life("croc"))
		put.call("kraken", 8.5, 3.5, World.flat(), Facts.beast_life("kraken"))
		put.call("shoal", 11, 3, World.flat(), Facts.water_life())
		put.call("parrot", 13, 3, World.lean(), Facts.parrot_life(true), 1)
		put.call("parrot", 15, 3, World.lean(), Facts.parrot_life(false), 1)
		put.call("cloud", 2, 5.5, World.lean(), [], 1)
		put.call("gull", 5, 5.5, World.flat(), Facts.gull_life(), 2)
		put.call("cannon", 16.5, 3, World.flat())
		n = 0
		for id in ["pot", "cup", "bag", "box", "chest", "coins", "coin"]:
			var t := Thing.new(id, Art.make.bind(id), [], World.lean(), 1.6)
			t.position = World.sq(6.5 + n * 1.6, 5.6, 0.5)
			add_child(t)
			n += 1
	for i in int(opt.get("frames", "12")):
		await RenderingServer.frame_post_draw
	if opt.has("out"):
		get_viewport().get_texture().get_image().save_png(opt.out)
		print("tris ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		for k in Thing.Store.things:
			var th = Thing.Store.things[k]
			if th is Array:
				printraw(k, ":", th[0].surface_get_array_index_len(0) / 3, " ")
		print()
		get_tree().quit()


func ship(sail: String, flag: String, hull: String, i: float, j: float, deg: float):
	var o := Node3D.new()
	o.position = World.sq(i, j)
	o.rotation.y = -deg_to_rad(deg)
	add_child(o)
	for p in [["hull_" + hull, Sea.hull.bind(hull), []], ["sail_" + sail, Sea.sail.bind(sail), Facts.ship_life()], ["flag_" + flag, Sea.flag.bind(flag), Facts.ship_life()], ["wake", Sea.wake, Facts.water_life()]]:
		o.add_child(Thing.new(p[0], p[1], p[2], World.flat(), 1.0, p[0] != "wake"))
