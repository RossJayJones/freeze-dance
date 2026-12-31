extends "res://scripts/animal_facts.gd"
## The animals drawn afresh, each with one smooth skin (skin.gd) and a pose of its own instead of a teddy bear's: a sitting
## fox, a perched owl, a camel seen from the side of its hump. animals.gd has the others. REDRAWN in animal_facts.gd says
## which are used, and how each moves.

const Kit := preload("res://scripts/kit.gd")
const Pelt := preload("res://scripts/skin.gd")

const DARK := "33221c"
const LIP := "6b231b"
const TONGUE := "dd7a70"


static func make(id: String) -> Kit:
	var k := Kit.new()
	match id:
		"fox": _fox(k)
		"owl": _owl(k)
		"camel": _camel(k)
	return k


static func _v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)


## Eyes: open on EYES with their pupils on PUPILS, brows for worry on WORRY, and happy shut ones on JOY.
## e: {x, y, rx, ry, iris, slant, deep, sink, mid (what they're either side of), brow}
static func _eyes(k: Kit, e: Dictionary):
	var mid: float = e.get("mid", 0.0)
	var bare := k.tops.duplicate()
	k.shade = false
	for s: int in [-1, 1]:
		var x: float = mid + s * e.x
		k.tops = bare.duplicate()
		k.bone = EYES
		var z: float = k.seat(x, e.y) - e.get("sink", 0.6)
		k.ink(Kit.INK, 0)
		k.ball(x + 0.25, e.y + 0.3, e.rx + 0.8, e.ry + 0.8, z - 0.5, e.get("deep", 2.4) - 0.4, s * e.get("slant", 0.0), 12)
		k.ink("fff8ea", 0)
		k.ball(x, e.y, e.rx, e.ry, z, e.get("deep", 2.4), s * e.get("slant", 0.0), 12)
		k.bone = PUPILS
		k.ink(e.iris, 0)
		k.disc(x - s * e.rx * 0.10, e.y, e.rx * 0.70, e.ry * 0.73, 0, 0.1)
		k.ink("1d1310", 0)
		k.disc(x - s * e.rx * 0.10, e.y, e.rx * 0.50, e.ry * 0.54, 0, 0.2)
		k.ink("ffffff", 0)
		k.disc(x - s * e.rx * 0.10 + e.rx * 0.26, e.y - e.ry * 0.30, e.rx * 0.21, e.rx * 0.21, 0, 0.35)
		# the upper lid, a heavy line that gives the eye its look
		k.bone = EYES
		k.ink(Kit.INK, 0)
		k.brush(x - e.rx - 0.4, e.y - e.ry * 0.62, x + e.rx + 0.4, e.y - e.ry * 0.62, e.ry * 0.95, 2.2, 0.5)
		k.tops = bare.duplicate()
		k.bone = WORRY
		k.ink(e.brow, 0)
		k.brush(x + s * e.rx * 0.95, e.y - e.ry - 0.8, x - s * e.rx * 0.75, e.y - e.ry - 4.4, 1.0, 2.6, 0.4)
		k.bone = JOY
		k.ink(Kit.INK, 0)
		k.brush(x - e.rx * 0.95, e.y + 1.4, x + e.rx * 0.95, e.y + 1.4, e.ry * 1.05, 3.0, 0.4)
	k.tops = bare
	k.shade = true


## A mouth that opens: a jaw with the tongue in it, and the small round one of a worried animal
static func _mouth(k: Kit, x: float, y: float, z: float, w: float, h: float, jaw: String, small := true):
	k.shade = false
	var bare := k.tops.duplicate()
	var smile := func(g: float) -> String:
		return "M%f %f Q%f %f %f %f C%f %f %f %f %f %f C%f %f %f %f %f %f Z" % [x - w - g, y - g, x, y + h * 0.22 - g, x + w + g, y - g,
			x + w + g, y + h * 0.7 + g, x + w * 0.5, y + h + g, x, y + h + g, x - w * 0.5, y + h + g, x - w - g, y + h * 0.7 + g, x - w - g, y - g]
	k.bone = JOY
	k.ink(jaw, 2.0)
	k.puff(smile.call(1.1), 2.2, z - 1.4, 3.4)
	k.ink(LIP, 0)
	k.patch(smile.call(0.0), 0.2)
	k.ink(TONGUE, 0)
	k.disc(x, y + h * 0.74, w * 0.52, h * 0.2, 0, 0.4)
	k.tops = bare
	if small:
		k.bone = WORRY
		k.ink(LIP, 1.2)
		k.ball(x, y + 1.4, 2.0, 2.3, z - 0.2, 1.2)
		k.tops = bare
	k.shade = true


## A fox cub, sitting: a big brush of a tail, tall dark-tipped ears, a sharp white-cheeked face, a bib and black socks
static func _fox(k: Kit):
	var F := "d2662c"
	var W := "f6e6c8"
	var s := Pelt.new()
	s.soft = {TAIL: [-10, 38, 48], EAR_L: [-10, -26, 34], EAR_R: [10, -26, 34]}
	# the head
	s.blob(_v(0, -18.5, 3), _v(15.5, 12.5, 12), HEAD)
	s.blob(_v(0, -9.5, 6), _v(8, 6.5, 8.5), HEAD, 6.0)
	s.bar(_v(0, -13, 10), _v(0, -10.8, 20.5), 6.8, 3.2, HEAD, 7.0)
	for d: int in [-1, 1]:
		s.bar(_v(d * 8, -14, 4), _v(d * 20.5, -12.5, -1), 7.6, 1.8, HEAD, 6.0, 0.8)
		s.bar(_v(d * 8.6, -25, 1), _v(d * 17.0, -45.0, 0), 7.6, 1.5, EAR_R if d > 0 else EAR_L, 2.5, 0.5)
	# the body
	s.bar(_v(0, -5, 0), _v(0, 6, 0), 8.6, 10.0, NECK, 5.0)
	s.blob(_v(0, 13, 1), _v(12.5, 12, 10.5), BODY, 6.0)
	s.blob(_v(0, 31, -3), _v(14.5, 13.5, 12), BODY, 6.0)
	for d: int in [-1, 1]:
		var b := LEG_R if d > 0 else LEG_L
		s.blob(_v(d * 13, 34, 3), _v(7.2, 10.5, 10.5), b, 4.0)
		s.bar(_v(d * 14, 43, 7), _v(d * 15.5, 43.4, 16), 3.4, 3.2, b, 3.0)
	# the tail
	s.bar(_v(-6, 37, -8), _v(-18, 41, -10), 4.2, 6.0, BODY, 4.0)
	s.bar(_v(-18, 41, -10), _v(-31, 34, -11), 6.0, 9.2, TAIL, 4.0)
	s.bar(_v(-31, 34, -11), _v(-37, 18, -11), 9.2, 8.6, TAIL, 5.0)
	s.bar(_v(-37, 18, -11), _v(-31, -3, -10), 8.6, 1.6, TAIL, 5.0)
	s.paint(W, func(p):                       # cheeks and chin
		if p.y > -1.0 or p.z < -3.0 or absf(p.x) > 21.0:
			return 1.0
		return (-12.6 - 4.4 * smoothstep(2.5, 7.0, absf(p.x)) + 2.5 * smoothstep(10.0, 19.0, absf(p.x))) - p.y)
	s.paint(W, func(p):                       # the bib
		var w := Vector2(p.x / 8.2, (p.y - 11.0) / 17.0).length() - 1.0
		return w if p.z > 1.0 and p.y > -3.0 else 1.0)
	s.paint(W, func(p): return (p.y - 9.0 - 2.4 * sin(p.x * 0.9)) if p.x < -21.0 else 1.0)
	s.paint(DARK, func(p): return p.y + 36.5 + absf(absf(p.x) - 11.5) * 0.3)
	s.paint(DARK, func(p): return 41.0 - p.y if absf(p.x) > 10.0 and p.x > -21.0 and p.z > 5.0 else 1.0)
	s.plain = func(p): return p.z > 12.0 and p.y < -3.0       # the snout is always in front of the face
	s.into(k, F, 3.0, 1150)
	k.tops = [s.seat]
	for d: int in [-1, 1]:
		k.bone = EAR_R if d > 0 else EAR_L
		k.bend = [d * 10, -26, 34]
		k.ink("f0cfa6", 0)
		k.patch("M%f -25.5L%f -38.5L%f -26.5Z" % [d * 8.4, d * 14.4, d * 14.6], 0.1)
	k.bend = []
	k.bone = HEAD
	k.ink(DARK, 0)
	k.ball(0, -13.0, 3.6, 2.8, 21.2, 2.8)
	k.ink("a08a80", 0)
	k.disc(0.6, -14.2, 1.1, 0.6)
	_mouth(k, 0, -8.0, 17.5, 5.4, 7.6, W)
	k.tops = [s.seat]
	_eyes(k, {x = 7.0, y = -19.5, rx = 4.0, ry = 4.9, iris = "b8741f", slant = 10.0, brow = DARK})
	for d: int in [-1, 1]:
		_foreleg(k, d, _v(d * 7.5, 16, 8), _v(d * 7.2, 43, 12), 4.6, 3.2, F, DARK, 29.0)


## A front leg as a skin of its own, since it can go right up, and its paw, which stays as it is however far the leg reaches
static func _foreleg(k: Kit, d: int, a: Vector3, b: Vector3, ra: float, rb: float, fur, foot, sock := INF, wide := 4.3):
	var s := Pelt.new()
	s.bar(a, a.lerp(b, 0.5), ra, lerpf(ra, rb, 0.7), PAW if d > 0 else PAW_L, 3.0)
	s.bar(a.lerp(b, 0.5), b, lerpf(ra, rb, 0.7), rb, PAW if d > 0 else PAW_L, 3.0)
	if sock < INF:
		s.paint(foot, func(p): return sock - p.y)
	s.into(k, fur, 2.6, 110, 1.5)
	k.bone = HAND if d > 0 else HAND_L
	k.ink(foot, 2.4)
	k.ball(b.x, b.y + 0.6, wide, 3.5, b.z + 1.2, wide * 1.15, 0.0, 10)


## An owlet, perched: mostly head, with two great dished eyes, little tufts, soft speckles and folded wings
static func _owl(k: Kit):
	var B := "8d6b48"
	var D := "664a31"
	var W := "f0dfba"
	var s := Pelt.new()
	s.soft = {EAR_L: [-13, -29, 26], EAR_R: [13, -29, 26]}
	s.blob(_v(0, -13, 1), _v(23.5, 18, 16.5), HEAD)
	for d: int in [-1, 1]:
		s.blob(_v(d * 9.6, -12, 9.5), _v(10.8, 11.5, 7.6), HEAD, 4.0)
		s.bar(_v(d * 13, -26, 1), _v(d * 22.0, -41, 0), 6.4, 1.7, EAR_R if d > 0 else EAR_L, 4.0, 0.55)
	s.blob(_v(0, 5, 0), _v(18.5, 9, 14.5), NECK, 5.0)
	s.blob(_v(0, 21, 0), _v(20.5, 21.5, 16.5), BODY, 7.0)
	s.bar(_v(0, 34, -9), _v(0, 45, -17), 8.0, 3.5, BODY, 5.0, 0.6)
	s.paint(W, func(p):                       # the front of it
		return Vector2(p.x / 14.0, (p.y - 22.0) / 18.5).length() - 1.0 if p.z > 0.0 and p.y > 1.0 else 1.0)
	s.paint(W, func(p):                       # the two dishes round the eyes
		if p.z < 3.0:
			return 1.0
		return minf(Vector2((p.x - 9.6) / 11.4, (p.y + 11.0) / 11.8).length(), Vector2((p.x + 9.6) / 11.4, (p.y + 11.0) / 11.8).length()) - 1.0)
	s.into(k, B, 3.2, 860)
	k.tops = [s.seat]
	k.bone = HEAD
	k.ink(D, 0)
	for d: int in [-1, 1]:                    # a dark brow from the beak right out to the tuft
		k.patch(Kit.outline("M1.2 -16C3 -23.5 9 -28.5 20 -33C16.5 -27.5 11 -25 6.4 -22.4C4 -21 2.4 -19 1.2 -16Z", 2.0, d < 0)[0], 0.3)
	for x: float in [-3.4, 0, 3.4]:
		k.disc(x, -28.5 - absf(x) * 0.4, 1.2, 1.9)
	k.bone = BODY
	k.ink("b08b5c", 0)
	for r in [[14.0, [-6.5, 0, 6.5]], [21.0, [-9.6, -3.3, 3.3, 9.6]], [28.0, [-6.5, 0, 6.5]], [34.0, [-3.2, 3.2]]]:
		for x: float in r[1]:
			k._paint(PackedVector2Array([Vector2(x - 1.8, r[0] - 1.4), Vector2(x + 1.8, r[0] - 1.4), Vector2(x + 1.2, r[0] + 1.6), Vector2(x, r[0] + 3.0), Vector2(x - 1.2, r[0] + 1.6)]), [[0, 1, 2], [0, 2, 4], [2, 3, 4]], 0.2)
	# the beak, hooked, with room under it for the smile
	k.bone = HEAD
	k.ink("e08a2e", 1.8)
	k.puff("M-3.6 -10.5Q0 -13.5 3.6 -10.5Q3.4 -5 0 -1.6Q-3.4 -5 -3.6 -10.5Z", 3.6, k.seat(0, -7) + 0.2, 1.7)
	k.tops = [s.seat]
	_mouth(k, 0, -4.4, k.seat(0, -1) + 1.4, 3.4, 7.0, "e08a2e", false)
	k.tops = [s.seat]
	_eyes(k, {x = 9.6, y = -12.0, rx = 6.8, ry = 7.2, iris = "e6a32c", deep = 3.0, brow = D})
	for d: int in [-1, 1]:
		k.bone = LEG_R if d > 0 else LEG_L
		k.ink("e08a2e", 1.8)
		for t: float in [-3.4, 0.0, 3.4]:
			k.ball(d * 8.0 + t, 44.4, 2.0, 2.4, 10.0 - absf(t) * 0.4, 5.4, 0, 6)
		# a wing: three long feathers in one skin
		var w := Pelt.new()
		var b := PAW if d > 0 else PAW_L
		w.bar(_v(d * 19, 3, 1), _v(d * 23.5, 18, 2), 6.6, 6.8, b, 4.0, 0.5)
		w.bar(_v(d * 23.0, 14, 2), _v(d * 24.0, 36, 1), 5.6, 1.6, b, 2.0, 0.5)
		w.bar(_v(d * 21.0, 14, 2), _v(d * 18.6, 33, 3), 5.0, 1.6, b, 1.5, 0.5)
		w.bar(_v(d * 25.0, 12, 1), _v(d * 28.4, 29, 0), 4.6, 1.4, b, 1.5, 0.5)
		w.paint(D, func(p): return 17.0 + 1.6 * sin(p.x * 1.3) - p.y)
		w.into(k, B, 2.8, 180, 1.5)
	k.bone = 0


## A camel calf, seen three-quarters on: a tall shaggy hump, a neck that dips and rises, a long soft nose and sleepy lids
static func _camel(k: Kit):
	var C := "d6a263"
	var L := "f0d9ae"
	var D := "8a5a34"
	var s := Pelt.new()
	s.soft = {TAIL: [-29, 9, 24]}
	# the body, from its rump at the far left to its chest near us
	s.bar(_v(-19, 13, -9), _v(7, 13, 3), 11.0, 11.5, BODY, 6.0)
	s.blob(_v(-9, 0, -4), _v(10.5, 16, 8.5), BODY, 7.0)
	s.blob(_v(-11, -14, -4), _v(6.0, 7.5, 5.5), BODY, 5.0)
	s.bar(_v(10, 10, 5), _v(19, 5, 9), 8.2, 6.6, BODY, 6.0)
	s.bar(_v(19, 5, 9), _v(20, -9, 9), 6.4, 5.4, NECK, 5.0)
	s.bar(_v(20, -9, 9), _v(17, -21, 9), 5.4, 5.6, HEAD, 4.0)
	# the head, looking straight at us: it's turned a little when it's posed
	s.blob(_v(16, -28, 9), _v(11.0, 8.8, 9.6), HEAD, 4.0)
	s.bar(_v(16, -25, 14), _v(16, -19, 23), 6.6, 6.0, HEAD, 4.0)
	s.blob(_v(16, -17.0, 24.5), _v(7.4, 5.4, 5.4), HEAD, 3.0)
	for d: int in [-1, 1]:
		s.bar(_v(16 + d * 9, -32, 7), _v(16 + d * 16.5, -37.0, 5), 3.2, 1.5, EAR_R if d > 0 else EAR_L, 2.0, 0.7)
	s.blob(_v(16, -36.5, 9), _v(5.6, 4.4, 5.0), HEAD, 3.0)
	# back legs and one front leg: long, with knobbly knees
	for l in [[_v(-24, 15, -4), _v(-26, 29, -4), _v(-24, 42, -3), LEG_L], [_v(-15, 15, -14), _v(-16, 29, -14), _v(-14, 42, -13), LEG_R]]:
		s.bar(l[0], l[1], 7.0, 3.3, l[3], 5.0)
		s.bar(l[1], l[2], 3.7, 2.7, l[3], 2.0)
	s.bar(_v(-28, 8, -10), _v(-34, 16, -10), 2.4, 1.5, TAIL, 3.0)
	s.bar(_v(-34, 16, -10), _v(-34, 25, -9), 1.5, 3.2, TAIL, 2.0)
	s.paint(D, func(p): return (p.y + 8.5 + 1.8 * sin(p.x * 1.1 + p.z * 0.5)) if p.x < 4.0 else 1.0)
	s.paint(D, func(p): return p.y + 36.0 + 1.2 * sin(p.x * 1.6) if absf(p.x - 16.0) < 7.5 else 1.0)
	s.paint(D, func(p): return 20.0 - p.y if p.x < -30.0 else 1.0)
	s.paint(L, func(p): return Vector2((p.x - 16.0) / 9.0, (p.y + 15.5) / 7.4).length() - 1.0 if p.z > 15.0 else 1.0)
	s.into(k, C, 3.0, 1180)
	k.tops = [s.seat]
	k.bone = HEAD
	k.ink(DARK, 0)
	for d: int in [-1, 1]:
		k.brush(16 + d * 2.0, -17.8, 16 + d * 4.6, -19.4, 1.0, 1.7, 0.2)
	k.stroke([Vector2(16, -16.6), Vector2(16, -14.4)], 0.9, 0.2)
	_mouth(k, 16, -13.6, 24.0, 5.8, 7.6, L)
	k.tops = [s.seat]
	_eyes(k, {x = 6.4, y = -28.0, rx = 4.1, ry = 4.8, iris = "6b4326", mid = 16.0, brow = D, sink = 0.2})
	for l in [[_v(-24, 42.6, -1.5), LEG_L], [_v(-14, 42.6, -11.5), LEG_R]]:
		k.bone = l[1]
		k.ink(D, 2.2)
		k.ball(l[0].x, l[0].y + 0.8, 4.8, 2.9, l[0].z, 5.2, 0, 12)
	for d: int in [1, -1]:
		var a := _v(14, 15, 4) if d > 0 else _v(2, 16, 8)
		_foreleg(k, d, a, a + _v(1.0, 26.5, 1), 4.8, 2.6, C, D, INF, 4.7)
	k.bone = 0
