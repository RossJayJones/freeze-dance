extends SceneTree
## Works out every shape and picture, and packs them and the sounds into baked/things.res, so the TV only has to read them.
## Run by tools/bake.sh. Not part of the game. If something's left out here the game still makes it, but prints "not baked".

const Store := preload("res://scripts/store.gd")
const Board := preload("res://scripts/board.gd")
const Land := preload("res://scripts/land.gd")
const Pictures := preload("res://scripts/pictures.gd")
const Shadows := preload("res://scripts/shadows.gd")
const Sound := preload("res://scripts/sound.gd")
const Stage := preload("res://scripts/stage.gd")
const MODELS := ["dozer", "hat:0", "hat:1", "hat:2", "hat:3", "hat:4", "car", "dragon", "lion",
	"rock_a", "rock_b", "rubble", "filled", "island", "bridge:0", "bridge:1", "hedge", "hedge_join", "gate", "gate_open", "mound:0", "mound:1", "mound:2",
	"fir", "oak", "bush", "fence", "cone", "sign_dig", "barrier", "tuft", "pot", "brush", "pencil", "daisy", "gem", "sheep", "boulder", "rabbit",
	"medal:bridge", "medal:dirt", "medal:hammer", "medal:key", "medal:hat", "family:0", "family:1", "workshop", "house"]
const CASTS := ["dozer", "car", "hat:0", "hat:1", "hat:2", "hat:3", "hat:4"]      # their shadows are drawn as they move


func _init():
	var t := Time.get_ticks_msec()
	Store.opened = true                  # start from nothing
	for id in MODELS:
		Store.model(id)
	Shadows.sheet()
	for id in Store.things.keys():       # only wanted for the sheet of shadows
		if Shadows.WHO.has(id) and not MODELS.has(id):
			Store.things.erase(id)
	for id in MODELS:
		if not CASTS.has(id):
			Store.things[id] = [Store.things[id][0], null]
	Store.thing("grain", Land.grain)
	Store.thing("grass", Land.grass)
	Store.thing("hole", Land.hole)
	for k in ["outer", "along_x", "along_z", "inner", "full"]:
		Store.thing("pond_" + k, Land.pond.bind(k))
	for s in 2:
		for k in ["slab", "table"]:
			Store.thing(k + str(s), Callable(Land, k).bind(Board.SIZES[s].cols, Board.SIZES[s].rows))
	for k in Land.KINDS:
		for st in 4:
			Stage.road_piece(k, st)
	for i in Pictures.ICONS:
		Pictures.icon(i)
	for i in Pictures.PICS:
		Pictures.pic(i)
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
