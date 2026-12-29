extends RefCounted
## Shapes, sounds and pictures are all worked out in code. That's slow on a TV, so bake/bake.gd works them out ahead of
## time and keeps them in baked/things.res. Without that file, or in the editor when the code behind it has changed,
## each thing is made here the first time it's wanted.

const PATH := "res://baked/things.res"
const FROM := ["res://scripts/shape.gd", "res://scripts/vox.gd", "res://scripts/animals.gd", "res://scripts/things.gd", "res://scripts/course.gd",
	"res://scripts/levels.gd", "res://levels.md", "res://scripts/sound.gd", "res://scripts/pictures.gd"]

static var things := {}
static var opened := false
static var from_file := false
static var lock := Mutex.new()          # a hole can be made on a spare thread while the title shows


static func stamp() -> String:
	var s := ""
	for f in FROM:
		s += FileAccess.get_file_as_string(f)
	return s.md5_text()


static func open():
	if opened:
		return
	opened = true
	if not ResourceLoader.exists(PATH):
		return
	var r: Resource = load(PATH)
	# an exported game doesn't have the code as text, so there's nothing to compare
	if FileAccess.file_exists(FROM[0]) and r.get_meta("stamp", "") != stamp():
		print("baked/things.res is out of date: run tools/bake.sh. Making everything now instead.")
		return
	things = r.get_meta("things")
	from_file = true


static func has(id: String) -> bool:
	open()
	lock.lock()
	var yes := things.has(id)
	lock.unlock()
	return yes


static func thing(id: String, make: Callable):
	if not has(id):
		var made = make.call()
		lock.lock()
		things[id] = made
		lock.unlock()
	lock.lock()
	var it = things[id]
	lock.unlock()
	return it
