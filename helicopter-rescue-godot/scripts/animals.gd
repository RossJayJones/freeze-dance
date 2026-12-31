extends "res://scripts/animal_facts.gd"
## Every animal, in a -50..50 box (y down, feet at about 46). Each is one smooth skin (skin.gd) with a pose of its own, drawn
## as it would really sit, stand or perch. animal_facts.gd says how each moves. Relatives share a builder: a fox cub, an
## arctic fox and a fennec are the same shape in other coats and ears.

const Kit := preload("res://scripts/kit.gd")
const Pelt := preload("res://scripts/skin.gd")

const DARK := "33221c"
const LIP := "6b231b"
const TONGUE := "dd7a70"


static func make(id: String) -> Kit:
	var k := Kit.new()
	match id:
		"fox": _fox(k)
		"arcticFox": _fox(k, {fur = "b9c6d6", pale = "fdfbf4", dark = "6d7f98", inner = "e9c9c4", iris = "3f7fae", ears = "round", tip = "fdfbf4"})
		"fennec": _fox(k, {fur = "d9944f", pale = "fff0d2", dark = "5a3a2a", inner = "f3b9a0", iris = "7a4a22", ears = "great", tip = "5a3a2a", sock = "fff0d2"})
		"owl": _owl(k)
		"snowyOwl": _owl(k, {back = "a3afc0", wing = "66748a", pale = "fdfcf6", mark = "66748a", brow = "66748a", bill = "3f4350", foot = "8a7a62", iris = "f0bf2c", tufts = false})
		"camel": _camel(k)
		"deer": _deer(k, {fur = "b8743f", pale = "f4deb4", spots = true})
		"reindeer": _deer(k, {fur = "7d5d49", pale = "efe3cd", antlers = true})
		"reindeerBell": _deer(k, {fur = "7d5d49", pale = "efe3cd", antlers = true, bell = true})
		"bear": _bear(k, {fur = "7f4f2e", pale = "d3a474", iris = "5a3218"})
		"polarBear": _bear(k, {fur = "f0dfb6", pale = "fff8e6", iris = "3a2a22", polar = true})
		"polarBearGift": _bear(k, {fur = "f0dfb6", pale = "fff8e6", iris = "3a2a22", polar = true, gift = true})
		"bunny": _rabbit(k, {fur = "a9825f", pale = "f6ead2", inner = "e0a08f"})
		"jackrabbit": _rabbit(k, {fur = "94745a", pale = "f2e3c6", inner = "e3a990", jack = true})
		"bunnyHat": _rabbit(k, {fur = "c9b29a", pale = "fbf4e4", inner = "dd9d93", hat = true})
		"meerkat": _meerkat(k)
		"penguin": _penguin(k)
		"penguinScarf": _penguin(k, true)
		"duckling": _duckling(k)
		"seal": _seal(k)
		"hedgehog": _hedgehog(k)
		"tortoise": _tortoise(k)
		"lizard": _lizard(k)
		"robin": _robin(k)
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
		k.ink(e.get("glad", Kit.INK), 0)
		k.brush(x - e.rx * 0.95, e.y + 1.4, x + e.rx * 0.95, e.y + 1.4, e.ry * 1.05, 3.0, 0.4)
	k.tops = bare
	k.shade = true


## A mouth that opens: a jaw with the tongue in it, and the small round one of a worried animal
static func _mouth(k: Kit, x: float, y: float, z: float, w: float, h: float, jaw: String, small := true, teeth := false):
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
	if teeth:
		k.ink("fffaf0", 0)
		k.patch([Vector2(x - 1.7, y + 0.4), Vector2(x + 1.7, y + 0.4), Vector2(x + 1.5, y + 2.8), Vector2(x - 1.5, y + 2.8)], 0.5)
	k.tops = bare
	if small:
		k.bone = WORRY
		k.ink(LIP, 1.2)
		k.ball(x, y + 1.4, 2.0, 2.3, z - 0.2, 1.2)
		k.tops = bare
	k.shade = true


## A fox cub, sitting: a big brush of a tail, tall dark-tipped ears, a sharp white-cheeked face, a bib and black socks
static func _fox(k: Kit, o := {}):
	var F: String = o.get("fur", "d2662c")
	var W: String = o.get("pale", "f6e6c8")
	var D: String = o.get("dark", DARK)
	var ears: String = o.get("ears", "sharp")
	var s := Pelt.new()
	s.soft = {TAIL: [-10, 38, 48], EAR_L: [-10, -26, 34], EAR_R: [10, -26, 34]}
	# the head
	s.blob(_v(0, -18.5, 3), _v(15.5, 12.5, 12), HEAD)
	s.blob(_v(0, -9.5, 6), _v(8, 6.5, 8.5), HEAD, 6.0)
	s.bar(_v(0, -13, 10), _v(0, -10.8, 20.5), 6.8, 3.2, HEAD, 7.0)
	for d: int in [-1, 1]:
		s.bar(_v(d * 8, -14, 4), _v(d * 20.5, -12.5, -1), 7.6, 1.8, HEAD, 6.0, 0.8)
		var ear := EAR_R if d > 0 else EAR_L
		if ears == "great":
			s.bar(_v(d * 8.6, -23, 1), _v(d * 20.0, -37, 0), 6.6, 9.6, ear, 2.5, 0.42)
			s.bar(_v(d * 20.0, -37, 0), _v(d * 30.0, -53, 0), 9.6, 1.6, ear, 4.0, 0.42)
		elif ears == "round":
			s.bar(_v(d * 9.6, -24, 1), _v(d * 14.0, -33.5, 0), 7.2, 4.6, ear, 2.5, 0.5)
		else:
			s.bar(_v(d * 8.6, -25, 1), _v(d * 17.0, -45.0, 0), 7.6, 1.5, ear, 2.5, 0.5)
	if ears == "round":                       # a thick winter ruff
		s.blob(_v(0, -4, 1), _v(14.5, 9, 11), NECK, 5.0)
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
	s.paint(o.get("tip", W), func(p): return (p.y - 9.0 - 2.4 * sin(p.x * 0.9)) if p.x < -21.0 and p.y > -20.0 else 1.0)
	if ears != "great":
		var high := 36.5 if ears == "sharp" else 32.5
		s.paint(D, func(p): return p.y + high + absf(absf(p.x) - 11.5) * 0.3)
	s.paint(o.get("sock", D), func(p): return 41.0 - p.y if absf(p.x) > 10.0 and p.x > -21.0 and p.z > 5.0 else 1.0)
	s.plain = func(p): return p.z > 12.0 and p.y < -3.0       # the snout is always in front of the face
	s.into(k, F, 3.0, 1150)
	k.tops = [s.seat]
	for d: int in [-1, 1]:
		k.bone = EAR_R if d > 0 else EAR_L
		k.bend = [d * 10, -26, 34]
		k.ink(o.get("inner", "f0cfa6"), 0)
		if ears == "great":
			k.patch(Kit.outline("M9.5 -26C10 -35 15 -42 27.5 -49.5C26.5 -39 22.5 -30.5 15.5 -26.5Z", 2.2, d < 0)[0], 0.6, 2.4)
		elif ears == "round":
			k.patch(Kit.outline("M9 -26Q9.5 -34 13.6 -34Q17 -31 14.6 -26Z", 3.0, d < 0)[0], 0.1)
		else:
			k.patch("M%f -25.5L%f -38.5L%f -26.5Z" % [d * 8.4, d * 14.4, d * 14.6], 0.1)
	k.bend = []
	k.bone = HEAD
	k.ink(DARK, 0)
	k.ball(0, -13.0, 3.6, 2.8, 21.2, 2.8)
	k.ink("a08a80", 0)
	k.disc(0.6, -14.2, 1.1, 0.6)
	_mouth(k, 0, -8.0, 17.5, 5.4, 7.6, W)
	k.tops = [s.seat]
	_eyes(k, {x = 7.0, y = -19.5, rx = 4.0, ry = 4.9, iris = o.get("iris", "b8741f"), slant = 10.0, brow = D})
	for d: int in [-1, 1]:
		_foreleg(k, d, _v(d * 7.5, 16, 8), _v(d * 7.2, 43, 12), 4.6, 3.2, F, o.get("sock", D), 29.0)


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
static func _owl(k: Kit, o := {}):
	var B: String = o.get("back", "8d6b48")
	var D: String = o.get("wing", "664a31")
	var W: String = o.get("pale", "f0dfba")
	var snowy: bool = not o.get("tufts", true)
	var s := Pelt.new()
	s.soft = {EAR_L: [-13, -29, 26], EAR_R: [13, -29, 26]}
	s.blob(_v(0, -13, 1), _v(23.5, 18, 16.5), HEAD)
	for d: int in [-1, 1]:
		s.blob(_v(d * 9.6, -12, 9.5), _v(10.8, 11.5, 7.6), HEAD, 4.0)
		if not snowy:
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
	if snowy:                                 # white all over its head, but for a grey nape
		s.paint(W, func(p): return maxf(p.y - 2.5 - 1.2 * sin(p.x * 1.2), -3.0 - p.z))
	s.into(k, B, 3.2, 860)
	k.tops = [s.seat]
	k.bone = HEAD
	k.ink(D, 0)
	var brow := "M1.2 -16C2 -21 5 -24.5 11.5 -25.4C8.5 -23 6 -22 4.4 -20.6C3 -19.4 2 -18 1.2 -16Z" if snowy else "M1.2 -16C3 -23.5 9 -28.5 20 -33C16.5 -27.5 11 -25 6.4 -22.4C4 -21 2.4 -19 1.2 -16Z"
	for d: int in [-1, 1]:                    # a dark brow from the beak, right out to the tuft if it has one
		k.patch(Kit.outline(brow, 2.0, d < 0)[0], 0.3)
	for x: float in [-3.4, 0, 3.4]:
		k.disc(x, -28.5 - absf(x) * 0.4, 1.2, 1.9)
	if snowy:
		for q in [[8.5, -28.6], [13.6, -25.0], [17.6, -20.2], [20.0, -14.5]]:
			for d: int in [-1, 1]:
				k.disc(d * q[0], q[1], 1.2, 1.9, d * q[0] * 2.4)
	k.bone = BODY
	k.ink(o.get("mark", "b08b5c"), 0)
	for r in [[14.0, [-6.5, 0, 6.5]], [21.0, [-9.6, -3.3, 3.3, 9.6]], [28.0, [-6.5, 0, 6.5]], [34.0, [-3.2, 3.2]]]:
		for x: float in r[1]:
			k._paint(PackedVector2Array([Vector2(x - 1.8, r[0] - 1.4), Vector2(x + 1.8, r[0] - 1.4), Vector2(x + 1.2, r[0] + 1.6), Vector2(x, r[0] + 3.0), Vector2(x - 1.2, r[0] + 1.6)]), [[0, 1, 2], [0, 2, 4], [2, 3, 4]], 0.2)
	# the beak, hooked, with room under it for the smile
	k.bone = HEAD
	k.ink(o.get("bill", "e08a2e"), 1.8)
	k.puff("M-3.6 -10.5Q0 -13.5 3.6 -10.5Q3.4 -5 0 -1.6Q-3.4 -5 -3.6 -10.5Z", 3.6, k.seat(0, -7) + 0.2, 1.7)
	k.tops = [s.seat]
	_mouth(k, 0, -4.4, k.seat(0, -1) + 1.4, 3.4, 7.0, o.get("bill", "e08a2e"), false)
	k.tops = [s.seat]
	_eyes(k, {x = 9.6, y = -12.0, rx = 6.8, ry = 7.2, iris = o.get("iris", "e6a32c"), deep = 3.0, brow = D})
	for d: int in [-1, 1]:
		k.bone = LEG_R if d > 0 else LEG_L
		k.ink(o.get("foot", "e08a2e"), 1.8)
		for t: float in [-3.4, 0.0, 3.4]:
			k.ball(d * 8.0 + t, 44.4, 2.0, 2.4, 10.0 - absf(t) * 0.4, 5.4, 0, 6)
		_wing(k, d, _v(d * 19, 3, 1), B, D)
	k.bone = 0


## A wing: three long feathers in one skin, darker towards their ends
static func _wing(k: Kit, d: int, at: Vector3, colour: String, dark: String, big := 1.0):
	var w := Pelt.new()
	var b := PAW if d > 0 else PAW_L
	var f := func(ax: float, ay: float, az: float, bx: float, by: float, bz: float, ra: float, rb: float, melt: float):
		w.bar(at + _v(d * ax, ay, az) * big, at + _v(d * bx, by, bz) * big, ra * big, maxf(rb * big, 1.4), b, melt, 0.5)
	f.call(0, 0, 0, 4.5, 15, 1, 6.6, 6.8, 4.0)
	f.call(4.0, 11, 1, 5.0, 33, 0, 5.6, 1.6, 2.0)
	f.call(2.0, 11, 1, -0.4, 30, 2, 5.0, 1.6, 1.5)
	f.call(6.0, 9, 0, 9.4, 26, -1, 4.6, 1.4, 1.5)
	w.paint(dark, func(p): return at.y + 14.0 * big + 1.6 * sin(p.x * 1.3) - p.y)
	w.into(k, colour, 2.8, 180, 1.5)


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


## A calf seen three-quarters on: a spotted fawn, all legs and ears, or a sturdier reindeer with a pale ruff and antlers
static func _deer(k: Kit, o: Dictionary):
	var C: String = o.fur
	var L: String = o.pale
	var rein: bool = o.get("antlers", false)
	var fat := 1.5 if rein else 0.0
	var s := Pelt.new()
	s.soft = {TAIL: [-26, 7, 12], EAR_L: [8, -27, 26], EAR_R: [24, -27, 26]}
	s.bar(_v(-16, 13, -8), _v(7, 13.5, 3), 9.2 + fat, 9.4 + fat, BODY, 6.0)
	s.blob(_v(-18, 11, -8), _v(9.6 + fat, 10.4, 9), BODY, 5.0)
	s.bar(_v(9, 10, 5), _v(15.5, 2, 8), 7.8 + fat, 5.8 + fat, BODY, 6.0)
	s.bar(_v(15.5, 2, 8), _v(16.5, -8, 9), 5.4 + fat * 1.4, 4.8 + fat, NECK, 5.0)
	s.bar(_v(16.5, -8, 9), _v(16, -16, 8), 4.8 + fat, 6.0, HEAD, 4.0)
	# the head
	s.blob(_v(16, -22.5, 8), _v(11.8, 10.2, 10.4), HEAD, 4.0)
	s.bar(_v(16, -19, 13), _v(16, -13.6, 21.5), 7.2, 5.6 if rein else 4.6, HEAD, 6.0)
	for d: int in [-1, 1]:
		var ear := EAR_R if d > 0 else EAR_L
		if rein:
			s.bar(_v(16 + d * 9, -26, 6), _v(16 + d * 17, -29, 4), 3.4, 3.8, ear, 2.0, 0.55)
			s.bar(_v(16 + d * 17, -29, 4), _v(16 + d * 22.5, -30.5, 3), 3.8, 1.5, ear, 2.0, 0.55)
		else:
			s.bar(_v(16 + d * 8, -28, 6), _v(16 + d * 17, -33.5, 4), 3.6, 5.6, ear, 2.0, 0.5)
			s.bar(_v(16 + d * 17, -33.5, 4), _v(16 + d * 26.5, -38, 3), 5.6, 1.6, ear, 2.5, 0.5)
	for l in [[_v(-22, 14, -5), _v(-25, 28, -6), _v(-22.5, 42, -5), LEG_L], [_v(-13, 15, -13), _v(-15, 28, -14), _v(-13, 42, -13), LEG_R]]:
		s.bar(l[0], l[1], 6.6, 2.7 + fat * 0.4, l[3], 5.0)
		s.bar(l[1], l[2], 2.8 + fat * 0.4, 2.1 + fat * 0.4, l[3], 2.0)
	s.bar(_v(-25, 6, -10), _v(-31, 0 if not rein else 9, -10), 3.8, 2.0, TAIL, 3.0)
	if rein:
		s.paint(L, func(p): return maxf(Vector2((p.x - 16.0) / 12.5, (p.y - 3.0) / 13.0).length() - 1.0 + 0.06 * sin(p.y * 1.5 + p.x), -p.z))
	else:
		s.paint(L, func(p): return maxf(Vector2((p.x - 16.5) / 4.6, (p.y - 1.5) / 11.0).length() - 1.0, 4.0 - p.z))
	s.paint(L, func(p): return Vector2((p.x + 4.0) / 15.0, (p.y - 25.0) / 6.0).length() - 1.0 if p.y < 25.5 else 1.0)
	s.paint(L, func(p): return p.x + 27.0 if p.y < 12.0 and p.x < -20.0 else 1.0)
	s.paint(L, func(p): return Vector2((p.x - 16.0) / 7.6, (p.y + 11.5) / 5.4).length() - 1.0 if p.z > 13.0 else 1.0)
	s.into(k, C, 3.0, 1080)
	k.tops = [s.seat]
	for d: int in [-1, 1]:
		k.bone = EAR_R if d > 0 else EAR_L
		k.bend = [16 + d * 8, -27, 26]
		k.ink(L if rein else "eebf9c", 0)
		if rein:
			k.disc(16 + d * 16.0, -28.4, 4.6, 1.7, d * 14, 0.1)
		else:
			k.disc(16 + d * 17.0, -33.2, 6.6, 2.9, d * 24, 0.5)
	k.bend = []
	k.bone = BODY
	if o.get("spots", false):
		k.ink(L, 0)
		for q in [[-21, 6.5, 1.7], [-14.5, 5.6, 1.9], [-7.5, 6.6, 1.7], [-1, 7.6, 1.5], [-18, 11.6, 1.6], [-11, 11.4, 1.8], [-4.4, 12.0, 1.6], [-21.5, 17, 1.4], [-14.5, 17, 1.6], [2.4, 13.2, 1.4]]:
			k.disc(q[0], q[1], q[2], q[2])
	k.bone = HEAD
	if rein:
		for d: int in [-1, 1]:
			k.twig("M%f -30C%f -36 %f -40 %f -49" % [16 + d * 5, 16 + d * 8, 16 + d * 15, 16 + d * 14], "d9bd8d", 3.4, 6, 1.9, 8.0)
			k.twig("M%f -39L%f -43" % [16 + d * 11.6, 16 + d * 20], "d9bd8d", 2.8, 6, 1.9, 8.0)
			k.twig("M%f -34L%f -41" % [16 + d * 7.6, 16 + d * 5.0], "d9bd8d", 2.6, 6, 1.9, 8.0)
	k.ink(DARK, 0)
	k.ball(16, -16.2, 3.8 if rein else 3.4, 2.5, k.seat(16, -16) - 0.6, 2.4)
	k.ink("a08a80", 0)
	k.disc(16.6, -17.3, 1.2, 0.6)
	_mouth(k, 16, -11.6, k.seat(16, -11) - 1.0, 5.0, 7.0, L)
	k.tops = [s.seat]
	_eyes(k, {x = 6.6, y = -23.5, rx = 4.2, ry = 5.0, iris = "5b3620", mid = 16.0, brow = "4a2d1f", sink = 0.4})
	for l in [[_v(-22.5, 42.8, -3.6), LEG_L], [_v(-13, 42.8, -11.6), LEG_R]]:
		k.bone = l[1]
		k.ink(DARK, 2.0)
		k.ball(l[0].x, l[0].y + 0.8, 3.5 + fat * 0.6, 2.7, l[0].z, 4.0, 0, 10)
	if o.get("bell", false):
		k.bone = NECK
		k.ink("cf3f2c", 2.4)
		var hoop := []
		for i in 11:
			var a := TAU * i / 10
			hoop.append(_v(16.2 + cos(a) * 7.8, 0.5 + sin(a) * 2.6, 8.4 + sin(a) * 7.8))
		k.pipe(hoop, 2.3, 5, false)
		k.ink("eab22f", 2.4)
		k.ball(16.2, 8.4, 5.2, 5.2, 17.5, 5.0)
		k.ink(DARK, 0)
		k.tops = [func(_x, _y): return 22.8]
		k.brush(12.6, 9.6, 19.8, 9.6, -1.0, 1.5, 0)
		k.ink("fbe9a6", 0)
		k.disc(14.4, 6.2, 1.4, 1.4)
		k.tops = [s.seat]
	for d: int in [1, -1]:
		var a := _v(12.5, 14, 5) if d > 0 else _v(2, 15, 8)
		_foreleg(k, d, a, a + _v(1.0, 27.8, 1), 4.6 + fat * 0.6, 2.2 + fat * 0.3, C, DARK, INF, 3.4 + fat * 0.6)
	k.bone = 0


## A bear cub, sitting back on a broad behind with its front paws on the ground: brown, or a polar bear with a longer nose
static func _bear(k: Kit, o: Dictionary):
	var B: String = o.fur
	var L: String = o.pale
	var polar: bool = o.get("polar", false)
	var s := Pelt.new()
	# the head
	s.blob(_v(0, -17.5, 3), _v(14.8, 12.6, 12.4) if polar else _v(16.4, 13.4, 12.8), HEAD)
	s.blob(_v(0, -10.5, 5), _v(12.4, 8.0, 10), HEAD, 6.0)
	s.bar(_v(0, -13, 10), _v(0, -10.4, 23.0 if polar else 19.5), 7.6, 5.4 if polar else 5.8, HEAD, 6.0)
	for d: int in [-1, 1]:
		var e := 4.4 if polar else 5.8
		s.blob(_v(d * (12.2 if polar else 13.0), -27.5, 0), _v(e, e, 3.2), EAR_R if d > 0 else EAR_L, 2.0)
	# the body
	s.bar(_v(0, -4, 0), _v(0, 6, 0), 10.0, 12.5, NECK, 5.0)
	s.blob(_v(0, 13, 1), _v(15.0, 13, 12), BODY, 6.0)
	s.blob(_v(0, 31, -3), _v(18.5, 14.5, 14), BODY, 6.0)
	for d: int in [-1, 1]:
		var b := LEG_R if d > 0 else LEG_L
		s.blob(_v(d * 15.5, 35, 4), _v(8.2, 9.5, 11), b, 4.0)
		s.bar(_v(d * 16.5, 42, 9), _v(d * 19.5, 41.4, 18), 5.0, 4.8, b, 3.0)
	s.paint(L, func(p): return Vector2(p.x / (8.4 if polar else 8.0), (p.y + 8.8) / 6.6).length() - 1.0 if p.z > 11.0 else 1.0)
	if not polar:                             # a pale collar, as brown bear cubs often have
		s.paint(L, func(p): return maxf(absf(p.y - 9.0 + p.x * p.x * 0.045) - 3.2 + absf(p.x) * 0.12, 2.0 - p.z))
	else:
		s.paint(L, func(p): return Vector2(p.x / 9.0, (p.y - 14.0) / 15.0).length() - 1.0 if p.z > 1.0 and p.y > -2.0 else 1.0)
	s.into(k, B, 3.2, 1080)
	k.tops = [s.seat]
	for d: int in [-1, 1]:
		k.bone = EAR_R if d > 0 else EAR_L
		k.ink("b98a72" if polar else "4f2f1c", 0)
		k.disc(d * (12.4 if polar else 13.3), -27.2, 2.3 if polar else 3.3, 2.3 if polar else 3.3, 0, 0.1)
		# the pads under its hind feet
		k.bone = LEG_R if d > 0 else LEG_L
		k.ink("6a5148" if polar else "4f2f1c", 0)
		k.disc(d * 19.6, 42.4, 2.7, 2.0, 0, 0.15)
		for t: float in [-2.8, 0.0, 2.8]:
			k.disc(d * 19.6 + t, 38.9 + absf(t) * 0.22, 1.0, 1.0, 0, 0.15)
	k.bone = HEAD
	k.ink(DARK, 0)
	k.ball(0, -13.2, 4.2, 3.0, k.seat(0, -13.2) - 0.4, 2.8)
	k.ink("a08a80", 0)
	k.disc(0.7, -14.5, 1.4, 0.7)
	k.ink(DARK, 0)
	k.stroke([Vector2(0, -10.4), Vector2(0, -8.0)], 1.0, 0.2)
	_mouth(k, 0, -7.4, k.seat(0, -7.4) - 1.6, 5.6, 7.4, L)
	k.tops = [s.seat]
	_eyes(k, {x = 7.0, y = -19.6, rx = 3.7, ry = 4.4, iris = o.iris, brow = DARK if not polar else "8a7460"})
	if o.get("gift", false):
		_gift(k, s)
	for d: int in [-1, 1]:
		_foreleg(k, d, _v(d * 10.5, 14, 7), _v(d * 9.0, 42.4, 13), 6.0, 4.6, B, B if polar else "5a3622", INF if polar else 34.0, 5.6)
	k.bone = 0


## A present in a bag's place: it hangs at the cub's side from a red ribbon over its shoulder, and leaves both paws free
static func _gift(k: Kit, s: Pelt):
	k.bone = BODY
	k.ink("cf3f2c", 1.6)
	var strap := []
	for i in 9:
		var x := lerpf(13.0, -17.0, i / 8.0)
		var y := lerpf(5.0, 26.0, i / 8.0)
		strap.append(_v(x, y, maxf(s.seat(x, y), 2.0) + 0.6))
	k.pipe(strap, 1.7, 6, false, false)
	k.ink("2f7f7a", 2.8)
	k.box(-29, 23, 17, 15, 5, 20)
	var front := func(_x, _y): return 20.0
	k.tops = [front]
	k.ink("f2c14a", 0)
	k.stroke([Vector2(-20.5, 23.2), Vector2(-20.5, 37.8)], 3.2, 0.2)
	k.stroke([Vector2(-28.8, 30.5), Vector2(-12.2, 30.5)], 3.2, 0.2)
	k.ink("f2c14a", 1.8)
	k.puff("M-20.5 23.5C-28 15 -33 20.5 -24.5 24.6Z", 2.2, 13)
	k.puff("M-20.5 23.5C-13 15 -8 20.5 -16.5 24.6Z", 2.2, 13)
	k.tops = [s.seat]


## A rabbit, sitting up on big hind feet. The jackrabbit is leaner, with taller, black-tipped ears, and the one in the
## bobble hat has ears that hang down
static func _rabbit(k: Kit, o: Dictionary):
	var B: String = o.fur
	var L: String = o.pale
	var jack: bool = o.get("jack", false)
	var hat: bool = o.get("hat", false)
	var s := Pelt.new()
	s.soft = {EAR_L: [-6, -24, 34], EAR_R: [6, -24, 34]}
	s.blob(_v(0, -15, 4), _v(13.0, 11.8, 12.6), HEAD)
	s.blob(_v(0, -11, 13), _v(6.4, 6.0, 7.0), HEAD, 6.0)
	for d: int in [-1, 1]:
		s.blob(_v(d * 6.6, -8.4, 8), _v(7.6, 6.2, 7.6), HEAD, 4.0)
		var ear := EAR_R if d > 0 else EAR_L
		if hat:
			s.bar(_v(d * 11, -21, 4), _v(d * 18.5, -11, 4), 4.0, 5.8, ear, 2.0, 0.5)
			s.bar(_v(d * 18.5, -11, 4), _v(d * 20.0, 6, 5), 5.8, 3.2, ear, 3.0, 0.5)
		elif jack:
			s.bar(_v(d * 6, -23, 1), _v(d * 13, -40, 0), 4.2, 6.6, ear, 2.0, 0.45)
			s.bar(_v(d * 13, -40, 0), _v(d * 18, -60, 0), 6.6, 1.7, ear, 3.0, 0.45)
		else:
			s.bar(_v(d * 5.4, -23, 1), _v(d * 9.0, -38, 0), 4.4, 5.8, ear, 2.0, 0.5)
			s.bar(_v(d * 9.0, -38, 0), _v(d * 11.4, -51, 0), 5.8, 2.8, ear, 3.0, 0.5)
	s.bar(_v(0, -4, 1), _v(0, 6, 1), 8.2, 9.2, NECK, 5.0)
	s.blob(_v(0, 13, 2), _v(10.0, 12, 10) if jack else _v(11.6, 12, 10.5), BODY, 6.0)
	s.blob(_v(0, 30, -6), _v(13.5, 14.5, 12) if jack else _v(16.0, 15, 13), BODY, 6.0)
	for d: int in [-1, 1]:
		var b := LEG_R if d > 0 else LEG_L
		var out := 11.8 if jack else 13.4
		s.blob(_v(d * out, 32, 2), _v(7.2, 12.0, 12.0), b, 4.0)
		s.bar(_v(d * (out + 1.5), 43.2, 5), _v(d * (out + 3.5), 43.4, 21), 3.6, 3.3, b, 3.0)
	s.blob(_v(-17.5, 36, -9), _v(6.4, 6.2, 6), TAIL, 1.5)
	s.paint(L, func(p): return p.x + 14.6 if p.z < -6.0 and p.y > 26.0 and p.y < 43.0 and p.x < -10.0 else 1.0)
	s.paint(L, func(p): return maxf(Vector2(p.x / 7.6, (p.y - 13.0) / 13.0).length() - 1.0, 3.0 - p.z))
	s.paint(L, func(p): return maxf(Vector2(p.x / 9.4, (p.y + 7.4) / 5.6).length() - 1.0, 7.0 - p.z))
	if jack:
		s.paint(DARK, func(p): return p.y + 51.5 + 1.0 * sin(p.x * 1.2))
	s.into(k, B, 3.0, 1080)
	k.tops = [s.seat]
	for d: int in [-1, 1]:
		k.bone = EAR_R if d > 0 else EAR_L
		k.bend = [d * 6, -24, 34]
		k.ink(o.inner, 0)
		if hat:
			k.patch(Kit.outline("M15 -13.5C20 -14.5 23 -9 22.6 -1C22 4.5 18.6 5 17.4 0C16.8 -5 16 -9 15 -13.5Z", 3.0, d < 0)[0], 0.1)
		elif jack:
			k.patch(Kit.outline("M6.4 -27C7 -35 10 -42 15.2 -50C17.6 -43 15.4 -34 9.4 -26.6Z", 2.2, d < 0)[0], 0.6, 2.4)
		else:
			k.patch(Kit.outline("M5.2 -26C4.6 -34 6.4 -42 9.6 -48.6C12.8 -43 12.4 -34 8.4 -26Z", 3.0, d < 0)[0], 0.1)
	k.bend = []
	k.bone = HEAD
	k.ink("c9736a", 0)
	k.ball(0, -13.4, 2.7, 1.9, k.seat(0, -13.4) - 0.3, 1.9)
	k.ink(DARK, 0)
	k.stroke([Vector2(0, -11.6), Vector2(0, -9.4)], 0.9, 0.2)
	_mouth(k, 0, -8.8, k.seat(0, -8.8) - 1.6, 4.6, 7.2, L, true, true)
	k.tops = [s.seat]
	_eyes(k, {x = 7.7, y = -17.0 if not hat else -14.4, rx = 3.9, ry = 4.8 if not hat else 4.4, iris = "a8691f" if jack else "5a3420", slant = 4.0, brow = "4a3022" if not hat else "8a6f58"})
	if hat:
		_bobble(k)
	for d: int in [-1, 1]:
		_foreleg(k, d, _v(d * 6.2, 15, 7), _v(d * 5.4, 43, 13), 4.2, 3.0, B, L, 38.0, 3.9)
	k.bone = 0


static func _bobble(k: Kit):
	k.bone = HEAD
	var h := Pelt.new()
	h.blob(_v(0, -30.8, 4), _v(13.6, 7.6, 12.8), HEAD)
	h.bar(_v(1, -32.6, 4), _v(9, -41.4, 3), 8.6, 3.4, HEAD, 6.0)
	h.into(k, "cf3f2c", 3.0, 240, 2.0)
	k.tops = [h.seat]
	k.ink("fbf0d6", 0)
	for q in [[-7.6, -32.8], [0.0, -32.4], [7.4, -32.8], [-3.4, -36.8], [4.4, -37.2]]:
		k.disc(q[0], q[1], 1.5, 1.5, 0, 0.2)
	k.ink("fbf0d6", 2.6)
	var band := []
	for i in 13:
		var a := TAU * i / 12
		band.append(_v(cos(a) * 14.4, -25.9 - 0.6 * sin(a), 4 + sin(a) * 13.4))
	k.pipe(band, 3.3, 6, false)
	k.ink("cf3f2c", 0)
	for i in 7:
		k.disc((i - 3) * 4.2, -26.1, 1.1, 1.2, 0, 0.1)
	k.tops = []
	k.ink("fbf0d6", 2.6)
	k.ball(11.5, -44.4, 5.6, 5.4, 3, 5.2)


## A meerkat on lookout: slim and upright on its hind legs, paws folded in front, with a dark mask and a tail to lean on
static func _meerkat(k: Kit):
	var M := "a8713f"
	var L := "f6e3bd"
	var D := "4a3022"
	var s := Pelt.new()
	s.soft = {TAIL: [-8, 38, 40]}
	s.blob(_v(0, -23, 2), _v(12.0, 11.0, 10.6), HEAD)
	for d: int in [-1, 1]:
		s.blob(_v(d * 5.6, -17, 6), _v(6.4, 5.6, 6.4), HEAD, 4.0)
		s.blob(_v(d * 12.6, -23.5, -1), _v(3.0, 4.4, 2.4), EAR_R if d > 0 else EAR_L, 1.6)
	s.bar(_v(0, -18, 9), _v(0, -15.0, 21), 5.8, 2.6, HEAD, 6.0)
	s.bar(_v(0, -10, 0), _v(0, 3, 0), 7.2, 8.0, NECK, 5.0)
	s.bar(_v(0, 4, 0), _v(0, 20, 0), 9.0, 10.4, BODY, 5.0)
	s.blob(_v(0, 29, -1), _v(12.6, 12, 11), BODY, 5.0)
	for d: int in [-1, 1]:
		var b := LEG_R if d > 0 else LEG_L
		s.blob(_v(d * 8.4, 34, 2), _v(6.2, 9.0, 8), b, 4.0)
		s.bar(_v(d * 9, 43.4, 4), _v(d * 10.5, 43.8, 15), 3.0, 2.8, b, 3.0)
	s.bar(_v(-7, 37, -7), _v(-20, 39.5, -8), 3.8, 2.9, BODY, 3.0)
	s.bar(_v(-20, 39.5, -8), _v(-33, 34, -8), 2.9, 2.5, TAIL, 2.0)
	s.bar(_v(-33, 34, -8), _v(-38, 21, -8), 2.5, 1.7, TAIL, 2.0)
	s.paint(L, func(p): return maxf(Vector2(p.x / 7.4, (p.y - 17.0) / 21.0).length() - 1.0, 2.0 - p.z))
	s.paint(L, func(p): return maxf(Vector2(p.x / 9.6, (p.y + 15.0) / 6.4).length() - 1.0, 5.0 - p.z))
	s.paint(D, func(p): return minf(Vector2((p.x - 5.9) / 5.4, (p.y + 22.4) / 6.2).length(), Vector2((p.x + 5.9) / 5.4, (p.y + 22.4) / 6.2).length()) - 1.0 if p.z > 2.0 else 1.0)
	s.paint(D, func(p): return 11.8 - absf(p.x) if p.y < -18.0 and p.y > -30.0 and p.z < 2.0 else 1.0)
	s.paint(D, func(p): return p.x + 34.5)
	s.into(k, M, 2.8, 1000)
	k.tops = [s.seat]
	k.bone = BODY
	k.ink("7c4f2b", 0)
	for y: float in [14.0, 20.0, 26.0]:          # the stripes on its back come round its sides
		for d: int in [-1, 1]:
			k.brush(d * (9.2 + y * 0.04), y, d * 6.4, y + 1.6, 0.0, 2.0, 0.15)
	k.bone = HEAD
	k.ink(DARK, 0)
	k.ball(0, -16.4, 2.6, 2.0, k.seat(0, -16.4) - 0.2, 2.0)
	_mouth(k, 0, -12.6, k.seat(0, -12.6) - 1.4, 4.4, 6.2, L)
	k.tops = [s.seat]
	_eyes(k, {x = 5.9, y = -22.6, rx = 3.6, ry = 4.4, iris = "9a5f22", brow = D, glad = "fbeccb"})
	for d: int in [-1, 1]:
		_foreleg(k, d, _v(d * 8.4, 7, 4), _v(d * 4.6, 24, 11.6), 3.8, 2.5, M, D, INF, 3.2)
	k.bone = 0


static func _webbed(k: Kit, d: int, x: float, colour: String):
	k.bone = LEG_R if d > 0 else LEG_L
	k.ink(colour, 2.2)
	k.puff(Kit.outline("M%f 46.6C%f 41 %f 39.6 %f 39.6C%f 39.6 %f 41 %f 46.6Q%f 44.8 %f 46.8Q%f 44.8 %f 46.6Z" % [x - 7, x - 5.4, x - 3, x, x + 3, x + 5.4, x + 7, x + 3.4, x, x - 3.4, x - 7], 2.4)[0], 2.8, 9, 2.6)


## A penguin with a white face and golden cheeks, or a downy grey chick in a striped scarf
static func _penguin(k: Kit, chick := false):
	var K := "8794a8" if chick else "2f3f58"
	var H := "2c3547" if chick else K
	var W := "f8f4e8"
	var O := "e8842c"
	var s := Pelt.new()
	s.blob(_v(0, -19, 2), _v(17.0, 15.6, 14.6) if chick else _v(15.6, 15.4, 14), HEAD)
	s.blob(_v(0, -1, 0), _v(16.5, 11, 13.5), NECK, 6.0)
	s.blob(_v(0, 20, -1), _v(21.5, 23.5, 17.5) if chick else _v(20.0, 24, 17), BODY, 7.0)
	s.bar(_v(0, 34, -9), _v(0, 44, -20), 6.0, 2.4, BODY, 5.0, 0.6)
	s.paint(W, func(p): return maxf(Vector2(p.x / 14.4, (p.y - 22.0) / 20.5).length() - 1.0, 1.0 - p.z))
	if chick:
		s.paint(H, func(p): return p.y + 3.5)
		s.paint(W, func(p): return maxf(minf(Vector2((p.x - 6.2) / 9.4, (p.y + 16.0) / 11.0).length(), Vector2((p.x + 6.2) / 9.4, (p.y + 16.0) / 11.0).length()) - 1.0, 1.0 - p.z))
	else:
		s.paint("f4b63c", func(p): return maxf(Vector2((absf(p.x) - 11.0) / 5.4, (p.y + 6.0) / 9.0).length() - 1.0, 1.0 - p.z))
		s.paint(W, func(p): return maxf(minf(Vector2((p.x - 5.8) / 7.6, (p.y + 18.4) / 9.0).length(), Vector2((p.x + 5.8) / 7.6, (p.y + 18.4) / 9.0).length()) - 1.0, 1.0 - p.z))
		s.paint(W, func(p): return maxf(Vector2(p.x / 9.0, (p.y + 7.0) / 9.0).length() - 1.0, 1.0 - p.z))
	s.into(k, K, 3.2, 860)
	k.tops = [s.seat]
	k.bone = HEAD
	var bill := "3f4350" if chick else O
	k.ink(bill, 1.8)
	k.puff("M-5.0 -14.0Q0 -17.6 5.0 -14.0Q4.0 -10.4 0 -8.6Q-4.0 -10.4 -5.0 -14.0Z", 5.0, k.seat(0, -12) + 0.2, 1.7)
	k.tops = [s.seat]
	_mouth(k, 0, -10.6, k.seat(0, -9) + 0.6, 4.4, 7.0, bill)
	k.tops = [s.seat]
	_eyes(k, {x = 6.6, y = -19.8, rx = 3.8, ry = 4.8, iris = "6b4326", brow = H})
	if chick:
		k.bone = NECK
		k.ink("cf3f2c", 2.8)
		var hoop := []
		for i in 13:
			var a := TAU * i / 12
			hoop.append(_v(cos(a) * 17.2, 1.5 + sin(a) * 2.4, sin(a) * 14.6))
		k.pipe(hoop, 4.4, 6, false)
		k.ink("f2c14a", 0)
		for x: float in [-13.0, -4.6, 4.6, 13.0]:
			k.stroke([Vector2(x, -1.2 - absf(x) * 0.08), Vector2(x * 1.02, 8.4 - absf(x) * 0.14)], 2.6, 0.15)
		k.ink("cf3f2c", 2.6)
		k.bend = [-10, 6, 18]
		k.puff("M-13 4L-21 20L-12 24L-5 7Z", 2.2, 17.5, 3.4)
		k.bend = []
		k.tops = [s.seat]
	for d: int in [-1, 1]:
		_webbed(k, d, d * 8.5, "4a5263" if chick else O)
		var w := Pelt.new()
		var b := PAW if d > 0 else PAW_L
		w.bar(_v(d * 17.5, 4, 1), _v(d * 23.0, 18, 2), 5.6, 6.0, b, 4.0, 0.5)
		w.bar(_v(d * 23.0, 18, 2), _v(d * 26.5, 34, 3), 6.0, 2.2, b, 4.0, 0.5)
		w.into(k, K, 2.8, 130, 1.6)
	k.bone = 0


## A duckling: yellow down with a brown cap, stubby wings, a flat bill, and a tail that wags
static func _duckling(k: Kit):
	var Y := "f3c53b"
	var N := "94632c"
	var O := "e07f26"
	var s := Pelt.new()
	s.soft = {TAIL: [-10, 22, 24]}
	s.blob(_v(0, -14, 4), _v(14.6, 13.8, 13.4), HEAD)
	s.bar(_v(-1, -25, 2), _v(5, -33.5, 1), 3.4, 1.5, HEAD, 4.0)
	s.bar(_v(0, -26, 2), _v(-4, -32.5, 1), 2.8, 1.5, HEAD, 3.0)
	s.bar(_v(0, -4, 2), _v(0, 6, 2), 9.4, 10.5, NECK, 5.0)
	s.blob(_v(0, 21, 0), _v(17.6, 16.5, 16), BODY, 7.0)
	s.bar(_v(-10, 24, -7), _v(-28, 14, -10), 8.4, 1.8, TAIL, 6.0, 0.7)
	s.paint("fbe28e", func(p): return maxf(Vector2(p.x / 11.0, (p.y - 21.0) / 12.5).length() - 1.0, 2.0 - p.z))
	s.paint(N, func(p): return p.y + 23.6 - 5.0 * smoothstep(4.0, -8.0, p.z) + 3.0 * exp(-p.x * p.x * 0.05))
	s.paint(N, func(p): return p.x + 19.0 if p.z < 0.0 else 1.0)
	s.into(k, Y, 3.2, 900)
	k.tops = [s.seat]
	k.bone = HEAD
	# the bill: flat, wide and turned up a little at its end
	k.ink(O, 2.0)
	var z: float = k.seat(0, -8.6)
	k.puff("M-7.4 -8.0C-6.8 -11.8 -3.4 -13.0 0 -13.0C3.4 -13.0 6.8 -11.8 7.4 -8.0C5 -5.6 -5 -5.6 -7.4 -8.0Z", 6.4, z + 1.4, 1.8)
	k.ink("8a4312", 0)
	for d: int in [-1, 1]:
		k.disc(d * 1.8, -11.4, 0.7, 0.6, 0, 0.1)
	k.tops = [s.seat]
	_mouth(k, 0, -7.4, z + 1.6, 5.8, 7.0, O)
	k.tops = [s.seat]
	_eyes(k, {x = 7.6, y = -17.0, rx = 3.9, ry = 5.0, iris = "4a2d1f", brow = N})
	for d: int in [-1, 1]:
		k.bone = LEG_R if d > 0 else LEG_L
		k.ink(O, 1.8)
		k.pipe([_v(d * 7, 34, 2), _v(d * 7.6, 42, 4)], 1.7, 6, false, false)
		_webbed(k, d, d * 8.0, O)
		_wing(k, d, _v(d * 15.0, 12, 2), Y, N, 0.62)
	k.bone = 0


## A seal pup, resting on its front flippers, its body curling away behind it to a raised tail
static func _seal(k: Kit):
	var G := "8d9cae"
	var L := "e9eef0"
	var D := "5e6d82"
	var s := Pelt.new()
	s.soft = {TAIL: [-30, 32, 22]}
	s.blob(_v(5, -13, 6), _v(16.4, 14.4, 14.6), HEAD)
	for d: int in [-1, 1]:
		s.blob(_v(5 + d * 4.4, -6.6, 16), _v(5.8, 4.8, 6), HEAD, 3.0)
	s.bar(_v(5, -2, 3), _v(4, 10, 2), 11.6, 14.0, NECK, 6.0)
	s.blob(_v(3, 24, 1), _v(17.0, 19.5, 15), BODY, 7.0)
	s.bar(_v(-2, 34, -2), _v(-22, 37, -9), 12.0, 8.6, BODY, 7.0)
	s.bar(_v(-22, 37, -9), _v(-35, 33, -11), 8.6, 5.0, TAIL, 5.0)
	s.bar(_v(-35, 33, -11), _v(-41, 19, -12), 4.6, 2.6, TAIL, 3.0, 0.5)
	s.bar(_v(-35, 33, -11), _v(-48, 28, -11), 4.6, 2.6, TAIL, 2.0, 0.5)
	s.paint(L, func(p): return maxf(Vector2((p.x - 5.0) / 11.0, (p.y - 21.0) / 19.0).length() - 1.0, 2.0 - p.z))
	s.paint(L, func(p): return maxf(Vector2((p.x - 5.0) / 10.6, (p.y + 6.0) / 5.8).length() - 1.0, 9.0 - p.z))
	s.into(k, G, 3.2, 980)
	k.tops = [s.seat]
	k.ink(D, 0)
	k.bone = BODY
	for q in [[-12, 21, 2.0], [-9, 28, 1.5], [-15, 31, 2.2], [-22, 34, 1.8], [17, 18, 1.6], [18, 26, 2.0], [-10, 13, 1.5], [-27, 38, 1.3]]:
		k.disc(q[0], q[1], q[2], q[2] * 0.85, 0, 0.1)
	k.bone = HEAD
	for q in [[0.5, -25.4, 1.5], [6.0, -26.2, 1.8], [11.0, -24.6, 1.3]]:
		k.disc(q[0], q[1], q[2], q[2] * 0.8, 0, 0.1)
	k.ink(DARK, 0)
	k.ball(5, -10.4, 3.4, 2.5, k.seat(5, -10.4) - 0.2, 2.4)
	for d: int in [-1, 1]:
		for q in [[4.0, -6.6], [6.6, -7.6], [5.6, -4.6]]:
			k.disc(5 + d * q[0], q[1], 0.65, 0.65, 0, 0.1)
	_mouth(k, 5, -4.6, k.seat(5, -4.6) - 0.6, 5.2, 7.0, L)
	k.tops = [s.seat]
	_eyes(k, {x = 7.8, y = -16.4, rx = 4.6, ry = 5.4, iris = "33251f", mid = 5.0, brow = D})
	for d: int in [-1, 1]:
		var a := _v(18, 17, 6) if d > 0 else _v(-9, 19, 10)
		var e := _v(27, 41, 14) if d > 0 else _v(-15, 43, 19)
		var w := Pelt.new()
		var b := PAW if d > 0 else PAW_L
		w.bar(a, a.lerp(e, 0.55), 5.6, 5.8, b, 4.0, 0.55)
		w.bar(a.lerp(e, 0.55), e, 5.8, 3.2, b, 4.0, 0.55)
		w.into(k, D, 2.8, 140, 1.6)
	k.bone = 0


## A hedgehog, sitting up: a pointed little face in a coat of real prickles, each a spike of its own
static func _hedgehog(k: Kit):
	var G := "5b3d2a"
	var L := "eccd9d"
	var s := Pelt.new()
	s.blob(_v(0, 3, 4), _v(15.0, 13.0, 12.5), HEAD)
	s.bar(_v(0, 7, 12), _v(0, 8.5, 25), 6.4, 2.6, HEAD, 6.0)
	for d: int in [-1, 1]:
		s.blob(_v(d * 6, 10, 8), _v(7, 6, 7), HEAD, 4.0)
		s.blob(_v(d * 13.0, -5.0, 6), _v(4.2, 4.6, 2.6), EAR_R if d > 0 else EAR_L, 1.6)
	s.blob(_v(0, 27, 0), _v(18.5, 18, 15), BODY, 6.0)
	for d: int in [-1, 1]:
		var b := LEG_R if d > 0 else LEG_L
		s.bar(_v(d * 9, 41, 5), _v(d * 11.0, 43.2, 15), 3.8, 3.2, b, 3.0)
	s.paint(G, func(p): return minf(p.z - 4.0, p.y + 4.6 + 2.6 * exp(-p.x * p.x * 0.03)))
	s.into(k, L, 3.0, 900)
	# prickles, from low on one side, over the top, to low on the other, in rows from the face to the back
	k.shade = false
	for row in [[11.0, 11.4, 8, 0.55, 0.5], [5.0, 17.4, 13, 0.30, 0.0], [-1.0, 18.8, 14, 0.12, 0.5], [-7.0, 17.0, 13, -0.25, 0.0], [-12.5, 11.5, 9, -0.6, 0.5]]:
		var n: int = row[2]
		for i in n:
			var a: float = lerpf(-0.30, PI + 0.30, (i + row[4]) / (n - 0.5))
			var out := Vector2(cos(a), -sin(a))
			var wide: float = row[1]
			var at := Vector2(out.x * wide, 17.0 + out.y * (wide + (10.0 if out.y < 0.0 else 4.0)))
			if row[0] > 9.0:                    # the fringe over its face
				at = Vector2(out.x * 11.4, -3.4 + minf(out.y, 0.0) * 4.6)
			k.bone = HEAD if at.y < 7.0 else BODY
			var tip := 12.0 if i % 2 else 9.5
			var p := _v(at.x, at.y, row[0])
			var q := p + _v(out.x * tip, out.y * tip, tip * row[3])
			k.ink(G if i % 2 else "7b5638", 1.7)
			k.pipe([p, p.lerp(q, 0.62)], [3.0, 1.5], 4, false, false)
			k.ink("f3dcae", 1.7)
			k.pipe([p.lerp(q, 0.62), q], [1.5, 0.25], 4, false, false)
	k.shade = true
	k.tops = [s.seat]
	for d: int in [-1, 1]:
		k.bone = EAR_R if d > 0 else EAR_L
		k.ink("cf9c7a", 0)
		k.disc(d * 13.2, -4.8, 2.2, 2.6, 0, 0.1)
	k.bone = HEAD
	k.ink(DARK, 0)
	k.ball(0, 6.6, 3.2, 2.6, k.seat(0, 7) - 0.4, 2.8)
	_mouth(k, 0, 11.4, k.seat(0, 11.4) - 1.2, 5.0, 6.6, L)
	k.tops = [s.seat]
	_eyes(k, {x = 6.6, y = 1.4, rx = 3.7, ry = 4.6, iris = "4a2d1f", brow = G})
	for d: int in [-1, 1]:
		_foreleg(k, d, _v(d * 11, 20, 9), _v(d * 7.5, 33, 16), 3.8, 2.8, L, "d9a878", INF, 3.3)
	k.bone = 0


## A tortoise, seen three-quarters on: a high patterned shell, sturdy legs, and a long neck stretched out to see
static func _tortoise(k: Kit):
	var K := "a9a05c"
	var L := "ddd19a"
	var S := "5f6e36"
	var X := "93a052"
	var R := "8a6a3c"
	k.ink(S, 3.6)
	k.turn("M-41 33C-41 8 -26 -4 -9 -4C8 -4 23 8 23 33Z", 0.70, -4, 16, 7, -9.0)
	for l in ["M-18 3.5L-9 0.5L0 3.5L1.5 12L-9 16L-19.5 12Z", "M-37 25C-36 16 -31 9 -22 5.5L-22.5 13.5L-28.5 26Z", "M19 25C18 16 13 9 4 5.5L4.5 13.5L10.5 26Z", "M-20 15L-9 19L2 15L8 27.5H-26Z"]:
		k.ink(Kit.INK, 0)
		var o: Array = Geometry2D.offset_polygon(PackedVector2Array(Kit.outline(l)[0]), 0.9)[0]
		k.patch(o)
		k.ink(X, 0)
		k.patch(l, 0.15)
	k.ink("b7b46a", 0)
	k.patch("M-13.5 5.6L-9 4L-4.5 5.6L-4 10L-9 12L-14 10Z", 0.3)
	k.ink(R, 2.6)
	k.shade = false
	var rim := []
	for i in 17:
		var a := TAU * i / 16
		rim.append(_v(-9 + cos(a) * 31.4, 33.5, -4 + sin(a) * 22.5))
	k.pipe(rim, 3.6, 6, false)
	k.shade = true
	var s := Pelt.new()
	s.soft = {TAIL: [-38, 38, 12]}
	s.bar(_v(6, 30, 8), _v(17, 20, 14), 9.0, 7.8, BODY, 5.0)
	s.bar(_v(17, 20, 14), _v(20, 4, 16), 7.6, 6.2, NECK, 5.0)
	s.bar(_v(20, 4, 16), _v(20, -8, 16), 6.2, 6.4, HEAD, 4.0)
	s.blob(_v(20, -14, 16), _v(12.4, 10.2, 11.6), HEAD, 4.0)
	s.blob(_v(20, -9.0, 24), _v(8.6, 5.8, 6.8), HEAD, 5.0)
	for l in [[_v(-28, 34, 2), _v(-30, 42, 5), LEG_L], [_v(-14, 35, 10), _v(-15, 42.4, 13), LEG_R]]:
		s.bar(l[0], l[1], 6.6, 6.0, l[2], 3.0)
	s.bar(_v(-37, 37, -8), _v(-45, 40, -9), 3.0, 1.5, TAIL, 2.0)
	s.paint(L, func(p): return maxf(Vector2((p.x - 20.0) / 9.6, (p.y + 6.2) / 6.0).length() - 1.0, 18.0 - p.z))
	s.paint(L, func(p): return maxf(Vector2((p.x - 20.0) / 4.4, (p.y - 9.0) / 14.0).length() - 1.0, 14.0 - p.z))
	s.into(k, K, 3.0, 900)
	k.tops = [s.seat]
	k.bone = NECK
	k.ink("847b42", 0)
	for y: float in [2.0, 7.0, 12.0]:
		k.brush(14.6, y, 25.0, y, -2.0, 1.4, 0.15)
	k.bone = HEAD
	for q in [[16, -22.6, 1.8], [21, -23.2, 2.2], [25.4, -22.0, 1.6], [29.6, -17.0, 1.4], [10.4, -17.0, 1.4]]:
		k.disc(q[0], q[1], q[2], q[2] * 0.8, 0, 0.1)
	k.ink(DARK, 0)
	for d: int in [-1, 1]:
		k.disc(20 + d * 1.9, -11.6, 0.8, 0.9, 0, 0.1)
	_mouth(k, 20, -8.2, k.seat(20, -8.2) - 1.8, 6.2, 7.4, L)
	k.tops = [s.seat]
	_eyes(k, {x = 7.2, y = -16.0, rx = 4.0, ry = 4.7, iris = "6b4a20", mid = 20.0, brow = "4f4a24"})
	for l in [[-30.2, 7.0, LEG_L], [-15.0, 15.0, LEG_R]]:
		k.bone = l[2]
		k.ink(L, 0)
		for t: float in [-3.2, 0.0, 3.2]:
			k.ball(l[0] + t, 45.6, 1.5, 1.7, l[1] + 3.6 - absf(t) * 0.3, 1.5, 0, 6)
	for d: int in [1, -1]:
		var a := _v(18, 22, 8) if d > 0 else _v(1, 27, 9)
		_foreleg(k, d, a, _v(20, 41.5, 11.5) if d > 0 else _v(-1, 43.0, 18), 6.0, 4.9, K, K, INF, 6.2)
	k.bone = 0


## A lizard, a bearded dragon: low and long with a curling banded tail, a broad head, and golden spikes round its cheeks
static func _lizard(k: Kit):
	var G := "7f9a42"
	var L := "ecdf9e"
	var D := "566b2c"
	var Y := "eca92f"
	var s := Pelt.new()
	s.soft = {TAIL: [-22, 34, 40]}
	s.bar(_v(-15, 31, -7), _v(5, 23, 3), 9.0, 10.0, BODY, 6.0)
	s.bar(_v(5, 23, 3), _v(13, 9, 7), 9.6, 7.4, BODY, 6.0)
	s.bar(_v(13, 9, 7), _v(15, -4, 8), 7.2, 7.4, NECK, 5.0)
	s.blob(_v(15, -14.5, 8), _v(14.4, 9.8, 12), HEAD, 5.0)
	s.blob(_v(15, -9.0, 17), _v(10.4, 6.0, 7.8), HEAD, 5.0)
	s.bar(_v(-18, 33, -9), _v(-32, 39, -11), 7.4, 5.0, BODY, 5.0)
	s.bar(_v(-32, 39, -11), _v(-43, 31, -12), 5.0, 3.6, TAIL, 4.0)
	s.bar(_v(-43, 31, -12), _v(-43, 15, -12), 3.6, 2.4, TAIL, 4.0)
	s.bar(_v(-43, 15, -12), _v(-35, 10, -12), 2.4, 1.5, TAIL, 3.0)
	for l in [[_v(-16, 31, 0), _v(-24, 37, 5), _v(-20, 43.4, 9), LEG_L], [_v(-8, 33, 4), _v(-11, 39, 10), _v(-8, 43.4, 13), LEG_R]]:
		s.bar(l[0], l[1], 6.0, 3.6, l[3], 3.0)
		s.bar(l[1], l[2], 3.6, 2.9, l[3], 2.0)
	s.paint(L, func(p): return maxf(Vector2((p.x - 14.0) / 7.0, (p.y - 8.0) / 17.0).length() - 1.0, 8.0 - p.z))
	s.paint(L, func(p): return maxf(Vector2((p.x - 15.0) / 11.4, (p.y + 5.6) / 5.6).length() - 1.0, 11.0 - p.z))
	s.paint(D, func(p): return 0.34 - sin(p.y * 0.72 + p.x * 0.10) if p.x < -36.0 else 1.0)
	s.into(k, G, 3.0, 1000)
	# spikes: a beard of them round its cheeks, and a crest down its back
	k.shade = false
	var spike := func(at: Vector3, to: Vector3, r: float, bone: int):
		k.bone = bone
		k.ink(Y, 1.7)
		k.pipe([at, at + to], [r, 0.3], 5, false, false)
	for d: int in [-1, 1]:
		for q in [[13.0, -19.0, 5.5, -4.0], [13.8, -14.6, 7.0, -1.2], [13.4, -10.2, 6.8, 1.8], [11.6, -6.2, 5.6, 4.2], [8.6, -3.4, 3.6, 5.4]]:
			spike.call(_v(15 + d * q[0], q[1], 6), _v(d * q[2], q[3], 0), 2.2, HEAD)
	for q in [[7.0, 7.6, 2.0], [2.0, 13.6, 2.3], [-3.6, 17.0, 2.4], [-9.6, 19.6, 2.3], [-15.6, 22.4, 2.1], [-21.6, 26.6, 1.8]]:
		spike.call(_v(q[0], q[1] - 0.4, -3), _v(-3.4, -5.8, 0), q[2], BODY)
	k.shade = true
	k.tops = [s.seat]
	k.bone = HEAD
	k.ink(D, 0)
	for q in [[15, -22.4, 1.9], [10.6, -21.2, 1.4], [19.4, -21.2, 1.4]]:
		k.disc(q[0], q[1], q[2], q[2] * 0.8, 0, 0.1)
	k.ink(DARK, 0)
	for d: int in [-1, 1]:
		k.disc(15 + d * 2.4, -11.6, 0.9, 0.8, 0, 0.1)
	_mouth(k, 15, -8.4, k.seat(15, -8.4) - 1.8, 7.4, 7.0, L)
	k.tops = [s.seat]
	_eyes(k, {x = 8.2, y = -16.8, rx = 4.1, ry = 4.7, iris = "d98a1e", mid = 15.0, brow = D})
	for l in [[-20, 9.0, LEG_L], [-8, 13.0, LEG_R]]:
		k.bone = l[2]
		k.ink(G, 1.6)
		for t: float in [-3.6, 0.0, 3.6]:
			k.ball(l[0] + t, 44.8, 1.6, 1.9, l[1] + 3.0, 4.6, t * -4.0, 6)
	for d: int in [1, -1]:
		var a := _v(14, 16, 7) if d > 0 else _v(3, 22, 9)
		_foreleg(k, d, a, _v(20, 42.4, 12) if d > 0 else _v(1, 43, 16), 4.6, 2.9, G, G, INF, 3.9)
	k.bone = 0


## A robin: round, with its red breast going right up round its eyes and beak, and a sprig of holly on its head
static func _robin(k: Kit):
	var B := "7f5b3d"
	var D := "5a3f2a"
	var R := "de5f2c"
	var s := Pelt.new()
	s.soft = {TAIL: [-14, 26, 24]}
	s.blob(_v(0, -11, 3), _v(17.0, 14.8, 14.6), HEAD)
	s.blob(_v(0, 3, 1), _v(17.5, 10, 14.5), NECK, 6.0)
	s.blob(_v(0, 16, 0), _v(21.0, 19.5, 17.5), BODY, 7.0)
	s.bar(_v(-13, 24, -9), _v(-26, 20, -12), 6.4, 5.0, BODY, 5.0, 0.6)
	s.bar(_v(-26, 20, -12), _v(-38, 12, -13), 5.0, 3.4, TAIL, 4.0, 0.6)
	s.paint("f6ead0", func(p): return maxf(Vector2(p.x / 15.5, (p.y - 23.0) / 13.0).length() - 1.0, 1.0 - p.z))
	var red := func(p: Vector3, more: float) -> float:
		return maxf(minf(Vector2(p.x / (12.6 + more), (p.y + 9.6) / (11.0 + more)).length(), Vector2(p.x / (14.6 + more), (p.y - 8.0) / (13.4 + more)).length()) - 1.0 - 0.16 * exp(-pow((p.y + 1.0) * 0.16, 2.0)), 1.0 - more - p.z)
	s.paint("a9b3b8", func(p): return red.call(p, 2.6))
	s.paint(R, func(p): return red.call(p, 0.0))
	s.paint(D, func(p): return p.x + 30.0)
	s.into(k, B, 3.2, 900)
	k.tops = [s.seat]
	k.bone = HEAD
	k.ink("4a4038", 1.6)
	k.puff("M-3.6 -8.8Q0 -11.6 3.6 -8.8Q2.8 -5.6 0 -3.8Q-2.8 -5.6 -3.6 -8.8Z", 4.2, k.seat(0, -7) + 0.2, 1.7)
	k.tops = [s.seat]
	_mouth(k, 0, -5.8, k.seat(0, -4) + 0.8, 3.6, 6.4, "4a4038")
	k.tops = [s.seat]
	_eyes(k, {x = 7.0, y = -13.4, rx = 4.0, ry = 4.9, iris = "3a251a", brow = D})
	# the holly
	k.bone = HEAD
	k.shade = false
	k.ink("3f7a43", 1.8)
	for d: int in [-1, 1]:                    # two leaves with spiny edges
		var leaf := []
		for q in [[0, 0], [3.5, 4.4], [6, 3.0], [9, 5.6], [12, 3.4], [15.5, 4.4], [21, 0], [15.5, -4.4], [12, -3.4], [9, -5.6], [6, -3.0], [3.5, -4.4]]:
			leaf.append(Vector2(-1 + d * q[0], -25.0 + q[1]))
		k.puff(Kit.around(leaf, -d * (24.0 if d < 0 else 48.0), Vector2(-1, -25)), 2.0, 6, 5.0)
	k.ink("d6342a", 1.6)
	k.ball(-3.4, -25.6, 2.9, 2.9, 9)
	k.ball(1.6, -26.4, 2.9, 2.9, 9)
	k.ball(-1.0, -29.4, 2.6, 2.6, 8)
	k.shade = true
	for d: int in [-1, 1]:
		k.bone = LEG_R if d > 0 else LEG_L
		k.ink("6b4a35", 1.2)
		k.pipe([_v(d * 7, 32, 2), _v(d * 7.5, 44.6, 3)], 1.4, 6, false, false)
		for t: float in [-4.0, 0.0, 4.0]:
			k.pipe([_v(d * 7.5, 44.8, 3), _v(d * 7.5 + t, 46, 11 - absf(t) * 0.4)], [1.4, 1.0], 5, true, false)
		_wing(k, d, _v(d * 18.0, 6, 1), B, D, 0.82)
	k.bone = 0
