extends SceneTree
## Works out every shape, sound and picture and keeps them in baked/things.res, so the TV only has to read them.
## Run by tools/bake.sh. Not part of the game.

const Store := preload("res://scripts/store.gd")
const Models := preload("res://scripts/models.gd")
const Stuff := preload("res://scripts/stuff.gd")
const Sand := preload("res://scripts/sand.gd")
const Crane := preload("res://scripts/crane.gd")
const Wall := preload("res://scripts/wall.gd")
const Pictures := preload("res://scripts/pictures.gd")
const Sound := preload("res://scripts/sound.gd")


func _init():
	var t := Time.get_ticks_msec()
	Store.opened = true   # start from nothing
	var all := Models.all(Pictures.WORDS)
	for id in Stuff.ALL:
		all["stuff_" + id] = Stuff.make.bind(id)
	for id in ["rim", "pool", "bubble"]:
		all["sand_" + id] = Sand.make.bind(id)
	for id in Crane.PARTS:
		all["crane_" + id] = Crane.make.bind(id)
	all["wall_block"] = Wall.make
	var corners := 0
	for id in all:
		var m: Array = Store.thing(id, func(): return all[id].call().meshes())
		corners += m[0].surface_get_array_len(0)
	Store.thing("crowd", Models._crowd)
	for w in Pictures.WORDS:
		Pictures.word(w)
	for i in Pictures.ICONS:
		Pictures.icon(i)
	var plan := Pictures.intro_layers()
	for l in plan.layers:
		var wide: float = l.box[2] * 1920.0 * (plan.window[2] if l.face else 1.0)
		Pictures.intro(l.name, int(wide) if l.name != "fmBg" else 960)
	Pictures.ring(Store.things.intro_fmP)
	Store.things["dirt"] = FileAccess.get_file_as_bytes("res://art/dirt.webp")
	var s := Sound.new()
	Store.things["sounds"] = s._make()
	s.free()
	var r := Resource.new()
	r.set_meta("stamp", Store.stamp())
	r.set_meta("things", Store.things)
	DirAccess.make_dir_recursive_absolute("res://baked")
	var err := ResourceSaver.save(r, Store.PATH, ResourceSaver.FLAG_COMPRESS)
	print("baked %d things, %d corners, %d kB, in %d ms%s" % [Store.things.size(), corners, FileAccess.get_file_as_bytes(Store.PATH).size() / 1024, Time.get_ticks_msec() - t, "" if err == OK else ", but saving failed: %d" % err])
	quit(err)
