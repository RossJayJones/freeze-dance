extends RefCounted
## What stands on the islands: the first version's drawings made solid, with the same coordinates (x right, y down, feet at 0)
## so that the two can be compared. Every shape is in one of these parts, which shaders/toon.gdshader moves by itself.

const Kit := preload("res://scripts/kit.gd")

const Facts := preload("res://scripts/facts.gd")
const BODY := Facts.BODY
const HEAD := Facts.HEAD
const EYES := Facts.EYES
const TAIL := Facts.TAIL
const LEFT := Facts.LEFT
const RIGHT := Facts.RIGHT
const BOB := Facts.BOB

const RED := "cf4a2f"
const CREAM := "fbf0d6"
const MUST := "e8b33a"
const EW := "fffaf0"
const DOG := "c9955e"
const DOGD := "8b5a36"
const DOGL := "efd9ae"
const MUD := "7a5236"
const MUDD := "5e3d27"
const MUDL := "94694a"
const PIG := "efb0a2"
const PIGL := "f7d2c8"
const PIGD := "d98d80"
const TUB := "8fa6b0"
const TUBL := "a9bcc4"
const TUBD := "738b96"
const GING := "d9853b"
const GINGD := "b5652a"
const PINK := "e3a493"
const HEN := "c0703a"
const HEND := "9a5530"
const FROG := "7fae5a"
const FROGD := "5f8c44"
const FROGL := "e4e8b0"
const CRAB := "e0603e"
const CRABD := "b9472e"

static func make(id: String) -> Kit:
	var k := Kit.new()
	match id:
		"pig": _pig(k)
		"pig_bath": _pig_bath(k)
		"dog": _dog(k, false)
		"dog_mud": _dog(k, true)
		"cat": _cat(k)
		"hen": _hen(k)
		"frog": _frog(k)
		"crab": _crab(k)
		"tub": _tub(k)
		"mud": _mud(k)
		"hut": _hut(k)
		"rock": _rock(k)
		"rocks": _rocks(k)
		"palm": _palms(k)
		"sand": _bush(k, 0, 0, 1.0)
		"hill": _hill(k)
		"xmark": _xmark(k)
		"shoal": _shoal(k)
		"star": _starfish(k)
		"pot": _pot(k)
		"cup": _cup(k)
		"bag": _bag(k)
		"box":
			_chest(k)
			_lid(k)
		"chest": _chest(k, true)
		"lid": _lid(k)
		"coins": _pile(k)
		"coin": _coin(k, 0, 0, 0, 15)
	return k


static func _eye(k: Kit, x: float, y: float, rx: float, ry: float, look := -1.0, gap := 0.0):
	var was := k.bone
	k.bone = EYES
	k.shade = false
	k.ink(EW, 2.4)
	var z := k.seat(x, y)
	if z == -INF:
		z = 0.0
	k.ball(x, y, rx, ry, z + gap, 2.2, 0, 14)
	k.ink(Kit.INK, 0)
	k.disc(x + look, y + 0.6, rx * 0.6, ry * 0.62, 0, 0.2)
	k.ink("ffffff", 0)
	k.disc(x + look + rx * 0.2, y - ry * 0.28, rx * 0.24, rx * 0.24, 0, 0.3)
	k.shade = true
	k.bone = was


# ---------------------------------------------------------------- the animals

static func _pig(k: Kit):
	for x in [-12.0, 30.0]:
		k.ink(PIGD, 3)
		k.pipe([Vector3(x, -22, -13), Vector3(x, -3, -13)], 6.5, 9, true, false)
	k.bone = TAIL
	k.twig("M42-36q14-6 12 6q-2 9-9 3q-4-6 6-11", PIGD, 5.0, 0, 2.4, 3)
	k.bone = BODY
	k.ink(PIG, 3.6)
	k.ball(8, -32, 38, 25, 0, 24)
	k.ink(PIGL, 0)
	k.patch("M14-54C32-52 44-42 45-30C36-40 26-44 14-45Z")
	for x in [-19.5, 20.5]:
		k.ink(PIG, 3)
		k.pipe([Vector3(x, -20, 12), Vector3(x, -3, 12)], 7.0, 10, true, true)
		k.ink(PIGD, 2)
		k.ball(x, -1.5, 7.2, 3.6, 12.5, 7.4)
	k.bone = HEAD
	k.ink(PIGD, 3)
	k.puff("M-44-60L-53-82L-30-68Z", 4, 2)
	k.puff("M-30-64L-18-84L-13-60Z", 4, 14)
	k.ink(PIG, 3.6)
	k.ball(-36, -46, 23, 23, 7, 21)
	k.ink("e0603e", 0)
	k.col = Color(PIG).lerp(Color("e0603e"), 0.4)
	k.disc(-26, -37, 6, 3.6)
	k.ink(PIGL, 3)
	k.ball(-56, -42, 10.5, 12, 14, 9)
	k.ink("6b231b", 0)
	k.disc(-59, -46.5, 2.6, 3.4)
	k.disc(-59, -37.5, 2.6, 3.4)
	k.ink(Kit.INK, 0)
	k.stroke("M-50-29.5q8 6 16 0", 2.8)
	_eye(k, -38, -54, 5.6, 6.8)


## Sitting up in the bath, looking at you
static func _pig_bath(k: Kit):
	k.ink(PIG, 3)
	k.ball(0, -20, 33, 20, 0, 24)
	k.bone = HEAD
	k.ink(PIGD, 3)
	k.puff("M-24-64L-36-88L-10-74Z", 5, 2)
	k.puff("M24-64L36-88L10-74Z", 5, 2)
	k.ink(PIG, 3.6)
	k.ball(0, -50, 28, 27, 6, 24)
	k.col = Color(PIG).lerp(Color("e0603e"), 0.4)
	k.w = 0
	for s in [-1, 1]:
		k.disc(s * 20, -44, 5, 3.4)
	k.ink(PIGL, 3)
	k.ball(0, -42, 13.5, 10.5, 28, 7)
	k.ink("6b231b", 0)
	k.disc(-4.7, -42, 2.7, 3.8)
	k.disc(4.7, -42, 2.7, 3.8)
	k.ink(Kit.INK, 0)
	k.stroke("M-9-29q9 7 18 0", 2.8)
	for s in [-1, 1]:
		_eye(k, s * 12, -60, 5.4, 6.8, 0)
	k.bone = BODY
	k.ink(PIG, 2.8)
	for s in [-1, 1]:
		k.ball(s * 31, -14, 9.5, 7, 30, 8)


static func _dog(k: Kit, muddy: bool):
	var sock := func(x: float, z: float):
		if muddy:
			k.ink(MUD, 2)
			k.pipe([Vector3(x, -11, z), Vector3(x, -4, z)], 7.4, 9, true, false)
	for x in [-8.0, 40.0]:
		k.ink(DOGD, 3)
		k.pipe([Vector3(x, -30, -12), Vector3(x, -4, -12)], 6.2, 9, true, false)
		sock.call(x, -12.0)
	k.bone = TAIL
	k.twig("M46-44Q66-58 60-84", DOG, 9.0, 0, 2.8)
	k.bone = BODY
	k.ink(DOG, 3.6)
	k.puff("M-34-36C-36-62 44-66 52-42C56-28 48-16 32-16H-22C-34-18-34-28-34-36Z", 20, 0, 7)
	k.ink(DOGD, 0)
	k.patch("M4-60C22-64 46-58 50-44C38-48 20-50 6-48C0-52 0-56 4-60Z", 0.6)
	if muddy:
		k.ink(MUD, 0)
		k.disc(26, -36, 9, 6)
		k.disc(-4, -26, 6, 4)
		k.disc(41, -29, 4, 3)
	for x in [-21.5, 26.5]:
		k.ink(DOG, 3)
		k.pipe([Vector3(x, -28, 12), Vector3(x, -4, 12)], 6.8, 10, true, false)
		if muddy:
			sock.call(x, 12.0)
		else:
			k.ball(x - 2, -2.5, 8.6, 4.6, 13, 7)
	k.ink(DOGL, 2.6)
	k.puff("M-36-42Q-30-48-26-40Q-22-46-18-38Q-13-40-12-30L-14-20H-30Q-38-28-36-42Z", 7, 14)
	k.bone = HEAD
	k.ink(DOG, 2.8)
	k.puff("M-62-80Q-62-95-54-88Q-50-98-43-88Q-38-94-33-80Z", 6, 6)
	k.ink(DOG, 3.6)
	k.puff("M-66-66C-70-88-34-94-26-76C-20-62-26-46-44-44C-58-42-64-52-66-66Z", 20, 8)
	k.col = Color(DOG).lerp(Color("e0603e"), 0.35)
	k.w = 0
	k.disc(-46, -57, 5, 3)
	k.ink("e0706a", 2.2)
	k.puff("M-74-50Q-75-35-66-36Q-59-37-62-50Z", 2.4, 18)
	k.ink(DOGL, 3)
	k.ball(-69, -56, 15.5, 11, 14, 10)
	k.ink(Kit.INK, 0)
	k.stroke("M-81-51q8 5 19 -1", 2.8)
	k.ink("3a2a26", 2)
	k.ball(-82, -61, 7, 5.4, 18, 6)
	k.ink("ffffff", 0)
	k.disc(-84, -63, 2, 1.4)
	_eye(k, -53, -70, 5.6, 6.8)
	k.ink(Kit.INK, 0)
	k.stroke("M-60-80q6-4 12-1", 2.8)
	k.ink(DOGD, 3)
	k.puff("M-38-82C-21-87-13-68-19-51C-26-49-34-58-36-66C-38-72-40-78-38-82Z", 5, 24)


static func _cat(k: Kit):
	k.bone = TAIL
	k.twig("M12-4Q30-4 30-20Q30-31 23-33", GING, 6.4, -2, 2.2)
	k.bone = BODY
	k.ink(GING, 3)
	k.puff("M-15 0C-19-14-14-28 0-28C14-28 19-14 15 0Z", 12, 0)
	k.ink(CREAM, 0)
	k.patch("M0-21C6-21 8-14 7-7C6-1 3 0 0 0C-3 0-6-1-7-7C-8-14-6-21 0-21Z")
	k.ink(GINGD, 0)
	for s in [-1, 1]:
		k.stroke("M%d-17q%d 2.4 %d-1" % [s * 14, -s * 3, -s * 6], 2.6)
		k.stroke("M%d-9q%d 2.4 %d-1" % [s * 15, -s * 3, -s * 6], 2.6)
	k.ink(CREAM, 2.2)
	for s in [-1, 1]:
		k.ball(s * 7, -1.5, 6.2, 4.2, 10, 5)
	k.bone = HEAD
	for s in [-1, 1]:
		k.ink(GING, 2.6)
		k.puff("M%f-41L%f-61L%f-49Z" % [s * 15.5, s * 13.5, s * 2.5], 2.6, 3)
		k.ink(PINK, 0)
		k.patch("M%f-45L%f-55.5L%d-49Z" % [s * 12.6, s * 12.0, s * 6])
	k.ink(GING, 3)
	k.ball(0, -37, 18, 14.5, 4, 14)
	k.ink(GINGD, 0)
	k.stroke("M-4.4-51v6", 2.4)
	k.stroke("M0-51.5v7.4", 2.4)
	k.stroke("M4.4-51v6", 2.4)
	for s in [-1, 1]:
		k.stroke("M%d-36l%d 1" % [s * 17, -s * 4], 2.0)
		k.stroke("M%d-31.5l%d 0" % [s * 16, -s * 4], 2.0)
	k.ink(CREAM, 0)
	k.disc(-3.6, -30.4, 5, 4.4)
	k.disc(3.6, -30.4, 5, 4.4)
	k.ink(PINK, 1.2)
	k.puff("M-2.8-34h5.6L0-30.8Z", 1.6, k.seat(0, -32.5) + 0.4)
	k.ink(Kit.INK, 0)
	k.stroke("M0-30.5q-2 3-4.8 1.4", 1.7)
	k.stroke("M0-30.5q2 3 4.8 1.4", 1.7)
	for s in [-1, 1]:
		_eye(k, s * 7, -39, 4.2, 5.2, 0)
		k.ink(Kit.INK, 0)
		k.shade = false
		for y in [-31.5, -28.5]:
			k.pipe([Vector3(s * 9, y, 13), Vector3(s * 21, y + (-1.6 if y < -30 else 2.0), 8)], 0.55, 4, false, false)
		k.shade = true


static func _hen(k: Kit):
	k.twig("M-6-3V1", MUST, 4, 6, 1.8)
	k.twig("M5-3V1", MUST, 4, -4, 1.8)
	k.twig("M-11 1.5h8", MUST, 3.2, 7, 1.8)
	k.twig("M1 1.5h8", MUST, 3.2, -3, 1.8)
	k.bone = TAIL
	k.ink(HEND, 2.6)
	k.puff("M15-24C24-37 33-35 29-25C38-27 38-16 30-14C36-9 28-2 17-6Z", 5, 0)
	k.bone = BODY
	k.ink(HEN, 3)
	k.puff("M-14-22C-16-34 2-34 10-26C24-24 28-6 16 0C4 4-12 2-18-6C-20-12-18-18-14-22Z", 14, 0)
	k.col = Color(HEN).lightened(0.18)
	k.w = 0
	k.patch("M-16-14C-12-10-8-4-9 0C-14-2-18-7-16-14Z")
	k.ink(HEND, 2.4)
	k.puff("M-3-17C8-21 19-14 17-5C10-2-2-5-5-10Z", 4, 12)
	k.ink("7d4428", 0)
	k.stroke("M2-12q5 2.4 11 0", 1.8)
	k.stroke("M4-8q4 1.6 9 0", 1.8)
	k.bone = HEAD
	k.ink(RED, 2)
	k.puff("M-21-39Q-22-50-16-45Q-13-52-8.5-45Q-4-49-5-38Z", 2.6, 0)
	k.puff("M-21-27Q-24-17-18.5-19Q-16-22-17-28Z", 2.4, 4)
	k.ink(HEN, 3)
	k.ball(-14, -32, 10.6, 10.6, 1, 10)
	k.ink(MUST, 2)
	k.puff("M-22-34L-33-30L-22-26.5Z", 3, 5)
	_eye(k, -15, -34, 3.6, 4.4, -0.8)


static func _frog(k: Kit):
	for s in [-1, 1]:
		k.ink(FROGD, 2.6)
		k.ball(s * 20, -5, 10.5, 7.6, -2, 9)
	k.ink(FROG, 3)
	k.puff("M-24 0C-28-17-14-27 0-27C14-27 28-17 24 0Z", 14, 0)
	k.ink(FROGL, 0)
	k.patch("M-13-3C-12-9-6-11 0-11C6-11 12-9 13-3C10 0-10 0-13-3Z")
	k.ink(FROGD, 0)
	k.disc(-17, -12, 2.6, 2.2)
	k.disc(17.5, -14, 2.2, 2)
	k.disc(13, -21, 1.8, 1.6)
	for s in [-1, 1]:
		k.ink(FROG, 2.2)
		k.ball(s * 9, -1, 6.6, 3.4, 11, 6)
		k.ball(s * 24, -0.5, 7, 3, 4, 5)
	k.bone = HEAD
	for s in [-1, 1]:
		k.ink(FROG, 2.6)
		k.ball(s * 11, -27, 8.6, 8.6, 2, 8)
	k.bone = BODY
	k.ink(Kit.INK, 0)
	k.stroke("M-13-17.5Q0-9 13-17.5", 2.5)
	k.col = Color(FROG).lerp(Color("e0603e"), 0.35)
	k.disc(-17, -17, 3.6, 2.2)
	k.disc(17, -17, 3.6, 2.2)
	k.bone = HEAD
	for s in [-1, 1]:
		_eye(k, s * 11, -28.4, 5.8, 6.0, s * 0.5, -1.2)


static func _crab(k: Kit):
	for s in [-1, 1]:
		k.twig("M%d-6L%d 1" % [s * 14, s * 27], CRAB, 4.2, 2, 1.8)
		k.twig("M%d-10L%d-6" % [s * 16, s * 32], CRAB, 4.2, -2, 1.8)
		k.twig("M%d-3L%d 4" % [s * 13, s * 22], CRAB, 4.2, 6, 1.8)
		k.bone = LEFT if s < 0 else RIGHT
		k.twig("M%d-16L%d-29" % [s * 14, s * 25], CRAB, 5.4, 2, 2)
		k.ink(CRAB, 2.6)
		k.puff("M-30-29C-42-33-43-48-31-48L-26-40L-21-46C-15-41-20-29-30-29Z", 6, 3, 0, s > 0)
		k.bone = BODY
	k.ink(CRAB, 3)
	k.ball(0, -10, 23, 13.5, 0, 14)
	k.col = Color(CRAB).lightened(0.22)
	k.w = 0
	k.patch("M-17-13C-14-20-6-22 0-22C6-22 14-20 17-13C10-17-10-17-17-13Z")
	k.ink(CRABD, 0)
	k.disc(-11, -4, 2, 1.6)
	k.disc(11, -4, 2, 1.6)
	k.disc(14.5, -8, 1.5, 1.3)
	k.ink(Kit.INK, 0)
	k.stroke("M-7-9Q0-3 7-9", 2.3)
	k.bone = HEAD
	for s in [-1, 1]:
		k.twig("M%d-20V-30" % [s * 6], CRAB, 4.4, 3, 2)
		k.tops = [func(_x, _y): return 5.0]
		_eye(k, s * 6.4, -32.5, 5.8, 6.2, s * 0.4)


# ---------------------------------------------------------------- the places

static func _oval(y: float, rx: float, rz: float, z := 0.0, seg := 22) -> Array:
	var out := []
	for i in seg:
		out.append(Vector3(cos(TAU * i / seg) * rx, y, z + sin(TAU * i / seg) * rz))
	return out


## A tin bath. Any animal can sit in it.
static func _tub(k: Kit):
	var deep := 0.62
	k.ink(TUB, 3.6)
	k.loft([_oval(-16, 67, 67 * deep), _oval(0, 63, 63 * deep), _oval(18, 58, 58 * deep), _oval(30, 53, 53 * deep), _oval(35, 47, 47 * deep)], false, true)
	k.ink("bfe3e6", 0)
	k.shade = false
	k.pool(0, -13, 64, 64 * deep)
	k.shade = true
	k.ink(TUBL, 3)
	k.hoop(0, -17, 67, 67 * deep, 4.2)
	k.ink(TUBD, 1.4)
	k.hoop(0, 6, 62.4, 62.4 * deep, 1.9, 22, 5)
	k.hoop(0, 22, 57.4, 57.4 * deep, 1.9, 22, 5)
	for s in [-1, 1]:
		k.twig("M%d-8Q%d-10 %d 0Q%d 8 %d 6" % [s * 64, s * 80, s * 79, s * 76, s * 62], TUBL, 5, 0, 2.4)
	k.bone = BOB
	k.ink("ffffff", 2.2)
	for p in [[-46, 14, 10], [-30, 24, 9], [-14, 30, 8], [16, 30, 8], [33, 23, 9.5], [48, 13, 10], [-54, -2, 7], [55, -3, 7], [0, 33, 6]]:
		k.ball(p[0], -14, p[2], p[2] * 0.85, p[1], p[2], 0, 10)


## A puddle lies flat on the sand, so this one is seen from above: x right, y towards you
static func _mud(k: Kit):
	k.ink(MUD, 3.6)
	var rings := []
	for r in [[1.0, 0.0], [0.97, 4.0], [0.90, 5.5]]:
		var row := []
		for i in 28:
			var a := TAU * i / 28
			var b: float = r[0] * (1.0 + 0.045 * sin(a * 3.0 + 1.0) + 0.03 * sin(a * 5.0))
			row.append(Vector3(cos(a) * 108 * b, sin(a) * 45 * b, r[1]))
		rings.append(row)
	k.loft(rings, false, true)
	k.shade = false
	k.tops = [func(_x, _y): return 5.5]
	k.ink(MUDL, 0)
	k.disc(-44, -18, 30, 8, -6)
	k.disc(62, -14, 20, 6, 5)
	k.disc(-70, 8, 12, 4)
	k.ink(MUDD, 0)
	for p in ["M-88 8q12-6 24 0", "M-30 26q14-6 28 0", "M44 22q12-6 24 0", "M20-28q10-5 20 0", "M74 2q9-5 18 0"]:
		k.stroke(p, 3.4)
	k.shade = true
	k.ink(MUD, 1.8)
	for p in [[-102, -36, 5.5], [-86, -47, 3.6], [84, -42, 5], [104, -30, 3.4], [-70, 50, 4], [92, 40, 5]]:
		k.ball(p[0], p[1], p[2], p[2], 1, p[2] * 0.7)


static func _hut(k: Kit):
	k.ink("dca277", 3.4)
	k.box(-38, -46, 76, 48, -24, 24)
	k.ink("c48d62", 0)
	for y in [-34, -20, -6]:
		k.stroke("M-37 %dH37" % y, 2.8)
	k.ink("6b231b", 2.6)
	k.prism("M-12 2V-26Q0-35 12-26V2Z", 22, 26)
	k.ink(MUST, 0)
	k.disc(7, -13, 1.8, 1.8)
	k.ink("fbe3a0", 2.4)
	k.prism([Vector2(18, -34), Vector2(34, -34), Vector2(34, -19), Vector2(18, -19)], 22, 26)
	k.ink(Kit.INK, 0)
	k.stroke("M26-34V-19", 1.8)
	k.stroke("M18-26.5H34", 1.8)
	# a deep thatched roof
	var ring := func(y: float, rx: float, rz: float) -> Array:
		var out := []
		for i in 24:
			var a := TAU * i / 24
			out.append(Vector3(signf(cos(a)) * pow(absf(cos(a)), 0.62) * rx, y, signf(sin(a)) * pow(absf(sin(a)), 0.62) * rz))
		return out
	k.ink(MUST, 3.6)
	k.loft([ring.call(-34, 52, 32), ring.call(-39, 58, 38), ring.call(-46, 54, 35), ring.call(-66, 40, 24), ring.call(-86, 25, 13), ring.call(-95, 16, 7), ring.call(-98, 9, 3)], true, true)
	k.tops.append(func(x: float, y: float) -> float:
		if y < -96 or y > -38:
			return -INF
		var u := (y + 96.0) / 56.0
		var rx := lerpf(15, 58, u)
		return lerpf(6, 38, u) * pow(maxf(0.0, 1.0 - pow(absf(x / rx), 3.2)), 0.31) + 0.6 if absf(x) < rx else -INF)
	k.ink("d09a35", 0)
	k.patch("M14-93L50-42Q32-38 14-37Q26-62 10-93Z")
	k.ink("b37f28", 0)
	for p in ["M-40-54l5 9", "M-22-72l4 11", "M4-60l-3 12", "M28-62l5 10", "M-4-86l2 10", "M-14-52l1 8", "M16-78l4 9", "M38-52l5 7", "M-32-64l4 8"]:
		k.stroke(p, 2.8)


static func _rock(k: Kit):
	k.ink("9a92ad", 3.6)
	k.puff("M-50 4C-58-30-40-70-10-84C14-96 46-80 52-46C58-20 54-2 46 4Z", 32, 0, 9)
	k.ink("857d9b", 0)
	k.patch("M14-90C40-84 54-60 52-40C56-18 54-2 46 4H10C30-20 30-60 14-90Z", 0.4)
	k.ink("b3abc6", 0)
	k.stroke("M-34-48C-30-62-18-73-6-76", 8, 0.4, true)
	k.ink("6d658a", 0)
	for p in ["M-44-38q12 4 24-1", "M-38-20q16 4 32-1", "M18-56q10 4 22 0", "M22-28q12 4 24 0"]:
		k.stroke(p, 3.2, 0.6, true)
	k.ink("6f8c78", 2)
	k.puff("M-47 5C-49-8-38-10-33-3C-29-12-14-9-14 5Z", 6, 20)


static func _bush(k: Kit, x: float, y: float, s: float):
	var b := Kit.new()
	b.ink("6b8f5c", 3)
	b.puff("M-30 4C-42 2-40-18-26-18C-24-34 0-36 4-22C14-32 34-22 26-8C38-4 32 8 22 6Z", 12, 0)
	b.ink("4d6f52", 0)
	b.patch("M4-20C14-30 32-22 25-8C36-4 30 6 22 5H4C14-4 12-14 4-20Z")
	b.stroke("M-22-8l5 4 5-4", 2.6)
	b.stroke("M-6 0l4 3 4-3", 2.6)
	b.shade = false
	for p in [[-20, -14], [-1, -24], [16, -11], [-8, -10]]:
		b.ink(CREAM, 1.4)
		b.ball(p[0], p[1], 4.2, 4.2, b.seat(p[0], p[1]), 2, 0, 8)
		b.ink(MUST, 0)
		b.disc(p[0], p[1], 1.6, 1.6)
	k.add(b, x, y, 0, s)


static func _palm(k: Kit, x: float, y: float, s: float, flip: bool):
	var b := Kit.new()
	var f := -1.0 if flip else 1.0
	var pts := []
	var rs := []
	for i in 7:
		var t := i / 6.0
		pts.append(Vector3((1.0 - cos(t * 1.4)) * 22 * f, -t * 112, 0))
		rs.append(lerpf(8.5, 5.0, t))
	b.ink("9a6640", 3)
	b.pipe(pts, rs, 9, false)
	b.ink("6e4a2e", 0)
	for i in range(1, 7):
		var p: Vector3 = pts[i].lerp(pts[i - 1], 0.45)
		b.stroke("M%f %fq7 4 14 0" % [p.x - 7, p.y], 2.8)
	var top: Vector3 = pts[-1]
	b.bone = HEAD
	var i := 0
	for l in [[-2.9, 58, 20, -8], [-0.25, 58, 20, -8], [-1.6, 48, -6, -4], [-2.3, 56, 8, 4], [-0.85, 56, 8, 4], [1.0, 44, 18, 12], [2.14, 44, 18, 12]]:
		var a: float = l[0] if not flip else PI - l[0]
		var tip := Vector2(top.x + cos(a) * l[1], top.y + sin(a) * l[1] * 0.55 + l[2])
		var from := Vector2(top.x, top.y)
		var side := (tip - from).orthogonal().normalized() * 11.0
		var mid := (from + tip) / 2 + Vector2(0, -9)
		var one := []
		for t in 7:
			one.append(from.bezier_interpolate(mid + side, mid + side, tip, t / 6.0))
		for t in range(5, 0, -1):
			one.append(from.bezier_interpolate(mid - side, mid - side, tip, t / 6.0))
		b.ink("7fa863" if i % 2 else "5f8a5a", 2.6)
		b.tops = []
		b.puff(one, 3.4, l[3], 6)
		b.ink("3d5a48", 0)
		b.stroke([from, from.bezier_interpolate(mid, mid, tip, 0.35), from.bezier_interpolate(mid, mid, tip, 0.7), tip], 2.4, 0.3, true)
		i += 1
	b.ink("5a3a28", 2)
	b.ball(top.x - 7, top.y + 7, 7, 7, 14)
	b.ball(top.x + 7, top.y + 9, 7, 7, 13)
	k.add(b, x, y, 0, s)


static func _palms(k: Kit):
	_palm(k, -20, 4, 0.92, true)
	_palm(k, 26, -4, 0.76, false)
	_bush(k, 2, 8, 0.6)


## What's under the clouds that don't hide the X, besides palms
static func _rocks(k: Kit):
	var r := make("rock")
	k.add(r, -30, 4, 0, 0.85)
	_bush(k, 56, 6, 0.95)


static func _hill(k: Kit):
	k.cut = func(_x, y, _z): return y > 9.0
	k.ink("8fb070", 3.4)
	k.ball(0, 8, 112, 104, 0, 34, 0, 30)
	k.cut = Callable()
	k.ink("77985f", 0)
	k.patch("M30-88C70-78 100-44 106 0Q80 6 40 6C68-24 60-62 30-88Z", 0.4, 11)
	k.ink("a9c588", 0)
	k.stroke("M-84-28C-70-56-44-78-18-86", 9, 0.4, true, 8)
	k.ink("557457", 0)
	for p in [[-80, -10], [-50, -30], [58, -30], [86, -8], [-20, -6], [30, -8]]:
		k.stroke("M%d %dl3-8 4 7 4-9 3 10" % [p[0] - 7, p[1]], 2.8, 0.6)


## The X itself, painted on two crossed planks
static func _xmark(k: Kit):
	k.ink(RED, 4.2)
	k.puff("M-33-24L-24-33L0-9L24-33L33-24L9 0L33 24L24 33L0 9L-24 33L-33 24L-9 0Z", 7, 0, 5)
	k.ink("e8806a", 0)
	k.stroke("M-24-27L-6-9", 3.6, 0.4, true)
	k.stroke("M27-24L12-9", 3.6, 0.4, true)


static func _shoal(k: Kit):
	for p in [[-26, -10, 21], [18, -20, 17], [30, 16, 22], [-14, 26, 17], [-42, 18, 11]]:
		var r: float = p[2]
		k.ink("9a92ad", 3)
		k.puff("M%f %fC%f %f %f %f %f %fZ" % [p[0] - r, p[1] + 2, p[0] - r, p[1] - r * 1.3, p[0] + r * 0.9, p[1] - r * 1.4, p[0] + r, p[1] + 2], r * 0.6, p[1] * 0.4)
		k.ink("b3abc6", 0)
		k.stroke("M%f %fq%f-%f %f-%f" % [p[0] - r * 0.5, p[1] - r * 0.4, r * 0.3, r * 0.3, r * 0.7, r * 0.3], 3, 0.3, true)


static func star(r: float, q: float, points := 5, x := 0.0, y := 0.0) -> Array:
	var out := []
	for i in points * 2:
		var a := -PI / 2 + PI * i / points
		out.append(Vector2(x + cos(a) * (r if i % 2 == 0 else q), y + sin(a) * (r if i % 2 == 0 else q)))
	return out


static func _starfish(k: Kit):
	k.ink("e0886a", 2.2)
	k.puff(star(13, 6), 4, 0, 3)
	k.ink("f3b79c", 0)
	for i in 5:
		var a := -PI / 2 + TAU * i / 5
		k.disc(cos(a) * 6, sin(a) * 6, 1.3, 1.3)
	k.ink(CREAM, 1.8)
	k.ball(26, 9, 6, 4.4, 0, 3)


# ---------------------------------------------------------------- treasure, 80 units across

static func _coin(k: Kit, x: float, y: float, z: float, r: float, tilt := 0.0, plain := false):
	var c := Kit.new()
	c.ink(MUST, 2.4)
	c.prism(Kit.ring(0, 0, r, r, 0, 12 if plain else 18), -r * 0.16, r * 0.16)
	c.shade = false
	c.tops = [func(_a, _b): return r * 0.16]
	c.two = not plain
	c.ink("c9902f", 0)
	c.disc(0, 0, r * 0.74, r * 0.74)
	c.ink("f6d36b", 0)
	c.disc(0, 0, r * 0.62, r * 0.62, 0, 0.1)
	if not plain:
		c.ink("c9902f", 0)
		c.patch(star(r * 0.42, r * 0.19), 0.2, r * 0.3)
	if tilt:
		var b := Basis(Vector3.RIGHT, -tilt)
		for i in c.v.size():
			c.v[i] = b * c.v[i]
			c.n[i] = b * c.n[i]
	k.add(c, x, y, z)


static func _pot(k: Kit):
	k.ink("4a3226", 3)
	for s in [-1, 1]:
		k.pipe([Vector3(s * 18, 22, 12), Vector3(s * 21, 31, 14)], 4, 7, true, false)
	k.pipe([Vector3(0, 24, -14), Vector3(0, 31, -16)], 4, 7, true, false)
	k.ink("63422f", 3.4)
	k.loft([_oval(-6, 27, 26), _oval(2, 31, 30), _oval(12, 30, 29), _oval(21, 22, 21), _oval(28, 9, 9)], false, true)
	k.ink(MUST, 2.4)
	k.ball(0, -10, 24, 12, 0, 22)
	for p in [[-14, -19, 6], [3, -23, 2], [15, -17, 8], [-4, -15, 16], [17, -22, -8], [-18, -20, -8], [8, -13, 18], [-13, -12, 16]]:
		_coin(k, p[0], p[1], p[2], 8.5, 0.6, true)
	k.ink("7a5236", 3)
	k.hoop(0, -5, 28, 27, 4.4)
	k.ink("8d6446", 0)
	k.tops = [func(x: float, y: float) -> float: return 30.0 * sqrt(maxf(0.0, 1.0 - x * x / 961.0)) * lerpf(1.0, 0.8, clampf((y - 12) / 14, 0, 1))]
	k.stroke("M-20 5C-20 12-16 18-11 21", 4, 0, true)


static func _cup(k: Kit):
	for s in [-1, 1]:
		k.twig("M%d-22C%d-26 %d 0 %d 2" % [s * 20, s * 42, s * 36, s * 13], MUST, 6, 0, 2.6)
	k.ink("c9902f", 2.8)
	k.loft([_oval(7, 4.5, 4.5), _oval(16, 4, 4), _oval(20, 7, 7), _oval(25, 14, 13)], false, true)
	k.loft([_oval(24, 15, 14), _oval(31, 16, 15)], true, true)
	k.ink(MUST, 3.4)
	k.loft([_oval(-28, 23, 21), _oval(-18, 22, 20), _oval(-6, 17, 15.5), _oval(3, 10, 9), _oval(8, 4, 4)], false, true)
	k.ink("b37f28", 0)
	k.shade = false
	k.pool(0, -26, 21, 19)
	k.shade = true
	k.ink("f6d36b", 2.6)
	k.hoop(0, -28, 22.5, 20.5, 2.6)
	k.tops = [func(x: float, y: float) -> float:
		var r := lerpf(20.0, 15.0, clampf((y + 20) / 16, 0, 1)) if y < -4 else lerpf(15.0, 8.0, clampf((y + 4) / 8, 0, 1))
		return r * sqrt(maxf(0.05, 1.0 - x * x / (r * r * 1.21)))]
	k.ink("f6e3a0", 0)
	k.stroke("M-15-21C-14-11-10-5-6-2", 4, 0, true)
	k.ink(RED, 1.8)
	k.puff("M0-20L6-12.5L0-5L-6-12.5Z", 2.6, 17)


static func _bag(k: Kit):
	k.ink("d8b679", 3.4)
	k.puff("M-8-18C-35-6-33 28 0 28C33 28 35-6 8-18Z", 22, 0)
	k.ink("c49a5e", 0)
	k.patch("M12-12C28 0 26 24 4 27C22 22 24 4 12-12Z")
	k.ink("d8b679", 2.8)
	k.puff("M-10-17L-18-35L-5-28L0-37L5-28L18-35L10-17Z", 8, 0)
	k.ink(RED, 2.2)
	k.hoop(0, -17, 11, 9, 3.2, 16)
	k.twig("M4-15Q12-10 14-3", RED, 4, 10, 1.8)
	k.ink(MUST, 2.6)
	k.ball(0, 7, 12, 12, 18, 7)
	k.ink("c9902f", 0)
	k.patch(star(7.6, 3.4, 5, 0, 7.4))


static func _chest(k: Kit, open := false):
	k.ink("9a6a42", 3.4)
	if open:
		# four sides, so that you can see in
		k.box(-32, -6, 64, 32, 14, 19)
		k.box(-32, -6, 64, 32, -19, -14)
		k.box(-32, -6, 5, 32, -19, 19)
		k.box(27, -6, 5, 32, -19, 19)
		k.ink(MUST, 2.2)
		k.ball(0, 2, 26, 12, 0, 14)
		for p in [[-15, -8, 6], [0, -11, 8], [15, -8, 5], [-7, -10, -5], [9, -11, -4], [-19, -7, -7], [20, -7, -6], [2, -8, 12]]:
			_coin(k, p[0], p[1], p[2], 8, 0.6, true)
		k.ink(CREAM, 2)
		k.ball(-9, -11, 4, 4, 13)
		k.ink("5b8fc9", 2)
		k.ball(11, -12, 4.6, 4.6, 12)
	else:
		k.box(-32, -6, 64, 32, -19, 19)
	k.tops = [func(_x, _y): return 19.0]
	k.ink("7f5434", 0)
	k.stroke("M-31 6H31", 2.8)
	k.stroke("M-31 16H31", 2.8)
	k.ink(MUST, 2)
	for x in [-24, 16]:
		k.box(x, -6, 8, 32.5, 17, 21)
	if open:
		k.ink("f6d36b", 2.2)
		k.box(-7, -5, 14, 12, 18, 22)


static func _lid(k: Kit):
	var half := func(x0: float, x1: float, r: float) -> Array:
		var rows := []
		for x in [x0, x1]:
			var row := []
			for i in 13:
				var a := PI * i / 12
				row.append(Vector3(x, -6 - sin(a) * r * 1.02, cos(a) * r))
			rows.append(row)
		return rows
	k.ink("a8784c", 3.4)
	k.loft(half.call(-34, 34, 20), true, true)
	k.ink(MUST, 2)
	k.loft(half.call(-24, -16, 21.8), true, true)
	k.loft(half.call(16, 24, 21.8), true, true)
	k.ink("f6d36b", 2.4)
	k.box(-7, -13, 14, 15, 17, 22.5)
	k.ink(Kit.INK, 0)
	k.tops = [func(_x, _y): return 22.5]
	k.disc(0, -6, 2.8, 2.8)


static func _pile(k: Kit):
	k.ink("c9902f", 2.6)
	k.ball(0, 20, 33, 12, 0, 22)
	for p in [[-19, 14, 10], [0, 18, 18], [19, 14, 10], [-10, 5, 2], [10, 5, 4], [0, -5, 0], [-24, 9, -6], [24, 9, -6], [1, 7, 13]]:
		_coin(k, p[0], p[1], p[2], 11, 0.5, true)
