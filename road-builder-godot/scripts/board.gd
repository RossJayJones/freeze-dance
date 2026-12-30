extends RefCounted
## The rules of a map, with nothing about how it looks: how one is made up, what can be reached, and which boulder may be
## pushed. A square is a number, y * cols + x. test/reference.mjs makes maps the same way and asks for its
## random numbers in the same order, so test/rules.mjs can give both the same ones and compare the maps.

const GRASS := 0
const ROCK := 1
const WATER := 2
const PIT := 3
const DRAGON := 4                        # a dragon's lair or a lion's den: no power-up helps, just go round
const LION := 5
const BOULDER := 6                       # push it along, or into a hole or water to fill it
const GATE := 7                          # a hedge (FENCE) can't be crossed; its gate opens with a key
const FENCE := 8

## lv: [rocks, ponds, holes, dragons], ex: [boulders, sheep, pairs of rabbit holes, gates]. The last level repeats.
const SIZES := [
	{name = "Little road", cols = 9, rows = 5, lv = [[3, 0, 0, 0], [3, 1, 0, 0], [3, 1, 1, 1], [4, 1, 2, 1], [4, 2, 2, 2]],
		ex = [[0, 0, 0, 0], [1, 0, 0, 0], [1, 1, 1, 0], [2, 1, 1, 1], [2, 2, 1, 1]]},
	{name = "Big road", cols = 12, rows = 6, lv = [[5, 1, 1, 1], [6, 2, 2, 1], [7, 2, 3, 2], [8, 3, 3, 2]],
		ex = [[1, 1, 0, 0], [2, 1, 1, 1], [2, 2, 1, 1], [3, 2, 1, 1]]}]
## The power-up that deals with each thing
const FIX := {ROCK: "hammer", WATER: "bridge", PIT: "dirt", GATE: "key"}
const SIDES := ["r", "r", "t", "b"]

var random := func() -> float: return randf()
var size := 0
var cols := 9
var rows := 5
var level := 1
var hard := false

var g := PackedByteArray()               # what's on each square
var start := 0
var goal := 0
var side := "r"                          # which edge the house is on
var ups := []                            # [square, kind]
var walls := []                          # Hard: what runs right across the board, in the order they come
var ports := []                          # pairs of rabbit holes
var port_of := {}
var gems := []                           # [square, colour 0..4]
var sheep := []
var tries := 0


func _init(size_ := 0, hard_ := false, level_ := 1):
	size = size_
	hard = hard_
	level = level_
	cols = SIZES[size].cols
	rows = SIZES[size].rows


func ri(n: int) -> int:
	return int(random.call() * n)


func any(a: Array):
	var i := ri(a.size())
	return a[i] if a else null


func numbers() -> Array:
	var l: Array = SIZES[size].lv
	return l[mini(level - 1, l.size() - 1)]


func extras() -> Array:
	var l: Array = SIZES[size].ex
	return l[mini(level - 1, l.size() - 1)]


func at(i: int) -> Vector2i:
	return Vector2i(i % cols, i / cols)


func id(c: Vector2i) -> int:
	return c.y * cols + c.x


func inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < cols and c.y < rows


func far(a: int, b: int) -> int:
	return absi(a % cols - b % cols) + absi(a / cols - b / cols)


## The squares beside this one: right, left, below, above
func beside(i: int) -> Array:
	var out := []
	var x := i % cols
	if x < cols - 1:
		out.append(i + 1)
	if x > 0:
		out.append(i - 1)
	if i + cols < cols * rows:
		out.append(i + cols)
	if i >= cols:
		out.append(i - cols)
	return out


## Array.sort(() => random() - .5), as Chromium does it for a short list
func _shuffled(a: Array) -> Array:
	for i in range(1, a.size()):
		var p = a[i]
		var lo := 0
		var hi := i
		while lo < hi:
			var m := lo + ((hi - lo) >> 1)
			if random.call() - 0.5 < 0.0:
				hi = m
			else:
				lo = m + 1
		a.remove_at(i)
		a.insert(lo, p)
	return a


## How many steps to every square from a, over open ground and whatever is in allow, or -1
func reach(on: PackedByteArray, a: int, allow := []) -> PackedInt32Array:
	var d := PackedInt32Array()
	d.resize(on.size())
	d.fill(-1)
	var ok := PackedByteArray()
	ok.resize(9)
	ok[GRASS] = 1
	for t in allow:
		ok[t] = 1
	var q := PackedInt32Array([a])
	d[a] = 0
	var last := on.size() - cols
	var n := 0
	while n < q.size():
		var c := q[n]
		n += 1
		var s := d[c] + 1
		var x := c % cols
		if x < cols - 1 and d[c + 1] < 0 and ok[on[c + 1]]:
			d[c + 1] = s
			q.append(c + 1)
		if x > 0 and d[c - 1] < 0 and ok[on[c - 1]]:
			d[c - 1] = s
			q.append(c - 1)
		if c < last and d[c + cols] < 0 and ok[on[c + cols]]:
			d[c + cols] = s
			q.append(c + cols)
		if c >= cols and d[c - cols] < 0 and ok[on[c - cols]]:
			d[c - cols] = s
			q.append(c - cols)
	return d


# ---------------------------------------------------------------- making one up

func make():
	if hard:
		_hard()
	else:
		_easy()
		_place_ups()
	random.call()                        # not used, but test/reference.mjs asks for one here too
	_place_tunnels()
	_place_gems()
	_place_sheep()


## The house's square. On the bottom edge it stays left of the power-up counter: these are pixels of a 1600x900 screen.
func _place_goal(h: int):
	var c := minf(1600.0 / (cols + 1), 900.0 / (rows + 1))
	var most := mini(cols - 1, floori((1160 - c * 0.6 - (1600 - c * cols) / 2) / c - 0.5))
	if side == "b" and most < h:
		side = "t"
	if side == "r":
		goal = ri(rows) * cols + cols - 1
	else:
		goal = h + ri((most if side == "b" else cols - 1) - h + 1) + (0 if side == "t" else (rows - 1) * cols)


func _keep() -> Dictionary:
	var inner := goal - 1 if side == "r" else (goal % cols + (cols if side == "t" else (rows - 2) * cols))
	return {start: 1, start + 1: 1, goal: 1, inner: 1}


## A random map with a way through for certain, and things in the way of the direct route
func _easy():
	var n := numbers()
	var first := size == 0 and level == 1
	tries = 0
	while true:
		g.resize(0)
		g.resize(cols * rows)
		start = ri(rows) * cols
		side = "r" if first else any(SIDES)
		_place_goal(ceili(cols / 2.0))
		var keep := _keep()
		var gx := goal % cols
		var gy := goal / cols
		var sy := start / cols
		var bx := 1 + ri(cols - 2) if side == "r" else gx
		var line := []
		for x in bx + 1:
			line.append(start + x)
		for y in range(mini(sy, gy), maxi(sy, gy) + 1):
			line.append(y * cols + bx)
		for x in range(bx, gx + 1):
			line.append(gy * cols + x)
		for i in n[1]:
			_put(WATER, 2 + ri(3), keep, line)
		for i in n[0]:
			_put(ROCK, 2 if random.call() < 0.3 else 1, keep, line)
		for i in n[2]:
			_put(PIT, 1, keep, line)
		for i in n[3]:
			_put(DRAGON if random.call() < 0.5 else LION, 1, keep, line)
		var ex := extras()
		for i in ex[0]:
			_put(BOULDER, 1, keep, line)
		# a gate across the direct route, with a short hedge either side
		for i in ex[3]:
			var k = any(range(line.size()).filter(func(j): return _free(line[j], keep)))
			if k == null:
				break
			var c: int = line[k]
			var next = line[k + 1] if k + 1 < line.size() else line[k - 1]
			var across: bool = next / cols == c / cols
			g[c] = GATE
			for s in [-1, 1]:
				for j in [1, 2]:
					var f: Vector2i = at(c) + (Vector2i(0, s * j) if across else Vector2i(s * j, 0))
					if not inside(f) or not _free(id(f), keep):
						break
					g[id(f)] = FENCE
		var d := reach(g, start)[goal]
		if d >= 0 and (tries > 400 or d >= gx + absi(gy - sy) + (0 if first else 2)):
			return
		tries += 1


func _free(i: int, keep: Dictionary) -> bool:
	return g[i] == GRASS and not keep.has(i)


## Something new on a free square, and maybe on some beside it. Mostly on the line, if there is one.
func _put(type: int, many: int, keep: Dictionary, line := []):
	var c := -1
	for k in 40:
		var m := -1
		if line:
			m = any(line) if random.call() < 0.6 else ri(cols) + ri(rows) * cols
		else:
			m = ri(cols) + ri(rows) * cols
		if _free(m, keep):
			c = m
			break
	if c < 0:
		return
	g[c] = type
	for k in many - 1:
		var n = any(beside(c).filter(_free.bind(keep)))
		if n == null:
			break
		g[n] = type
		if random.call() < 0.5:
			c = n


## Hard: a river, a rock wall, a ditch or a hedge runs right across the board, so its power-up is needed. Later levels have
## two, with the second power-up waiting between them.
func _hard():
	var n := numbers()
	tries = -1
	while true:
		tries += 1
		g.resize(0)
		g.resize(cols * rows)
		start = ri(rows) * cols
		side = "r" if level == 1 else any(SIDES)
		_place_goal(ceili(cols / 2.0))
		var keep := _keep()
		var hi := goal % cols - (2 if side == "r" else 1)
		var two := level >= (3 if size == 0 else 2) and hi - 2 >= 4
		var mid := (2 + hi) >> 1
		var bands := [[2, mid - 1], [mid + 1, hi]] if two else [[2, hi]]
		walls = _shuffled([WATER, ROCK, PIT, GATE]).slice(0, bands.size())
		# each wall wanders a little but stays joined up, so nothing slips past it
		var no_gap := false
		for b in bands.size():
			var lo: int = bands[b][0]
			var up: int = bands[b][1]
			var x := lo + ri(up - lo + 1)
			var w: int = FENCE if walls[b] == GATE else walls[b]
			for y in rows:
				var nx := maxi(lo, mini(up, x + any([-1, 0, 0, 1]))) if y else x
				g[y * cols + nx] = w
				g[y * cols + x] = w
				x = nx
			if walls[b] == GATE:         # one gate, where the hedge is one square thick
				var thin := []
				for y in rows:
					if g.slice(y * cols, y * cols + cols).count(FENCE) == 1:
						thin.append(y)
				if thin.is_empty():
					no_gap = true
					continue
				var y: int = any(thin)
				g[g.find(FENCE, y * cols)] = GATE
		if no_gap:
			continue
		for i in n[1] >> 1:
			_put(WATER, 2 + ri(2), keep)
		for i in ceili(n[0] / 2.0):
			_put(ROCK, 1, keep)
		for i in n[2] >> 1:
			_put(PIT, 1, keep)
		for i in n[3]:
			_put(DRAGON if random.call() < 0.5 else LION, 1, keep)
		for i in extras()[0]:
			_put(BOULDER, 1, keep)
		# each power-up sits where the ones before it can take you, but nothing less can
		var allow := []
		ups = []
		var before := PackedInt32Array()
		var bad := false
		for w in walls:
			var d := reach(g, start, allow)
			var c := []
			for i in d.size():
				if d[i] >= 2 and g[i] == GRASS and i != goal and not (before and before[i] >= 0):
					c.append(i)
			if c.is_empty():
				bad = true
				break
			ups.append([any(c), FIX[w]])
			before = d
			allow.append(w)
		if bad:
			continue
		var d := reach(g, start, allow)
		if d[goal] < 0 or reach(g, start)[goal] >= 0:
			continue
		var c := []
		for i in d.size():
			if d[i] >= 1 and g[i] == GRASS and i != goal and not _has(ups, i):
				c.append(i)
		if c:
			ups.append([any(c), "hat"])
		return


static func _has(list: Array, i: int) -> bool:
	for u in list:
		if u[0] == i:
			return true
	return false


## Power-ups that suit what's on the map, where they can be reached without any
func _place_ups():
	var d := reach(g, start)
	var ok := []
	for i in d.size():
		if d[i] >= 2 and i != goal:
			ok.append(i)
	var kinds := []
	for t in [WATER, PIT, ROCK]:
		if g.has(t):
			kinds.append(FIX[t])
	kinds.append("hat")
	_shuffled(kinds)
	if g.has(GATE):
		kinds.push_front("key")
	ups = []
	for i in (2 if size == 0 else 3):
		if ok:
			ups.append([ok.pop_at(ri(ok.size())), kinds[i % kinds.size()]])


## Rabbit holes, two and two, far apart on open ground
func _place_tunnels():
	var d := reach(g, start)
	var ok := []
	ports = []
	port_of = {}
	for i in d.size():
		if d[i] >= 2 and g[i] == GRASS and i != goal and i % cols > 0 and not _has(ups, i) and i != start + 1:
			ok.append(i)
	for k in extras()[2]:
		var a = any(ok)
		if a == null:
			break
		var others := ok.filter(func(b): return far(a, b) >= ceili(cols / 2.0))
		if others.is_empty():
			break
		var b: int = any(others)
		ports.append([a, b])
		port_of[a] = b
		port_of[b] = a
		ok = ok.filter(func(i): return i != a and i != b and not beside(i).has(a) and not beside(i).has(b))


func _place_gems():
	var d := reach(g, start, walls if hard else [])
	var ok := []
	gems = []
	for i in d.size():
		if d[i] >= 1 and g[i] == GRASS and i != goal and not _has(ups, i) and not port_of.has(i):
			ok.append(i)
	for k in (3 if size == 0 else 5):
		if ok:
			gems.append([ok.pop_at(ri(ok.size())), ri(5)])


func _place_sheep():
	var d := reach(g, start, walls if hard else [])
	var ok := []
	sheep = []
	for i in d.size():
		if d[i] >= 3 and g[i] == GRASS and i != goal and not _has(ups, i) and not _has(gems, i) and not port_of.has(i):
			ok.append(i)
	for k in extras()[1]:
		if ok:
			sheep.append(ok.pop_at(ri(ok.size())))


# ---------------------------------------------------------------- boulders

## May the boulder on `from` go to square `to`? now: the squares as they are; taken: is anything else on that one?
## Never if the house couldn't be reached from there any more, with the power-ups in hand (and in Hard, any).
func push_ok(now: PackedByteArray, from: int, to: int, taken: bool, sheep_there: bool, have: Array) -> bool:
	var t := now[to]
	if not t in [GRASS, WATER, PIT] or (t == GRASS and taken) or sheep_there:
		return false
	var then := now.duplicate()
	then[from] = GRASS
	then[to] = BOULDER if t == GRASS else GRASS
	var allow := walls.duplicate() if hard else []
	for f in FIX:
		if have.has(FIX[f]) and not allow.has(f):
			allow.append(f)
	return reach(then, from, allow)[goal] >= 0
