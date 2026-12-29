extends SceneTree
## Works out every shape, sound and picture and keeps them in baked/things.res, so the TV only has to read them.
## Run by tools/bake.sh. Not part of the game.

const Store := preload("res://scripts/store.gd")
const Animals := preload("res://scripts/animals.gd")
const Course := preload("res://scripts/course.gd")
const Levels := preload("res://scripts/levels.gd")
const Pictures := preload("res://scripts/pictures.gd")
const Sound := preload("res://scripts/sound.gd")
const Things := preload("res://scripts/things.gd")


func _init():
	var t := Time.get_ticks_msec()
	Store.opened = true   # start from nothing
	for id in Things.IDS:
		Things.mesh(id)
	for k in Animals.KINDS:
		Store.thing("animal_" + k, func(): return Animals.golfer(k))
	# the holes, and the answers to "can it be finished, and in how few shots?"
	var L := Levels.parse(FileAccess.get_file_as_string("res://levels.md"), Store.thing("solved", func(): return {}))
	for p in L.problems:
		print("levels.md: ", p)
	var n := 0
	var solved: Dictionary = Store.things.solved
	for c in L.courses:
		for h in c.holes:
			solved[Levels.key(h)] = h.least
		for h in c.holes.slice(0, 3):
			Course.prepare(h)
			n += 1
	Course.prepare(load("res://scripts/game.gd").PARK)
	for k in Pictures.FLAT + Pictures.PICS:
		Pictures.pic(k)
	var plan := Pictures.intro_layers()
	for l in plan.layers:
		var wide: float = l.box[2] * 1920.0 * (plan.window[2] if l.face else 1.0)
		Pictures.intro(l.name, int(wide) if l.name != "fmBg" else 960)
	Pictures.ring(Store.things.intro_fmP)
	var s := Sound.new()
	Store.things["sounds"] = s._make()
	s.free()
	for id in ["star", "club_putter", "club_iron", "club_driver", "club_wedge"]:
		Store.things.erase("thing_" + id)          # only their pictures are used
	var r := Resource.new()
	r.set_meta("stamp", Store.stamp())
	r.set_meta("things", Store.things)
	DirAccess.make_dir_recursive_absolute("res://baked")
	var err := ResourceSaver.save(r, Store.PATH, ResourceSaver.FLAG_COMPRESS)
	print("baked %d things, %d holes, %d kB, in %d ms%s" % [Store.things.size(), n, FileAccess.get_file_as_bytes(Store.PATH).size() / 1024, Time.get_ticks_msec() - t, "" if err == OK else ", but saving failed: %d" % err])
	quit(err)
