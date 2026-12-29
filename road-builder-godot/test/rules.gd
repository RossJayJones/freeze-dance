extends SceneTree
## Test only: makes maps from numbered random streams and writes them down, for rules.mjs to compare with the web page's own.
## Also checks that every map can be solved, without help on Easy and with what it gives on Hard.
const Board := preload("res://scripts/board.gd")


static func stream(a: int) -> Callable:
	var s := [a]
	return func() -> float:
		s[0] = (s[0] + 0x6D2B79F5) & 0xffffffff
		var x: int = s[0]
		var t: int = ((x ^ (x >> 15)) * (1 | x)) & 0xffffffff
		t = ((t + (((t ^ (t >> 7)) * (61 | t)) & 0xffffffff)) & 0xffffffff) ^ t
		return ((t ^ (t >> 14)) & 0xffffffff) / 4294967296.0


func _init():
	var n := int(OS.get_cmdline_user_args()[0])
	var most := 0
	var slow := 0
	for size in 2:
		for hard in 2:
			for level in range(1, 8):
				for k in n:
					var b := Board.new(size, hard == 1, level)
					b.random = stream(size * 1000003 + hard * 500009 + level * 70001 + k)
					var t := Time.get_ticks_usec()
					b.make()
					slow = maxi(slow, Time.get_ticks_usec() - t)
					most = maxi(most, b.tries)
					var out := [size, hard, level, k, Array(b.g), b.start, b.goal, b.side, b.ups, b.walls, b.ports, b.gems, b.sheep]
					# pushing every boulder every way, with nothing in hand and with something
					for i in b.g.size():
						if b.g[i] == Board.BOULDER:
							for to in b.beside(i):
								for have in [[], ["bridge", "key"]]:
									out.append(b.push_ok(b.g, i, to, to == b.goal, false, have))
					out.append(solved(b))
					print("R " + JSON.stringify(out))
	print("N most tries %d, slowest %.1f ms" % [most, slow / 1000.0])
	quit()


## Can it be done? Picks up everything it can reach, uses it, and looks again
static func solved(b) -> bool:
	if not b.hard:
		return b.reach(b.g, b.start)[b.goal] >= 0
	var have := []
	for turn in 4:
		var d: PackedInt32Array = b.reach(b.g, b.start, have)
		if d[b.goal] >= 0:
			return true
		for u in b.ups:
			if d[u[0]] >= 0:
				for f in Board.FIX:
					if Board.FIX[f] == u[1] and not have.has(f):
						have.append(f)
	return false
