extends SceneTree
## Works out every shape and picture, and packs them and the sounds into baked/things.res, so the TV only has to read them.
## Run by tools/bake.sh. Not part of the game.

const Store := preload("res://scripts/store.gd")
const Animals := preload("res://scripts/animals.gd")
const Hazard := preload("res://scripts/hazard.gd")
const Machines := preload("res://scripts/machines.gd")
const Pictures := preload("res://scripts/pictures.gd")
const Place := preload("res://scripts/place.gd")
const Scenery := preload("res://scripts/scenery.gd")
const Sound := preload("res://scripts/sound.gd")


func _init():
	var t := Time.get_ticks_msec()
	Store.opened = true                  # start from nothing
	for id in Animals.WHO:
		_shape(id, Animals.make.bind(id))
	for k in Hazard.ALL:
		_shape(k, Hazard.maker(k))
	for id in ["helicopter", "line", "arrow", "warning", "present"]:
		_shape(id, Callable(Machines, id))
	for k in Scenery.KEYS:
		Store.thing("land_" + k, func(): return Scenery.new().land(k))
		Store.thing("wings_" + k, func(): return Scenery.new().wings(k))
		_shape("shelter_" + k, Scenery.shelter.bind(k))
		_shape("front_" + k, Scenery.front.bind(k))
		_shape("clouds_" + k, Scenery.clouds.bind(k))
	Place.snow_mesh()
	for i in Pictures.ICONS:
		Pictures.icon(i)
	var plan := Pictures.intro_layers()
	for l in plan.layers:
		var wide: float = l.box[2] * 1920.0 * (plan.window[2] if l.face else 1.0)
		Pictures.intro(l.name, int(wide) if l.name != "fmBg" else 960)
	Pictures.ring(Store.things.intro_fmP)
	Sound.load_all()
	var r := Resource.new()
	r.set_meta("stamp", Store.stamp())
	r.set_meta("things", Store.things)
	DirAccess.make_dir_recursive_absolute("res://baked")
	var err := ResourceSaver.save(r, Store.PATH, ResourceSaver.FLAG_COMPRESS)
	print("baked %d things, %d kB, in %d ms%s" % [Store.things.size(), FileAccess.get_file_as_bytes(Store.PATH).size() / 1024, Time.get_ticks_msec() - t, "" if err == OK else ", but saving failed: %d" % err])
	quit(err)


func _shape(id: String, make: Callable):
	Store.thing(id, func(): return make.call().meshes())
