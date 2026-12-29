extends RefCounted
## Shapes and pictures are all worked out in code. That's slow on a TV, so bake/bake.gd works them out ahead of time and
## keeps them in baked/things.res. Without that file, or on a computer when the code behind it has changed, each thing is
## made here the first time it's wanted.

const PATH := "res://baked/things.res"
const FROM := ["form", "dancers", "stage", "props", "pictures", "sound", "fx"]

static var things := {}
static var opened := false
static var from_file := false


static func stamp() -> String:
	var s := ""
	for f in FROM:
		s += FileAccess.get_file_as_string("res://scripts/%s.gd" % f)
	for f in ["music/tunes.json", "music/biscuit.ogg", "music/stomper.ogg", "music/beep.ogg", "music/pip.ogg"]:      # new tunes are noticed too
		s += "%s %d" % [f, FileAccess.get_modified_time("res://" + f)] if FileAccess.file_exists("res://" + f) else ""
	return s.md5_text()


static func open():
	if opened:
		return
	opened = true
	if not ResourceLoader.exists(PATH):
		return
	var r: Resource = load(PATH)
	if r == null:
		return
	if FileAccess.file_exists("res://scripts/form.gd") and r.get_meta("stamp", "") != stamp():
		print("baked/things.res is out of date: run tools/bake.sh. Making everything now instead.")
		return
	things = r.get_meta("things")
	from_file = true


static func thing(id: String, make: Callable):
	open()
	if not things.has(id):
		things[id] = make.call()
	return things[id]
