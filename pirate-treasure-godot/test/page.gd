extends SceneTree
## Test only: checks the game's chart, trails, pushes and clue lines against the answers of the
## first version, a web page, for many made-up voyages. test/page-answers.json.gz has them, with the voyages themselves, as the
## page gave them just before it was deleted. If a rule is changed on purpose, what depends on it here will differ.
##   godot --headless --path . --script res://test/page.gd

const Levels := preload("res://scripts/levels.gd")
const Map := preload("res://scripts/chart_map.gd")
const Sailing := preload("res://scripts/sailing.gd")
const Fit := preload("res://scripts/clue_fit.gd")
var bad := {}


func same(kind: String, what, a, b, by := 0.02):
	if not _close(a, b, by):
		if not bad.has(kind):
			bad[kind] = 0
			print("DIFFERENT %s %s\n   page  %s\n   godot %s" % [kind, what, str(a).left(400), str(b).left(400)])
		bad[kind] += 1


func _close(a, b, by: float) -> bool:
	if a is Array and b is Array:
		return a.size() == b.size() and range(a.size()).all(func(i): return _close(a[i], b[i], by))
	if (a is float or a is int) and (b is float or b is int):
		return absf(a - b) <= by
	return typeof(a) == typeof(b) and a == b


func _initialize():
	_go.call_deferred()


func _go():
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_bytes("res://test/page-answers.json.gz").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP).get_string_from_utf8())
	var xy := func(p): return [p.x, p.y]
	var files := []
	var ways := 0
	for c in d.charts:
		var L := Levels.parse(c.text)
		files.append(L)
		var m := Map.new(L)
		var done := {}
		for t in c.done:
			done[t] = 1
		var n := files.size() - 1
		same("next", n, c.next, Map.next_up(L, int(c.cur), done))
		same("order", n, c.order, m.order)
		same("islands", n, c.isl, m.isl.map(func(o): return [o.x, o.y, o.r, o.sea, o.E, o.X, o.dock.x, o.dock.y]))
		same("trail", n, c.route, m.route.map(func(r): return [r.draw.map(func(s): return s.map(xy)), r.sail.map(func(s): return s.map(xy))]))
		for w in c.ways:
			ways += 1
			same("way", [n, w[0], w[1]], w[2], m.way(int(w[0]), int(w[1])).map(func(p): return [p.x - 65, p.y - 65]), 0.06)
		for b in c.beside:
			same("arrow", [n, b], b[2], m.beside(int(b[0]), Sailing.DIRS[b[1]]))
	var at := func(p) -> Vector2i: return Vector2i(int(p[0]), int(p[1]))
	for p in d.pushes:
		var v: Dictionary = files[p[0]].voyages[p[1]]
		var s := _sea(v, p[2])
		s.reset(at.call(p[3]), 0)
		if p[6] == null:
			s.g = Sailing.Glide.new()
			s.g.from = Vector2(at.call(p[3]))
			s.g.to = at.call(p[5])
			s.dir = p[4]
		var lanes := func(q): return v.L.sharks.any(func(l): return q in l)
		same("push", p, p[7], xy.call(s.pushed(at.call(p[5]), at.call(p[6]) if p[6] else Vector2i.ZERO, lanes, 0)))
	for p in d.sides:
		same("side step", p, p[4], _sea(files[p[0]].voyages[p[1]], []).side_step(p[3], at.call(p[2])))
	var font: Font = load("res://scripts/ui.gd").reading()
	var special := {}
	for w in files[-1].special:
		special[w] = 1
	for c in d.clues:
		var f := Fit.fit(Levels.words_of(c[0], special), font)
		same("clue size", c[0], [c[1], c[2]], [f.size, f.two])
		same("clue map", c[0], (c[3][1] - c[3][0] - (d.clues[0][3][1] - d.clues[0][3][0])) / d.scale, f.grow, 0.6)
		# the words one by one: their places across are the page's, less the map's own edge
		var mine: Array = f.words.map(func(w): return [w.at.position.x, w.at.position.y])
		var page: Array = c[5].map(func(w): return [w[1] / d.scale, w[2] / d.scale])
		if mine.size() == page.size():
			var by := Vector2(page[0][0] - mine[0][0], page[0][1] - mine[0][1])
			same("clue words", c[0], page, mine.map(func(m): return [m[0] + by.x, m[1] + by.y]), 3.0)
	print("%d charts, %d ways, %d pushes, %d side steps and %d clues compared with the page's answers: %d different %s" % [d.charts.size(), ways, d.pushes.size(), d.sides.size(), d.clues.size(), bad.values().reduce(func(a, b): return a + b, 0), bad if bad else ""])
	quit(int(not bad.is_empty()))


func _sea(v: Dictionary, occ: Array) -> Sailing:
	var shut := {}
	for o in v.L.isl:
		for q in o.t:
			shut[q] = 1
	for q in v.L.shoal:
		shut[q] = 1
	var full := {}
	for o in occ:
		full[Vector2i(int(o[0]), int(o[1]))] = 1
	var s := Sailing.new()
	s.free = func(q): return q.x >= 0 and q.y >= 0 and q.x < Levels.COLS and q.y < Levels.ROWS and not shut.has(q)
	s.hazard = func(q): return "x" if full.has(q) else ""
	s.held = func(_t): return ""
	return s
