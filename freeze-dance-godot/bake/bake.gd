extends SceneTree
## Works out every shape and picture, and packs them and the sounds and tunes into baked/things.res, so the TV only has to read
## them. Run by tools/bake.sh. Not part of the game.

const Store := preload("res://scripts/store.gd")
const Dancers := preload("res://scripts/dancers.gd")
const Pictures := preload("res://scripts/pictures.gd")
const Props := preload("res://scripts/props.gd")
const Sound := preload("res://scripts/sound.gd")
const Scenery := preload("res://scripts/scenery.gd")
const Bits := preload("res://scripts/bits.gd")


func _init():
	var t := Time.get_ticks_msec()
	Store.opened = true                  # start from nothing
	for id in Dancers.ORDER:
		Store.thing(id, func(): return Dancers.make(id).meshes())
	for id in Props.ALL:
		Store.thing(id, func(): return Props.make(id).meshes())
	Store.thing("block", Props.block)
	Store.thing("scenery", func(): return Scenery.scenery().meshes())
	Store.thing("sunburst", func(): return Scenery.sunburst().meshes())
	Store.thing("mirror_ball", func(): return Scenery.mirror_ball().meshes())
	Store.thing("moon", func(): return Scenery.moon_shape().meshes())
	Store.thing("beam", Scenery.beam_shape)
	for id in ["star", "puff", "ice", "paper"]:
		Store.thing("bit_" + id, Callable(Bits, id))
	var tris := ""
	for id in Store.things:
		if Store.things[id] is Array:
			tris += " %s %d" % [id, Store.things[id][0].surface_get_array_index_len(0) / 3]
	print("triangles, outline included:", tris)
	for i in Pictures.ICONS:
		Pictures.icon(i)
	var plan := Pictures.intro_layers()
	for l in plan.layers:
		var wide: float = l.box[2] * 1920.0 * (plan.window[2] if l.face else 1.0)
		Pictures.intro(l.name, int(wide) if l.name != "fmBg" else 960)
	Pictures.ring(Store.things.intro_fmP)
	Sound.load_all()
	var tunes := Sound.load_tunes()
	DirAccess.make_dir_recursive_absolute("res://baked")
	for id in tunes:
		var o := Resource.new()
		o.set_meta("ogg", FileAccess.get_file_as_bytes(tunes[id].file))
		ResourceSaver.save(o, Sound.BAKED % id)
		print("tune for %s: %s, %d beats at %d" % [id, tunes[id].from, tunes[id].beats, tunes[id].bpm])
	var r := Resource.new()
	r.set_meta("stamp", Store.stamp())
	r.set_meta("things", Store.things)
	var err := ResourceSaver.save(r, "res://baked/new.res", ResourceSaver.FLAG_COMPRESS)
	if err == OK:                        # in one go, as the game may be starting
		err = DirAccess.rename_absolute("res://baked/new.res", Store.PATH)
	print("baked %d things, %d kB, in %d ms%s" % [Store.things.size(), FileAccess.get_file_as_bytes(Store.PATH).size() / 1024, Time.get_ticks_msec() - t, "" if err == OK else ", but saving failed: %d" % err])
	quit(err)
