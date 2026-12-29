extends SceneTree
## Test only: writes down what the game makes of the files that test/levels.mjs gives it

const Levels := preload("res://scripts/levels.gd")


func _init():
	var dir: String = OS.get_cmdline_user_args()[0]
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "/in.json"))
	var out := {levels = [], words = []}
	var at := func(p): return [p.x, p.y] if p != null else null
	for t in d.texts:
		var P := Levels.parse(t)
		if P.is_empty():
			out.levels.append(null)
			continue
		var sp: Array = P.special.keys()
		var wd: Array = P.words.keys()
		sp.sort()
		wd.sort()
		out.levels.append([P.voyages.map(func(v): return [v.title, v.n, v.sea, v.tune, v.haz, v.islands.map(func(i): return [i.label, i.say, i.x, i.big]),
			v.clues.map(func(c): return [c.text, c.to, c.item, c.last]),
			[v.L.isl.map(func(i): return [i.label, i.place, i.cloud, i.t.map(at)]), v.L.shoal.map(at), v.L.sharks.map(func(l): return l.map(at)), at.call(v.L.croc), at.call(v.L.kraken)]]),
			P.problems, sp, wd, P.total, P.seas.map(func(s): return [s.name, s.ks])])
	var special := {"the": 1, "is": 1, "was": 1, "has": 1, "and": 1, "are": 1}
	for l in d.lines:
		out.words.append(Levels.words_of(l, special).map(func(row): return row.map(func(w): return [w.word, w.punct, w.low, w.kind, w.gs])))
	var f := FileAccess.open(dir + "/out.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	var t0 := Time.get_ticks_usec()
	Levels.parse(d.texts[0])
	print("the real file takes %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	quit()
