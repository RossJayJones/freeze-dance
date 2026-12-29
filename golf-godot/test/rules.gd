extends SceneTree
## Test only: writes down where every possible shot ends, on every hole, and what the level checker says about some
## awkward levels. test/rules.mjs compares that with the other copy of the rules, in reference.mjs.

const Levels := preload("res://scripts/levels.gd")


func _init():
	var out := []
	var texts := [FileAccess.get_file_as_string("res://levels.md"), FileAccess.get_file_as_string("res://test/awkward.md")]
	for t in texts:
		var L := Levels.parse(t)
		out.append(["problems", L.problems])
		for c in L.courses:
			for g in c.holes:
				out.append([c.title, g.title, g.w, g.h, g.rows, [g.S.x, g.S.y], [g.H.x, g.H.y], g.par, g.least])
				for y in g.h:
					for x in g.w:
						for d in ["up", "down", "left", "right"]:
							for k in ["putter", "iron", "driver", "wedge"]:
								for n in range(Levels.CLUBS[k].lo, Levels.CLUBS[k].hi + 1):
									var r := Levels.shot(g, Vector2i(x, y), d, Levels.CLUBS[k], n)
									out.append([x, y, d, k, n, r.k, r.land, r.p.x, r.p.y, r.why, r.how])
	for l in out:
		print("R ", JSON.stringify(l))
	quit()
