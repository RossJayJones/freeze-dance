extends RefCounted
## What's remembered between runs: the show (which words, and how far), and the coins and what they've bought.
## Kept in one small file. Anything in it that makes no sense is put right as it's read.

const Looks := preload("res://scripts/looks.gd")
const Pictures := preload("res://scripts/pictures.gd")
const Jobs := preload("res://scripts/jobs.gd")
const PER := 3                           # words in a show
const MOST := 99999

static var path := "user://monster-truck.json"   # tests point this somewhere else before they start the game

var words := []                          # this show's words
var n := 0                               # how many are done
var left := []                           # words still to come before any is used again
var coins := 0
var job := 0                             # which of the stunt jobs comes next
var own := {}
var look := {}


func _init():
	var d = null
	if FileAccess.file_exists(path):
		var j := JSON.new()              # quieter than parse_string if the file is damaged
		if j.parse(FileAccess.get_file_as_string(path)) == OK:
			d = j.data
	if not d is Dictionary:
		d = {}
	_read_garage(d.get("garage"))
	var j_ = d.get("job")
	job = int(j_) if j_ is float and j_ >= 0 and j_ < Jobs.JOBS.size() else 0
	if not _read_show(d.get("show")) or n >= PER:
		new_show()


func _read_garage(g):
	if not g is Dictionary:
		g = {}
	var c = g.get("coins")
	coins = clampi(int(c), 0, MOST) if c is float and is_finite(c) else 0
	var had = g.get("own")
	var wore = g.get("look")
	for part in Looks.SHOP:
		var id: String = part[0]
		var has = had.get(id) if had is Dictionary else null
		own[id] = []
		for item in part[1]:
			if item[2] == 0 or (has is Array and has.has(item[0])):
				own[id].append(item[0])
		var w = wore.get(id) if wore is Dictionary else null
		look[id] = w if w is String and own[id].has(w) else Looks.FIRST[id]


func _read_show(s) -> bool:
	if not s is Dictionary or not s.get("words") is Array or not s.get("left") is Array or not s.get("n") is float:
		return false
	var good := func(w) -> bool: return w is String and Pictures.WORDS.has(w)
	if s.words.size() != PER or not s.words.all(good) or s.n < 0 or s.n > PER or s.n != floorf(s.n):
		return false
	words = s.words
	n = int(s.n)
	left = s.left.filter(good)
	# words that have been added to the game since are mixed in with those still to come, rather than waiting for the end
	var knew = s.get("known")
	var fresh := Pictures.WORDS.filter(func(w): return not (w in (knew if knew is Array else Pictures.FIRST) or w in words or w in left))
	if fresh:
		left = _best(left + fresh, [], words[-1], false)
	return true


func write():
	var t := path + ".new"
	var f := FileAccess.open(t, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({show = {words = words, n = n, left = left, known = Pictures.WORDS}, garage = {coins = coins, own = own, look = look}, job = job}))
	f.close()
	DirAccess.rename_absolute(t, path)   # so a power cut never leaves half a file


func word() -> String:
	return words[mini(n, PER - 1)]


## The next three words. Every word is used before any comes again, no word comes twice running, and if it can be helped
## no show has two that start with the same letter, or two without a picture. The very first show starts with mud.
func new_show():
	var first := words.is_empty()
	var prev: String = "" if first else words[-1]
	if left.size() < PER:
		left = _best(Pictures.WORDS, left, prev, first)
	words = left.slice(0, PER)
	left = left.slice(PER)
	n = 0
	write()


## Shuffle some words to follow those in `before`, a few hundred times if need be, and keep the best
func _best(some: Array, before: Array, prev: String, first: bool) -> Array:
	var best := []
	var bad := 1 << 30
	for go in 300:
		var a := some.duplicate()
		a.shuffle()
		if first:
			a.erase("mud")
			a.push_front("mud")
		var q: Array = before + a
		var b := 50 if q[0] == prev else 0
		for i in range(0, q.size() - PER + 1, PER):
			var three := {}
			var starts := {}
			var plain := 0
			for w in q.slice(i, i + PER):
				three[w] = 1
				starts[w[0]] = 1
				plain += int(w in Pictures.PLAIN)
			b += 50 * (PER - three.size()) + PER - starts.size() + maxi(0, plain - 1)
		for i in range(1, q.size()):
			if q[i] == q[i - 1]:
				b += 50
		if b < bad:
			bad = b
			best = q
		if bad == 0:
			break
	return best


## Swap one part of a look, for trying on
func trying(part: String, item: String) -> Dictionary:
	var l := look.duplicate()
	l[part] = item
	return l
