extends "res://scripts/place_facts.gd"
## The four places. Each began as a flat picture, 1600 by 900, when the game was a web page. Here every
## hill, tree and rock of that picture stands at a depth of its own, sized so that from the middle of the camera's sweep it looks as it was painted.
##
## land() is one mesh, with its light and shadows already in the colours. shelter() and front() are inked like the
## characters. All in that picture's colours.

const Kit := preload("res://scripts/kit.gd")
const Machines := preload("res://scripts/machines.gd")

const RED := "cf4a2f"
const CREAM := "fbf0d6"
const MUST := "e8b33a"
const TEAL := "2f7470"
const BULB := ["e0503a", "f2c23e", "4fa36a", "5a8ad6", "e07ab0"]
const PADX := 1320

const SKY := {
	forest = ["5f9499", "78a8a4", "9cbea9", "cdd2a5", "ebd8a3"], winter = ["9dbccc", "b2cdd8", "c7dde2", "dae8ea", "e9f1ef"],
	desert = ["e0a676", "e8b783", "eec693", "f3d5a5", "f6e2b8"], christmas = ["7584b8", "8d95c4", "a9a1ca", "cab2c8", "e6c8c0"]}
## a cloud's colour and its underside's
const CLOUD := {forest = ["f3e6c6", "dacdab"], winter = ["f6f8f8", "d6e0e6"], desert = ["fbeed2", "efd5ac"], christmas = ["ece6f0", "d0c8de"]}
var v := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()          # how much the wind moves it, and when it twinkles
var hv := PackedVector3Array()          # the glow round the bulbs
var hc := PackedColorArray()
var huv := PackedVector2Array()
var rng := RandomNumberGenerator.new()
var key := ""
var ridge := []
var brow := []
var a_ground: Color


# ---------------------------------------------------------------- where things are

static func _along(line: Array, px: float) -> float:
	for i in line.size() - 1:
		if px <= line[i + 1].x:
			return lerpf(line[i].y, line[i + 1].y, clampf((px - line[i].x) / maxf(0.01, line[i + 1].x - line[i].x), 0.0, 1.0))
	return line[-1].y


## The height of the land: flat where the game is, a rise behind it, then a hill
func height(px: float, d: float) -> float:
	if d < 12.0:
		return 0.0
	if d <= 38.0:
		return place(px, _along(ridge, px), 36.0).y * pow(minf(1.0, (d - 12.0) / 24.0), 1.15)
	return lerpf(-1.6, place(px, _along(brow, px), 62.0).y, clampf((d - 42.0) / 20.0, 0.0, 1.0))


func on(px: float, d: float, up := 0.0) -> Vector3:
	var p := place(px, 450, d)
	p.y = height(px, d) + up
	return p


# ---------------------------------------------------------------- paint

func tri(a: Vector3, b: Vector3, d: Vector3, ca: Color, cb = null, cd = null, sway := Vector3.ZERO, blink := 0.0):
	# always facing the camera: nothing here is ever seen from behind
	var n := (b - a).cross(d - a)
	var flip := n.dot(EYE - a) > 0.0
	for i in ([0, 2, 1] if flip else [0, 1, 2]):
		v.append([a, b, d][i])
		c.append([ca, cb if cb != null else ca, cd if cd != null else ca][i])
		uv.append(Vector2(sway[i], blink))


func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, ca: Color, cb = null, cd = null, ce = null, sway := Vector4.ZERO):
	tri(a, b, d, ca, cb, cd, Vector3(sway[0], sway[1], sway[2]))
	tri(a, d, e, ca, cd, ce, Vector3(sway[0], sway[2], sway[3]))


## A flat shape from the old picture, at one depth
func flat(shape, colour, d: float, step := 14.0):
	for pts in (Kit.outline(shape, step) if shape is String else [shape]):
		var t := Geometry2D.triangulate_polygon(PackedVector2Array(pts))
		for i in range(0, t.size(), 3):
			tri(place(pts[t[i]].x, pts[t[i]].y, d), place(pts[t[i + 1]].x, pts[t[i + 1]].y, d), place(pts[t[i + 2]].x, pts[t[i + 2]].y, d), Color(colour))


func bar(x0: float, y0: float, x1: float, y1: float, thick: float, colour, d: float):
	var s := Vector2(x1 - x0, y1 - y0).normalized().orthogonal() * thick * 0.5
	flat([Vector2(x0, y0) + s, Vector2(x1, y1) + s, Vector2(x1, y1) - s, Vector2(x0, y0) - s], colour, d)


## A mark lying on the ground: a shape in the old picture's pixels
func mark(pts: Array, colour, up := 0.02):
	var t := Geometry2D.triangulate_polygon(PackedVector2Array(pts))
	for i in range(0, t.size(), 3):
		tri(ground(pts[t[i]].x, pts[t[i]].y, up), ground(pts[t[i + 1]].x, pts[t[i + 1]].y, up), ground(pts[t[i + 2]].x, pts[t[i + 2]].y, up), Color(colour))


## The shadow of something standing at px, d: a long oval falling away to the left
func shadow(px: float, d: float, wide: float, long: float, strength := 0.8, up := 0.04):
	var mid := on(px, d)
	var pts := []
	for i in 14:
		var a := TAU * i / 14
		var p := mid + Vector3(cos(a) * long - long * 0.75, 0, sin(a) * wide - long * 0.12)
		var q := (p.x / ((EYE.z - p.z) / EYE.z * U)) + 800
		p.y = height(q, -p.z) + up + maxf(0.0, d - 12.0) * 0.012
		pts.append(p)
	var col := (vale if d > 12.5 else a_ground) * strength
	col.a = 1.0
	for i in range(1, 13):
		tri(pts[0], pts[i], pts[i + 1], col)


# ---------------------------------------------------------------- trees and rocks

## Rings of (radius, height, colour on the shaded side, colour on the sunny side) turned about a trunk's foot
func pot(at: Vector3, k: float, rows: Array, seg: int, sway := 0.0, spin := 0.0):
	var top: float = rows[-1][1]
	for i in rows.size() - 1:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		for s in seg:
			var t0 := TAU * s / seg + spin
			var t1 := TAU * (s + 1) / seg + spin
			var tm := (t0 + t1) / 2.0
			if sin(tm) < -0.35:          # the back is never seen
				continue
			var side := cos(tm) + 0.25 * sin(tm)
			var jag := func(r: Array, n: int) -> Array:   # a zigzag edge, if the row asks for one
				var z: float = r[4] if r.size() > 4 else 0.0
				return [r[0], r[1] + (z if n % 2 else -z)]
			var q := []
			for e in [[a, s, t0], [a, s + 1, t1], [b, s + 1, t1], [b, s, t0]]:
				var j: Array = jag.call(e[0], e[1])
				q.append([at + Vector3(cos(e[2]) * j[0], j[1], sin(e[2]) * j[0]) * k, sway * pow(maxf(0.0, j[1] / top), 1.6)])
			var ca: Color = Color(a[2]).lerp(Color(a[3]), smoothstep(0.02, 0.30, side))
			var cb: Color = Color(b[2]).lerp(Color(b[3]), smoothstep(0.02, 0.30, side))
			quad(q[0][0], q[1][0], q[2][0], q[3][0], ca, ca, cb, cb, Vector4(q[0][1], q[1][1], q[2][1], q[3][1]))


func fir(px: float, d: float, s: float, cc: String, cl: String, cd: String, snow := "", seg := 12):
	var at := on(px, d)
	var k := s * (EYE.z + d) / EYE.z * U
	var low := Color(cd)
	pot(at, k, [[5, -2, "33231b", "4a3226"], [4, 50, "33231b", "4a3226"]], 6)
	var rows := []
	for t in [[44.0, 40.0, 17.0, 112.0], [32.0, 112.0, 9.0, 172.0], [20.0, 172.0, 0.0, 230.0]]:
		rows.append([t[2] * 0.7 + 4, t[1] + 5, low.darkened(0.25), low.darkened(0.12)])
		rows.append([t[0], t[1], low.darkened(0.05), cc, 5.0])
		if snow:
			var sh := Color(snow).lerp(Color("8fa9c4"), 0.42)
			rows.append([lerpf(t[0], t[2], 0.06), lerpf(t[1], t[3], 0.09), sh, snow, 5.0])
			rows.append([lerpf(t[0], t[2], 0.30), lerpf(t[1], t[3], 0.30), sh, snow, -7.0])
			rows.append([lerpf(t[0], t[2], 0.31), lerpf(t[1], t[3], 0.31), cc, cl, -7.0])
		rows.append([t[2], t[3], Color(cc).lightened(0.02), Color(cl).lightened(0.05)])
	if snow:
		rows[-1] = [7.0, 212.0, cc, cl]
		rows.append([7.2, 212.0, Color(snow).darkened(0.12), snow, 4.0])
		rows.append([0.0, 232.0, Color(snow).darkened(0.08), snow])
	pot(at, k, rows, seg, 0.35 * s * (EYE.z + d) / EYE.z, rng.randf())
	shadow(px, d, 48 * k, 86 * k)


func poplar(px: float, d: float, s: float, cc: String, cl: String, cd: String, seg := 10):
	var at := on(px, d)
	var k := s * (EYE.z + d) / EYE.z * U
	pot(at, k, [[5, -2, "33231b", "4a3226"], [4, 74, "33231b", "4a3226"]], 6)
	var rows := []
	for r in [[4, 60, 0], [25, 66, 0], [33.5, 86, 0.2], [35.5, 112, 0.5], [32, 142, 0.8], [23, 176, 1.0], [11, 204, 1.0], [0, 219, 1.0]]:
		rows.append([r[0], r[1], Color(cd).lerp(Color(cc), r[2]), Color(cc).lerp(Color(cl), minf(1.0, r[2] + 0.4))])
	pot(at, k, rows, seg, 0.40 * s * (EYE.z + d) / EYE.z, rng.randf())
	shadow(px, d, 38 * k, 74 * k)


func spire(px: float, d: float, h: float, w: float, cc: String, cl: String, snow := ""):
	var at := on(px, d, -0.6)
	var k := (EYE.z + d) / EYE.z * U
	var rows := [[w * 0.5, 0, cc, cl], [w * 0.55, h * 0.35, cc, cl], [w * 0.36, h * 0.66, cc, cl]]
	if snow:
		var sh := Color(snow).lerp(Color(cc), 0.35)
		rows.append([w * 0.37, h * 0.66, sh, snow, h * 0.04])
		rows.append([w * 0.20, h * 0.85, sh, snow])
		rows.append([0, h, sh, snow])
	else:
		rows.append([0, h, cc, cl])
	pot(at, k, rows, 6, 0.0, 0.3)


func rock(px: float, d: float, s: float, cc: String, cd: String, soft := false):
	var at := on(px, d, -0.1)
	var k := s * (EYE.z + d) / EYE.z * U
	shadow(px, d, 26 * k, 62 * k, 0.86)
	if soft:
		pot(at, k, [[55, 0, cd, cc], [47, 18, cd, cc], [28, 34, cd, cc], [0, 41, cd, cc]], 12)
	else:
		pot(at, k, [[47, 0, cd, cc], [38, 26, cd, cc, 4.0], [22, 46, Color(cd).lightened(0.05), Color(cc).lightened(0.06), 3.0], [0, 52, cc, Color(cc).lightened(0.12)]], 7, 0.0, 0.5)


## A round-ended bar for a cactus: straight up, or an arm that comes out and turns up
func limb(at: Vector3, k: float, pts: Array, r: float, cc: String, cl: String, cd: String, seg := 9):
	var rows := []
	for i in pts.size():
		var dir: Vector2 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var fat := r
		if i == pts.size() - 1:
			fat = r * 0.05
		elif i == pts.size() - 2:
			fat = r * 0.75
		var row := []
		for s in seg + 1:
			var a := PI * s / seg       # only the near half
			var o := Vector3(dir.y, -dir.x, 0) * cos(a) + Vector3.BACK * sin(a)
			row.append([at + (Vector3(pts[i].x, pts[i].y, 0) + o * fat) * k, o.x])
		rows.append(row)
	for i in rows.size() - 1:
		for s in seg:
			var o: float = (rows[i][s][1] + rows[i][s + 1][1]) / 2
			var col := Color(cc)
			if s % 3 == 1:
				col = Color(cd).lerp(Color(cc), 0.35)
			elif o > 0.15:
				col = Color(cl)
			if o < -0.55:
				col = Color(cd)
			quad(rows[i][s][0], rows[i][s + 1][0], rows[i + 1][s + 1][0], rows[i + 1][s][0], col)


func saguaro(px: float, d: float, s: float, cc: String, cl: String, cd: String, seg := 9):
	var at := on(px, d)
	var k := s * (EYE.z + d) / EYE.z * U
	shadow(px, d, 20 * k, 70 * k)
	limb(at, k, [Vector2(0, -4), Vector2(0, 90), Vector2(0, 186), Vector2(0, 199), Vector2(0, 206)], 15.5, cc, cl, cd, seg)
	limb(at, k, [Vector2(-6, 92), Vector2(-26, 94), Vector2(-35, 104), Vector2(-36, 146), Vector2(-36, 157), Vector2(-36, 163)], 11.5, cc, cl, cd, seg)
	limb(at, k, [Vector2(6, 62), Vector2(22, 64), Vector2(31, 74), Vector2(32, 126), Vector2(32, 137), Vector2(32, 143)], 11.5, cc, cl, cd, seg)
	if s > 0.4:
		pot(at + Vector3(0, 201, 4) * k, k, [[7, 0, "c96f80", "e98a9a"], [8, 6, "e98a9a", "f4aab4"], [0, 9, "e98a9a", "f4aab4"]], 7)


func pear(px: float, d: float, s: float, cc: String, cl: String):
	var at := on(px, d)
	var k := s * (EYE.z + d) / EYE.z * U
	shadow(px, d, 24 * k, 44 * k)
	for p in [[0, 28, 22, 28, 0, 0], [-24, 58, 16, 21, 24, -3], [20, 66, 15, 20, -18, 3]]:
		var pts := []
		for i in 14:
			var a := TAU * i / 14
			pts.append(Vector2(cos(a) * p[2], sin(a) * p[3]).rotated(deg_to_rad(p[4])) + Vector2(p[0], p[1]))
		var mid := at + Vector3(p[0], p[1], p[5] + 7) * k
		for i in 14:
			var q: Vector2 = pts[i]
			var r: Vector2 = pts[(i + 1) % 14]
			var side := cos(TAU * (i + 0.5) / 14 - 0.7)
			tri(mid, at + Vector3(q.x, q.y, p[5]) * k, at + Vector3(r.x, r.y, p[5]) * k, Color(cl).lerp(Color(cc), 0.35), Color(cc).lerp(Color(cl), 0.5) if side > 0 else Color(cc).darkened(0.18), Color(cc).lerp(Color(cl), 0.5) if side > 0 else Color(cc).darkened(0.18))
	for p in [[-34, 80], [28, 88]]:
		pot(at + Vector3(p[0], p[1] - 5, 2) * k, k, [[5, 0, "c96a5c", "e98a7a"], [5.4, 6, "e98a7a", "f2a596"], [0, 11, "e98a7a", "f2a596"]], 6)


# ---------------------------------------------------------------- the pieces of a place

func _sky():
	var cols: Array = SKY[key]
	var ys := [-400.0, 150.0, 255.0, 345.0, 420.0]
	for i in 5:
		var top := func(x: float) -> float: return ys[i] if i == 0 else ys[i] + sin(x / 800.0 * PI) * -9.0 - 4.0
		var x := -700.0
		while x < 2300.0:
			var y1: float = 700.0 if i == 4 else ys[i + 1] + 16.0
			var up := Color(cols[i]).darkened(0.015)
			var down: Color = Color(cols[i]).lerp(Color(cols[mini(i + 1, 4)]), 0.22)
			var d := 140.0 - i * 0.6
			quad(place(x, top.call(x), d), place(x + 100, top.call(x + 100), d), place(x + 100, y1, d), place(x, y1, d), up, up, down, down)
			x += 100.0


func _streaks(colour: String):
	for l in [[110, 92, 170], [330, 118, 70], [880, 204, 230], [1160, 226, 80], [240, 300, 150], [1250, 312, 120]]:
		var pts := [Vector2(l[0] - 4, l[1])]
		pts.append(Vector2(l[0] + 6, l[1] - 2))
		pts.append(Vector2(l[0] + l[2] - 6, l[1] - 2))
		pts.append(Vector2(l[0] + l[2] + 4, l[1]))
		pts.append(Vector2(l[0] + l[2] - 6, l[1] + 2))
		pts.append(Vector2(l[0] + 6, l[1] + 2))
		flat(pts, colour, 134.0)


func _sun(colour: String, r := 58.0):
	var mid := Vector2(1470, 110)
	for i in 36:
		var a0 := TAU * i / 36
		var a1 := TAU * (i + 1) / 36
		flat([mid, mid + Vector2(cos(a0), sin(a0)) * r, mid + Vector2(cos(a1), sin(a1)) * r], colour, 133.0)
	for i in 16:
		var a0 := TAU * i / 16
		var a1 := a0 + TAU / 16 * 0.42
		flat([mid + Vector2(cos(a0), sin(a0)) * (r + 17), mid + Vector2(cos(a0), sin(a0)) * (r + 22.5), mid + Vector2(cos(a1), sin(a1)) * (r + 22.5), mid + Vector2(cos(a1), sin(a1)) * (r + 17)], Color(colour).lerp(Color(SKY[key][0]), 0.2), 133.0)


func _mesa(x: float, wide: float, top: float, cc: String, cl: String, cd: String, d := 84.0):
	var a := x - wide / 2
	var b := x + wide / 2
	var X := func(t: float) -> float: return a + wide * t
	flat([Vector2(a, 640), Vector2(X.call(0.08), top + 62), Vector2(X.call(0.15), top + 56), Vector2(X.call(0.21), top), Vector2(X.call(0.68), top), Vector2(X.call(0.70), top + 70), Vector2(X.call(0.78), 640)], cc, d)
	flat([Vector2(X.call(0.68), top), Vector2(X.call(0.73), top + 40), Vector2(X.call(0.9), top + 48), Vector2(X.call(0.95), top + 104), Vector2(b, 640), Vector2(X.call(0.78), 640), Vector2(X.call(0.70), top + 70)], cd, d)
	flat([Vector2(X.call(0.21), top), Vector2(X.call(0.68), top), Vector2(X.call(0.685), top + 9), Vector2(X.call(0.20), top + 9)], cl, d - 0.4)
	for l in [[0.24, 44, 0.22], [0.5, 50, 0.1], [0.16, 96, 0.3], [0.3, 136, 0.24]]:
		bar(X.call(l[0]), top + l[1], X.call(l[0] + l[2]), top + l[1], 4, cd, d - 0.4)


func _peak(x: float, wide: float, top: float, cc: String, cd: String, snow: String, d := 84.0):
	var L := func(t: float) -> Vector2: return Vector2(x - wide * 0.12 - wide * 0.38 * t, top + 20 + (620 - top) * t)
	var Rr := func(t: float) -> Vector2: return Vector2(x + wide * 0.1 + wide * 0.4 * t, top + 16 + (624 - top) * t)
	var tip := [L.call(0.0), Vector2(x - wide * 0.05, top + 2), Vector2(x + wide * 0.01, top), Vector2(x + wide * 0.06, top + 3), Rr.call(0.0)]
	flat([L.call(1.0), tip[0], tip[1], tip[2], Vector2(x + wide * 0.05, top + 200), Vector2(x + wide * 0.14, 640)], cc, d)
	flat([tip[2], tip[3], tip[4], Rr.call(1.0), Vector2(x + wide * 0.14, 640), Vector2(x + wide * 0.05, top + 200)], cd, d)
	var cy := top + 20 + (600 - top) * 0.2
	var cut := [L.call(0.2), Vector2(x - wide * 0.07, cy - 10), Vector2(x - wide * 0.02, cy + 8), Vector2(x + wide * 0.04, cy - 12), Rr.call(0.2)]
	flat([cut[0], tip[0], tip[1], tip[2], Vector2(x + wide * 0.018, cy - 4), cut[2], cut[1]], snow, d - 0.4)
	flat([tip[2], tip[3], tip[4], cut[4], cut[3], Vector2(x + wide * 0.018, cy - 4)], Color(snow).lerp(Color(cc), 0.28), d - 0.4)


var vale: Color

## The hill, the rise in front of it, and the flat ground
func _land(hill: String, vale_: String, g: Array):
	ridge = Kit.outline("M0 622Q260 584 560 612T1140 600T1600 590", 20.0)[0]
	brow = Kit.outline("M0 560Q200 520 420 548T860 530T1300 545T1600 522", 20.0)[0]
	vale = Color(vale_)
	a_ground = Color(g[0])
	for strip in [[Color(hill), [42.0, 50.0, 57.0, 62.0]], [vale, [11.4, 14.0, 18.0, 23.0, 29.0, 36.0]]]:
		var ds: Array = strip[1]
		for i in ds.size() - 1:
			var x := -500.0
			var t0 := float(i) / (ds.size() - 1)
			var t1 := float(i + 1) / (ds.size() - 1)
			var c0: Color = strip[0].darkened(0.10 * (1.0 - t0)).lightened(0.05 * t0)
			var c1: Color = strip[0].darkened(0.10 * (1.0 - t1)).lightened(0.05 * t1)
			while x < 2100.0:
				quad(on(x, ds[i]), on(x + 80, ds[i]), on(x + 80, ds[i + 1]), on(x, ds[i + 1]), c0, c0, c1, c1)
				x += 80.0
	# the flat ground, with a wavy far edge
	var rows := [[0, 0, g[0]], [728, 0, g[0]], [775, 0, Color(g[0]).lightened(0.03)], [840, 0, g[0]], [866, 0, g[0]], [866, 1, g[2]], [990, 0, Color(g[2]).darkened(0.05)]]
	for i in rows.size() - 1:
		if rows[i + 1][1]:
			continue
		var x := -500.0
		while x < 2100.0:
			var pts := []
			for q in [[x, i], [x + 80, i], [x + 80, i + 1], [x, i + 1]]:
				var y: float = rows[q[1]][0]
				if q[1] == 0:
					y = 712.0 - 7.0 * sin(q[0] / 160.0 * PI)
				pts.append(ground(q[0], y, 0.01))
			quad(pts[0], pts[1], pts[2], pts[3], Color(rows[i][2]), Color(rows[i][2]), Color(rows[i + 1][2]), Color(rows[i + 1][2]))
			x += 80.0
	# a darker band along the back of it
	var x := -500.0
	while x < 2100.0:
		var y0 := func(q: float) -> float: return 727.0 + 3.0 * sin(q / 200.0 * PI)
		quad(ground(x, y0.call(x), 0.02), ground(x + 80, y0.call(x + 80), 0.02), ground(x + 80, 741, 0.02), ground(x, 741, 0.02), a_ground.lerp(Color(g[1]), 0.7))
		x += 80.0


func _strokes(n: int, cols: Array):
	for i in n:
		var x := -60 + rng.randf() * 1700
		var y := 746 + rng.randf() * 130
		var col: String = cols[0] if rng.randf() < 0.65 else cols[1]
		var l := 10 + rng.randf() * 20
		mark([Vector2(x, y), Vector2(x + l * 0.5, y - 3.4), Vector2(x + l, y - 2), Vector2(x + l * 0.5, y - 0.6)], col)


func _pebbles(n: int, colour: String):
	for i in n:
		var p := ground(rng.randf_range(-40, 1220), rng.randf_range(752, 872))
		var r := rng.randf_range(0.10, 0.2)
		pot(p, r, [[1.0, 0, Color(colour).darkened(0.18), colour], [0.8, 0.4, Color(colour).darkened(0.1), Color(colour).lightened(0.08)], [0, 0.55, colour, Color(colour).lightened(0.12)]], 7, 0.0, rng.randf())


## Tufts of grass or dry stalks, which the wind and the helicopter bend
func _tufts(n: int, cols: Array, tall := 0.55):
	for i in n:
		var p := ground(rng.randf_range(-100, 1700), [rng.randf_range(716, 745), rng.randf_range(745, 885)][i % 2])
		if p.x > 8.0 and p.z > -7.5:
			continue
		for b in 5:
			var h := tall * rng.randf_range(0.6, 1.15)
			var x := (b - 2) * 0.075
			var tip := p + Vector3(x * 2.6 + rng.randf_range(-0.05, 0.05), h, 0)
			tri(p + Vector3(x - 0.045, 0, 0), p + Vector3(x + 0.045, 0, 0), tip, Color(cols[0]), Color(cols[0]), Color(cols[1]), Vector3(0, 0, 0.5))


func _flowers(n: int, stem: String, cols: Array, mid: String):
	for i in n:
		var p := ground(40 + i * 1240.0 / n + rng.randf() * 60, 756 + rng.randf() * 116)
		var col := Color(cols[0] if rng.randf() < 0.5 else cols[1])
		var h := rng.randf_range(0.26, 0.4)
		var top := p + Vector3(0.0, h, 0)
		quad(p + Vector3(-0.025, 0, 0), p + Vector3(0.025, 0, 0), top + Vector3(0.02, 0, 0), top + Vector3(-0.02, 0, 0), Color(stem), null, null, null, Vector4(0, 0, 0.4, 0.4))
		for q in 5:
			var a := TAU * q / 5 + 0.3
			var o := Vector3(cos(a), sin(a) * 0.8, 0.2)
			var s := Vector3(-sin(a), cos(a) * 0.8, 0)
			quad(top, top + o * 0.09 + s * 0.06, top + o * 0.16, top + o * 0.09 - s * 0.06, col.darkened(0.06), col, col, col, Vector4.ONE * 0.4)
		pot(top + Vector3(0, -0.04, 0.03), 0.05, [[1, 0, mid, mid], [1, 1, mid, mid], [0, 1.6, mid, mid]], 6, 0.0)


func _rows(from: float, to: float, step: float, more: float, what: Callable):
	var x := from
	while x < to:
		what.call(x)
		x += step + rng.randf() * more


## A string of bulbs sagging round the front of a fir at height h (in the tree's own units), r from the trunk
func _garland(px: float, d: float, s: float, h: float, r: float, n: int, twinkling: bool):
	var at := on(px, d)
	var k := s * (EYE.z + d) / EYE.z * U
	var last := Vector3.ZERO
	for i in n * 3 + 1:
		var t := float(i) / (n * 3)
		var a := lerpf(PI * 1.04, -PI * 0.04, t)
		var sag := 4.0 * t * (1.0 - t) * 12.0 - t * 16.0
		var p := at + Vector3(cos(a) * r, h - sag, sin(a) * r + 3) * k
		if i:
			quad(last, p, p + Vector3(0, 0.05, 0), last + Vector3(0, 0.05, 0), Color("2b1d16"))
		last = p
		if i % 3 == 1:
			bulb(p + Vector3(0, -0.02, 0.06), Color(BULB[(i / 3 * 3 + int(px)) % 5]), 0.135 * (EYE.z + d) / EYE.z, twinkling and i % 2 == 0)


func bulb(p: Vector3, col: Color, r: float, twinkling: bool):
	var phase := rng.randf_range(0.15, 0.95) if twinkling else 0.0
	var pts := [Vector3(0, 1.25, 0), Vector3(0.95, 0, 0), Vector3(0, -1.15, 0), Vector3(-0.95, 0, 0)]
	for i in 4:
		tri(p + Vector3(0, 0, 0.9) * r, p + pts[i] * r, p + pts[(i + 1) % 4] * r, col.lightened(0.55), col, col, Vector3.ZERO, phase)
	for i in 8:
		var a := TAU * i / 8
		var b := TAU * (i + 1) / 8
		hv.append_array([p + Vector3(0, 0, 0.2), p + Vector3(cos(b), sin(b), 0.1) * r * 4.2, p + Vector3(cos(a), sin(a), 0.1) * r * 4.2])
		hc.append_array([Color(col, 0.55), Color(col, 0), Color(col, 0)])
		for q in 3:
			huv.append(Vector2(0, phase))


func land(theme: String) -> Array:
	key = theme
	rng.seed = 7
	_sky()
	match key:
		"forest":
			_streaks("8ab7b0")
			_sun("f8e7b2")
			_mesa(170, 340, 476, "9a92ad", "aea6bf", "857d9b")
			_mesa(610, 260, 396, "8f88a6", "a59eb9", "7a7392")
			_mesa(1060, 470, 446, "9a92ad", "aea6bf", "857d9b", 82)
			_mesa(1460, 290, 412, "8f88a6", "a59eb9", "7a7392")
			_land("6f8c78", "8d9250", ["b5a35c", "a8964f", "9e8b47"])
			_rows(-240, 1860, 40, 46, func(x): spire(x, rng.randf_range(47, 60), 90 + rng.randf() * 80, 26 + rng.randf() * 14, "5c7a68", "6f8f7a"))
			for r in [[120, 30, 1.0], [520, 33, 1.3], [860, 31, 0.9], [1180, 34, 1.1]]:
				rock(r[0], r[1], r[2], "b39c6e", "94805a")
			var tree := func(x: float, d: float, s: float, cc: String, cl: String, cd: String, seg: int):
				if rng.randf() < 0.55:
					fir(x, d, s, cc, cl, cd, "", seg)
				else:
					poplar(x, d, s, cc, cl, cd, seg - 2)
			_rows(-160, 1240, 84, 40, func(x): tree.call(x, rng.randf_range(23, 30), 0.62 + rng.randf() * 0.22, "557457", "668a63", "46634a", 10))
			_rows(-110, 1230, 150, 70, func(x): tree.call(x, rng.randf_range(16.5, 18.5), 0.78 + rng.randf() * 0.2, "49674f", "5b7d5d", "3a5441", 10))
			_rows(-50, 1210, 150, 70, func(x): tree.call(x, rng.randf_range(12.3, 13.6), 0.95 + rng.randf() * 0.25, "3d5a48", "4f7058", "2f483a", 12))
			fir(1585, 14, 1.05, "3d5a48", "4f7058", "2f483a")
			fir(1700, 11.6, 1.2, "3d5a48", "4f7058", "2f483a")
			_strokes(90, ["8f7f3f", "d8c47e"])
			_pebbles(16, "8f7c55")
			_tufts(60, ["7c7f3c", "a9a652"])
			_flowers(16, "6f7a3a", [CREAM, "e6a67a"], "c4722f")
		"winter", "christmas":
			var x_mas := key == "christmas"
			if x_mas:
				for i in 18:
					var r := 3 + rng.randf() * 4
					var p := Vector2(20 + rng.randf() * 1340, 24 + rng.randf() * 260)
					var pts := []
					for j in 8:
						var a := TAU * j / 8
						pts.append(p + Vector2(cos(a), sin(a)) * (r * 2 if j % 2 == 0 else r * 0.45))
					flat(pts, Color("fbf1d2").lerp(Color(SKY[key][0]), rng.randf() * 0.35), 133.0)
				_sun("fbf1d2", 48)
				for h in [[150, 620, 470], [800, 700, 480], [1310, 680, 452]]:
					flat(Kit.outline("M%f 640Q%f %f %f %fQ%f %f %f 640Z" % [h[0] - h[1] / 2.0, h[0] - h[1] / 5.0, h[2], h[0], h[2], h[0] + h[1] / 4.0, h[2] + 4, h[0] + h[1] / 2.0], 24.0)[0], "c4c4de", 84)
					flat(Kit.outline("M%f %fQ%f %f %f 640L%f 640Q%f %f %f %fZ" % [h[0], h[2], h[0] + h[1] / 4.0, h[2] + 4, h[0] + h[1] / 2.0, h[0] + h[1] / 5.0, h[0] + h[1] / 8.0, h[2] + 60, h[0], h[2]], 24.0)[0], "b3b3d2", 83.6)
				_land("b4b9d6", "dcdfee", ["eef0f6", "d6d9ea", "ccd0e4"])
			else:
				_streaks("bfd6dd")
				_sun("fbf5e2", 50)
				_peak(170, 400, 440, "a9b8d0", "93a4c1", "f3f6f8")
				_peak(600, 300, 378, "9eafca", "8a9cbb", "eef3f6")
				_peak(1050, 500, 410, "a9b8d0", "93a4c1", "f3f6f8", 82)
				_peak(1450, 330, 396, "9eafca", "8a9cbb", "eef3f6")
				_land("bccfda", "d8e5ea", ["eaf1f2", "d2e0e6", "c9d9e0"])
			var sp := ["5c7586", "6e8a9c", "eef0f7"] if x_mas else ["6c8e96", "80a2a6", "eef4f5"]
			_rows(-240, 1860, 42, 48, func(x): spire(x, rng.randf_range(47, 60), 90 + rng.randf() * 80, 26 + rng.randf() * 14, sp[0], sp[1], sp[2]))
			for r in [[120, 30, 1.0], [520, 33, 1.3], [860, 31, 0.9], [1180, 34, 1.1]]:
				rock(r[0], r[1], r[2], "eef0f8" if x_mas else "eef4f6", "c8cce2" if x_mas else "c6d6df", true)
			var far := ["3f6a68", "4f7d77", "33574f", "eef2f6"] if x_mas else ["4f7273", "5f8683", "3f5f62", "eef4f5"]
			var near := ["335a56", "436e66", "284843", "f2f5f8"] if x_mas else ["3b5d5e", "4b716c", "2f4b4d", "f3f7f7"]
			_rows(-160, 1240, 84, 42, func(x):
				var s := 0.62 + rng.randf() * 0.22
				var d := rng.randf_range(23, 30)
				fir(x, d, s, far[0], far[1], far[2], far[3], 10)
				if x_mas:
					_garland(x, d, s, 112, 27, 4, false))
			_rows(-110, 1230, 160, 80, func(x): fir(x, rng.randf_range(16.5, 18.5), 0.78 + rng.randf() * 0.2, Color(far[0]).lerp(Color(near[0]), 0.5).to_html(false), Color(far[1]).lerp(Color(near[1]), 0.5).to_html(false), near[2], near[3], 10))
			_rows(-50, 1210, 150, 70, func(x):
				var s := 0.95 + rng.randf() * 0.25
				var d := rng.randf_range(12.3, 13.6)
				fir(x, d, s, near[0], near[1], near[2], near[3], 12)
				if x_mas:
					_garland(x, d, s, 152, 24, 4, true)
					_garland(x, d, s, 82, 37, 6, true))
			fir(1585, 14, 1.05, near[0], near[1], near[2], near[3])
			fir(1700, 11.6, 1.2, near[0], near[1], near[2], near[3])
			_strokes(80, ["c9cde3", "ffffff"] if x_mas else ["c3d5de", "ffffff"])
			if not x_mas:
				_pebbles(10, "9ba7b3")
			_tufts(26, ["a8977a", "c4b594"], 0.5)
		"desert":
			_streaks("f3d3a1")
			_sun("fdf0c6", 66)
			_mesa(170, 340, 466, "c48a74", "d6a18a", "a9705f")
			_mesa(610, 260, 390, "b98070", "cc9784", "9e6758")
			_mesa(1060, 470, 436, "c48a74", "d6a18a", "a9705f", 82)
			_mesa(1460, 290, 404, "b98070", "cc9784", "9e6758")
			_land("e2b67c", "d8a96b", ["e8c584", "dbb575", "cfa767"])
			for q in [["M-100 575Q160 515 330 546Q200 530 -100 583Z", "ecc68e"], ["M700 545Q880 505 1060 553Q900 523 700 553Z", "ecc68e"]]:
				flat(q[0], q[1], 61.0)
			_rows(-200, 1840, 110, 70, func(x): saguaro(x, rng.randf_range(48, 58), 0.24 + rng.randf() * 0.08, "a9a776", "b8b585", "999667", 5))
			for r in [[120, 30, 1.0], [520, 33, 1.3], [860, 31, 0.9], [1180, 34, 1.1]]:
				rock(r[0], r[1], r[2], "c98d5e", "ad7448")
			var plant := func(x: float, d: float, s: float, cs: Array, seg: int):
				if rng.randf() < 0.6:
					saguaro(x, d, s, cs[0], cs[1], cs[2], seg)
				else:
					pear(x, d, s * 1.35, cs[3], cs[4])
			_rows(-160, 1240, 100, 60, func(x): plant.call(x, rng.randf_range(21, 28), 0.48 + rng.randf() * 0.14, ["7f9466", "91a676", "697d55", "86a06a", "a1b882"], 7))
			_rows(-60, 1200, 190, 80, func(x): plant.call(x, rng.randf_range(12.3, 13.6), 0.78 + rng.randf() * 0.2, ["5f7d52", "73915f", "4c6643", "678a56", "86a670"], 9))
			rock(400, 14.5, 0.7, "c98d5e", "ad7448")
			rock(1010, 14.8, 0.9, "c98d5e", "ad7448")
			_strokes(90, ["cfa564", "f5dfae"])
			_pebbles(18, "b98f5f")
			_tufts(26, ["a98f4e", "cdb56c"], 0.45)
			_flowers(14, "7d8a46", ["f2c23e", "ec9a86"], "c4722f")
	return [_mesh(v, c, uv), _mesh(hv, hc, huv) if hv.size() else null]


## More of the same land for a phone or a tablet, which sees past the edges of a TV's picture: beyond both sides, and nearer.
## Everything here is out of a TV's sight. It's in a mesh of its own, so that a TV has nothing more to draw.
func wings(theme: String) -> ArrayMesh:
	key = theme
	rng.seed = 11
	var xmas := key == "christmas"
	var hill: String = {forest = "6f8c78", winter = "bccfda", desert = "e2b67c", christmas = "b4b9d6"}[key]
	var vale_: String = {forest = "8d9250", winter = "d8e5ea", desert = "d8a96b", christmas = "dcdfee"}[key]
	var g: Array = {forest = ["b5a35c", "a8964f", "9e8b47"], winter = ["eaf1f2", "d2e0e6", "c9d9e0"], desert = ["e8c584", "dbb575", "cfa767"],
		christmas = ["eef0f6", "d6d9ea", "ccd0e4"]}[key]
	_land(hill, vale_, g)
	v.clear()
	c.clear()
	uv.clear()
	var near_ := Color(g[2]).darkened(0.05)
	var x := -700.0
	while x < 2300.0:                    # the ground in front
		quad(ground(x, 990, 0.01), ground(x + 100, 990, 0.01), ground(x + 100, 1300, 0.01), ground(x, 1300, 0.01), near_, near_, near_.darkened(0.06), near_.darkened(0.06))
		x += 100.0
	var blades := {forest = ["6f7037", "8f8c48"], winter = ["a8977a", "c4b594"], desert = ["a98f4e", "cdb56c"], christmas = ["a8977a", "c4b594"]}
	for i in 150:                        # and something growing on it
		var at := Vector2(rng.randf_range(-200, 1800), rng.randf_range(925, 1190))
		var len := 14 + rng.randf() * 26
		mark([at, at + Vector2(len * 0.5, -4.5), at + Vector2(len, -2.5), at + Vector2(len * 0.5, -0.8)], near_.darkened(0.09) if i % 3 else near_.lightened(0.14))
		if i % (3 if key in ["forest", "desert"] else 6) == 0:
			var p := ground(rng.randf_range(-200, 1800), rng.randf_range(935, 1180))
			for b in 5:
				var h := 0.42 * rng.randf_range(0.6, 1.15)
				var w := (b - 2) * 0.06
				tri(p + Vector3(w - 0.036, 0, 0), p + Vector3(w + 0.036, 0, 0), p + Vector3(w * 2.6, h, 0), Color(blades[key][0]), Color(blades[key][0]), Color(blades[key][1]), Vector3(0, 0, 0.5))
	for s in [-1, 1]:
		var at := func(far: float) -> float: return 800.0 + s * (800.0 + far)      # so far beyond the edge of the stage
		match key:
			"forest":
				for q in 3:
					fir(at.call(150 + q * 75 + rng.randf() * 20), rng.randf_range(23, 30), 0.66 + rng.randf() * 0.2, "557457", "668a63", "46634a", "", 10)
				poplar(at.call(200), 17.5, 0.9, "49674f", "5b7d5d", "3a5441", 10)
				fir(at.call(305), 17.0, 0.85, "49674f", "5b7d5d", "3a5441", "", 10)
				fir(at.call(245), 12.8, 1.1, "3d5a48", "4f7058", "2f483a")
			"desert":
				for q in 2:
					saguaro(at.call(165 + q * 110), rng.randf_range(21, 28), 0.5 + rng.randf() * 0.12, "7f9466", "91a676", "697d55", 7)
				saguaro(at.call(235), 13.0, 0.9, "5f7d52", "73915f", "4c6643", 9)
				rock(at.call(300), 15.0, 0.9, "c98d5e", "ad7448")
			_:
				var far: Array = ["3f6a68", "4f7d77", "33574f", "eef2f6"] if xmas else ["4f7273", "5f8683", "3f5f62", "eef4f5"]
				var near: Array = ["335a56", "436e66", "284843", "f2f5f8"] if xmas else ["3b5d5e", "4b716c", "2f4b4d", "f3f7f7"]
				for q in 3:
					fir(at.call(150 + q * 75 + rng.randf() * 20), rng.randf_range(23, 30), 0.66 + rng.randf() * 0.2, far[0], far[1], far[2], far[3], 10)
				fir(at.call(300), 17.0, 0.85, far[0], far[1], far[2], far[3], 10)
				fir(at.call(235), 12.8, 1.1, near[0], near[1], near[2], near[3])
	return _mesh(v, c, uv)


static func _mesh(vv, cc, uu) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = vv
	a[Mesh.ARRAY_COLOR] = cc
	a[Mesh.ARRAY_TEX_UV] = uu
	var st := SurfaceTool.new()          # share the corners that are the same
	st.create_from_arrays(a)
	st.index()
	st.optimize_indices_for_cache()
	return st.commit()


# ---------------------------------------------------------------- the shelters. Drawn round the foot of the front wall's
# middle, (1498, 760) in the old picture. Bones: 1 and 2 doors, 3 and 4 palm tops, 5 to 8 chimney smoke, 9 the lights that fade.

static func _heart(k: Kit, x: float, y: float, z: float):
	k.ink(CREAM, 3.4)
	k.puff(Kit.ring(x, y, 20, 20, 0, 18), 5, z, 7.0)
	k.ink(RED, 1.6)
	k.puff("M%f %fC%f %f %f %f %f %fC%f %f %f %f %f %fC%f %f %f %f %f %fC%f %f %f %f %f %fZ" % [x, y + 12, x - 9, y + 5, x - 14, y + 1, x - 14, y - 5, x - 14, y - 14, x - 3, y - 14, x, y - 6,
		x + 3, y - 14, x + 14, y - 14, x + 14, y - 5, x + 14, y + 1, x + 9, y + 5, x, y + 12], 3, z + 5, 4.0)


static func _window(k: Kit, x: float, y: float, w: float, h: float, z: float):
	k.ink("f6d27a", 3.4)
	k.lit = false
	k.box(x, y, w, h, z - 3, z + 2)
	k.ink("fbe7a6", 0)
	k.patch([Vector2(x + 4, y + 4), Vector2(x + w - 4, y + 4), Vector2(x + w - 4, y + h * 0.48), Vector2(x + 4, y + h * 0.48)])
	k.lit = true
	k.ink(Kit.INK, 0)
	k.stroke([Vector2(x + w / 2, y + 0.5), Vector2(x + w / 2, y + h - 0.5)], 3, 0.2)
	k.stroke([Vector2(x + 0.5, y + h / 2), Vector2(x + w - 0.5, y + h / 2)], 3, 0.2)


static func shelter(theme: String) -> Kit:
	var k := Kit.new()
	match theme:
		"forest": _barn(k)
		"winter": _cabin(k, false)
		"christmas": _cabin(k, true)
		"desert": _oasis(k)
	return k


static func _barn(k: Kit):
	k.ink("b0492f", 5.0)
	k.prism([Vector2(-90, 0), Vector2(-90, -160), Vector2(0, -238), Vector2(90, -160), Vector2(90, 0)], -170, 0)
	k.ink("5b4038", 0)
	k.patch([Vector2(-88, -158), Vector2(0, -236), Vector2(88, -158)], 0.2, 40.0)
	k.ink("8f3a26", 0)
	for x in [-68, -46, 46, 68]:
		k.stroke([Vector2(x, -156), Vector2(x, -2)], 3, 0.2, false, 40.0)
	k.ink("4a332d", 0)
	for l in ["M-58 -176l18 -15", "M-24 -168l18 -15", "M16 -186l18 15", "M44 -170l14 11"]:
		k.stroke(l, 3, 0.4, false, 20.0)
	k.ink("8f3a26", 0)                   # planks on the side we can see
	for z in [-30, -62, -94, -126]:
		_side_line(k, -90.3, -158, 0, z, 3.0)
	k.ink("5b4038", 5.0)
	k.prism([Vector2(-114, -146), Vector2(0, -246), Vector2(114, -146), Vector2(106, -138), Vector2(0, -230), Vector2(-106, -138)], -186, 16)
	k.ink(CREAM, 2.0)
	k.prism([Vector2(-112, -148), Vector2(0, -246), Vector2(112, -148), Vector2(107, -143), Vector2(0, -236), Vector2(-107, -143)], 16, 21)
	# the doorway, and two doors
	k.ink("3a211a", 0)
	k.patch("M-46 -0.5V-82Q-46 -108 0 -108Q46 -108 46 -82V-0.5Z", 0.6, 9.0)
	k.ink("6e4426", 0)
	k.patch("M-40 -0.5V-40Q0 -58 40 -40V-0.5Z", 0.8, 9.0)
	for s: int in [-1, 1]:
		k.bone = 1 if s < 0 else 2
		var keep := k.tops
		k.tops = []
		k.ink(CREAM, 4.0)
		k.prism("M%d 0V-82Q%d -108 0 -108V0Z" % [s * 46, s * 46], 1, 6)
		k.ink("b0492f", 0)
		k.stroke([Vector2(s * 40, -90), Vector2(s * 3, -4)], 5, 0.2, false, 30.0)
		k.stroke([Vector2(s * 3, -90), Vector2(s * 40, -4)], 5, 0.3, false, 30.0)
		k.tops = keep
	k.bone = 0
	_heart(k, 0, -190, 4)
	# a hay bale
	k.tops.clear()
	k.off = Vector3(-213, 0, 60)
	k.ink("e2b85a", 3.6)
	k.box(-37, -44, 74, 44, -26, 20)
	k.ink("b88f3a", 0)
	k.stroke([Vector2(-34, -31), Vector2(34, -31)], 3, 0.2, false, 40.0)
	k.stroke([Vector2(-34, -14), Vector2(34, -14)], 3, 0.2, false, 40.0)
	k.ink("f4d58a", 0)
	for l in ["M-24 -38l7 4", "M4 -24l7 -3", "M14 -8l6 3", "M-26 -22l6 2"]:
		k.stroke(l, 2.6, 0.2)
	k.ink("e2b85a", 1.4)
	for l in [[-37, -30, -44, -34], [37, -12, 44, -16], [-20, -44, -24, -50], [18, -44, 24, -51]]:
		k.pipe([Vector3(l[0], l[1], 10), Vector3(l[2], l[3], 13)], 1.3, 4)
	k.off = Vector3.ZERO


static func _side_line(k: Kit, x: float, y0: float, y1: float, z: float, thick: float):
	var id := []
	for q in [[y0, z], [y1, z], [y1, z + thick], [y0, z + thick]]:
		id.append(k._p(Vector3(x, q[0], q[1]), Vector3.LEFT))
	k._q(id[0], id[1], id[2], id[3], false)


static func _cabin(k: Kit, xmas: bool):
	var W := "d9b48a" if xmas else "9a6a42"
	var Wd := "c49a6e" if xmas else "7f5434"
	var sn := "f4f8f8"
	# the chimney
	k.ink("8c7f72", 4.0)
	k.box(46, -262, 30, 110, -75, -45)
	k.ink("6f655b", 0)
	for y in [-246, -228, -210]:
		k.stroke([Vector2(49, y), Vector2(73, y)], 2.5, 0.2, false, 20.0)
	k.ink(sn, 2.6)
	k.ball(61, -262, 19, 8, -60, 19)
	k.tops.clear()
	if xmas:
		k.ink(W, 5.0)
		k.prism([Vector2(-90, 0), Vector2(-90, -154), Vector2(0, -232), Vector2(90, -154), Vector2(90, 0)], -160, 0)
		k.ink(Wd, 0)
		for l in [[-88, -120, 88, -120], [-88, -60, 88, -60], [-58, -160, -58, -120], [32, -120, 32, -60], [-38, -60, -38, -2], [62, -60, 62, -2]]:
			k.stroke([Vector2(l[0], l[1]), Vector2(l[2], l[3])], 3, 0.2, false, 40.0)
		for z in [-50, -105]:
			_side_line(k, -90.3, -152, 0, z, 3.0)
	else:
		k.ink("6e4628", 2.0)
		k.prism([Vector2(-84, 0), Vector2(-84, -154), Vector2(0, -228), Vector2(84, -154), Vector2(84, 0)], -154, -6)
		for i in 8:
			var y := -10.5 - i * 20.0
			k.ink(W if i % 2 else Color(W).darkened(0.07), 3.4)
			k.pipe([Vector3(-99, y, -6), Vector3(99, y, -6)], 10.2, 8, false)
			_log_end(k, Vector3(-99, y, -6), Vector3.LEFT, 10.2)
			k.pipe([Vector3(-86, y - 9, -166), Vector3(-86, y - 9, 8)], 9.6, 8, false)
			_log_end(k, Vector3(-86, y - 9, 8), Vector3.BACK, 9.6)
			k.pipe([Vector3(88, y - 9, -20), Vector3(88, y - 9, 8)], 9.6, 8, false)
			_log_end(k, Vector3(88, y - 9, 8), Vector3.BACK, 9.6)
	k.tops.clear()
	k.tops.append(func(_x: float, _y: float) -> float: return 0.0 if xmas else 4.0)
	var z := 1.0 if xmas else 5.0
	for x in [-78, 38]:
		_window(k, x, -114, 42, 46, z + 1)
		k.ink(sn, 2.0)
		k.box(x - 4, -70, 50, 8, z - 2, z + 9)
		k.tops.resize(1)
	# the way in, and the door
	k.ink("3a211a", 0)
	k.patch("M-23 -0.5V-66Q-23 -84 0 -84Q23 -84 23 -66V-0.5Z", 1.0, 8.0)
	k.ink("f6c66a", 0)
	k.lit = false
	k.patch("M-18 -0.5V-40Q0 -60 18 -40V-0.5Z", 1.4, 8.0)
	k.lit = true
	k.bone = 1
	k.tops = []
	k.ink("3f6b4f" if xmas else "7a4a2a", 3.6)
	k.prism("M-24 0V-66Q-24 -84 0 -84Q24 -84 24 -66V0Z", z + 2, z + 7)
	k.ink(Color("3f6b4f" if xmas else "7a4a2a").darkened(0.2), 0)
	for x in [-9, 8]:
		k.stroke([Vector2(x, -70), Vector2(x, -4)], 2, 0.2, false, 40.0)
	k.ink(MUST, 1.4)
	k.ball(16, -38, 3.2, 3.2, z + 9)
	if xmas:
		var hoop := []
		for i in 15:
			var a := TAU * i / 14
			hoop.append(Vector3(cos(a) * 11, -62 + sin(a) * 11, z + 9))
		k.ink("4f7a4a", 2.6)
		k.pipe(hoop, 3.6, 7, false)
		k.ink(RED, 1.0)
		for p in [[-8, -68], [9, -66], [-5, -53], [7, -54]]:
			k.ball(p[0], p[1], 2.4, 2.4, z + 12.4)
		k.puff("M0 -50L-9 -57L-9 -44Z", 1.6, z + 13, 3.0)
		k.puff("M0 -50L9 -57L9 -44Z", 1.6, z + 13, 3.0)
	k.bone = 0
	# the roof, and snow lying on it
	k.tops.clear()
	k.ink("5b4038", 5.0)
	k.prism([Vector2(-116, -148), Vector2(0, -246), Vector2(116, -148), Vector2(108, -140), Vector2(0, -230), Vector2(-108, -140)], -176, 14)
	k.ink(sn, 3.4)
	k.prism("M-120 -146Q-116 -164 -102 -162L0 -254L102 -162Q116 -164 120 -146Q104 -138 92 -148Q78 -138 62 -154Q48 -140 34 -156Q18 -146 0 -164Q-18 -146 -34 -156Q-48 -140 -62 -154Q-76 -138 -92 -150Q-104 -138 -120 -146Z".replace("Q18 -146 0 -164Q-18 -146", "Q18 -196 0 -212Q-18 -196"), -182, 20, false, 12.0)
	_heart(k, 0, -186, 16)
	# the smoke: lumps that swell as they rise
	k.shade = false
	for i in 4:
		k.bone = 5 + i
		k.lit = false
		k.ink("f4f6fa", 0)
		k.ball(CHIMNEY.x, CHIMNEY.y, 13, 9.5, CHIMNEY.z, 11)
		k.ball(CHIMNEY.x - 9, CHIMNEY.y + 3, 9, 6.5, CHIMNEY.z + 3, 8)
		k.ball(CHIMNEY.x + 9, CHIMNEY.y + 3, 8, 6, CHIMNEY.z + 3, 8)
	k.lit = true
	k.bone = 0
	k.shade = true
	if xmas:
		k.tops.clear()
		k.lit = false
		for i in range(1, 14):          # bulbs along the eaves; every other one fades in and out
			var t := i / 14.0
			var at := Vector2(-116 + 232 * t, -146 - (1.0 - absf(t * 2 - 1)) * 100 + 4)
			var col := Color(BULB[(i * 3) % 5])
			k.bone = 0
			k.ink(col.darkened(0.45) if i % 2 else col, 1.6)
			k.ball(at.x, at.y, 5.0, 6.4, 24)
			if i % 2:
				k.bone = 9
				k.ink(col, 0)
				k.ball(at.x, at.y, 5.4, 6.8, 24.2, 5.2)
				k.ink("ffffff", 0)
				k.ball(at.x - 1.5, at.y - 2, 1.5, 2, 28.6, 1)
		k.lit = true
		k.bone = 0
		k.off = Vector3(-236, 0, 60)
		Machines.gift(k, 0, -29, 36, 29, TEAL, CREAM)
		k.off = Vector3(-196, 0, 74)
		Machines.gift(k, 0, -23, 29, 23, RED, MUST)
		k.off = Vector3.ZERO


static func _log_end(k: Kit, at: Vector3, face: Vector3, r: float):
	var x := face.cross(Vector3.UP).normalized()
	for e in [[r, "b98a5c", 0.1], [r * 0.55, "8a6040", 0.3], [r * 0.38, "b98a5c", 0.5]]:
		k.ink(e[1], 0)
		var mid := k._p(at + face * e[2], face)
		var rim := []
		for i in 8:
			var a := TAU * i / 8
			rim.append(k._p(at + face * e[2] + (x * cos(a) + Vector3.UP * sin(a)) * e[0], face))
		for i in 8:
			k._t(mid, rim[i], rim[(i + 1) % 8], false)


static func _oasis(k: Kit):
	# the pool
	k.off = Vector3(-210, 0, 40)
	k.shade = false
	for e in [[80, 40, "c9a05e", 3.0, 3.4], [72, 35, "5a9c9c", 4.4, 0], [58, 27, "7fc0bc", 5.0, 0], [30, 13, "a5d8d2", 5.6, 0]]:
		k.ink(e[2], e[4])
		k.ball(0, 0, e[0], e[3], 0, e[1], 0, 20, false)
	for l in ["M-62 -2q-3 -20 4 -30", "M-56 -2q3 -16 12 -23", "M62 -2q3 -18 -4 -28", "M55 -2q-5 -13 -14 -18", "M-48 -2q-2 -12 2 -20"]:
		k.bend = [0, 0, 60]
		k.twig(l, "5e7d43", 3.4, -12, 1.0)
	k.bend = []
	k.shade = true
	k.off = Vector3.ZERO
	# the palms: trunks in rings, and tops that sway
	for i in 2:
		var foot: Vector2 = [Vector2(-102, 6), Vector2(94, 6)][i]
		var top: Vector2 = PALMS[i]
		var z: float = [14, 30][i]
		for j in 7:
			var t := j / 7.0
			var u := (j + 1) / 7.0
			var a := Vector3(foot.x + (top.x - foot.x) * t * t, lerpf(foot.y, top.y, t), z)
			var b := Vector3(foot.x + (top.x - foot.x) * u * u, lerpf(foot.y, top.y, u), z)
			k.ink("a88058" if j % 2 else "96704c", 2.4)
			k.pipe([a, b.lerp(a, -0.04)], [9.5 - t * 3, 8 - t * 2.6], 8, false)
		k.bone = 3 + i
		k.off = Vector3(top.x, top.y, z)
		k.tops.clear()
		for f in 8:
			var a := TAU * f / 8 + 0.35 + i * 0.4
			var far := Vector3(cos(a) * 78, 26 + 6 * sin(f * 2.0), sin(a) * 58)
			_frond(k, far, "6e9a52" if f % 2 else "5a8443")
		k.ink("7a5a38", 2.0)
		for p in [[-6, 6, 6], [6, 8, 5], [0, 7, -6]]:
			k.ball(p[0], p[1], 6, 6, p[2])
		k.bone = 0
		k.off = Vector3.ZERO
	k.tops.clear()
	# the hut
	k.ink("d89b6b", 5.0)
	k.prism("M-78 0V-130Q-78 -152 -58 -154H58Q78 -152 78 -130V0Z", -140, 0, false, 12.0)
	k.ink("c4845a", 0)
	for l in ["M-68 -120q20 8 40 0", "M22 -60q20 6 40 -2", "M-58 -30q14 4 26 0", "M34 -112q12 5 26 1"]:
		k.stroke(l, 3, 0.2)
	k.ink("c4845a", 3.4)
	k.prism([Vector2(-86, -148), Vector2(-40, -156), Vector2(0, -159), Vector2(40, -156), Vector2(86, -148), Vector2(82, -135), Vector2(40, -143), Vector2(0, -146), Vector2(-40, -143), Vector2(-82, -135)], -148, 7)
	for x in [-66, -28, 28, 66]:
		k.ink("8a5a38", 2.0)
		k.pipe([Vector3(x, -134, -4), Vector3(x, -134, 13)], 5, 7)
	k.tops = [func(_x: float, _y: float) -> float: return 0.0]
	k.ink("3a211a", 0)
	k.patch("M-23 -0.5V-60Q-23 -80 0 -80Q23 -80 23 -60V-0.5Z", 0.8, 8.0)
	k.ink("a8683c", 0)
	k.patch("M-18 -0.5V-36Q0 -54 18 -36V-0.5Z", 1.2, 8.0)
	k.bone = 1
	k.tops = []
	k.ink("7a4a2a", 3.6)
	k.prism("M-24 0V-60Q-24 -80 0 -80Q24 -80 24 -60V0Z", 1, 6)
	k.ink("5f381f", 0)
	for x in [-9, 8]:
		k.stroke([Vector2(x, -66), Vector2(x, -4)], 2, 0.2, false, 40.0)
	k.ink(MUST, 1.4)
	k.ball(16, -36, 3, 3, 8)
	k.bone = 0
	k.tops = [func(_x: float, _y: float) -> float: return 0.0]
	k.lit = false
	k.ink("f6d27a", 3.0)
	k.puff("M36 -84Q36 -98 52 -98Q68 -98 68 -84V-60H36Z", 1.5, 1.5, 7.0)
	k.puff(Kit.ring(-50, -80, 15, 15, 0, 16), 1.5, 1.5, 7.0)
	k.lit = true
	k.ink(Kit.INK, 0)
	k.stroke([Vector2(52, -97), Vector2(52, -61)], 2.6, 0.2)
	k.stroke([Vector2(-50, -94), Vector2(-50, -66)], 2.4, 0.2)
	k.stroke([Vector2(-64, -80), Vector2(-36, -80)], 2.4, 0.2)
	# a clay pot by the door
	k.tops.clear()
	k.ink("c4845a", 2.6)
	k.turn("M-62 0C-74 -8 -74 -24 -62 -30L-64 -36H-36L-38 -30C-26 -24 -26 -8 -38 0Z", 1.0, 16, 12, 9, -50)
	k.ink("a86c46", 0)
	k.stroke("M-68 -18q18 5 36 0", 2.4, 0.2)
	_heart(k, 0, -112, 4)


## One palm leaf from the middle out to `far`, arching up and then down, folded along its spine
static func _frond(k: Kit, far: Vector3, colour: String):
	var side := Vector3(-far.z, 0, far.x).normalized()
	var rows := []
	k.ink(colour, 2.6)
	for i in 7:
		var t := i / 6.0
		var p := far * t + Vector3(0, -58.0 * t * (1.0 - t) * 1.25, 0)
		var w := 12.0 * sin(PI * clampf(t * 0.92 + 0.06, 0.0, 1.0))
		var up := Vector3(0, -1, 0) + side * 0.0
		var row := []
		k.bend = [0, 0, 110]
		k.col = Color(colour)
		row.append(k._p(p - side * w + Vector3(0, w * 0.55, 0), up - side * 0.5))
		k.col = Color("87b064")
		row.append(k._p(p + Vector3(0, -1.5, 0), up))
		k.col = Color(colour)
		row.append(k._p(p + side * w + Vector3(0, w * 0.55, 0), up + side * 0.5))
		row.append(k._p(p + Vector3(0, 2.5, 0), -up))
		rows.append(row)
	for i in 6:
		for s in 4:
			k._q(rows[i][s], rows[i][(s + 1) % 4], rows[i + 1][(s + 1) % 4], rows[i + 1][s])
	k.bend = []


# ---------------------------------------------------------------- on the flat ground in front, in pixels from the middle of
# the stage, with the ground at 0

static func front(theme: String) -> Kit:
	var k := Kit.new()
	k.off = Vector3(PADX - 800, 0, 0)
	k.shade = false
	k.ink("8c7f72", 4.5)
	k.turn("M-94 -7H94L98 0H-98Z", 1.0, 0, 28, 3)
	k.lit = false
	for e in [[90.0, "998c7f"], [72.0, MUST], [60.0, "8c7f72"]]:
		k.ink(e[1], 0)
		_top(k, Kit.ring(0, 0, e[0], e[0], 0, 28), -7.4 - e[0] * -0.0 - (100.0 - e[0]) * 0.012)
	k.ink(CREAM, 0)
	for r in [[-24, -30, 10, 60], [14, -30, 10, 60], [-14, -5, 28, 10]]:
		_top(k, [Vector2(r[0], r[1]), Vector2(r[0] + r[2], r[1]), Vector2(r[0] + r[2], r[1] + r[3]), Vector2(r[0], r[1] + r[3])], -8.6)
	k.lit = true
	k.shade = true
	k.tops.clear()
	if theme == "christmas":
		var d := deep(808)
		k.off = Vector3((84 - 800) * (EYE.z + d) / EYE.z, 0, -d / U)
		_snowman(k)
	k.off = Vector3.ZERO
	return k


## A flat shape lying level: (x, z) points at height y
static func _top(k: Kit, pts: Array, y: float):
	var t := Geometry2D.triangulate_polygon(PackedVector2Array(pts))
	var base := k.v.size()
	for p in pts:
		k._p(Vector3(p.x, y, p.y), Vector3(0, -1, 0))
	for i in range(0, t.size(), 3):
		k._t(base + t[i], base + t[i + 1], base + t[i + 2], false)


static func _snowman(k: Kit):
	var W := "f7f9f8"
	for l in ["M-26 -92L-62 -118", "M-50 -109L-58 -124", "M26 -92L60 -112", "M50 -106L64 -100"]:
		k.twig(l, "6e4a2e", 4.4, 0, 1.8)
	k.ink(W, 4.4)
	k.ball(0, -34, 46, 38, 0, 42)
	k.ink(W, 4.0)
	k.ball(0, -100, 34, 30, 0, 32)
	k.ink(RED, 2.6)
	var hoop := []
	for i in 17:
		var a := TAU * i / 16
		hoop.append(Vector3(cos(a) * 28, -74 + sin(a) * 2, sin(a) * 27))
	k.pipe(hoop, 6, 7, false)
	k.puff("M10 -74L18 -38L32 -42L26 -76Z", 3, 32, 6.0)
	k.ink(MUST, 0)
	for x in [-18, -7, 4]:
		k.stroke([Vector2(x, -79), Vector2(x + 0.6, -69)], 3.2, 0.3)
	k.ink("3b2723", 2.4)
	k.turn("M-28 -128H28L27 -122H-27Z", 1.0, 0, 18, 3)
	k.ink("3b2723", 3.0)
	k.turn("M-18 -168H18L19 -127H-19Z", 1.0, 0, 16, 3)
	k.ink(RED, 0.6)
	k.turn("M-19.6 -140H19.6V-129H-19.6Z", 1.0, 0, 16, 2)
	k.tops.resize(2)
	k.ink(Kit.INK, 0)
	for s: int in [-1, 1]:
		k.disc(s * 11, -108, 4.0, 5.2)
	for x in [-14, -7, 0, 7, 14]:
		k.disc(x, -86 - absf(x) * 0.35, 2.6, 2.6)
	for y in [-56, -38, -20]:
		k.disc(0, y, 4, 4)
	k.ink("ffffff", 0)
	for s: int in [-1, 1]:
		k.disc(s * 11 + 1.2, -109.6, 1.3, 1.3, 0, 0.2)
	k.ink("f0bfae", 0)
	k.disc(-21, -96, 5, 3)
	k.disc(21, -96, 5, 3)
	k.ink("e0782a", 2.4)
	k.pipe([Vector3(0, -99, 29), Vector3(8, -96, 50)], [4.6, 0.8], 7)


## Three clouds for the sky, bones 0 to 2, each drawn in a box 100 by 45 with its middle at (0, 0)
static func clouds(theme: String) -> Kit:
	var k := Kit.new()
	k.shade = false
	for i in 3:
		k.bone = i
		k.tops.clear()
		# lumps with their undersides pressed flat
		k.lit = false
		k.ink(CLOUD[theme][0], 0)
		k.puff("M-44 13C-54 11 -52 -5 -39 -5C-40 -19 -22 -25 -14 -16C-9 -30 16 -31 21 -16C32 -20 42 -12 39 -3C51 -2 53 11 45 13Z", 9, 0, 5.0)
		k.ink(CLOUD[theme][1], 0)
		k.patch("M-44 12.6Q-49 10 -47 5Q-20 9 0 6T47 4Q51 10 45 12.6Z", 1.2, 5.0)
		k.lit = true
	return k
