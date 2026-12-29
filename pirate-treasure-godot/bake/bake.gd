extends SceneTree
## Works out every shape, picture and voyage, and packs them and the sounds into baked/things.res, so the TV only has to
## read them. Also writes bake/lines.txt. Run by tools/bake.sh. Not part of the game.

const Store := preload("res://scripts/store.gd")
const Art := preload("res://scripts/art.gd")
const Fx := preload("res://scripts/fx.gd")
const Isles := preload("res://scripts/isles.gd")
const Levels := preload("res://scripts/levels.gd")
const Lines := preload("res://scripts/lines.gd")
const Paper := preload("res://scripts/paper.gd")
const Pictures := preload("res://scripts/pictures.gd")
const Sea := preload("res://scripts/sea_art.gd")
const Ship := preload("res://scripts/ship.gd")
const Shop := preload("res://scripts/shop_list.gd")
const Sound := preload("res://scripts/sound.gd")


func _init():
	var t := Time.get_ticks_msec()
	Store.opened = true                  # start from nothing
	Store.thing("paper_grain", Paper.grain)
	Store.thing("paper_paint", Paper.paint)
	for id in Isles.ANIMALS + ["pig_bath", "dog_mud", "xmark", "pot", "cup", "bag", "box", "chest", "lid", "coins"]:
		_shape(id, Art.make.bind(id))
	for w in [1, 2, 3]:
		for place in ["", "sand", "tub", "mud", "hut", "rock", "palm", "hill"]:
			for big in ([false, true] if place in ["", "tub", "mud", "hut", "rock"] else [false]):
				var o := {x = place == "hill", place = place, animal = "" if place else "pig", big = big}
				if Levels.width(o) == w or (place == "" and not big and w == 2) or w == Levels.width(o.merged({animal = "cat"}, true)) or w == Levels.width(o.merged({animal = "dog"}, true)):
					_shape("isle_%d_%s_%d" % [w, place, int(big)], Sea.island.bind(w, place, big))
	for p in ["hill", "decoy_palm", "decoy_rocks"]:
		_shape("prop_" + p, Sea.prop.bind(p))
	for id in ["fin", "fin_left", "shark", "shark_left", "croc", "kraken"]:
		_shape(id, Sea.beast.bind(id))
	for id in ["cloud", "shoal", "gull", "parrot", "wake", "cannon", "ball", "sunburst"]:
		_shape(id, Callable(Sea, id))
	_shape("wave_a", Sea.wave.bind(1500, 40, 250, "4a9096", "bfe6de", 0.55))
	_shape("wave_b", Sea.wave.bind(1500, 40, 330, "357f88", "e6f3f0", 0.05))
	_shape("wave_c", Sea.wave.bind(1500, 36, 290, "266a75", "e6f3f0", 0.7))
	for row in Shop.ROWS:
		for id in Shop.ITEMS[row]:
			for tall in [false, true]:
				var p := Ship.part(row, id, tall)
				_shape(p[0], p[1])
	var fx := Fx.new()
	for i in ["star", "drop", "puff"]:
		Store.thing("bit_" + i, Callable(fx, "_" + i))
	fx.free()
	for i in Pictures.ICONS:
		Pictures.icon(i)
	for i in Array(DirAccess.get_files_at("res://art/pics")).filter(func(f): return f.ends_with(".png")).map(func(f): return f.get_basename()):
		Pictures.pic(i)
	var plan := Pictures.intro_layers()
	for l in plan.layers:
		var wide: float = l.box[2] * 1920.0 * (plan.window[2] if l.face else 1.0)
		Pictures.intro(l.name, int(wide) if l.name != "fmBg" else 960)
	Pictures.ring(Store.things.intro_fmP)
	Sound.load_all()
	var solved := {}
	var L := Levels.parse(FileAccess.get_file_as_string("res://levels.md"))
	for v in L.voyages:
		solved[Levels.lay_key(v)] = v.L
	Store.things.solved = solved
	var f := FileAccess.open("res://bake/lines.txt", FileAccess.WRITE)
	f.store_string("\n".join(Lines.every(L)) + "\n")
	f.close()
	var r := Resource.new()
	r.set_meta("stamp", Store.stamp())
	r.set_meta("things", Store.things)
	DirAccess.make_dir_recursive_absolute("res://baked")
	var err := ResourceSaver.save(r, Store.PATH, ResourceSaver.FLAG_COMPRESS)
	print("baked %d things, %d kB, in %d ms, and listed %d lines%s" % [Store.things.size(), FileAccess.get_file_as_bytes(Store.PATH).size() / 1024, Time.get_ticks_msec() - t, Lines.every(L).size(), "" if err == OK else ", but saving failed: %d" % err])
	quit(err)


func _shape(id: String, make: Callable):
	Store.thing(id, func(): return make.call().meshes())
