extends RefCounted
## Where everything goes on the sea chart: each sea's box, its islands, and the trail that joins them. The same sums as the
## web version, so the two charts match (test/chart.mjs checks). Places are on the stage.

const Levels := preload("res://scripts/levels.gd")
const DOCK := 1.4                        # how far out a ship waits, in the size of an island's inner ripple

var LV: Dictionary
var regions := []                        # {x, y, w, h, name, ks}
var isl := []                            # by voyage: {k, x, y, r, sea, E, X, dock}
var order := []                          # voyages in the order the trail visits them
var route := []                          # from order[i] to order[i + 1]: {draw, sail}, each a list of curves


func _init(L: Dictionary):
	LV = L
	for s in L.seas:
		order += s.ks
	_layout()
	_build()


static func up(x: float) -> float:       # as JavaScript rounds
	return floorf(x + 0.5)


## Seas side by side, in rows when there are many, with their islands down and up in columns so that the trail snakes along
func _layout():
	var n: int = LV.seas.size()
	var per := n if n <= 3 else (ceili(n / 2.0) if n <= 8 else ceili(n / 3.0))
	var rows := ceili(n / float(per))
	var gap := 22.0
	var rh := (750.0 - (rows - 1) * gap) / rows
	isl.resize(LV.voyages.size())
	var down := true
	for r in rows:
		var row: Array = LV.seas.slice(r * per, r * per + per)
		var wt := row.map(func(s): return maxi(2, s.ks.size()))
		var tw := 0
		for w in wt:
			tw += w
		var W: float = 1528.0 - (row.size() - 1) * gap
		var rects := []
		var x := 36.0
		for i in row.size():
			var w: float = W * wt[i] / tw
			rects.append({x = x, y = 20.0 + r * (rh + gap), w = w, h = rh, name = row[i].name, ks = row[i].ks})
			x += w + gap
		if r % 2:                         # odd rows run right to left
			rects.reverse()
			for i in rects.size():
				rects[i].x = rects[i - 1].x + rects[i - 1].w + gap if i else 36.0
			rects.reverse()
		for rc in rects:
			regions.append(rc)
			var k: int = rc.ks.size()
			var iw: float = rc.w - 30
			var ih: float = rc.h - 130
			var c := maxi(1, mini(k, int(up(sqrt(k * iw / ih)))))
			var rr := ceili(k / float(c))
			c = ceili(k / float(rr))
			var cw := iw / c
			var ch := ih / rr
			var rad := maxf(30, minf(88, minf(cw * 0.3, ch * 0.36)))
			for q in k:
				var col0 := q / rr
				var row0 := q % rr
				var col := c - 1 - col0 if r % 2 else col0
				var ro := row0 if (col0 % 2 == 0) == down else rr - 1 - row0
				var dice := Levels.Dice.new(Levels.hash_of(LV.voyages[rc.ks[q]].title))
				var jx := (dice.roll() - 0.5) * cw * 0.22
				var jy := (dice.roll() - 0.5) * ch * 0.18 + (ch * 0.12 if col % 2 else -ch * 0.06) * (1 if rr > 1 else 0)
				isl[rc.ks[q]] = {k = rc.ks[q], x = rc.x + 15 + cw * (col + 0.5) + jx, y = rc.y + 110 + ch * (ro + 0.5) + jy, r = rad, sea = _sea(rc)}
			if c % 2:
				down = not down


func _sea(rc: Dictionary) -> int:
	for i in LV.seas.size():
		if LV.seas[i].ks == rc.ks:
			return i
	return 0


static func cub(s: Array, t: float) -> Vector2:
	return s[0].bezier_interpolate(s[1], s[2], s[3], t)


## A smooth curve through some points, as cubic pieces: it rounds tight turns without loops
static func pieces(P: Array) -> Array:
	var out := []
	var n := P.size()
	for i in n - 1:
		var p1: Vector2 = P[i]
		var p2: Vector2 = P[i + 1]
		var p0: Vector2 = P[i - 1] if i else 2 * p1 - p2
		var p3: Vector2 = P[i + 2] if i + 2 < n else 2 * p2 - p1
		var d1 := maxf(1e-3, sqrt(p0.distance_to(p1)))
		var d2 := maxf(1e-3, sqrt(p1.distance_to(p2)))
		var d3 := maxf(1e-3, sqrt(p2.distance_to(p3)))
		out.append([p1, (d1 * d1 * p2 - d2 * d2 * p0 + (2 * d1 * d1 + 3 * d1 * d2 + d2 * d2) * p1) / (3 * d1 * (d1 + d2)),
			(d3 * d3 * p1 - d2 * d2 * p3 + (2 * d3 * d3 + 3 * d3 * d2 + d2 * d2) * p2) / (3 * d3 * (d3 + d2)), p2])
	return out


static func name_size(rc: Dictionary) -> float:
	return minf(50, maxf(30, rc.w / rc.name.length() * 1.5))


## A sea's name as drawn: its middle, and half its size
static func head_box(rc: Dictionary) -> Array:
	var n: int = rc.name.length()
	var fs := name_size(rc)
	return [rc.x + rc.w / 2, rc.y + 58 - fs * 0.3, n * fs * 0.3 + n + 18, fs * 0.62 + 8]


## Push a point clear of the islands, the seas' names and the bottom of the page. The trail may come closer to its own two islands.
func keep(p: Vector2, m := 1.3, own := [], mo := 0.98) -> Vector2:
	for it in 8:
		var moved := false
		for k in order:
			var c: Dictionary = isl[k]
			var mm := mo if k in own else m
			var dx: float = p.x - c.x
			var dy: float = p.y - c.y - c.r * 0.1
			var d := Vector2(dx / (c.r * 1.12 * mm), dy / (c.r * 0.74 * mm)).length()
			if d < 1:
				p = Vector2(c.x + dx / maxf(d, 0.05), c.y + c.r * 0.1 + dy / maxf(d, 0.05))
				moved = true
		var pd := 24.0 if m >= 1.3 else 4.0
		for rc in regions:
			var h := head_box(rc)
			if absf(p.x - h[0]) < h[2] + pd and absf(p.y - h[1]) < h[3] + pd:
				var best := Vector2.ZERO
				for o in [Vector2(0, h[1] + h[3] + pd + 1 - p.y), Vector2(0, h[1] - h[3] - pd - 1 - p.y), Vector2(h[0] - h[2] - pd - 1 - p.x, 0), Vector2(h[0] + h[2] + pd + 1 - p.x, 0)]:
					if best == Vector2.ZERO or o.length() < best.length():
						best = o
				p += best
				moved = true
		var q := p.clamp(Vector2(50, 40), Vector2(1550, 752))
		if q != p:
			p = q
			moved = true
		if not moved:
			break
	return p


## A point round an island at an angle (0 right, 90 down): 1 is its inner ripple, and less is under its sand
static func ring(c: Dictionary, a: float, k: float) -> Vector2:
	var t := deg_to_rad(a)
	return Vector2(c.x + cos(t) * c.r * 1.16 * k, c.y + c.r * 0.1 + sin(t) * c.r * 0.68 * k)


static func half(a: float) -> float:
	return fposmod(a + 180.0, 360.0) - 180.0


## A way out of an island, never over its top, where the picture stands
static func not_over(a: float) -> float:
	a = half(a)
	if a > -140 and a < -40:
		a = -140.0 if a < -90 else -40.0
	return a


static func towards(c: Dictionary, o: Dictionary) -> float:
	return rad_to_deg(atan2(o.y - c.y, o.x - c.x))


## Round an island from one angle to another at the ship's distance, by the bottom rather than over the top
static func arc(c: Dictionary, a: float, b: float) -> Array:
	var d := half(b - a)
	for i in range(1, 20):
		var x := half(a + d * i / 20)
		if x > -130 and x < -50:
			d += -360 if d > 0 else 360
			break
	var n := maxi(1, int(up(absf(d) / 14)))
	return range(1, n + 1).map(func(i): return ring(c, a + d * i / n, DOCK))


## From p to q by a point or two nudged to the side, for a gentle bend
static func leg(p: Vector2, q: Vector2, keep_: Callable, dice: RefCounted, sg: int) -> Array:
	var l := p.distance_to(q)
	var nx := -(q.y - p.y) / (l if l else 1.0)
	var ny := (q.x - p.x) / (l if l else 1.0)
	var n := 2 if l > 300 else 1
	var P := [p]
	for j in range(1, n + 1):
		var t: float = j / float(n + 1) + (dice.roll() - 0.5) * 0.08
		var off: float = l * ((0.09 if j % 2 else -0.09) * sg + (dice.roll() - 0.5) * 0.06)
		P.append(keep_.call(Vector2(p.x + (q.x - p.x) * t + nx * off, p.y + (q.y - p.y) * t + ny * off)))
	P.append(q)
	return P


func _build():
	var n := order.size()
	var dice := Levels.Dice.new(Levels.hash_of("|".join(order.map(func(k): return LV.voyages[k].title))))
	# where the trail reaches each island (E) and leaves it (X): towards its neighbours, a little wobbly, and apart from each other
	for i in n:
		var c: Dictionary = isl[order[i]]
		var e := 160.0
		if i:
			e = towards(c, isl[order[i - 1]]) + (dice.roll() - 0.5) * 20
		var x := e
		if i + 1 < n:
			x = towards(c, isl[order[i + 1]]) + (dice.roll() - 0.5) * 20
		if i and i + 1 < n:
			var d := half(x - e)
			if absf(d) < 56:
				var m := e + d / 2
				var s := -1 if d < 0 else 1
				e = m - 28 * s
				x = m + 28 * s
		c.E = not_over(e)
		c.X = not_over(x)
		c.dock = ring(c, c.X if i + 1 < n else c.E, DOCK)
	for i in n - 1:
		var a: Dictionary = isl[order[i]]
		var b: Dictionary = isl[order[i + 1]]
		var own := [order[i], order[i + 1]]
		var X := ring(a, a.X, 1)
		var E := ring(b, b.E, 1)
		var Xo := ring(a, a.X, DOCK)
		var Eo := ring(b, b.E, DOCK)
		var gap := Eo.distance_to(Xo)
		var mid := []
		if gap >= 130:
			mid = leg(Xo, Eo, func(p): return keep(p, 1.3, own, 1.25), dice, 1 if i % 2 else -1).slice(1, -1)
		var W := [ring(a, a.X, 0.5), X] + ([] if gap < 70 else [Xo] + mid + [Eo]) + [E, ring(b, b.E, 0.5)]
		var nf := 2 if gap < 70 else 3
		# if the curve clips an island, add a point there, pushed clear, and draw it again
		for turn in 20:
			var pc := pieces(W)
			var fix := []
			for j in range(1, pc.size() - 1):
				for t in range(1, 10):
					var p := cub(pc[j], t / 10.0)
					if keep(p, 1.08, own, 0.85).distance_to(p) > 0.5:
						# a line running up or down through a sea's name goes round the nearer end of it
						var h := []
						for rc in regions:
							var b_ := head_box(rc)
							if absf(p.x - b_[0]) < b_[2] + 4 and absf(p.y - b_[1]) < b_[3] + 4:
								h = b_
								break
						var d := cub(pc[j], minf(1, t / 10.0 + 0.05)) - cub(pc[j], maxf(0, t / 10.0 - 0.05))
						if h and absf(d.y) > absf(d.x):
							fix = [j, keep(Vector2(h[0] - h[2] - 40 if p.x < h[0] else h[0] + h[2] + 40, h[1]), 1.5, own, 1.3)]
						else:
							fix = [j, keep(p, 1.5, own, 1.3)]
						break
				if fix:
					break
			if fix.is_empty() or W.any(func(w): return w.distance_to(fix[1]) < 6):
				break
			var j: int = fix[0]
			var q: Vector2 = fix[1]
			var dA: float = q.distance_to(W[j])
			var dB: float = q.distance_to(W[j + 1])
			var m := j if dA < dB else j + 1
			if minf(dA, dB) < 40 and not (m < nf or m > W.size() - 1 - nf):
				W[m] = q
			else:
				W.insert(j + 1, q)
		var pc := pieces(W)
		route.append({draw = pc, sail = pieces([Xo, Eo]) if gap < 70 else pc.slice(2, -2)})


## The way the ship sails from one island to another: along the trail if it's a few islands on, or by a curve of its own
func way(a: int, b: int) -> Array:
	var ia := order.find(a)
	var ib := order.find(b)
	var A: Dictionary = isl[a]
	var B: Dictionary = isl[b]
	var pts := [A.dock]
	var along := func(pc: Array):
		for sg in pc:
			for n in range(1, 9):
				pts.append(cub(sg, n / 8.0))
	if ib > ia and ib - ia <= 4:
		for i in range(ia, ib):
			var c: Dictionary = isl[order[i]]
			if i > ia:
				pts.append_array(arc(c, c.E, c.X))
			along.call(route[i].sail)
		if ib + 1 < order.size():
			pts.append_array(arc(B, B.E, B.X))
	else:
		var own := [a, b]
		var ent := not_over(towards(B, A))
		var dice := Levels.Dice.new(Levels.hash_of(LV.voyages[b].title))
		along.call(pieces(leg(A.dock, ring(B, ent, DOCK), func(p): return keep(p, 1.3, own, 1.25), dice, 1)))
		pts.append_array(arc(B, ent, B.X if ib + 1 < order.size() else B.E))
	var out := []
	for p in pts:
		if out.is_empty() or p.distance_to(out[-1]) > 0.5:
			out.append(p)
	return out


## The next voyage: the first that isn't finished, starting from the one played last. When all are done, the one after it.
static func next_up(L: Dictionary, cur: int, done: Dictionary) -> int:
	var o := []
	for s in L.seas:
		o += s.ks
	var p := maxi(0, o.find(cur))
	for d in o.size():
		var k: int = o[(p + d) % o.size()]
		if not done.has(L.voyages[k].title):
			return k
	return o[(p + 1) % o.size()]


## Which island an arrow goes to: the nearest that way, or -1
func beside(from: int, d: Vector2i) -> int:
	var a: Dictionary = isl[from]
	var best := -1
	var score := 1e9
	for k in order:
		if k == from:
			continue
		var v := Vector2(isl[k].x - a.x, isl[k].y - a.y)
		var along := v.x * d.x + v.y * d.y
		if along <= 12:
			continue
		var s := along + absf(v.x * d.y - v.y * d.x) * 2.2
		if s < score:
			score = s
			best = k
	return best
