extends RefCounted
## The helicopter, its line, everything that flies past, and the signs, in the same coordinates as the web version's
## drawings (y down). Each is one mesh; the bones are listed with it.

const Kit := preload("res://scripts/kit.gd")

const RED := "cf4a2f"
const CREAM := "fbf0d6"
const MUST := "e8b33a"
const TEAL := "2f7470"
const DK := "3b2723"
const EW := "fffaf0"
const BILL := "e0782a"
const LIP := "6b231b"
const IRON := "5b4c42"

## bones: 1 main rotor, 2 tail rotor, 3 pilot, 4 tail, 5 speed lines, 6 smear
const MAST := Vector2(151, 34)
const TAIL_HUB := Vector2(16, 56)
const PILOT := Vector2(195, 90)


static func helicopter() -> Kit:
	var k := Kit.new()
	k.two = true
	# the tail: a boom, a fin and a stripe
	k.bone = 4
	k.ink(RED, 3.6)
	k.pipe([Vector3(112, 98, 0), Vector3(70, 94, 0), Vector3(27, 90, 0)], [15.5, 11, 6.4], 10)
	k.ink(RED, 3.2)
	k.puff("M31 93L11 55Q9 46 18 47L27 50L47 90Z", 4.5, 0, 6.0)
	k.ink(CREAM, 0)
	k.stroke("M34 92.5L100 98", 3.8, 0.4)
	k.ink("e8836a", 0)
	k.stroke("M19 56L32 84", 3, 0.2)
	k.ink(RED, 2.6)
	k.puff(Kit.ring(38, 92, 13, 3.4, 4, 12), 17, 0, 4.0)
	k.bone = 0
	# skids
	for z: float in [-26.0, 26.0]:
		k.ink("4a3a30", 2.6)
		k.pipe([Vector3(74, 156, z), Vector3(140, 156, z), Vector3(212, 156, z), Vector3(226, 152.5, z), Vector3(234, 143, z)], 3.6, 7)
		k.ink(IRON, 1.2)
		k.pipe([Vector3(112, 134, z * 0.55), Vector3(103, 155, z)], 2.7, 6, false)
		k.pipe([Vector3(188, 134, z * 0.55), Vector3(197, 155, z)], 2.7, 6, false)
	# engine cover and mast
	k.ink(IRON, 2.4)
	k.pipe([Vector3(151, 62, 0), Vector3(151, 34, 0)], 5, 8, false)
	k.ink(TEAL, 3.0)
	k.ball(143, 62, 33, 18, 0, 22)
	# the body, open at the front for the cockpit
	k.ink(RED, 4.6)
	_fuselage(k)
	k.ink(Kit.INK, 0)
	k.stroke("M95 112C120 123.5 182 127.5 214 108.5", 1.8, 1.7, false, 5.0)
	k.stroke("M134 60Q129 98 135 123", 1.8, 1.2, false, 5.0)
	for p in [[138.4, 70], [135.6, 84], [134.6, 98], [135.4, 112]]:
		k.disc(p[0], p[1], 1.7, 1.7)
	k.ink("ea8566", 0)
	k.stroke("M104 78Q118 62 146 60.5", 5, 1.0, true, 4.0)
	k.ink(Kit.INK, 0)
	k.disc(112.6, 97.8, 12, 12, 0, 0.6)
	k.ink(CREAM, 0)
	k.disc(112, 97, 10.4, 10.4, 0, 0.8)
	k.ink(RED, 0)
	k.stroke([Vector2(112, 91), Vector2(112, 103)], 4.2, 1.0)
	k.stroke([Vector2(106, 97), Vector2(118, 97)], 4.2, 1.05)
	# the cockpit: we look into a pale bubble whose near half isn't there at all, so nothing see-through is needed
	k.two = false
	k.shade = false
	k.ink("bcdcd5", 0)
	k.lit = false
	_inside(k, Vector3(192, 84, 0), Vector3(37, 32, 38), 108.0)
	k.lit = true
	k.fill = false
	k.ink("bcdcd5", 4.0)
	k.cut = func(_x: float, y: float, _z: float) -> bool: return y > 109.0 or _x < 166.0
	k.ball(192, 84, 37, 32, 0, 38, 0, 24, false)
	k.cut = Callable()
	k.fill = true
	k.ink("24514f", 0)
	k.ball(180, 104, 9, 12, 0, 13)      # his seat
	var arch := []
	for i in 13:
		var a := PI * i / 12.0
		arch.append(Vector3(167, 107 - sin(a) * 51, cos(a) * 38.5))
	k.ink(RED, 2.4)
	k.pipe(arch, 3.0, 6, false, false)
	k.tops.clear()
	for z: float in [-1.0, 1.0]:      # light on the glass
		k.ink("ffffff", 0)
		k.lit = false
		var glint := []
		for p in [[176, 97], [176.5, 84], [181, 73], [189, 65]]:
			glint.append(Vector3(p[0], p[1], z * (0.6 + 38.0 * sqrt(maxf(0.0, 1.0 - pow((p[0] - 192) / 37.0, 2) - pow((p[1] - 84) / 32.0, 2))))))
		k.pipe(glint, [0.6, 2.0, 2.0, 0.5], 5, true, false)
		k.lit = true
	# the pilot
	k.bone = 3
	k.ink(TEAL, 2.0)
	k.ball(195, 109, 16, 14, 0, 11)
	k.ink("f1c49a", 2.6)
	k.ball(195, 82, 13, 13, 0, 12.4)
	k.ink("7a4a2a", 2.0)
	k.cut = func(_x: float, y: float, z: float) -> bool: return y > 78.0 + maxf(0.0, -z) * 0.7
	k.ball(195, 81, 14.4, 15, -0.6, 13.6)
	k.cut = Callable()
	k.ball(181.5, 84, 3.2, 6.5, 0, 5)
	k.ball(208.5, 84, 3.2, 6.5, 0, 5)
	k.tops.pop_back()
	k.tops.pop_back()
	for x: float in [190.0, 200.4]:
		k.ink(MUST, 1.6)
		k.ball(x, 71, 4.8, 4.6, 11.4, 2.6)
		k.ink("e6f3f0", 0)
		k.disc(x, 71, 2.7, 2.6, 0, 0.1)
	k.ink("f1c49a", 1.4)
	k.ball(195.4, 85.4, 2.8, 2.6, 12.6, 2.6)
	for x: float in [190.6, 200.2]:
		k.ink(EW, 1.1)
		k.ball(x, 81, 2.9, 3.8, 10.6, 1.6)
		k.ink(Kit.INK, 0)
		k.disc(x + 0.7, 81.5, 1.7, 1.9, 0, 0.1)
	k.ink(LIP, 1.4)
	k.puff("M188 88.5Q195.5 91 203 88.5Q201.5 95.5 195.5 95.5Q189.5 95.5 188 88.5Z", 0.8, 11.0, 2.4)
	# rotors
	k.shade = true
	k.bone = 1
	k.ink("9a8a78", 2.4)
	k.ball(151, 33, 13, 6.5, 0, 13)
	k.ink(IRON, 2.4)
	for s: int in [-1, 1]:
		k.pipe([Vector3(151 + s * 8, 33, 0), Vector3(151 + s * 32, 33, 0)], 2.4, 6, false)
		_blade(k, 151 + s * 28, 151 + s * 128, 32.6, 7.5)
	k.bone = 2
	k.ink(IRON, 2.0)
	for a in 4:
		k.puff(Kit.around(Kit.ring(16, 46, 3.0, 10.5, 0, 8), a * 90, TAIL_HUB), 1.0, 8, 3.0)
	k.ink(MUST, 1.8)
	k.ball(16, 56, 4.6, 4.6, 8.5, 3.2)
	# cartoon speed: lines behind when it's quick, and a smear as it zips off
	k.shade = false
	k.bend = []
	k.bone = 5
	k.lit = false
	for l in [[88, 20, 1.0], [66, 44, 1.3], [128, 36, 1.0], [152, 18, 0.8]]:
		k.ink(Kit.INK, 0)
		k.puff([Vector2(28, l[0] - 2.4 * l[2]), Vector2(28, l[0] + 2.4 * l[2]), Vector2(-60 + l[1] * 0.5, l[0] + 1.2), Vector2(-140 + l[1], l[0]), Vector2(-60 + l[1] * 0.5, l[0] - 1.2)], 0.8, 0, 30.0)
	k.bone = 6
	for l in [[80, 100, RED, 12], [108, 130, RED, 8], [134, 90, CREAM, 7]]:
		k.ink(l[2], 0)
		k.puff([Vector2(60, l[0] - l[3]), Vector2(60, l[0] + l[3]), Vector2(-20, l[0] + l[3] * 0.5), Vector2(-50 - l[1], l[0]), Vector2(-20, l[0] - l[3] * 0.5)], 1.2, 0, 40.0)
	return k


## The inside of an egg, seen only from within: from any side we look through the near half
static func _inside(k: Kit, at: Vector3, r: Vector3, floor_y: float):
	var rows := []
	var seg := 22
	for i in 10:
		var a := PI * i / 9.0
		var row := []
		for s in seg:
			var t := TAU * s / seg
			var u := Vector3(sin(a) * cos(t), -cos(a), sin(a) * sin(t))
			row.append(k._p(at + u * r, -u))
		rows.append(row)
	k.cut = func(_x: float, y: float, _z: float) -> bool: return y > floor_y
	for i in 9:
		for s in seg:
			k._q(rows[i][s], rows[i][(s + 1) % seg], rows[i + 1][(s + 1) % seg], rows[i + 1][s], false)
	k.cut = Callable()


## The body: rings along its length, red above the belly line and cream below. In front of x = 167 it's only a tub.
static func _fuselage(k: Kit):
	var mid := Vector2(153, 98.5)
	var ring := func(x: float, tub: bool) -> Array:
		var f := sqrt(maxf(0.0, 1.0 - pow((x - mid.x) / 64.0, 2)))
		var line := lerpf(112.0, 108.5, (x - 95.0) / 119.0) + 13.5 * 4.0 * clampf((x - 95.0) / 119.0, 0.0, 1.0) * (1.0 - clampf((x - 95.0) / 119.0, 0.0, 1.0))
		var turn: float = asin(clampf((line - mid.y) / maxf(0.01, 44.5 * f), -0.98, 0.98))
		var out := [[], []]              # the red corners, then the cream ones
		for side: float in [1.0, -1.0]:
			for part in 2:
				var row := []
				var steps: int = [8, 3][part]
				for i in steps + 1:
					var t: float = lerpf(-PI / 2, turn, float(i) / steps) if part == 0 else lerpf(turn, PI / 2, float(i) / steps)
					var n := Vector3((x - mid.x) / 4096.0, sin(t) * f / 44.5, cos(t) * f / 41.0 * side)
					var p := Vector3(x, mid.y + sin(t) * 44.5 * f, cos(t) * 41.0 * f * side)
					if tub and p.y < 107.0:
						p.y = 107.0
						n = Vector3(0, -1, 0)
					k.col = Color(RED if part == 0 else CREAM)
					row.append(k._p(p, n))
				out[part].append(row)
		return out
	var xs := [89.4, 92.0, 99.0, 110.0, 125.0, 145.0, 167.0, 167.0, 182.0, 196.0, 207.0, 214.0, 216.6]
	var rings := []
	for i in xs.size():
		rings.append(ring.call(xs[i], i > 6))
	for i in xs.size() - 1:
		if i == 6:                       # the wall behind his seat
			k.col = Color("a83a24")
			for side in 2:
				for j in 8:
					var c := []
					for q in [rings[6][0][side][j], rings[6][0][side][j + 1], rings[7][0][side][j + 1], rings[7][0][side][j]]:
						c.append(k._p(Vector3(k.v[q].x, -k.v[q].y, k.v[q].z), Vector3.RIGHT))
					k._q(c[0], c[1], c[2], c[3])
			continue
		for part in 2:
			for side in 2:
				var a: Array = rings[i][part][side]
				var b: Array = rings[i + 1][part][side]
				for j in a.size() - 1:
					k._q(a[j], a[j + 1], b[j + 1], b[j])
	k.tops.append(func(x: float, y: float) -> float:
		var q := 1.0 - pow((x - mid.x) / 64.0, 2) - pow((y - mid.y) / 44.5, 2)
		return 41.0 * sqrt(q) if q > 0.0 else -INF)


## A flat blade, lying level
static func _blade(k: Kit, x0: float, x1: float, y: float, r: float):
	var rows := []
	for i in 5:
		var u: float = [0.0, 0.06, 0.5, 0.94, 1.0][i]
		var x := lerpf(x0, x1, u)
		var h := r * (0.5 if i in [0, 4] else 1.0)
		var row := []
		for c in [Vector3(0, -1.1, h), Vector3(0, -1.1, -h), Vector3(0, 1.1, -h), Vector3(0, 1.1, h)]:
			row.append(k._p(Vector3(x, y + c.y, c.z), Vector3(0, signf(c.y), signf(c.z) * 0.6)))
		rows.append(row)
	for i in 4:
		for s in 4:
			k._q(rows[i][s], rows[i][(s + 1) % 4], rows[i + 1][(s + 1) % 4], rows[i + 1][s])


## The rescue line. Its rings follow bones 0 to 8, one each, so that it can hang in a curve; the hook is bone 9.
const LINKS := 9
static func line() -> Kit:
	var k := Kit.new()
	var rows := []
	for i in LINKS:
		k.bone = i
		var row := []
		for s in 6:
			var a := TAU * s / 6
			k.ink("d9ac68" if s % 2 else "c08f50", 2.2)
			row.append(k._p(Vector3(cos(a) * 2.5, 0, sin(a) * 2.5), Vector3(cos(a), 0, sin(a))))
		rows.append(row)
	# the rings all sit at the same spot until the bones move them apart, so say which way round each piece goes
	for i in LINKS - 1:
		for s in 6:
			var t := (s + 1) % 6
			for tri in [[rows[i][s], rows[i + 1][t], rows[i][t]], [rows[i][s], rows[i + 1][s], rows[i + 1][t]]]:
				k.ix.append_array(tri)
				k.ink_ix.append_array(tri)
	k.bone = 9
	k.ink(Kit.INK, 1.0)
	k.pipe([Vector3(0, -2, 0), Vector3(0, 8, 0)], 2.4, 6, false)
	k.ink(MUST, 3.0)
	k.pipe([Vector3(-8, 11, 0), Vector3(8, 11, 0)], 7.5, 10)
	k.ink("6a5a4c", 1.8)
	k.pipe([Vector3(-7, 18, 0), Vector3(-8.5, 26, 0), Vector3(-4, 32.5, 0), Vector3(4, 32.5, 0), Vector3(8, 27, 0), Vector3(7.4, 22, 0)], 2.3, 6)
	return k


# ---------------------------------------------------------------- what flies past. Bone 0 is the body unless it says otherwise.

static func _eyes(k: Kit, l: Array, white := EW):
	for e in l:                         # x, y, rx, ry, pupil x, y, r
		k.ink(white, 2.2)
		k.ball(e[0], e[1], e[2], e[3], k.seat(e[0], e[1]) + 1.0, 3.0, 0, 14)
		k.ink(Kit.INK, 0)
		k.disc(e[4], e[5], e[6], e[6], 0, 0.2)
		k.ink("ffffff", 0)
		k.disc(e[4] + e[6] * 0.3, e[5] - e[6] * 0.4, e[6] * 0.33, e[6] * 0.33, 0, 0.3)


## A grumpy cloud. 1: its lightning, or 1 and 2: two lots of falling snow
static func cloud(snow: bool) -> Kit:
	var k := Kit.new()
	var CC := "dfe6ee" if snow else "9593ab"
	var CL := "f7fafc" if snow else "b3b2c6"
	var CD := "bccad8" if snow else "7b7a94"
	k.ink(CC, 4.6)
	k.puff("M34 112C10 112 8 82 32 78C28 52 58 40 76 54C84 26 126 20 140 46C158 32 192 42 188 70C214 72 216 110 190 112Z", 34, 0, 9.0)
	k.ink(CD, 0)
	k.patch("M24 99Q110 117 200 99Q204 109 190 110.6H34Q22 109 24 99Z", 2.6, 6.0)
	k.ink(CL, 0)
	for l in ["M44 74C44 60 62 54 76 64", "M86 48C96 34 120 32 132 50", "M146 52C160 44 176 50 178 64"]:
		k.stroke(l, 6.5, 0.6, true, 4.0)
	k.ink(Color(CC).lerp(Color("e29aa6" if snow else "c98a9a"), 0.5), 0)
	k.disc(74, 93, 9, 5.5)
	k.disc(146, 93, 9, 5.5)
	_eyes(k, [[92, 78, 7.8, 8.8, 94.5, 81, 3.8], [128, 78, 7.8, 8.8, 125.5, 81, 3.8]])
	for x: float in [92.0, 128.0]:      # heavy lids
		k.ink(Color(CC).darkened(0.06), 2.0)
		k.cut = func(_x: float, y: float, _z: float) -> bool: return y > 77.4
		k.ball(x, 78, 8.6, 9.6, k.seat(x, 78) - 2.4, 4.2, 0, 14, false)
		k.cut = Callable()
	k.ink(Kit.INK, 0)
	k.brush(79, 60, 103, 69, 2, 5.4, 1.4)
	k.brush(117, 69, 141, 60, 2, 5.4, 1.4)
	k.ink(LIP, 2.4)
	k.puff("M98 104Q110 91 122 104Q110 99 98 104Z", 1.4, k.seat(110, 98) + 3.4, 3.0)
	k.shade = false
	if snow:
		var at := [[70, 124], [104, 136], [138, 122], [86, 146], [122, 148], [156, 140]]
		for i in 6:
			k.bone = 1 + i % 2
			_flake(k, at[i][0], at[i][1] - 6, 8.5, 0)
	else:
		k.bone = 1
		k.ink(MUST, 3.2)
		k.puff("M100 102L88 131L102 129L92 151L123 119L108 120L117 102Z", 4, 0, 5.0)
		for l in ["M82 124l-9 4", "M128 126l9 3", "M124 140l6 6", "M80 138l-6 5"]:
			k.twig(l, MUST, 3.6, 0, 0.8)
	return k


## An inked snowflake: six arms with little forks
static func _flake(k: Kit, x: float, y: float, r: float, z: float, c := "f7fbff"):
	for i in 3:
		var a := i * PI / 3
		var d := Vector2(sin(a), -cos(a))
		k.ink(c, 1.6)
		k.pipe([Vector3(x - d.x * r, y - d.y * r, z), Vector3(x + d.x * r, y + d.y * r, z)], r * 0.17, 5, true, false)


const WING := "M88 74C78 46 66 20 44 8C52 22 46 26 34 24C46 36 38 40 26 40C42 52 54 62 76 84Z"

## A big bird. 1: back wing, 2: front wing. They turn about the shoulder, in and out of the picture.
static func eagle() -> Kit:
	var k := Kit.new()
	k.bone = 1
	k.ink("5f3f2a", 3.6)
	k.puff(Kit.outline(WING, 6.0)[0].map(func(p): return p + Vector2(10, -2)), 3, -12, 9.0, false, false)
	k.bone = 0
	k.ink(CREAM, 3.6)
	k.puff("M66 74L22 62Q14 72 24 79Q12 86 22 98L68 92Z", 5, 0, 7.0)
	k.ink("d9c9a6", 0)
	k.stroke("M30 74L58 80", 3)
	k.stroke("M30 88L58 86", 3)
	k.twig("M86 100L75 117", MUST, 5, 6, 1.6)
	k.twig("M100 102L93 121", MUST, 5, 9, 1.6)
	k.ink("7a5236", 4.4)
	k.ball(100, 82, 44, 24, 0, 23)
	k.ink("946644", 0)
	k.stroke("M70 89Q100 102 134 89", 5, 0.4, true, 5.0)
	k.ink(CREAM, 2.6)
	k.puff("M130 48L124 28L138 39L141 22L151 42Z", 4, 2, 5.0)
	k.ink(CREAM, 4.2)
	k.ball(148, 62, 24, 24, 4, 22)
	k.ink(MUST, 3.2)
	k.puff("M162 55C182 50 199 60 198 73C195 80 187 80 185 74C180 72 172 75 164 73Z", 8, 14, 5.0)
	k.ink("e0706a", 1.4)
	k.puff("M172 73Q179 88 186 75Z", 2.5, 13, 3.0)
	k.ink(Kit.INK, 0)
	k.stroke("M168 65Q178 66 187 70", 1.5)
	_eyes(k, [[142, 54, 8.4, 10.4, 146, 57, 4.1], [158, 52, 7.8, 9.8, 155, 55.5, 4.0]])
	k.ink(Kit.INK, 0)
	k.brush(133, 41, 148, 38, 2.5, 3.4)
	k.brush(151, 37, 166, 40, 2.5, 3.4)
	k.ink("f0c2a4", 0)
	k.disc(139, 73, 6, 3.6)
	k.bone = 2
	k.ink("8a5d3c", 4.0)
	k.puff(Kit.outline(WING, 5.0)[0], 3.6, 20, 7.0)
	k.ink("a87650", 0)
	k.stroke("M76 70C68 52 58 34 46 22", 4.5, 0.2, true)
	k.stroke("M64 62C56 50 48 42 38 36", 4.5, 0.2, true)
	return k


static func buzzard() -> Kit:
	var k := Kit.new()
	var P := "e3a493"
	k.bone = 1
	k.ink("4a3c36", 3.6)
	k.puff(Kit.outline(WING, 6.0)[0].map(func(p): return p + Vector2(10, -2)), 3, -12, 9.0, false, false)
	k.bone = 0
	k.ink("4a3c36", 3.6)
	k.puff("M66 77L26 66Q18 74 26 80Q16 86 26 96L68 92Z", 5, 0, 7.0)
	k.twig("M88 100L81 119", "e4c98e", 5, 6, 1.6)
	k.twig("M100 102L97 121", "e4c98e", 5, 9, 1.6)
	k.ink("5c4b42", 4.4)
	k.ball(98, 84, 40, 22, 0, 21)
	k.ink("74625a", 0)
	k.stroke("M70 91Q98 102 128 91", 5, 0.4, true, 5.0)
	k.ink(P, 3.0)
	k.pipe([Vector3(142, 66, 5), Vector3(143, 52, 5), Vector3(154, 38, 5)], [8, 6.6, 6.6], 9, false)
	k.ink(CREAM, 3.0)
	for p in [[125, 64, 9.5, 4], [137, 60, 10, 9], [147, 65, 9, 4], [133, 70, 9.5, 8]]:
		k.ball(p[0], p[1], p[2], p[2] * 0.9, p[3], p[2])
	k.ink(P, 3.6)
	k.ball(160, 34, 16, 13, 5, 13)
	for l in ["M156 22q-3 -8 2 -11", "M161 22q1 -8 6 -9", "M152 24q-6 -5 -4 -11"]:
		k.twig(l, Kit.INK, 2, 5, 0.3)
	k.ink("e9d29c", 3.0)
	k.puff("M168 29C186 28 195 38 191 50C188 55 184 52 183 48C180 44 176 43 170 43Z", 6.5, 10, 4.4)
	k.ink(Kit.INK, 0)
	k.stroke("M171 40Q177 45 183 46", 1.6)
	_eyes(k, [[156, 29, 6.8, 7.8, 157.5, 31.5, 3.1], [168, 28, 5.8, 6.8, 167, 30.5, 2.9]])
	for e in [[156, 28.4, 7.6, 8.6], [168, 27.4, 6.6, 7.6]]:
		k.ink(P, 1.8)
		k.cut = func(_x: float, y: float, _z: float) -> bool: return y > e[1]
		k.ball(e[0], e[1] + 0.6, e[2], e[3], k.seat(e[0], e[1]) - 2.6, 4.2, 0, 14, false)
		k.cut = Callable()
	k.ink(Kit.INK, 0)
	k.stroke("M149 41Q157 47.5 166 43", 2.0, 0.4)
	k.ink("dd8474", 0)
	k.disc(148.6, 37, 4, 2.6)
	k.bone = 2
	k.ink("6b5a50", 4.0)
	k.puff(Kit.outline(WING, 5.0)[0], 3.6, 18, 7.0)
	k.ink("857165", 0)
	k.stroke("M76 70C68 52 58 34 46 22", 4.5, 0.2, true)
	k.stroke("M64 62C56 50 48 42 38 36", 4.5, 0.2, true)
	return k


## Five geese in scarves, in a 240 by 160 box. Goose i is bone i, and its wings bones 5 + i (near) and 10 + i (far).
const GEESE := [[152, 53], [106, 27], [106, 79], [60, 1], [60, 105]]
static func geese() -> Kit:
	var k := Kit.new()
	var wing := "M22 31C24 14 36 3 50 1C45 10 43 20 42 31Z"
	for i in 5:
		var o := Vector2(GEESE[i][0], GEESE[i][1])
		var z: float = [0, -16, 14, -30, 26][i]
		var put := func(d: String, step := 4.0) -> Array: return Kit.outline(d, step)[0].map(func(p): return p + o)
		k.tops.clear()
		k.bone = i
		k.ink(CREAM, 2.4)
		k.puff(put.call("M14 30L1 21Q10 19 20 25Z"), 2, z, 4.0)
		k.ink(CREAM, 3.4)
		k.ball(o.x + 32, o.y + 32, 22, 11, z, 10.5, 0, 14)
		k.ink("e2d2b0", 0)
		k.stroke(put.call("M15 37Q32 44 49 37"), 3.6, 0.2, true)
		for f in ["M29 42l-7 5", "M36 43l-6 6"]:
			k.ink(BILL, 1.2)
			var a: Array = put.call(f)
			k.pipe([Vector3(a[0].x, a[0].y, z + 2), Vector3(a[-1].x, a[-1].y, z + 2)], 1.7, 5, true, false)
		k.ink(CREAM, 2.8)
		k.pipe([Vector3(o.x + 47, o.y + 31, z), Vector3(o.x + 58, o.y + 25, z), Vector3(o.x + 65, o.y + 16, z)], [6.4, 4.6, 4.6], 8, false)
		k.ball(o.x + 66, o.y + 16, 7.8, 7.6, z, 7, 0, 12)
		k.ink(BILL, 2.2)
		k.pipe([Vector3(o.x + 72, o.y + 16, z), Vector3(o.x + 81, o.y + 17, z)], [4, 0.8], 7)
		k.ink(Kit.INK, 0)
		k.disc(o.x + 67.5, o.y + 14, 2.1, 2.1)
		k.ink("ffffff", 0)
		k.disc(o.x + 68.2, o.y + 13.2, 0.8, 0.8)
		k.ink([RED, TEAL, MUST, TEAL, RED][i], 1.6)
		k.pipe([Vector3(o.x + 55.5, o.y + 22, z), Vector3(o.x + 59.5, o.y + 27.4, z)], 6.0, 9)
		k.puff(put.call("M52 27L40 33L44 38L56 32Z"), 1.4, z + 6, 3.4)
		k.bone = 5 + i
		k.ink("efe3c8", 2.6)
		k.puff(put.call(wing), 1.6, z + 9, 5.0, false, false)
		k.bone = 10 + i
		k.ink("dccfae", 2.6)
		k.puff(put.call(wing), 1.6, z - 9, 6.0, false, false)
	return k


static func _spiral(cx: float, cy: float, r0: float, r1: float, turns: float, a0 := 0.0, steps := 24) -> Array:
	var out := []
	for i in steps + 1:
		var t := float(i) / steps
		var a := a0 + t * turns * TAU
		var r := lerpf(r0, r1, t)
		out.append(Vector2(cx + cos(a) * r, cy + sin(a) * r * 0.86))
	return out


## 1: the curl of wind, 2: the ring of snowflakes
static func flurry() -> Kit:
	var k := Kit.new()
	k.bone = 1
	for c in [["e9f2f6", _spiral(80, 80, 27, 58, 1.25), 4.0, -6], ["cfe0ea", _spiral(80, 80, 40, 66, 0.5, 2.4, 12), 3.0, -10]]:
		var pts := []
		var r := []
		for i in c[1].size():
			pts.append(Vector3(c[1][i].x, c[1][i].y, c[3]))
			r.append(c[2] * clampf(minf(i, c[1].size() - 1 - i) / 4.0, 0.3, 1.0))
		k.ink(c[0], 2.6)
		k.pipe(pts, r, 7, true, false)
	k.bone = 2
	for i in 7:
		var a := i / 7.0 * TAU
		_flake(k, 80 + cos(a) * 64, 80 + sin(a) * 64, 9 + (i % 3) * 2.5, 6 if i % 2 else -4)
	k.bone = 0
	k.ink("f4f8fa", 3.6)
	k.ball(80, 80, 27, 24.5, 0, 24)
	k.ink("efc6cc", 0)
	k.disc(63.5, 88, 6, 4)
	k.disc(96.5, 88, 6, 4)
	_eyes(k, [[71, 74, 6, 7, 73, 76, 3.0], [89, 74, 6, 7, 91, 76, 3.0]])
	k.ink(Kit.INK, 0)
	k.brush(63, 66, 76, 63, 1.5, 3.0)
	k.brush(84, 63, 97, 66, 1.5, 3.0)
	k.ink(LIP, 2.0)
	k.ball(80, 91, 5.2, 5.6, k.seat(80, 91), 1.6)
	return k


## 1: the bands of sand whirling round it, 2: dust at its foot
static func devil() -> Kit:
	var k := Kit.new()
	k.ink("e3bc82", 4.0)
	k.turn("M80 13C120 12 140 18 146 22C150 34 136 40 128 46C126 60 112 66 104 74C104 92 94 100 88 112C89 130 83 146 81 174L79 174C77 146 71 130 72 112C66 100 56 92 56 74C48 66 34 60 32 46C24 40 10 34 14 22C20 18 40 12 80 13Z", 0.8, 0, 20, 18, 80)
	k.ink("f1d6a4", 0)
	k.stroke("M19 25C50 32 110 32 141 25", 5.5, 0.4, true, 5.0)
	k.ink(Color("e3bc82").lerp(Color("e0886a"), 0.5), 0)
	k.disc(56, 53, 7, 4.5)
	k.disc(104, 53, 7, 4.5)
	for e in [[68, 39, 0.0], [92, 39, PI]]:
		k.ink(EW, 2.2)
		k.ball(e[0], e[1], 8.6, 9.6, k.seat(e[0], e[1]) + 1.2, 3, 0, 14)
		k.ink(Kit.INK, 0)
		k.stroke(_spiral(e[0], e[1], 0.8, 6.4, 1.6, e[2], 18), 1.9, 0.2, false, 2.0)
	k.ink(LIP, 2.0)
	k.puff("M65 53Q80 63 97 53Q93 66 81 66Q69 66 65 53Z", 1.6, k.seat(80, 57) + 1.2, 3.4)
	k.ink("e0706a", 0)
	k.disc(83, 62, 5.4, 2.6)
	k.bone = 1
	k.shade = false
	for b in [[84, 25, 4.0], [106, 17, 3.4], [136, 11, 2.8]]:
		var pts := []
		var r := []
		for i in 13:
			var a := -0.5 + TAU * 0.72 * i / 12.0
			pts.append(Vector3(80 + cos(a) * (b[1] + 3), b[0] + i * 0.35, sin(a) * (b[1] + 3) * 0.85))
			r.append(b[2] * sin(PI * clampf(i / 12.0, 0.06, 0.94)))
		k.ink("c99a5e", 1.8)
		k.pipe(pts, r, 6, true, false)
	k.bone = 2
	for p in [[50, 166, 12, -4], [110, 166, 11, -4], [66, 171, 9, 8], [94, 171, 9, 8], [80, 168, 13, 5]]:
		k.ink("ead0a0", 2.6)
		k.ball(p[0], p[1], p[2], p[2] * 0.66, p[3], p[2] * 0.8)
	return k


## 1: the ball of twigs, which rolls; the eyes and grin don't
static func weed() -> Kit:
	var k := Kit.new()
	k.bone = 1
	k.ink("d8b57c", 3.6)
	k.ball(80, 80, 45, 45, 0, 44, 0, 18)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 9:
		var tilt := Basis.from_euler(Vector3(rng.randf() * PI, rng.randf() * PI, rng.randf() * PI))
		var pts := []
		for j in 13:
			var a := TAU * j / 12.0
			pts.append(Vector3(80, 80, 0) + tilt * Vector3(cos(a) * 47, sin(a) * 47, 10.0 * (i % 3 - 1)))
		k.ink("9c7646" if i % 2 else "6e4f2e", 0.9)
		k.pipe(pts, 2.4, 5, false, false)
	for i in 7:
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-0.4, 0.4)).normalized()
		k.ink("6e4f2e", 0.9)
		k.pipe([Vector3(80, 80, 0) + d * 42, Vector3(80, 80, 0) + d.rotated(Vector3.BACK, 0.12) * 60], [1.8, 0.8], 5, true, false)
	k.bone = 0
	k.tops = [func(x: float, y: float) -> float: return sqrt(maxf(0.0, 51.0 * 51.0 - (x - 80) * (x - 80) - (y - 80) * (y - 80)))]
	_eyes(k, [[69, 73, 10, 11.6, 72, 76, 4.8], [92, 71, 10, 11.6, 95, 74, 4.8]])
	k.ink(LIP, 2.0)
	k.puff("M69 92Q82 102 97 92Q93 104 83 104Q73 104 69 92Z", 1.8, 50, 3.4)
	return k


## A wrapped present with a bow, standing on y + h
static func gift(k: Kit, x: float, y: float, wide: float, h: float, colour, ribbon, z := 0.0, deep := -1.0):
	if deep < 0.0:
		deep = wide * 0.42
	k.ink(colour, 3.0)
	k.box(x - wide / 2, y, wide, h, z - deep, z + deep)
	k.ink(ribbon, 0)
	var r := wide * 0.13
	k.stroke([Vector2(x, y + 0.6), Vector2(x, y + h - 0.6)], r, 0.1)
	k.stroke([Vector2(x - wide / 2 + 0.6, y + h * 0.45), Vector2(x + wide / 2 - 0.6, y + h * 0.45)], r, 0.12)
	for s: int in [-1, 1]:
		k.ink(ribbon, 2.0)
		k.puff("M%f %fC%f %f %f %f %f %fZ" % [x, y + 0.5, x + s * wide * 0.3, y - wide * 0.34, x + s * wide * 0.5, y - wide * 0.05, x + s * wide * 0.1, y + 2.5], wide * 0.07, z + deep * 0.5, maxf(1.6, wide * 0.09), false, false)


## 1 to 3: the balloons
static func balloons() -> Kit:
	var k := Kit.new()
	for i in 3:
		var b: Array = [[60, 48, RED, 0], [104, 34, MUST, 8], [146, 50, TEAL, -4]][i]
		var x: float = b[0]
		var y: float = b[1]
		k.bone = 1 + i
		k.twig("M%f %fQ%f %f %f %f" % [x, y + 30, lerpf(x, 100, 0.3), y + 64, lerpf(x, 100, 0.85), 128], Kit.INK, 1.6, b[3], 0.2)
		k.ink(b[2], 3.4)
		k.ball(x, y - 1, 22.5, 29, b[3], 22)
		k.puff("M%f %fL%f %fL%f %fH%fZ" % [x - 2, y + 27, x + 2, y + 27, x + 6, y + 36, x - 6], 3, b[3], 2.4)
		k.ink(Color(b[2]).lerp(Color.WHITE, 0.72), 0)
		k.stroke("M%f %fQ%f %f %f %f" % [x - 13, y - 10, x - 12, y - 20, x - 3, y - 23], 5, 0.4, true)
	k.bone = 0
	k.tops.clear()
	gift(k, 78, 168, 40, 32, TEAL, CREAM, 2)
	gift(k, 122, 166, 42, 34, MUST, RED, 4)
	gift(k, 100, 124, 62, 46, RED, MUST, 0, 22)
	_eyes(k, [[86, 146, 5.6, 6.8, 87.5, 147.5, 2.9], [114, 146, 5.6, 6.8, 115.5, 147.5, 2.9]])
	k.ink(Kit.INK, 0)
	k.stroke("M90 157.5Q100 165.5 110 157.5", 2.6, 0.5)
	return k


## 1: the front reindeer, 2: the back one, 3: Santa's arm
static func santa() -> Kit:
	var k := Kit.new()
	for i in 2:
		k.bone = 1 + i
		k.off = [Vector3(256, 50, 0), Vector3(190, 62, 0)][i]
		_deer_side(k, ["8a5c3c", "9a6c4a"][i], ["e6d3b2", "eadbc0"][i])
	k.off = Vector3.ZERO
	k.bone = 0
	k.tops.clear()
	for z: float in [-8.0, 8.0]:        # the reins
		k.ink(Kit.INK, 0.4)
		k.pipe([Vector3(108, 66, z * 0.4), Vector3(190, 56, z), Vector3(252, 46, z)], 1.1, 4, false, false)
	# the sack of presents
	k.ink("a07a52", 3.4)
	k.ball(46, 70, 18, 28, 0, 17)
	gift(k, 38, 26, 20, 16, TEAL, MUST, 2)
	gift(k, 56, 32, 16, 14, MUST, RED, 6)
	k.tops.clear()
	# Santa: hat flopping back, round cheeks, a big cloud of beard
	k.ink(RED, 3.4)
	k.ball(90, 70, 20, 26, 0, 18)
	k.ink(CREAM, 0)
	k.stroke("M92 48V84", 5.5, 0.3)
	k.ink("f1c49a", 3.0)
	k.ball(88, 34, 13.4, 13, 0, 13)
	k.ink(CREAM, 3.0)
	for b in [[74, 42, 6.4, 5], [102, 42, 6.4, 5], [79, 52, 8, 9], [97, 52, 8, 9], [88, 56, 9.5, 11]]:
		k.ball(b[0], b[1], b[2], b[2], b[3], b[2] * 0.8)
	k.ink(RED, 3.0)
	k.puff("M76 30C74 14 56 9 45 20C54 20 62 26 66 32L100 27C98 16 86 12 74 15Z", 10, 0, 5.0)
	k.ink(CREAM, 2.4)
	k.ball(45, 21, 6.4, 6.4, 2)
	k.ink(CREAM, 2.6)
	k.pipe([Vector3(74, 29, 5), Vector3(82, 27.6, 11), Vector3(94, 27.6, 11), Vector3(102, 29, 5)], 4.2, 7)
	k.ink("e8906e", 0)
	k.disc(79.5, 39, 4, 2.8, 0, 0.3)
	k.disc(97.5, 39, 4, 2.8, 0, 0.3)
	k.ink(Kit.INK, 0)
	k.stroke("M79 35.5Q83 31.5 86.4 35", 2.2, 0.4)
	k.stroke("M90 35Q94 31.5 98 35.5", 2.2, 0.4)
	k.ink(CREAM, 1.2)
	k.ball(83, 44.5, 6, 2.8, 15, 3, 12)
	k.ball(94, 44.5, 6, 2.8, 15, 3, -12)
	k.ink("e07a64", 1.6)
	k.ball(88.6, 40, 3.8, 3.8, 14, 3.4)
	k.ink(LIP, 1.6)
	k.puff("M83.5 47.5Q89 50 94.5 47.5Q93 54 89 54Q85 54 83.5 47.5Z", 1.4, 18, 2.2)
	k.ink(CREAM, 2.2)
	k.ball(105, 66, 6, 5, 9)
	# the sleigh
	k.tops.clear()
	k.ink("3f6b4f", 3.8)
	k.puff("M22 76C18 98 32 118 62 118H120C134 118 142 106 138 92L130 76Q118 85 100 83L78 82Q50 84 22 76Z", 17, 0, 7.0)
	k.ink(MUST, 0)
	k.stroke("M29 93Q80 102 135 92", 4, 0.5, false, 5.0)
	k.patch("M40 107l4.6 -4.6 4.6 4.6 -4.6 4.6z", 0.4)
	k.patch("M84 109l4.6 -4.6 4.6 4.6 -4.6 4.6z", 0.4)
	for z: float in [-13.0, 13.0]:
		k.ink(MUST, 2.2)
		k.pipe([Vector3(16, 134, z), Vector3(70, 134, z), Vector3(120, 134, z), Vector3(135, 130, z), Vector3(140, 121, z), Vector3(135, 112, z)], 2.7, 6)
		k.pipe([Vector3(46, 116, z * 0.8), Vector3(46, 134, z)], 2.3, 6, false)
		k.pipe([Vector3(100, 116, z * 0.8), Vector3(100, 134, z)], 2.3, 6, false)
	k.bone = 3
	k.ink(RED, 2.6)
	k.pipe([Vector3(101, 60, 10), Vector3(109, 48, 13), Vector3(113, 34, 13)], [6, 5.4, 4.6], 8)
	k.ink(CREAM, 2.2)
	k.ball(114, 27, 6, 7, 13)
	return k


static func _deer_side(k: Kit, c: String, l: String):
	k.tops.clear()
	for f in [["M13 5L30 16", 5], ["M9 7L26 23", -5], ["M-13 5L-32 11", 5], ["M-9 7L-30 19", -5]]:
		k.twig(f[0], c, 4.8, f[1], 1.8)
	k.ink(CREAM, 1.8)
	k.ball(-23, -5, 4, 5.5, 0, 3, -30)
	k.ink(c, 3.2)
	k.ball(0, 0, 22, 11, 0, 10)
	k.ink(l, 0)
	k.stroke("M-14 6.4Q0 11.6 14 6.4", 3.6, 0.3, true)
	k.ink(c, 2.6)
	k.pipe([Vector3(15, -3, 0), Vector3(21, -12, 0), Vector3(25, -21, 0)], [7, 5, 5], 8, false)
	for z: float in [-4.0, 4.0]:
		k.twig("M23 -26L19 -40L13 -45", "e2c99c", 2.8, z, 1.4)
		k.twig("M19 -39L26 -46", "e2c99c", 2.4, z, 1.4)
	k.ink(c, 2.0)
	k.ball(17, -27, 5.4, 2.7, 6, 2, -30)
	k.ink(c, 3.0)
	k.ball(29, -20, 11.5, 7.8, 0, 7.5, -12)
	k.ink(l, 0)
	k.disc(36, -16.4, 4.6, 3.6, 0, 0.2)
	k.ink(DK, 1.6)
	k.ball(41, -19, 3.6, 3.4, 0)
	k.ink(Kit.INK, 0)
	k.disc(30, -23.4, 2.5, 2.5, 0, 0.2)
	k.ink("ffffff", 0)
	k.disc(30.8, -24.3, 0.9, 0.9, 0, 0.3)
	k.ink(RED, 1.6)
	var hoop := []
	for i in 9:
		var a := TAU * i / 8
		hoop.append(Vector3(18 + cos(a) * 6.6, -7 + cos(a) * 4.6, sin(a) * 7))
	k.pipe(hoop, 2.2, 6, false)
	k.ink(MUST, 1.6)
	k.ball(21, 1, 3.6, 3.6, 6)


# ---------------------------------------------------------------- signs

## The big pulsing "!" at the edge where something is about to fly in
static func warning() -> Kit:
	var k := Kit.new()
	k.shade = false
	k.ink(MUST, 6.0)
	k.puff(Kit.ring(75, 75, 60, 60, 0, 30), 12, 0, 13.0)
	k.ink("f6d98a", 0)
	var hoop := Kit.ring(75, 75, 50, 50, 0, 30)
	hoop.append(hoop[0])
	k.stroke(hoop, 4.4, 0.4, false, 8.0)
	k.ink(RED, 3.4)
	k.puff("M63 29H87L81.5 88H68.5Z", 7, 11, 6.0)
	k.ball(75, 108, 11, 11, 11, 7)
	return k


## The big yellow arrow over an animal, pointing down; its tip is at (40, 98)
static func arrow() -> Kit:
	var k := Kit.new()
	k.shade = false
	k.ink(MUST, 5.0)
	k.prism("M25 6H55V50H74L40 98L6 50H25Z", -9, 9)
	k.ink("f6d98a", 0)
	k.stroke("M31.5 13V48", 4.4, 0.3)
	return k


## A present on its own, for Santa's to fall
static func present() -> Kit:
	var k := Kit.new()
	gift(k, 0, -13, 30, 26, RED, CREAM)
	return k
