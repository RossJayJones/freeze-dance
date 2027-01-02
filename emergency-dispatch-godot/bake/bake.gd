extends SceneTree
## Works out every shape, sound and picture and keeps them in baked/things.res, so the TV only has to read them.
## Run by tools/bake.sh. Not part of the game.

const Store := preload("res://scripts/store.gd")
const Pictures := preload("res://scripts/pictures.gd")
const Sound := preload("res://scripts/sound.gd")


func _init():
	var t := Time.get_ticks_msec()
	Store.opened = true   # start from nothing
	var plan := Pictures.intro_layers()
	for l in plan.layers:
		var wide: float = l.box[2] * 1920.0 * (plan.window[2] if l.face else 1.0)
		Pictures.intro(l.name, int(wide) if l.name != "fmBg" else 960)
	Pictures.ring(Store.things.intro_fmP)
	var Calls: GDScript = load("res://scripts/calls.gd")
	for c in Calls.CALLS:
		Pictures.photo(c.place)
	for c in Calls.CHILDREN:
		Pictures.photo(c.name)
	var Stage: GDScript = load("res://scripts/stage.gd")
	for k in Stage.SHAPES:
		Stage.shape(k)
	var Plan: GDScript = load("res://scripts/plan.gd")
	for k in Plan.KINDS.keys() + Plan.TRAFFIC.keys():
		load("res://scripts/vehicle.gd").shape(k)
		if Plan.KINDS.has(k):
			for part in ["drive", "rescue"]:
				load("res://scripts/vehicle.gd").shape(k, part)
	load("res://scripts/vehicle.gd").shape("fire_bare", "rescue")
	load("res://scripts/fx.gd").new().free()
	for k in ["town", "party"]:
		load("res://scripts/music.gd").tune(k)
	var s := Sound.new()
	Store.things["sounds"] = s._make()
	s.free()
	for k in Store.things:
		if Store.things[k] == null or (Store.things[k] is Array and Store.things[k].has(null)):
			print("couldn't make %s, so nothing was saved" % k)
			quit(1)
			return
	var r := Resource.new()
	r.set_meta("stamp", Store.stamp())
	r.set_meta("things", Store.things)
	DirAccess.make_dir_recursive_absolute("res://baked")
	var err := ResourceSaver.save(r, Store.PATH, ResourceSaver.FLAG_COMPRESS)
	print("baked %d things, %d kB, in %d ms%s" % [Store.things.size(), FileAccess.get_file_as_bytes(Store.PATH).size() / 1024, Time.get_ticks_msec() - t, "" if err == OK else ", but saving failed: %d" % err])
	quit(err)
