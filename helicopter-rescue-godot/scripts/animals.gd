extends RefCounted
## Every animal, in the old game's -50..50 box (y down, feet at about 46), made solid. One builder serves several animals,
## as it did there: a fox cub, an arctic fox and a fennec are the same shape in other colours and ears.

const Kit := preload("res://scripts/kit.gd")

const BODY := 0
const PAW := 1
const EYES := 2
const PUPILS := 3
const WORRY := 4
const JOY := 5
const HEAD := 6

const RED := "cf4a2f"
const CREAM := "fbf0d6"
const MUST := "e8b33a"
const TEAL := "2f7470"
const DK := "3b2723"
const EW := "fffaf0"
const BILL := "e0782a"
const LIP := "6b231b"

## name: what it's called.  cry: its sound.  eye: [x, y, rx, ry] of the right eye.  my: the mouth.  neck: what the head
## turns round.  paw: the shoulder, and the paw's tip.  hang: where the hook is when it hangs from the line.
const WHO := {
	bunny = {name = "bunny", cry = "squeak", eye = [5, -18, 4.8, 6.6], my = -3, neck = [0, -4], paw = [12, 9, 21, -7], hang = [15, -58]},
	fox = {name = "fox cub", cry = "yip", eye = [5.2, -19, 5, 6.6], my = -3.5, neck = [0, -2], paw = [12, 9, 21, -7], hang = [15, -48]},
	deer = {name = "baby deer", cry = "bleat", eye = [4.8, -20, 4.6, 6.4], my = -5.5, neck = [0, -5], paw = [14, 13, 26, -4], hang = [16, -42]},
	hedgehog = {name = "hedgehog", cry = "snuffle", eye = [5, 6, 4.6, 6.2], my = 21, neck = [0, 30], paw = [13, 21, 23, 7], hang = [18, -34]},
	duckling = {name = "duckling", cry = "peep", eye = [5, -16, 4.6, 6.2], my = 3, neck = [0, 2], paw = [13, 13, 25, -5], hang = [17, -46]},
	bear = {name = "bear cub", cry = "growl", eye = [5.2, -18, 4.8, 6.4], my = -2.5, neck = [0, -1], paw = [12.5, 9, 22, -7], hang = [16, -44]},
	owl = {name = "baby owl", cry = "hoot", eye = [7.5, -7, 6.3, 7.8], my = 10.5, neck = [0, 20], paw = [18, 0, 31, -27], hang = [22, -54]},
	arcticFox = {name = "arctic fox cub", cry = "yip", eye = [5.2, -19, 5, 6.6], my = -3.5, neck = [0, -2], paw = [12, 9, 21, -7], hang = [15, -46]},
	polarBear = {name = "polar bear cub", cry = "grr", eye = [5.2, -18, 4.8, 6.4], my = -2.5, neck = [0, -1], paw = [12.5, 9, 22, -7], hang = [16, -44]},
	seal = {name = "seal pup", cry = "arf", eye = [6, -15, 4.8, 6.4], my = 1.5, neck = [0, 4], paw = [16, 12, 27, -7], hang = [19, -42]},
	penguin = {name = "penguin", cry = "squawk", eye = [5.5, -20, 4.6, 6.2], my = 0, neck = [0, 10], paw = [18, -1, 31, -27], hang = [22, -52]},
	snowyOwl = {name = "snowy owlet", cry = "hoot", eye = [7.5, -7, 6.3, 7.8], my = 10.5, neck = [0, 20], paw = [18, 0, 31, -27], hang = [22, -54]},
	reindeer = {name = "reindeer calf", cry = "grunt", eye = [4.8, -20, 4.6, 6.4], my = -5.5, neck = [0, -5], paw = [14, 13, 26, -4], hang = [22, -46]},
	fennec = {name = "fennec fox cub", cry = "yap", eye = [5.2, -19, 5, 6.6], my = -3.5, neck = [0, -2], paw = [12, 9, 21, -7], hang = [15, -54]},
	meerkat = {name = "meerkat", cry = "chirp", eye = [5, -22, 4.2, 5.8], my = -8.5, neck = [0, -5], paw = [10, 8, 20, -5], hang = [14, -48]},
	camel = {name = "baby camel", cry = "moan", eye = [4.8, -22, 4.6, 6.2], my = -2.5, neck = [0, -4], paw = [14, 13, 26, -4], hang = [16, -48]},
	tortoise = {name = "tortoise", cry = "hum", eye = [5, -17, 4.4, 5.8], my = -5.5, neck = [0, -3], paw = [21, 22, 33, 5], hang = [18, -38]},
	jackrabbit = {name = "jackrabbit", cry = "squeak", eye = [5, -18, 4.8, 6.6], my = -3, neck = [0, -4], paw = [12, 9, 21, -7], hang = [17, -58]},
	lizard = {name = "little lizard", cry = "click", eye = [7, -18, 5, 6.6], my = -6, neck = [0, -1], paw = [10, 8, 21, -10], hang = [17, -44]},
	reindeerBell = {name = "reindeer calf", cry = "grunt", eye = [4.8, -20, 4.6, 6.4], my = -5.5, neck = [0, -5], paw = [14, 13, 26, -4], hang = [22, -46]},
	robin = {name = "robin", cry = "tweet", eye = [6, -9, 4.6, 6.2], my = 6, neck = [0, 16], paw = [17, 0, 31, -22], hang = [20, -42]},
	penguinScarf = {name = "penguin", cry = "squawk", eye = [5.5, -20, 4.6, 6.2], my = 0, neck = [0, 10], paw = [18, -1, 31, -27], hang = [22, -52]},
	bunnyHat = {name = "bunny", cry = "squeak", eye = [5, -18, 4.8, 6.6], my = -3, neck = [0, -4], paw = [12, 9, 21, -7], hang = [16, -62]},
	polarBearGift = {name = "polar bear cub", cry = "grr", eye = [5.2, -18, 4.8, 6.4], my = -2.5, neck = [0, -1], paw = [12.5, 9, 22, -7], hang = [16, -44]}}


static func make(id: String) -> Kit:
	var k := Kit.new()
	var fur := ""
	match id:
		"bunny": fur = _bunny(k)
		"jackrabbit": fur = _bunny(k, "c4a27a", "efe0c4", "d9968a", true)
		"bunnyHat": fur = _bunny(k, "d6c8ae", "f5ecd8", "d68f84", false, RED)
		"fox": fur = _fox(k)
		"arcticFox": fur = _fox(k, "f1ece2", "fffdf7", "d8d0c3", "arctic", "a99aa2", "d8d0c3")
		"fennec": fur = _fox(k, "e2b87b", "f7e8c8", "c99a5e", "fennec", "e7a58b", "c99a5e")
		"deer": fur = _deer(k)
		"reindeer": fur = _deer(k, "9a6c4a", "eadbc0", false, true)
		"reindeerBell": fur = _deer(k, "9a6c4a", "eadbc0", false, true, true)
		"bear": fur = _bear(k)
		"polarBear": fur = _bear(k, "f3ecdb", "e0d4bb")
		"polarBearGift": fur = _bear(k, "f3ecdb", "e0d4bb", TEAL)
		"owl": fur = _owl(k)
		"snowyOwl": fur = _owl(k, "efebe1", "fdfbf4", "e2dccd", "6b5f55", "857a6e")
		"penguin": fur = _penguin(k)
		"penguinScarf": fur = _penguin(k, true)
		"hedgehog": fur = _hedgehog(k)
		"duckling": fur = _duckling(k)
		"seal": fur = _seal(k)
		"meerkat": fur = _meerkat(k)
		"camel": fur = _camel(k)
		"tortoise": fur = _tortoise(k)
		"lizard": fur = _lizard(k)
		"robin": fur = _robin(k)
	_face(k, WHO[id], Color(fur))
	return k


## The two faces: worried while it waits (brows up in the middle, a little "oo", a drop of sweat), then delighted (happy
## shut eyes and a big grin). They're parts of their own, so either can shrink away to nothing.
static func _face(k: Kit, a: Dictionary, fur: Color):
	var ex: float = a.eye[0]
	var ey: float = a.eye[1]
	var rx: float = a.eye[2]
	var ry: float = a.eye[3]
	var my: float = a.my
	k.bend = []
	k.shade = false
	k.two = false
	var bare := k.tops.duplicate()
	# happy
	k.bone = JOY
	for s: int in [-1, 1]:
		var x := s * ex
		k.ink(fur.lerp(Color("e0603e"), 0.42), 0)
		k.disc(s * (ex + rx * 0.75), ey + ry * 0.98, 3.7, 2.3)
		k.ink(Kit.INK, 0)
		k.brush(x - rx * 0.88, ey + 1.8, x + rx * 0.88, ey + 1.8, 4.7, 3.3)
		k.brush(x - rx - 0.5, ey - ry - 2.6, x + rx + 0.5, ey - ry - 2.6, 3.5, 2.4)
	var mouth := "M-8.5 %f Q0 %f 8.5 %f Q7.5 %f 0 %f Q-7.5 %f -8.5 %f Z" % [my - 2, my + 0.5, my - 2, my + 9.5, my + 9.5, my + 9.5, my - 2]
	var z := -INF
	for p in [Vector2(0, my - 1), Vector2(0, my + 4), Vector2(0, my + 8), Vector2(5, my + 1), Vector2(-5, my + 1)]:
		z = maxf(z, k.seat(p.x, p.y))
	k.ink(LIP, 2.2)
	k.puff(mouth, 0.9, z + 0.5)
	k.ink("e0706a", 0)
	k.disc(0, my + 6.6, 4.3, 2.4)
	# worried
	k.tops = bare.duplicate()
	k.bone = WORRY
	for s: int in [-1, 1]:
		k.ink(Kit.INK, 0)
		k.brush(s * ex + s * (rx + 1.5), ey - ry - 1.5, s * ex - s * (rx - 1.5), ey - ry - 7, 1.2, 2.7)
	z = maxf(k.seat(0, my), k.seat(0, my + 2.5))
	k.ink(LIP, 1.8)
	k.ball(0, my, 2.7, 3.2, z, 1.0)
	k.ink("bfe3e6", 1.2)
	k.puff("M%f %f q-3.2 5 0 7.4 q3.2 -2.4 0 -7.4 Z" % [ex + rx + 4, ey - ry + 1], 1.2, maxf(3.0, k.seat(ex + rx + 2, ey - ry + 5)) + 1.5)
	# the eyes, open
	k.tops = bare.duplicate()
	k.bone = EYES
	k.ink(EW, 2.2)
	z = maxf(k.seat(ex, ey), k.seat(ex - rx * 0.6, ey)) + 0.3
	for s: int in [-1, 1]:
		k.ball(s * ex, ey, rx, ry, z, 2.4, 0.0, 14)
	k.bone = PUPILS
	for s: int in [-1, 1]:
		k.ink(Kit.INK, 0)
		k.disc(s * ex - s, ey - 1.6, rx * 0.52, ry * 0.56, 0, 0.2)
		k.ink("ffffff", 0)
		k.disc(s * ex - s + 1.1, ey - 3.6, rx * 0.22, rx * 0.22, 0, 0.3)
	k.shade = true


static func _legs(k: Kit, colour, thick := 6.0, top := 28.0, feet = null):
	for s: int in [-1, 1]:
		k.bend = [s * 8.0, top - 4.0, 24.0]
		k.ink(colour, 2.6)
		k.pipe([Vector3(s * (5 + thick / 2), top + 2, 0), Vector3(s * (5 + thick / 2), 42, 0)], thick / 2, 7, false, false)
		k.ink(feet if feet else colour, 2.6)
		k.ball(s * 8.5, 44.6, 7.2, 3.6, 4.0, 8.0)
	k.bend = []


## The body: a pear with a pale tummy
static func _pear(k: Kit, colour, t: float, b: float, r: float, weight := 3.4):
	k.ink(colour, weight)
	k.turn("M0 %f C%f %f %f %f %f %f C%f %f %f %f 0 %f C%f %f %f %f %f %f C%f %f %f %f 0 %f Z" % [t, r * 0.8, t, r, t + 12, r - 0.5, b - 12, r - 1, b - 2, r * 0.45, b, b,
		-r * 0.45, b, -r + 1, b - 2, -r + 0.5, b - 12, -r, t + 12, -r * 0.8, t, t], 0.9)


static func _bunny(k: Kit, B := "d6c8ae", L := "f5ecd8", P := "d68f84", jack := false, hat := "") -> String:
	k.ink(L, 3.0)
	k.ball(-12, 32, 5.5, 5.5, -9)
	_legs(k, B)
	k.ink(B, 2.8)
	k.ball(-12.5, 16, 3.6, 9, 3, 3.6, 18)
	_pear(k, B, 2, 38, 13)
	k.ink(L, 0)
	k.patch("M0 11C5.5 11 7.5 18 7 26C6.5 33 3.5 35 0 35C-3.5 35 -6.5 33 -7 26C-7.5 18 -5.5 11 0 11Z")
	k.bone = HEAD
	var ear := func(shape: Array, inner: Array):
		k.bend = [0, -24, 34]
		k.ink(B, 3.0)
		k.puff(shape, 3.0, 0.5, 4.0)
		k.ink(P, 0)
		k.patch(inner)
	if jack or hat:
		for s: int in [-1, 1]:
			var y := -52.0 if hat else -41.0
			var at := Vector2(s * 8, -40)
			ear.call(Kit.around(Kit.ring(s * 8, y, 4.6 if hat else 5.7, 11 if hat else 19.5, 0, 14), s * 14, at), Kit.around(Kit.ring(s * 8, y, 2.0 if hat else 2.6, 7.5 if hat else 14.5, 0, 10), s * 14, at))
			if jack:
				k.ink(DK, 0)
				k.patch(Kit.around(Kit.outline("M%f -51Q%f -64 %f -51Q%f -54 %f -51Z" % [s * 8 - 5.2, s * 8, s * 8 + 5.2, s * 8, s * 8 - 5.2])[0], s * 14, at), 0.2)
	else:
		ear.call(Kit.around(Kit.ring(-6, -37, 5.2, 15.5, 0, 14), -10, Vector2(-6, -36)), Kit.around(Kit.ring(-6, -36, 2.4, 11.5, 0, 10), -10, Vector2(-6, -35)))
		ear.call(Kit.outline("M4 -22C7 -38 14 -48 22 -46C27 -44 22 -35 11 -20Z")[0], Kit.outline("M8 -27C11 -37 15 -42 20 -43C22 -41 18 -34 11 -25Z")[0])
	k.bend = []
	k.ink(B, 3.4)
	k.ball(0, -15, 13, 12.5, 4, 12)
	k.ink(L, 0)
	k.ball(0, -7.5, 7.8, 5.2, 11.5, 5)
	k.ink(P, 1.2)
	k.puff("M-2.8 -11.2h5.6l-2.8 3.2z", 1.2, k.seat(0, -10) + 0.1, 1.4)
	if hat:
		k.bone = HEAD
		k.ink(hat, 3.0)
		k.puff("M-14.5 -25C-15 -36 -7 -41 0 -41C9 -41 17 -37 21 -30L15 -25Z", 13, 3)
		k.ink(CREAM, 0)
		for l in ["M-8 -38l3 5", "M0 -40l2 6", "M8 -39l1 6"]:
			k.stroke(l, 2.2)
		k.ink(CREAM, 2.6)
		var band := []
		for i in 9:
			var a := PI * (i / 8.0) * 1.1 - 0.16
			band.append(Vector3(-cos(a) * 14.6, -26, 3 + sin(a) * 13))
		k.pipe(band, 3.2, 7)
		k.ink(hat, 0)
		for x: float in [-9, -4.5, 0, 4.5, 9]:
			k.disc(x, -26, 1.1, 0.8)
		k.ink(CREAM, 2.6)
		k.bend = [14, -34, 12]
		k.ball(22, -31, 5.5, 5.5, 5)
		k.bend = []
	k.bone = PAW
	k.ink(B, 2.8)
	k.ball(16.5, 0.5, 3.7, 10.5, 8, 3.7, 32, 0, false)
	k.bone = BODY
	return B


const EARS := {fox = ["M-16 -20L-13 -46L-2 -28Z", "M-12.7 -27L-12 -39.5L-6 -30Z"], fennec = ["M-12 -20L-31 -55L-2 -28Z", "M-11.5 -25L-26 -48L-6 -29Z"],
	arctic = ["M-16 -20Q-18.5 -37 -10 -38Q-4 -34 -2 -27Z", "M-12.5 -25Q-14 -33 -9.5 -33.5Q-6.5 -31 -6 -28Z"]}

static func _fox(k: Kit, F := "cf6a32", L := "f3e2c0", D := DK, E := "fox", EI := DK, paw := DK) -> String:
	k.bend = [-6, 26, 40]
	k.ink(F, 3.4)
	k.puff("M-6 30C-24 36 -42 30 -40 12C-39 2 -31 -2 -27 4C-31 14 -24 24 -6 22Z", 6.5, -7, 5.0)
	k.ink(L, 0)
	k.two = true
	var tip := k.tops.duplicate()
	k.patch("M-40 12C-39 2 -31 -2 -27 4C-30 8 -31 12 -31 15C-35 16 -39 15 -40 12Z", 0.1)
	k.two = false
	k.tops = tip
	_legs(k, D, 5.5)
	k.ink(F, 2.8)
	k.ball(-11.5, 15, 3.4, 8.5, 3, 3.4, 18)
	_pear(k, F, 3, 38, 12.5)
	k.ink(L, 0)
	k.patch("M0 8C5 8 7 16 6.5 24C6 30 3 32 0 32C-3 32 -6 30 -6.5 24C-7 16 -5 8 0 8Z")
	k.bone = HEAD
	for s: bool in [false, true]:
		k.ink(F, 3.0)
		k.bend = [0, -24, 44]
		k.puff(EARS[E][0], 3.2, 1.5, 4.0, s)
		k.ink(EI, 0)
		k.patch(EARS[E][1], 0.1, 0.0, s)
	k.bend = []
	k.ink(F, 3.4)
	k.turn("M-18 -16C-18 -27 -10 -32 0 -32C10 -32 18 -27 18 -16C17 -6 8 0 0 0C-8 0 -17 -6 -18 -16Z", 0.74, 4, 16, 8)
	k.ink(L, 0)
	k.patch("M-17 -13C-11 -12 -5 -9 0 -2C5 -9 11 -12 17 -13C15 -5 8 0 0 0C-8 0 -15 -5 -17 -13Z")
	# a little snout, so the nose sticks out
	k.ink(L, 0)
	k.ball(0, -6, 5, 3.8, k.seat(0, -6) - 1.8, 4.2)
	k.ink(DK, 1.6)
	k.ball(0, -7.8, 3, 2.3, k.seat(0, -7.8) + 0.2, 1.8)
	k.bone = PAW
	k.ink(F, 2.8)
	k.ball(16, 1, 3.5, 9.8, 8, 3.5, 32, 0, false)
	k.ink(paw, 2.0)
	k.ball(20.8, -6.8, 3.9, 3.9, 8, 3.9, 0, 0, false)
	k.bone = BODY
	return F


static func _hoofed(k: Kit, colour, hoof, xs: Array, z: float, high := 20.0):
	for x: float in xs:
		k.bend = [x, high - 2, 28]
		k.ink(colour, 2.4)
		k.pipe([Vector3(x, high, z), Vector3(x, 41, z)], 2.4, 7, false, false)
		k.ink(hoof, 2.0)
		k.ball(x, 43.6, 3.2, 2.9, z + 0.6, 3.4)
	k.bend = []


static func _deer(k: Kit, D := "b5784a", L := "ecd2a2", spots := true, antlers := false, bell := false) -> String:
	_hoofed(k, D, DK, [-14.5, 11], -6)
	k.bend = [-14, 12, 14]
	k.ink(D, 2.4)
	k.ball(-20, 9.5, 3.2, 6, -2, 3, -30)
	k.bend = []
	k.ink(D, 3.4)
	k.ball(0, 17, 19, 10, 0, 11)
	k.ink(L, 0)
	k.patch(Kit.ring(0, 22, 13, 4.4, 0, 16))
	if spots:
		for p in [[-11, 13, 2.2], [-4, 10, 1.8], [9, 12, 2.2], [14, 16, 1.6], [-14.5, 17, 1.4]]:
			k.disc(p[0], p[1], p[2], p[2])
	_hoofed(k, D, DK, [-7, 5.5], 6)
	k.ink(D, 2.8)
	k.pipe([Vector3(0, 14, 2), Vector3(0, 4, 4), Vector3(0, -8, 4)], [5.4, 4.6, 4.2], 9, false)
	k.bone = HEAD
	if antlers:
		for s: int in [-1, 1]:
			k.bend = [0, -28, 60]
			k.twig("M%f -29L%f -40L%f -46" % [s * 7, s * 12, s * 16], "e2c99c", 3.2, 2, 1.8)
			k.twig("M%f -40L%f -46" % [s * 12, s * 7], "e2c99c", 2.8, 2, 1.8)
	for s: int in [-1, 1]:
		k.bend = [0, -24, 40]
		k.ink(D, 2.8)
		k.ball(s * 17, -25, 10, 4.7, 2, 3.0, s * 28)
		k.ink(L, 0)
		k.disc(s * 17, -25, 6.4, 2.2, s * 28)
	k.bend = []
	k.ink(D, 3.4)
	k.turn("M-12 -20C-12 -30 -6 -33 0 -33C6 -33 12 -30 12 -20C12 -12 7 -3 0 -3C-7 -3 -12 -12 -12 -20Z", 0.95, 5, 16, 9)
	k.ink(L, 0)
	k.ball(0, -8.3, 6.6, 5.2, 11, 6.5)
	k.ink(DK, 1.6)
	k.ball(0, -10.8, 3, 2.2, k.seat(0, -10.8) + 0.1, 1.8)
	if bell:
		k.bone = BODY
		k.ink(RED, 2.2)
		var hoop := []
		for i in 11:
			var a := TAU * i / 10
			hoop.append(Vector3(cos(a) * 5.4, 6 - sin(a) * -0.6, 4 + sin(a) * 5.6))
		k.pipe(hoop, 1.9, 6, false)
		k.bend = [0, 6, 12]
		k.ink(MUST, 2.2)
		k.ball(0, 12, 4.8, 4.8, 11)
		k.ink(Kit.INK, 0)
		k.stroke("M-2.8 13.5h5.6", 1.5)
		k.ink("f8e7a8", 0)
		k.disc(-1.6, 10.2, 1.3, 1.3)
		k.bend = []
	# a front leg, up to wave
	k.bone = PAW
	k.ink(D, 2.6)
	k.pipe([Vector3(14, 13, 8), Vector3(19, 6, 9), Vector3(24.5, -1, 9)], 2.5, 7, true, false)
	k.ink(DK, 2.0)
	k.ball(26, -3.4, 3.3, 3.1, 9, 3.3, 0, 0, false)
	k.bone = BODY
	return D


static func _bear(k: Kit, B := "8b5a36", L := "d9b089", gift := "") -> String:
	_legs(k, B, 7)
	k.ink(B, 2.8)
	k.ball(-13.5, 15, 4, 9.5, 3, 4, 18)
	_pear(k, B, 2, 39, 14)
	k.ink(L, 0)
	k.patch(Kit.ring(0, 25, 8, 10, 0, 16))
	if gift:
		k.ink(gift, 2.8)
		k.box(-11, 15, 22, 17, 9, 23)
		k.ink(MUST, 0)
		k.stroke([Vector2(0, 15.2), Vector2(0, 31.8)], 3.6)
		k.stroke([Vector2(-10.8, 23.5), Vector2(10.8, 23.5)], 3.6)
		k.ink(MUST, 1.8)
		k.puff("M0 15C-7 7 -12 12 -4 16.5Z", 2, 16)
		k.puff("M0 15C7 7 12 12 4 16.5Z", 2, 16)
		k.ink(B, 2.4)
		k.ball(-11.5, 24, 4.6, 5.2, 21, 4)
	k.bone = HEAD
	for s: int in [-1, 1]:
		k.ink(B, 3.0)
		k.ball(s * 12, -26, 6.2, 6.2, 1, 4.2)
		k.ink(L, 0)
		k.disc(s * 12, -26, 3.4, 3.4)
	k.ink(B, 3.4)
	k.ball(0, -14, 15, 14, 4, 13)
	k.ink(L, 0)
	k.ball(0, -5.8, 8.2, 6.2, 12, 6.5)
	k.ink(DK, 1.6)
	k.ball(0, -8.8, 3.8, 2.7, k.seat(0, -8.8) + 0.1, 2)
	k.bone = PAW
	k.ink(B, 2.8)
	k.ball(17, 1, 4.1, 10.2, 8, 4.1, 32, 0, false)
	k.bone = BODY
	return B


static func _owl(k: Kit, O := "8f7656", L := "e9d6ae", F := "d9c08f", K := BILL, specks := "") -> String:
	for s: bool in [false, true]:
		k.ink(K, 2.0)
		k.bend = [0, 36, 16]
		k.puff("M-14 47L-9 39L-4 47Z", 2.5, 5, 2.4, s)
	k.bend = []
	k.ink(O, 3.4)
	k.turn("M0 -36C16 -36 22 -18 22 4C22 30 12 42 0 42C-12 42 -22 30 -22 4C-22 -18 -16 -36 0 -36Z", 0.86, 0, 18, 10)
	k.ink(L, 0)
	k.patch("M0 8C10 8 14 18 14 25C14 34 8 38 0 38C-8 38 -14 34 -14 25C-14 18 -10 8 0 8Z")
	k.ink(specks if specks else O, 0)
	for m in ["M-6 17l3 3 3 -3", "M2 23l3 3 3 -3", "M-8 28l3 3 3 -3"]:
		k.stroke(m, 2.0)
	if specks:
		for m in ["M-16 -2l3 2 3 -2", "M10 -4l3 2 3 -2", "M-18 10l3 2 3 -2", "M14 8l3 2 3 -2", "M-4 -28l3 2 3 -2"]:
			k.stroke(m, 2.0)
	k.ink(O, 2.6)
	k.bend = [-20, -2, 60]
	k.puff("M-20 -4C-28 6 -28 22 -20 30C-17 20 -17 8 -20 -4Z", 4, 4, 5.0)
	k.bend = []
	for s: bool in [false, true]:
		k.ink(O, 3.0)
		k.puff("M-17.5 -20L-20 -44L-5 -31Z", 3.6, 3, 4.0, s)
	k.ink(F, 0)
	k.patch("M0 -6C-4 -19 -21 -21 -21 -6C-21 7 -8 11 0 5C8 11 21 7 21 -6C21 -21 4 -19 0 -6Z")
	k.ink(K, 2.0)
	k.puff("M-3.8 0.8L3.8 0.8L0 8Z", 2.6, k.seat(0, 3), 1.8)
	k.bone = PAW
	k.ink(O, 2.6)
	k.puff("M20 0C28 -10 34 -22 30 -28C24 -24 18 -12 15 -1Z", 3, 8, 4.0, false, false)
	k.bone = BODY
	return F


static func _penguin(k: Kit, scarf := false) -> String:
	var K := "3f4a5c"
	var W := "f6f1e4"
	for s: bool in [false, true]:
		k.ink(BILL, 2.4)
		k.puff("M-15 46.5C-15 40 -7 38 -2 43L-1 46.5Z", 3, 6, 2.6, s)
	k.ink(K, 2.6)
	k.bend = [-18, 0, 60]
	k.puff("M-18 -2C-28 6 -31 22 -25 30C-21 22 -18 12 -16 4Z", 3, 3, 4.5)
	k.bend = []
	k.ink(K, 3.4)
	k.turn("M0 -40C16 -40 22 -22 22 0C22 26 14 44 0 44C-14 44 -22 26 -22 0C-22 -22 -16 -40 0 -40Z", 0.86, 0, 18, 10)
	k.ink(W, 0)
	k.patch("M0 -30C-4 -35 -14 -33 -14 -23C-14 -16 -11 -10 -12 -4C-14 6 -16 18 -14 28C-12 38 -6 42 0 42C6 42 12 38 14 28C16 18 14 6 12 -4C11 -10 14 -16 14 -23C14 -33 4 -35 0 -30Z", 0, 4.0)
	k.ink("5a6678", 0)
	k.stroke("M-9 -35Q0 -38.5 9 -35", 2.6)
	k.ink(BILL, 2.2)
	k.puff("M-6.5 -12Q0 -15 6.5 -12L0 -4.5Z", 4.2, k.seat(0, -9) - 0.3, 2.4)
	if scarf:
		k.ink(RED, 2.6)
		var hoop := []
		for i in 17:
			var a := TAU * i / 16
			hoop.append(Vector3(cos(a) * 21.6, 7 + sin(a) * 2.2, sin(a) * 18.8))
		k.pipe(hoop, 3.6, 7, false)
		k.ink(MUST, 0)
		for l in ["M-13 6.4l-0.6 6", "M-4.4 7.4v6.4", "M4.4 7.4v6.4", "M13 6.4l0.6 6"]:
			k.stroke(l, 2.8)
		k.ink(RED, 2.4)
		k.bend = [-12, 10, 16]
		k.puff("M-15 8L-27 23L-20 28L-9 13Z", 2.2, 19.5, 4.0)
		k.ink(MUST, 0)
		k.stroke("M-22 15.5l5 4", 2.6)
		k.stroke("M-25.5 20l5 4", 2.6)
		k.bend = []
	k.bone = PAW
	k.ink(K, 2.6)
	k.puff("M20 0C28 -10 34 -22 31 -28C25 -24 19 -12 15 -3Z", 3, 7, 4.0, false, false)
	k.bone = BODY
	return W


static func _hedgehog(k: Kit) -> String:
	var G := "6e4a2e"
	var L := "e7c799"
	# two fans of prickles, one behind the other
	for f in [[38.0, 29.0, -9.0, G, 9.0, 11], [31.0, 24.0, -1.0, "85603f", 7.0, 9]]:
		var fan := []
		for i in f[5] * 2 + 1:
			var a: float = PI * (0.92 + 1.16 * i / (f[5] * 2.0))
			var r: float = f[1] if i % 2 else f[0]
			fan.append(Vector2(cos(a) * r, 16 + sin(a) * r))
		k.ink(f[3], 3.2)
		k.puff(fan, f[4], f[2], 5.5)
	for s: int in [-1, 1]:
		k.bend = [s * 8, 32, 18]
		k.ink(L, 2.4)
		k.pipe([Vector3(s * 8.2, 34, 3), Vector3(s * 8.2, 42, 3)], 2.8, 7, false, false)
		k.ink(G, 2.4)
		k.ball(s * 8.5, 44.6, 6.5, 3.4, 7, 7)
	k.bend = []
	for s: int in [-1, 1]:
		k.ink(L, 2.4)
		k.ball(s * 12.5, -3, 4.2, 4.2, 5, 3)
	k.ink(L, 2.4)
	k.ball(-14.5, 24, 3.2, 7, 9, 3.2, 20)
	k.ink(L, 3.4)
	k.turn("M0 -6C11 -6 16 6 16 20C16 34 9 40 0 40C-9 40 -16 34 -16 20C-16 6 -11 -6 0 -6Z", 0.8, 3, 16, 9)
	k.ink("f1dcb8", 0)
	k.ball(0, 18, 7, 6, k.seat(0, 18) - 3.4, 4.6)
	k.ink(DK, 1.6)
	k.ball(0, 14.8, 3, 2.4, k.seat(0, 14.8) + 0.3, 2.2)
	k.bone = PAW
	k.ink(L, 2.6)
	k.ball(18, 14, 3.3, 8.8, 11, 3.3, 35, 0, false)
	k.bone = BODY
	return L


static func _duckling(k: Kit) -> String:
	var Y := "efc23e"
	for s: bool in [false, true]:
		k.bend = [0, 32, 18]
		k.ink(BILL, 2.0)
		k.pipe([Vector3(8 if s else -8, 32, 1), Vector3(8 if s else -8, 42, 1)], 1.6, 6, false, false)
		k.ink(BILL, 2.4)
		k.puff("M-15.5 47L-8 39.5L-0.5 47Z", 2.4, 5, 2.6, s)
	k.bend = [0, 22, 60]
	k.ink(Y, 2.6)
	k.puff("M-8 26L-22 19Q-19 32 -8 36Z", 5, -12, 4.0)
	k.bend = []
	k.ink(Y, 3.4)
	k.ball(0, 22.5, 17, 18, 0, 16)
	k.ink("f8dd83", 0)
	k.patch(Kit.ring(0, 27, 9, 10, 0, 16))
	k.ink(Y, 2.4)
	k.puff("M-15 13C-23 20 -23 31 -13 33C-11 26 -11 20 -15 13Z", 3.6, 8, 4.0)
	k.bone = HEAD
	k.bend = [2, -26, 14]
	k.ink(Y, 2.4)
	k.puff("M-3 -23C-7 -34 0 -39 2 -33C4 -39 11 -35 6 -23Z", 2.6, 3, 3.4)
	k.bend = []
	k.ink(Y, 3.4)
	k.ball(0, -13, 14.2, 14, 3, 13)
	k.ink(BILL, 2.4)
	k.ball(0, -4.8, 9, 4.4, 15, 7)
	k.ink(Kit.INK, 0)
	k.stroke("M-8 -4.4Q0 -2.6 8 -4.4", 1.3)
	k.bone = PAW
	k.ink(Y, 2.6)
	k.puff("M14 16C21 10 27 0 25 -7C18 -4 11 5 10 14Z", 3, 10, 4.0, false, false)
	k.bone = BODY
	return Y


static func _seal(k: Kit) -> String:
	var G := "aab3bd"
	var L := "e6e8e4"
	var D := "8f99a6"
	k.bend = [-22, 34, 26]
	k.ink(D, 2.6)
	k.puff("M-20 42C-36 47 -47 41 -46 33C-40 35 -32 35 -20 32Z", 3.4, -1, 4.4)
	k.puff("M-22 36C-38 32 -44 22 -40 17C-36 23 -30 28 -20 29Z", 3.4, -8, 4.4)
	k.bend = []
	k.ink(G, 3.4)
	k.puff("M-30 38C-34 22 -22 4 0 2C20 0 29 18 27 32C25 42 13 46 0 46C-14 46 -27 44 -30 38Z", 17, 0, 6.5)
	k.ink(L, 0)
	k.patch("M-8 45C-4 32 8 22 19 26C25 35 19 44 6 45.6Z", 0, 4.5)
	k.ink(D, 2.4)
	k.ball(-15, 41, 10.5, 4.2, 13, 5, -8)
	k.bone = HEAD
	k.ink(G, 3.4)
	k.ball(0, -12, 17.5, 16, 6, 15)
	k.ink("c3cad2", 0)
	k.stroke("M-10 -23.5Q-4 -27 2 -26", 2.8)
	k.ink(L, 2.0)
	k.ball(0, -3, 10, 6.6, 17, 7)
	k.ink(DK, 1.6)
	k.ball(0, -6.8, 3.4, 2.5, k.seat(0, -6.8) + 0.2, 2)
	k.ink(Kit.INK, 0)
	for p in [[-5.5, -1.8], [-7.5, -4], [5.5, -1.8], [7.5, -4]]:
		k.disc(p[0], p[1], 0.9, 0.9)
	k.bone = PAW
	k.ink(D, 2.6)
	k.ball(21.5, 2.5, 4.7, 11.2, 12, 3.4, 34, 0, false)
	k.bone = BODY
	return G


static func _meerkat(k: Kit) -> String:
	var M := "c9a479"
	var L := "ecd6ae"
	var D := "6e5038"
	var E := "8a6646"
	k.bend = [-7, 38, 40]
	k.ink(M, 2.4)
	k.puff("M-5 40C-22 46 -36 42 -40 30C-37 26 -33 28 -31 32C-27 38 -18 37 -5 34Z", 2.8, -6, 4.0)
	k.ink(D, 0)
	k.patch("M-40 30C-38 26 -35 27 -32 31L-35.5 35Z", 0.1)
	k.bend = []
	_legs(k, M, 5.5, 30, M)
	k.ink(M, 2.4)
	k.ball(-8.5, 12, 3.2, 8, 7, 3.2, -34)
	_pear(k, M, -3, 40, 11.5)
	k.ink(L, 0)
	k.patch("M0 4C5 4 7 12 6.5 22C6 32 3 36 0 36C-3 36 -6 32 -6.5 22C-7 12 -5 4 0 4Z")
	k.ink(M, 2.0)
	k.ball(-4, 13, 3.6, 3.1, 11, 3)
	k.bone = HEAD
	for s: int in [-1, 1]:
		k.ink(M, 2.2)
		k.ball(s * 12.4, -23, 3.2, 4.2, 1, 2.4)
		k.ink(D, 0)
		k.disc(s * 12.8, -23, 1.6, 2.0)
	k.ink(M, 3.4)
	k.turn("M0 -37C9 -37 13 -29 12.5 -21C12 -13 6 -5 0 -5C-6 -5 -12 -13 -12.5 -21C-13 -29 -9 -37 0 -37Z", 0.95, 4, 16, 9)
	k.ink(E, 0)
	for s: int in [-1, 1]:
		k.patch(Kit.ring(s * 5.2, -22, 6.2, 7.8, s * -14, 14))
	k.ink(L, 0)
	k.ball(0, -11.2, 5.6, 5, 10.5, 6)
	k.ink(DK, 1.5)
	k.ball(0, -13.8, 2.6, 2.0, k.seat(0, -13.8) + 0.2, 1.8)
	k.bone = PAW
	k.ink(M, 2.4)
	k.ball(14.5, 2.5, 3.3, 9.2, 8, 3.3, 34, 0, false)
	k.bone = BODY
	return E


static func _camel(k: Kit) -> String:
	var C := "d2a46c"
	var L := "efd8ac"
	var D := "a97d4b"
	var F := "b38654"
	_hoofed(k, C, F, [-14.5, 11.5], -6)
	k.bend = [-19, 13, 18]
	k.twig("M-19 13C-26 15 -28 22 -25 27", D, 2.6, -4, 2.0)
	k.bend = []
	k.ink(C, 3.0)
	k.puff("M-21 16C-23 -2 -8 -6 -3 14Z", 7.5, 0, 4.6)
	k.ink(C, 3.4)
	k.ball(0, 16, 21, 10.5, 0, 11)
	k.ink(L, 0)
	k.patch(Kit.ring(0, 21.5, 14, 4.4, 0, 16))
	k.ink("e1bb85", 0)
	k.stroke("M-17 4q4 -5 8 -2", 2.8)
	_hoofed(k, C, F, [-7.5, 5.5], 6)
	k.ink(C, 2.8)
	k.pipe([Vector3(0, 15, 3), Vector3(0, 4, 5), Vector3(0, -8, 5)], [5.8, 5.0, 4.6], 9, false)
	k.bone = HEAD
	for s: int in [-1, 1]:
		k.ink(C, 2.4)
		k.ball(s * 12.4, -27, 4.6, 3.1, 3, 2.4, s * 30)
	k.ink(D, 2.0)
	k.bend = [0, -32, 14]
	k.puff("M-6.5 -31C-9 -40 -2 -44 0 -38C2 -44 9 -40 6.5 -31Z", 4.5, 4, 3.2)
	k.bend = []
	k.ink(C, 3.4)
	k.turn("M-11 -24C-11 -32 -6 -35 0 -35C6 -35 11 -32 11 -24C11 -18 9 -14 10 -9C10 -2 6 1 0 1C-6 1 -10 -2 -10 -9C-9 -14 -11 -18 -11 -24Z", 0.95, 5, 16, 11)
	k.ink(L, 0)
	k.ball(0, -5.4, 8.8, 6.2, 11, 7)
	k.ink(Kit.INK, 0)
	k.stroke("M-4 -8.2q1.3 -1.8 2.6 0", 1.5)
	k.stroke("M1.4 -8.2q1.3 -1.8 2.6 0", 1.5)
	k.bone = PAW
	k.ink(C, 2.6)
	k.pipe([Vector3(14, 13, 8), Vector3(19, 6, 9), Vector3(24.5, -1, 9)], 2.6, 7, true, false)
	k.ink(F, 2.0)
	k.ball(26, -3.4, 4.2, 3.2, 9, 3.6, -30, 0, false)
	k.bone = BODY
	return C


static func _tortoise(k: Kit) -> String:
	var K := "b8ab74"
	var S := "7d8a4e"
	var X := "9aa664"
	var R := "a88d55"
	for s: int in [-1, 1]:
		k.bend = [s * 22, 32, 24]
		k.ink(K, 2.4)
		k.ball(s * 23, 40, 7.2, 6.2, 8, 7)
	k.bend = [-34, 34, 20]
	k.ink(K, 2.4)
	k.bend = []
	k.ink(S, 3.6)
	k.turn("M-38 34C-38 6 -20 -4 0 -4C20 -4 38 6 38 34Z", 0.66, 0, 20, 9)
	for l in ["M-9 4L0 0L9 4V14L0 18L-9 14Z", "M-30 26C-30 16 -24 10 -16 8L-12 18L-18 28Z", "M30 26C30 16 24 10 16 8L12 18L18 28Z", "M-9 20L0 22L9 20L12 30H-12Z"]:
		k.ink(Kit.INK, 0)
		var o: Array = Geometry2D.offset_polygon(PackedVector2Array(Kit.outline(l)[0]), 0.9)[0]
		k.patch(o)
		k.ink(X, 0)
		k.patch(l, 0.15)
	k.ink(R, 2.6)
	var rim := []
	for i in 21:
		var a := TAU * i / 20
		rim.append(Vector3(cos(a) * 37, 35, sin(a) * 25))
	k.pipe(rim, 3.6, 7, false)
	k.ink(Kit.INK, 0)
	for x: float in [-29, -15, 0, 15, 29]:
		k.stroke([Vector2(x, 33), Vector2(x, 37)], 1.4)
	k.ink(K, 2.6)
	k.pipe([Vector3(0, 13, 20), Vector3(0, 2, 20), Vector3(0, -8, 19)], [6.6, 5.9, 5.8], 10, true)
	k.ink("9b8e5c", 0)
	k.stroke("M-5 4q5 2 10 0", 1.6)
	k.stroke("M-5 8.6q5 2 10 0", 1.6)
	k.bone = HEAD
	k.ink(K, 3.4)
	k.ball(0, -14, 13.5, 12.5, 21, 12)
	k.ink("c9bd88", 0)
	k.ball(0, -7, 8.5, 5.4, 28, 6)
	k.ink(Kit.INK, 0)
	k.disc(-2, -9.2, 1, 1)
	k.disc(2, -9.2, 1, 1)
	k.bone = PAW
	k.ink(K, 2.4)
	k.puff("M23 27C29 18 35 12 34 5C28 4 21 12 18 22Z", 4, 21, 4.0, false, false)
	k.bone = BODY
	return K


static func _lizard(k: Kit) -> String:
	var G := "a3ae5f"
	var L := "e2dfa6"
	var D := "7d8a46"
	k.bend = [-6, 34, 44]
	k.ink(G, 2.6)
	k.puff("M-5 37C-20 43 -35 39 -39 28C-42 19 -35 13 -29 17C-25 20 -28 26 -31 24C-29 31 -18 34 -5 29Z", 3.6, -5, 4.0)
	k.bend = []
	_legs(k, G, 5, 30, G)
	k.ink(Kit.INK, 0)
	for s: int in [-1, 1]:
		for x: float in [4.5, 8.5, 12.5]:
			k.stroke([Vector2(s * x, 45), Vector2(s * x * 1.03, 47.4)], 1.4)
	k.ink(G, 2.4)
	k.puff("M-9 6C-17 10 -19 18 -16 22C-13 18 -11 13 -7 10Z", 2.6, 5, 3.4)
	_pear(k, G, 0, 40, 11)
	k.ink(L, 0)
	k.patch("M0 8C4.5 8 6.5 15 6 24C5.5 32 3 36 0 36C-3 36 -5.5 32 -6 24C-6.5 15 -4.5 8 0 8Z")
	k.ink(D, 0)
	for p in [[-8.4, 17, 1.8], [8.6, 25, 1.7], [-8, 29, 1.4]]:
		k.disc(p[0], p[1], p[2], p[2])
	k.bone = HEAD
	k.ink(MUST, 2.0)
	k.puff("M-7 -30L-3 -39L0 -34L3 -39L7 -30Z", 3.0, 3, 2.8)
	k.ink(G, 3.4)
	k.turn("M0 -33C12 -33 18 -26 18 -17C18 -7 10 0 0 0C-10 0 -18 -7 -18 -17C-18 -26 -12 -33 0 -33Z", 0.8, 4, 18, 9)
	k.ink(D, 0)
	k.stroke("M-12 -7Q0 -1 12 -7", 1.6)
	k.ink(Kit.INK, 0)
	k.disc(-2.6, -10, 1, 1)
	k.disc(2.6, -10, 1, 1)
	k.bone = PAW
	k.ink(G, 2.4)
	k.puff("M12 8C19 2 23 -6 20 -11C15 -9 10 -2 8 6Z", 2.8, 8, 3.4, false, false)
	k.ink(G, 1.6)
	for p in [[16.8, -12.6], [21, -13], [24, -9]]:
		k.ball(p[0], p[1], 2.4, 2.4, 8, 2.2, 0, 0, false)
	k.bone = BODY
	return G


static func _robin(k: Kit) -> String:
	var B := "8a6446"
	var R := "d9673c"
	var G := "4f7a4a"
	for s: int in [-1, 1]:
		k.bend = [s * 6, 32, 20]
		k.ink(Kit.INK, 0.6)
		k.pipe([Vector3(s * 6, 32, 2), Vector3(s * 6, 45, 2)], 1.5, 6, false, false)
		k.pipe([Vector3(s * 11.5, 46, 6), Vector3(s * 6, 45.5, 2), Vector3(s * 1.5, 46, 7)], 1.4, 6, true, false)
	k.bend = [-16, 20, 26]
	k.ink(B, 2.6)
	k.puff("M-15 28L-34 33L-32 21L-15 14Z", 4, -6, 4.0)
	k.bend = []
	k.ink(B, 3.4)
	k.ball(0, 7, 24.5, 28, 0, 22)
	k.ink("efe0c2", 0)
	k.patch("M-12 24C-6 32 6 32 12 24C15 30 8 34.4 0 34.4C-8 34.4 -15 30 -12 24Z")
	k.ink(R, 0)
	k.patch("M-15 -4C-19 12 -10 26 0 26C10 26 19 12 15 -4C10 2 5 4 0 4C-5 4 -10 2 -15 -4Z", 0, 4.0)
	k.ink(B, 2.4)
	k.bend = [-20, 6, 50]
	k.puff("M-21 3C-31 12 -31 25 -21 29C-18 20 -18 12 -21 3Z", 4, 6, 4.6)
	k.bend = []
	k.bend = [0, -18, 16]
	k.ink(B, 2.0)
	k.puff("M-3 -18C-5 -29 1.5 -31 2 -25C4 -30 10 -27 6 -17Z", 2.6, 2, 3.0)
	k.ink(G, 1.8)
	k.puff("M-9 -16C-17 -20 -22 -27 -18 -32C-16 -28 -13 -26 -10 -25C-11 -21 -10 -19 -9 -16Z", 1.8, 7, 2.8)
	k.puff("M-7 -17C-5 -26 -8 -33 -14 -35C-12 -30 -13 -27 -11 -23Z", 1.8, 9, 2.8)
	k.ink(RED, 1.4)
	k.ball(-8.5, -20, 2.7, 2.7, 13)
	k.ball(-4.6, -21.6, 2.6, 2.6, 12)
	k.bend = []
	k.ink(DK, 1.8)
	k.puff("M-4.8 -1.6L4.8 -1.6L0 5Z", 4, k.seat(0, 0) - 0.4, 2.2)
	k.bone = PAW
	k.ink(B, 2.6)
	k.puff("M19 2C28 -6 34 -16 31 -22C25 -18 19 -10 15 0Z", 3, 12, 4.0, false, false)
	k.bone = BODY
	return B
