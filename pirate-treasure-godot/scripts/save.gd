extends RefCounted
## What's remembered between runs: the voyages finished (by name, so that editing levels.md doesn't mix them up), the coins,
## the ship, the grown-ups' settings, and the last good copy of the levels from GitHub. One small file. Anything in it that
## makes no sense is ignored.

const Shop := preload("res://scripts/shop_list.gd")
const VOLUMES := ["off", "quiet", "normal"]

static var path := "user://pirate-treasure.json"      # tests point this somewhere else before they start the game

var done := {}                           # names of voyages
var coins := 0
var owned := {}                          # "sail:blue"
var look := {}
var voyage := 0
var title := ""
var music := "normal"
var tunes := "band"                      # or "first", the first version's own
var shark := "b"                         # a: the whole shark, b: only its fin
var levels := ""
var levels_at := 0.0
var lock := Mutex.new()
var next := ""                           # what's still to be written, and whether somebody is writing
var busy := false
var task := -1
var last := ""


func _init():
	var d := {}
	if FileAccess.file_exists(path):
		var j := JSON.new()               # quieter than parse_string if the file is damaged
		if j.parse(FileAccess.get_file_as_string(path)) == OK and j.data is Dictionary:
			d = j.data
	for t in (d.get("done") if d.get("done") is Array else []):
		if t is String:
			done[t] = 1
	coins = _whole(d.get("coins"))
	for t in (d.get("owned") if d.get("owned") is Array else []):
		if t is String:
			owned[t] = 1
	look = Shop.FIRST.duplicate()
	var l = d.get("look")
	if l is Dictionary:
		for k in Shop.ROWS:
			var v = l.get(k)
			if v is String and Shop.ITEMS[k].has(v) and has(k, v):
				look[k] = v
	voyage = _whole(d.get("voyage"))
	title = d.title if d.get("title") is String else ""
	music = d.music if d.get("music") is String and d.music in VOLUMES else "normal"
	tunes = "first" if d.get("tunes") is String and d.tunes == "first" else "band"
	shark = "a" if d.get("shark") is String and d.shark == "a" else "b"
	levels = d.levels if d.get("levels") is String else ""
	levels_at = float(_whole(d.get("levels_at")))


static func _whole(v) -> int:
	return int(clampf(v, 0, 1e13)) if (v is float or v is int) and is_finite(v) else 0


func has(row: String, id: String) -> bool:
	return Shop.ITEMS[row][id][1] == 0 or owned.has(row + ":" + id)


## Written on a spare thread: the TV's storage can take half a second, and the picture would stop meanwhile
func write():
	var text := JSON.stringify({done = done.keys(), coins = coins, owned = owned.keys(), look = look, voyage = voyage, title = title,
		music = music, tunes = tunes, shark = shark, levels = levels, levels_at = levels_at})
	if text == last:
		return
	last = text
	lock.lock()
	next = text
	var begin := not busy
	busy = true
	lock.unlock()
	if begin:
		finish()
		task = WorkerThreadPool.add_task(_work)


## Wait until everything is written
func finish():
	if task >= 0:
		WorkerThreadPool.wait_for_task_completion(task)
		task = -1


func _work():
	while true:
		lock.lock()
		var text := next
		next = ""
		busy = text != ""
		lock.unlock()
		if text == "":
			return
		_put(text)


static func _put(text: String):
	var t := path + ".new"
	var f := FileAccess.open(t, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(text)
	f.close()
	DirAccess.rename_absolute(t, path)    # so a power cut never leaves half a file


## Start again: everything that was earned goes, but the settings and the levels stay
func wipe():
	done = {}
	coins = 0
	owned = {}
	look = Shop.FIRST.duplicate()
	voyage = 0
	title = ""
	write()
