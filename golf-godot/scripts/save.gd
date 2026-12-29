extends RefCounted
## What's remembered between runs: the golfers and course picked last, a round left part way, and the last good copy of
## the courses from GitHub. One small file. Anything in it that makes no sense is ignored.

const Animals := preload("res://scripts/animals.gd")
const Levels := preload("res://scripts/levels.gd")

static var path := "user://counting-golf.json"    # tests point this somewhere else before they start the game

var d := {}
var lock := Mutex.new()
var next := ""                   # what's still to be written, and whether somebody is writing
var busy := false
var task := -1
var last := ""


func _init():
	if FileAccess.file_exists(path):
		var j := JSON.new()               # quieter than parse_string if the file is damaged
		if j.parse(FileAccess.get_file_as_string(path)) == OK and j.data is Dictionary:
			d = j.data
			last = JSON.stringify(d)


## Written on a spare thread: the TV's storage can take half a second, and the picture would stop meanwhile
func write():
	var text := JSON.stringify(d)
	if text == last:
		return
	last = text
	lock.lock()
	next = text
	var start := not busy
	busy = true
	lock.unlock()
	if start:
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


static func good_who(w, n: int) -> bool:
	if not w is Array or w.size() < n:
		return false
	for i in n:
		if not w[i] is String or not Animals.KINDS.has(w[i]):
			return false
	return n < 2 or w[0] != w[1]


func who() -> Array:
	return d.who.duplicate() if good_who(d.get("who"), 2) else ["fox", "bear"]


func course(most: int) -> int:
	var c = d.get("course")
	return clampi(int(c), 0, most - 1) if c is float or c is int else 0


func levels() -> String:
	return d.levels if d.get("levels") is String else ""


static func _num(v) -> bool:
	return (v is float or v is int) and is_finite(v) and v >= 0


## A round left part way, or an empty dictionary if there isn't one that can be carried on
func round_(courses: Array) -> Dictionary:
	var s = d.get("round")
	if not s is Dictionary or not s.get("title") is String:
		return {}
	var ci := -1
	for i in courses.size():
		if courses[i].title == s.title:
			ci = i
	if ci < 0 or not _num(s.get("n")) or not int(s.n) in [1, 2] or not _num(s.get("hi")):
		return {}
	var n := int(s.n)
	var hi := int(s.hi)
	var holes := mini(3, courses[ci].holes.size())
	if hi >= holes or not s.get("score") is Array or s.score.size() != n:
		return {}
	var out := {ci = ci, n = n, hi = hi, score = [], stars = [], who = s.who.slice(0, n) if good_who(s.get("who"), n) else ["fox", "bear"].slice(0, n), mid = false}
	for p in n:
		var row := []
		if not s.score[p] is Array or s.score[p].size() < hi or s.score[p].size() > holes:
			return {}
		for v in s.score[p]:
			if not _num(v):
				return {}
			row.append(int(v))
		out.score.append(row)
	if s.get("stars") is Array:
		for v in s.stars.slice(0, holes):
			out.stars.append(int(_num(v) and v > 0))
	while out.stars.size() < hi:
		out.stars.append(0)
	# where the balls are, if it was left in the middle of a hole
	var g: Dictionary = courses[ci].holes[hi]
	var ok: bool = s.get("mid") == true and s.get("pos") is Array and s.pos.size() == n and s.get("holed") is Array and s.holed.size() == n \
		and s.get("shots") is Array and s.shots.size() == n and _num(s.get("turn")) and int(s.turn) < n
	if ok:
		out.pos = []
		out.holed = []
		out.shots = []
		for p in n:
			var q = s.pos[p]
			if not q is Array or q.size() != 2 or not _num(q[0]) or not _num(q[1]) or not Levels.cell(g, Vector2i(int(q[0]), int(q[1]))) in [".", ":"] \
					or out.score[p].size() != hi + 1 or not s.shots[p] is Array or not s.shots[p].all(_num):
				ok = false
				break
			out.pos.append(Vector2i(int(q[0]), int(q[1])))
			out.holed.append(s.holed[p] == true)
			out.shots.append(s.shots[p].map(func(v): return int(v)))
	if ok and not out.holed.all(func(v): return v) and not out.holed[int(s.turn)]:
		out.turn = int(s.turn)
		out.mid = true
	return out
