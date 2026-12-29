extends RefCounted
## Shapes and pictures are all worked out in code. That's slow on a TV, so bake/bake.gd works them out ahead of time and
## keeps them in baked/things.res. Without that file, or on a computer when the code behind it has changed, each thing is
## made here the first time it's wanted.

const PATH := "res://baked/things.res"
const FROM := ["kit", "models", "land", "shadows", "pictures", "sound", "fx"]

static var things := {}
static var opened := false
static var from_file := false


static func stamp() -> String:
	var s := ""
	for f in FROM:
		s += FileAccess.get_file_as_string("res://scripts/%s.gd" % f)
	return s.md5_text()


static func open():
	if opened:
		return
	opened = true
	if not ResourceLoader.exists(PATH):
		return
	var r: Resource = load(PATH)
	if OS.has_feature("editor") and FileAccess.file_exists("res://scripts/kit.gd") and r.get_meta("stamp", "") != stamp():
		print("baked/things.res is out of date: run tools/bake.sh. Making everything now instead.")
		return
	things = r.get_meta("things")
	from_file = true


## What makes a shape: a function in one of the drawing scripts. They're long, and slow for a TV to
## compile, so none is loaded unless there's something in it that hasn't been baked.
static func maker(file: String, what: String, args := []) -> Callable:
	return func(): return Callable(load("res://scripts/%s.gd" % file), what).callv(args)


static func thing(id: String, make: Callable):
	open()
	if not things.has(id):
		if from_file:
			print("not baked: ", id)
		things[id] = make.call()
	return things[id]


## [the model with its outline, the bare shape for its shadow]
static func model(id: String) -> Array:
	var bits := id.split(":")            # "hat:2" is hat(2)
	var args := [int(bits[1]) if bits[1].is_valid_int() else bits[1]] if bits.size() > 1 else []
	return thing(id, func(): return maker("models", bits[0], args).call().meshes())
