extends RefCounted
## Shapes and pictures are all worked out in code. That's slow on a TV, so bake/bake.gd works them out ahead of time and
## keeps them in baked/things.res. Without that file, or on a computer when the code behind it has changed, each thing is
## made here the first time it's wanted.

const PATH := "res://baked/things.res"
const FROM := ["kit", "skin", "animals", "machines", "scenery", "animal_facts", "machine_facts", "place_facts", "pictures", "sound", "fx"]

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
	# an exported game doesn't have the code as text, so there's nothing to compare
	if FileAccess.file_exists("res://scripts/kit.gd") and r.get_meta("stamp", "") != stamp():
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
		if from_file or not FileAccess.file_exists("res://scripts/kit.gd"):
			print("not baked: " + id)
		things[id] = make.call()
	return things[id]
