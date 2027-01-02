extends RefCounted
## Shapes, sounds and pictures are worked out from sums and drawings. That's slow on a TV, so bake/bake.gd works them out ahead of
## time and keeps them in baked/things.res. Without that file, or in the editor when the code behind it has changed,
## each thing is made here the first time it's wanted.

const PATH := "res://baked/things.res"
const FROM := ["res://scripts/sound.gd", "res://scripts/pictures.gd", "res://scripts/plan.gd", "res://scripts/drive.gd", "res://scripts/calls.gd", "res://scripts/draw/beings.gd",
	"res://scripts/draw/kit.gd", "res://scripts/draw/town.gd", "res://scripts/draw/vehicles.gd", "res://sirens/wail.wav", "res://sirens/hilo.wav", "res://sirens/yelp.wav",
	"res://music/town.wav", "res://music/party.wav"]
const DRAWN := "res://art/photos"        # and every picture in here

static var things := {}
static var opened := false
static var from_file := false
static var lock := Mutex.new()


static func stamp() -> String:
	var s := ""
	for f in FROM:
		s += FileAccess.get_md5(f)
	var drawings := DirAccess.get_files_at(DRAWN)
	drawings.sort()
	for f in drawings:
		s += f + FileAccess.get_md5(DRAWN + "/" + f)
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
		if from_file:
			print("not baked: ", id)
		var made = make.call()
		lock.lock()
		things[id] = made
		lock.unlock()
	lock.lock()
	var it = things[id]
	lock.unlock()
	return it
