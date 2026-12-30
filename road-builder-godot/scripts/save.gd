extends RefCounted
## What's remembered between runs: the gems, how the bulldozer looks, easy or hard, and whether the music is on.

static var path := "user://road-builder.json"      # tests point this somewhere else

const FIRST := {gems = 0, mode = 0, music = true, look = {paint = 0, hat = 0, horn = 0, road = 0}, voice = ""}
const Looks := preload("res://scripts/looks.gd")

static var lock := Mutex.new()
static var next := ""                    # what's still to be written, and whether somebody is writing
static var busy := false
static var task := -1
static var last := ""


## Damaged or made-up files can't do any harm: whatever isn't right is as it was at first
static func read() -> Dictionary:
	finish()
	last = ""
	var out := FIRST.duplicate(true)
	if not FileAccess.file_exists(path):
		return out
	var j := JSON.new()                  # quieter than parse_string if the file is damaged
	if j.parse(FileAccess.get_file_as_string(path)) != OK or not j.data is Dictionary:
		return out
	var d: Dictionary = j.data
	var number := func(v, most: int) -> int:
		return clampi(int(v), 0, most) if v is float or v is int else 0
	out.gems = number.call(d.get("gems"), 999999)
	out.mode = number.call(d.get("mode"), 1)
	out.music = d.get("music", true) != false
	if d.get("voice") is String:
		out.voice = d.voice
	if d.get("look") is Dictionary:
		for k in out.look:
			var i: int = number.call(d.look.get(k), Looks.ALL[k].size() - 1)
			out.look[k] = i if out.gems >= Looks.need(k, i) else 0
	return out


## Written on a spare thread: the TV's storage can take half a second, and the picture would stop meanwhile
static func write(d: Dictionary):
	var text := JSON.stringify(d)
	if text == last:
		return
	last = text
	lock.lock()
	next = text
	var idle := not busy
	busy = true
	lock.unlock()
	if idle:
		finish()
		task = WorkerThreadPool.add_task(_work)


## Wait until everything is written
static func finish():
	if task >= 0:
		WorkerThreadPool.wait_for_task_completion(task)
		task = -1


static func _work():
	while true:
		lock.lock()
		var text := next
		next = ""
		busy = text != ""
		lock.unlock()
		if text == "":
			return
		_put(text)


## Written beside the old one and then swapped, so that switching the TV off in the middle can't lose the gems
static func _put(text: String):
	var f := FileAccess.open(path + ".new", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(text)
	f.close()
	DirAccess.rename_absolute(path + ".new", path)
