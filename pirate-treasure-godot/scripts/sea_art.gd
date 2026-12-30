extends RefCounted
## The islands, the ship, and everything else on and over the water. As in art.gd, the numbers are the first version's. Things
## that lie flat (the land, the ship) are drawn as seen from above: x right, y towards you, z up.

const Kit := preload("res://scripts/kit.gd")
const Art := preload("res://scripts/art.gd")
const Facts := preload("res://scripts/facts.gd")
const World := preload("res://scripts/world.gd")
const RED := Art.RED
const CREAM := Art.CREAM
const MUST := Art.MUST
const FOAM := "e6f3f0"
const SHALLOW := "8cc4b8"
const LAND := 26.0
const TUB_UP := 34.0
const NAIL := Facts.NAIL

# ---------------------------------------------------------------- islands

## A rounded shape w squares wide, inset from its squares' edges, as points
static func _pad(w: int, inset: float, r: float, wob := 0.0, seed_ := 0.0) -> Array:
	var hx := w * 64.0 - inset
	var hy := 64.0 - inset
	r = minf(r, hy)
	var out := []
	var per := 7
	for q in 4:
		var c := Vector2((hx - r) * (1 if q in [0, 3] else -1), (hy - r) * (1 if q < 2 else -1))
		for i in per:
			var a := PI / 2 * (q + float(i) / (per - 1))
			out.append(c + Vector2(cos(a), sin(a)) * r)
		if w > 1:                         # the long sides need points of their own
			var next := Vector2((hx - r) * (-1 if q in [0, 1] else 1), hy * (1 if q == 0 else -1))
			if q in [0, 2]:
				var from: Vector2 = out[-1]
				for i in range(1, w * 3):
					out.append(from.lerp(next, float(i) / (w * 3)))
	if wob:
		for i in out.size():
			var p: Vector2 = out[i]
			var a := p.angle()
			out[i] = p * (1.0 + wob * (sin(a * 3 + seed_) * 0.6 + sin(a * 7 + seed_ * 2.0) * 0.4))
	return out


static func _up(ring: Array, z: float) -> Array:
	return ring.map(func(p): return Vector3(p.x, p.y, z))


static func _fan(k: Kit, a: Array, b: Array, ca: Color, cb: Color, za: float, zb: float, bend := Vector2.ZERO):
	# a flat band between two outlines, fading from one colour to the other
	var up := Vector3(0, 0, 1)
	var ids := []
	for i in a.size():
		k.col = ca
		var p := k._p(Vector3(a[i].x, a[i].y, za), up)
		k.uv[p].y = bend.x
		k.col = cb
		var q := k._p(Vector3(b[i].x, b[i].y, zb), up)
		k.uv[q].y = bend.y
		ids.append([p, q])
	for i in a.size():
		var j := (i + 1) % a.size()
		k._q(ids[i][0], ids[i][1], ids[j][1], ids[j][0], false)


## An island w squares wide with a place on it: "" for only sand. The middle of its squares is (0, 0).
static func island(w: int, place := "", big := false) -> Kit:
	var k := Kit.new()
	k.bone = NAIL
	k.shade = false
	k.lit = false
	k.w = 0
	# pale water, then foam that washes in and out
	var sea := Color("559a9e")
	_fan(k, _pad(w, -22, 74, 0.01), _pad(w, -4, 62), sea, Color(SHALLOW), 1.0, 1.2)
	_fan(k, _pad(w, -4, 62), _pad(w, 12, 50), Color(SHALLOW), Color("a9d8c6"), 1.2, 1.4)
	_fan(k, _pad(w, -5.0, 60, 0.018, 1.0), _pad(w, 0.5, 58, 0.018, 1.0), Color(FOAM), Color(FOAM), 1.8, 1.8, Vector2(1, 1))
	k.bone = 0
	k.lit = true
	k.shade = false
	# a chunky slab of sand
	k.ink("c49a5e", 3.4)
	k.loft([_up(_pad(w, 6, 50), -3), _up(_pad(w, 9, 48), 8), _up(_pad(w, 9, 47), 17)])
	k.ink("e6cf8e", 3.4)
	k.loft([_up(_pad(w, 9, 47), 16), _up(_pad(w, 11, 46), 22), _up(_pad(w, 17, 42), LAND)], false, true)
	k.tops = [func(_x, _y): return LAND]
	k.lit = false
	k.ink("f1dfa8", 0)
	k.patch(_pad(w, 27, 34), -0.3, 24.0)
	k.ink("d3b673", 0)
	for p in [[-0.32, 0.27], [0.30, 0.31], [-0.02, 0.36], [0.34, -0.22], [-0.36, -0.18]]:
		k.stroke("M%f %fh9" % [p[0] * w * 100, p[1] * 110], 3.0, 0.2)
	k.lit = true
	k.shade = true
	_place(k, w, place, big)
	return k


## Only what stands on an island, for when it pops up from under the clouds
static func prop(place: String) -> Kit:
	var k := Kit.new()
	k.shade = true
	_place(k, 2, place, false)
	return k


static func _place(k: Kit, w: int, place: String, big: bool):
	# raise lifts a deep thing clear of the sand; it moves down the page as well, so that it looks to be in the same place
	var K := func(id: String, x: float, y: float, size: float, raise := 0.0):
		var o := Art.make(id)
		k.put(o, Transform3D((World.flat().inverse() * World.lean()).scaled(Vector3.ONE * size), Vector3(x, -y - raise * 0.525, LAND + raise)))
	var s := 1.3 if big else 1.0
	match place:
		"tub":
			# the tub sits in the sand a little
			K.call("tub", 0, 32, 0.96 * minf(s, 1.12), TUB_UP)
		"mud":
			var m := Art.make("mud")
			k.put(m, Transform3D(Basis.from_scale(Vector3.ONE * minf(s, 1.0) * 0.98), Vector3(0, -2, LAND)))
		"hut": K.call("hut", 0, 38, 1.0 * minf(s, 1.12))
		"rock": K.call("rock", 0, 38, 0.92 * minf(s, 1.2) * (1.0 if w > 1 else 0.96))
		"sand":
			K.call("sand", 12, 30, 1.0)
			var st := Art.make("star")
			k.put(st, Transform3D(Basis.IDENTITY, Vector3(-30, 14, LAND)))
		"star":
			var st := Art.make("star")
			k.put(st, Transform3D(Basis.IDENTITY, Vector3(-32, 34, LAND)))
		"palm": K.call("palm", 0, 26, 0.92)
		"decoy_palm": K.call("palm", 0, 26, 1.0)
		"decoy_rocks": K.call("rocks", 0, 26, 0.95)
		"hill":
			K.call("hill", 0, 40, 0.96, 6.0)


## Rocks in the sea that nothing can sail over
static func shoal() -> Kit:
	var k := Kit.new()
	k.bone = NAIL
	k.shade = false
	k.lit = false
	k.w = 0
	_fan(k, _pad(1, 0, 60), _pad(1, 14, 48), Color("559a9e"), Color("80bab0"), 1.0, 1.2)
	_fan(k, _pad(1, 14, 48), _pad(1, 50, 13), Color("80bab0"), Color("8cc4b8"), 1.2, 1.4)
	_fan(k, _pad(1, 13, 46, 0.03), _pad(1, 18, 44, 0.03), Color(FOAM), Color(FOAM), 1.8, 1.8, Vector2(1, 1))
	k.bone = 0
	k.lit = true
	k.shade = true
	k.put(Art.make("shoal"), Transform3D((World.flat().inverse() * World.lean()).scaled(Vector3.ONE * 1.05), Vector3(4, -8, 2)))
	return k


## Something that swims, by its name. "_left" is the same one the other way round
static func beast(id: String) -> Kit:
	var k: Kit = Callable(load("res://scripts/sea_art.gd"), id.trim_suffix("_left")).call()
	return k.mirror() if id.ends_with("_left") else k


# ---------------------------------------------------------------- the ship: its bow points up the page (y < 0)

const HULL := "M0-96C26-80 40-46 40 0C40 40 34 68 26 84L-26 84C-34 68-40 40-40 0C-40-46-26-80 0-96Z"
const SAILD := "M-64-8Q-72-46-56-70Q0-90 56-70Q72-46 64-8Q0-24-64-8Z"
const RAIN := ["e0603e", "f0a040", "f6d36b", "8fbf6a", "5b8fc9"]
const HULLS := {red = ["cf4a2f", "a83c26"], blue = ["4a7fc0", "355f99"], green = ["5f9a4e", "477a3a"], purple = ["8a63b8", "6b4996"], gold = ["e8b33a", "c08a28"]}
const SAILS := {star = [CREAM, "star", RED], stripes = [CREAM, "stripes", RED], sun = ["8cc8dc", "sun", ""], blue = ["5b8fc9", "star", CREAM], green = ["8fbf6a", "stripes", CREAM], rainbow = ["8a63b8", "rainbow", ""]}
const FLAGS := {pennant = MUST, heart = CREAM, star = "4a7fc0", checks = CREAM, rainbow = RED}
const FLAG := Facts.FLAG
const SAIL := Facts.SAIL


static func _hull_at(y: float) -> float:
	# half its width at y
	var pts: Array = Kit.Curves.outline(HULL, 4.0)[0]
	var r := 0.0
	for i in pts.size():
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		if (a.y <= y and b.y > y) or (b.y <= y and a.y > y):
			r = maxf(r, lerpf(a.x, b.x, (y - a.y) / (b.y - a.y)))
	return r


## tall: with a high mast, for when the ship is seen from the side (My ship, and the icon). Seen from above it would hide the deck.
static func hull(paint: String, tall := false) -> Kit:
	var k := Kit.new()
	var c: Array = HULLS.get(paint, HULLS.red)
	if tall:                              # its side is what's seen then, and that's in the shade
		c = [c[0], Color(c[0]).lightened(0.10).to_html(false)]
	var ring := func(size: float, z: float, back := 0.0) -> Array:
		var out := []
		for p in Kit.Curves.outline(HULL, 13.0)[0]:
			var up: float = 7.0 * clampf(-p.y / 96.0, 0, 1) + 9.0 * clampf((p.y - 30) / 54.0, 0, 1)
			out.append(Vector3(p.x * size, p.y * lerpf(size, 1.0, 0.4) + back, z + (up if z > 5 else 0.0)))
		return out
	k.ink(c[1], 4.4)
	k.loft([ring.call(0.66, -4), ring.call(0.90, 8), ring.call(1.0, 22)])
	k.ink(c[0], 3.0)
	k.loft([ring.call(0.99, 20), ring.call(1.07, 26), ring.call(1.05, 31)])
	k.ink(CREAM, 0)
	k.loft([ring.call(1.03, 20.5), ring.call(1.075, 23.5)])
	# the rail and the deck
	k.ink(c[0], 0)
	k.loft([ring.call(1.05, 31), ring.call(0.85, 32)])
	k.ink("a8794f", 0)
	k.loft([ring.call(0.85, 32), ring.call(0.84, 24)])
	k.ink(CREAM, 0)
	k.loft([ring.call(0.90, 32.2), ring.call(0.865, 32.4)])
	k.ink("dca277", 0)
	var deck: Array = ring.call(0.87, 24)
	k.loft([deck, ring.call(0.5, 24)], false, true)
	k.tops = [func(x: float, y: float) -> float: return 24.4 + 7.0 * clampf(-y / 96.0, 0, 1) + 9.0 * clampf((y - 30) / 54.0, 0, 1)]
	k.ink("b9804f", 0)
	for x in [-20, -7, 7, 20]:
		k.stroke("M%d %dV%d" % [x, -46 if absi(x) > 10 else -62, 62], 2.0)
	# the cabin at the stern, with lanterns
	k.ink("2a6560", 3.0)
	k.box(-24, 42, 48, 34, 26, 48)
	k.ink(MUST, 2.2)
	k.box(-26, 39, 52, 40, 47, 52)
	k.ink("c9902f", 0)
	k.tops = [func(_x, _y): return 52.0]
	k.stroke("M-24 52H24", 2.4)
	k.stroke("M-24 65H24", 2.4)
	for s in [-1, 1]:
		k.ink("fbe3a0", 2)
		k.ball(s * 21, 80, 5, 5, 44, 6)
	# the sailor at the wheel, in a red bandana
	k.ink("244a43", 2.6)
	k.ball(0, 25, 14, 8.5, 34, 12)
	k.ink(CREAM, 0)
	k.stroke("M-13 25h26", 3.0)
	k.ink(RED, 2.6)
	k.ball(0, 21, 10.5, 10.5, 48, 10)
	k.puff("M4 28l7 12l-12-5Z", 3, 48)
	k.ink(CREAM, 0)
	k.disc(-3, 17, 2.4, 2.4)
	k.disc(4, 20, 2, 2)
	# the mast, the yard and the pole for the flag
	k.ink("74472a", 2.6)
	if tall:
		k.pipe([Vector3(0, -4, 20), Vector3(0, -4, 208)], [6.5, 4.0], 10, true, false)
		k.pipe([Vector3(-70, -10, 172), Vector3(-30, -10, 176), Vector3(30, -10, 176), Vector3(70, -10, 172)], [2.8, 4.4, 4.4, 2.8], 8, true, false)
		k.pipe([Vector3(0, -80, 30), Vector3(0, -132, 62)], [5, 3], 8, true, false)      # bowsprit
		k.ink("5a3a28", 1.0)
		for s in [-1, 1]:
			k.pipe([Vector3(s * 36, 20, 32), Vector3(0, -4, 178)], 1.1, 5, false, false)
			k.pipe([Vector3(s * 34, 44, 34), Vector3(0, -4, 178)], 1.1, 5, false, false)
		k.ink(MUST, 2)
		k.ball(0, -4, 6, 6, 211, 6)
		for s in [-1, 1]:                 # portholes
			for y in [-34, 0, 34]:
				var x: float = _hull_at(y) * 0.955
				var o := Kit.new()
				o.ink(MUST, 2)
				o.prism(Kit.ring(0, 0, 6.6, 6.6, 0, 12), -2, 2.5)
				o.ink("3b2723", 0)
				o.prism(Kit.ring(0, 0, 4.2, 4.2, 0, 12), 2, 3.2)
				k.put(o, Transform3D(Basis(Vector3(0, s, 0), Vector3(0, 0, 1), Vector3(s, 0, 0)), Vector3(s * x, -y, 13)))
		return k
	k.pipe([Vector3(0, -2, 20), Vector3(0, -4, 76)], [6.5, 4.5], 9, true, false)
	k.pipe([Vector3(-74, -5, 62), Vector3(-30, -4, 64), Vector3(30, -4, 64), Vector3(74, -5, 62)], [2.8, 4, 4, 2.8], 8, true, false)
	k.ink(MUST, 2)
	k.ball(0, -4, 6.5, 6.5, 78, 6)
	k.ink("74472a", 2.2)
	k.pipe([Vector3(0, -84, 26), Vector3(0, -88, 58)], 2.6, 7, true, false)
	k.ink(MUST, 1.8)
	k.ball(0, -88, 4, 4, 60, 4)
	return k


static func _belly(x: float, y: float) -> float:
	var t := clampf((-6.0 - y) / 72.0, 0.0, 1.0)       # 0 at the yard, 1 at the foot
	var u := clampf(1.0 - pow(absf(x) / 70.0, 2.4), 0.0, 1.0)
	return lerpf(60.0, 36.0, t) + sin(PI * clampf(t * 0.92 + 0.08, 0, 1)) * 25.0 * (0.25 + 0.75 * u)


static func _band(a: float, b: float) -> Array:
	var top := func(x: float) -> float:
		var t := (x + 56) / 112
		return -70 - 40 * t * (1 - t)
	var bot := func(x: float) -> float:
		var t := (x + 64) / 128
		return -8 - 32 * t * (1 - t)
	var out := []
	for i in 5:
		var x := lerpf(a, b, i / 4.0)
		out.append(Vector2(x, top.call(x) + 1.5))
	for i in range(4, -1, -1):
		var x := lerpf(a, b, i / 4.0)
		out.append(Vector2(x, bot.call(x) - 1.5))
	return out


static func sail(id: String) -> Kit:
	var k := Kit.new()
	var o: Array = SAILS.get(id, SAILS.star)
	k.bend = [0, -6, 74]
	k.bone = SAIL
	k.ink(o[0], 3.4)
	k.sheet(SAILD, _belly, 2.4, 10.0)
	if o[1] == "stripes":
		k.ink(o[2], 0)
		for b in [[-50, -30], [-10, 10], [30, 50]]:
			k.patch(_band(b[0], b[1]))
	if o[1] == "rainbow":
		for i in 5:
			k.ink(RAIN[i], 0)
			k.patch(_band(-55 + i * 22, -33 + i * 22))
	if o[1] == "star":
		k.ink(Kit.INK, 0)
		k.patch(Art.star(20.5, 8.8, 5, 0, -44))
		k.ink(o[2], 0)
		k.patch(Art.star(17, 7, 5, 0, -44))
	if o[1] == "sun":
		k.ink("e8913a", 0)
		for i in 8:
			var a := i * PI / 4
			k.stroke("M%f %fL%f %f" % [cos(a) * 20, -44 + sin(a) * 19, cos(a) * 28, -44 + sin(a) * 26], 5.4)
		k.ink(Kit.INK, 0)
		k.disc(0, -44, 17, 17)
		k.ink("f6d36b", 0)
		k.disc(0, -44, 14.6, 14.6)
	return k


## The same sail hanging from its yard, full of wind: x across, y down from the yard, z towards the bow
static func sail_tall(id: String) -> Kit:
	var k := Kit.new()
	var o: Array = SAILS.get(id, SAILS.star)
	var wide := func(y: float) -> float: return lerpf(58, 71, y / 112.0) + 6.0 * sin(PI * y / 112.0)
	var foot := func(x: float) -> float: return 112.0 - 17.0 * (1.0 - pow(x / 71.0, 2))
	var high := func(x: float, y: float) -> float:
		var u := clampf(1.0 - pow(absf(x) / 84.0, 2.2), 0, 1)
		return sin(PI * clampf(y / 112.0 * 0.80 + 0.03, 0, 1)) * 44.0 * u + y * 0.04
	var band := func(a: float, b: float) -> Array:      # from one share of its width to another, -1 to 1
		var out := []
		for i in 9:
			var y := i / 8.0 * 112.0
			out.append([a, y])
		for i in 5:
			out.append([lerpf(a, b, i / 4.0), 112.0])
		for i in range(8, -1, -1):
			out.append([b, i / 8.0 * 112.0])
		return out.map(func(p):
			var x: float = p[0] * wide.call(p[1])
			return Vector2(x, minf(p[1], foot.call(x))))
	k.bend = [0, 0, 130]
	k.bone = SAIL
	k.ink(o[0], 3.4)
	k.sheet(band.call(-1.0, 1.0), high, 2.6, 11.0)
	k.two = false
	var on := func(shape, colour, step := 0.0, lift := 0.0):
		k.ink(colour, 0)
		k.patch(shape, lift, step)
	if o[1] == "stripes":
		for b in [-0.70, 0.0, 0.70]:
			on.call(band.call(b - 0.15, b + 0.15), o[2], 9.0)
	if o[1] == "rainbow":
		for i in 5:
			on.call(band.call(-0.98 + i * 0.392, -0.588 + i * 0.392), RAIN[i], 9.0)
	if o[1] == "star":
		on.call(Art.star(36, 16, 5, 0, 52), Kit.INK, 5.0)
		on.call(Art.star(31, 13, 5, 0, 52), o[2], 5.0, 1.6)
	if o[1] == "sun":
		for i in 8:
			var a := i * PI / 4
			k.ink("e8913a", 0)
			k.stroke("M%f %fL%f %f" % [cos(a) * 31, 52 + sin(a) * 31, cos(a) * 43, 52 + sin(a) * 43], 8.0)
		on.call(Kit.ring(0, 52, 25, 25, 0, 22), Kit.INK, 7.0)
		on.call(Kit.ring(0, 52, 22, 22, 0, 22), "f6d36b", 5.0, 1.6)
	var out := Kit.new()
	out.put(k, Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)), Vector3(0, 14, 172)))
	return out


## The flag at the top of the mast, blowing to the ship's left
static func flag_tall(id: String) -> Kit:
	var k := Kit.new()
	var f := flag(id)
	k.put(f, Transform3D(Basis(Vector3(-1.25, 0, 0), Vector3(0, 0, 1.25), Vector3(0, 1.25, 0)), Vector3(0, -68, 82)))
	return k


## A point on the flag: u from the pole to its end, v from top to bottom
static func _flag_at(u: float, v: float) -> Vector2:
	return Vector2(-44 * u, -88 - 28 + 28 * v + 4 * u + 2.5 * sin(u * TAU))


static func _flag_z(x: float, _y: float) -> float:
	return 57.0 + 2.6 * sin(-x / 44.0 * TAU + 0.6)


static func _quad(u0: float, v0: float, u1: float, v1: float) -> Array:
	var out := []
	for i in 7:
		out.append(_flag_at(lerpf(u0, u1, i / 6.0), v0))
	for i in range(6, -1, -1):
		out.append(_flag_at(lerpf(u0, u1, i / 6.0), v1))
	return out


static func flag(id: String) -> Kit:
	var k := Kit.new()
	k.bend = [0, -104, 60]
	k.bone = FLAG
	k.ink(FLAGS.get(id, MUST), 2.6)
	if id == "pennant" or not FLAGS.has(id):
		k.sheet([Vector2(0, -112), Vector2(-14, -108), Vector2(-28, -103), Vector2(-14, -98), Vector2(0, -92)], _flag_z, 2.0, 6.0)
		return k
	k.sheet(_quad(0, 0, 1, 1), _flag_z, 2.0, 6.0)
	var m := _flag_at(0.5, 0.5)
	match id:
		"heart":
			k.ink(RED, 0)
			k.patch(Kit.Curves.outline("M0 7C-9 0-12-4-12-8C-12-13-5-14 0-8C5-14 12-13 12-8C12-4 9 0 0 7Z", 2.0)[0].map(func(p): return p * 1.05 + m + Vector2(0, 2)), 0, 3)
		"star":
			k.ink(CREAM, 0)
			k.patch(Art.star(12, 5.2, 5, m.x, m.y), 0, 3)
		"checks":
			k.ink(RED, 0)
			for a in 3:
				for b in 2:
					if (a + b) % 2 == 0:
						k.patch(_quad(a / 3.0, b / 2.0, (a + 1) / 3.0, (b + 1) / 2.0), 0, 5)
		"rainbow":
			for i in 5:
				k.ink(RAIN[i], 0)
				k.patch(_quad(0, i / 5.0, 1, (i + 1) / 5.0), 0, 5)
	return k


static func cannon() -> Kit:
	var k := Kit.new()
	k.ink("3a3540", 3)
	k.pipe([Vector3(0, -58, 34), Vector3(0, -104, 36)], [9, 7.5], 10, true)
	k.pipe([Vector3(0, -100, 36), Vector3(0, -107, 36)], 9.5, 10, false)
	return k


static func ball() -> Kit:
	var k := Kit.new()
	k.ink("3a3540", 3)
	k.ball(0, 0, 15, 15, 0, 15)
	k.ink("8a8494", 0)
	k.disc(-5, -6, 5, 5)
	return k


## White water at the bow and behind the ship, flat on the sea
static func wake() -> Kit:
	var k := Kit.new()
	k.shade = false
	k.lit = false
	k.bone = NAIL
	k.ink(FOAM, 0)
	k.tops = [func(_x, _y): return 1.0]
	k.bend = [0, -70, 170]
	for s in [-1, 1]:
		k.stroke("M%d-70Q%d 10 %d 118" % [s * 26, s * 48, s * 72], 8, 0, true, 10)
		k.stroke("M%d 60Q%d 96 %d 128" % [s * 18, s * 26, s * 34], 5, 0, true, 10)
	k.stroke("M-34-78Q0-122 34-78", 8, 0, true, 8)
	return k


static func ripple(r := 62.0, thick := 4.0) -> Kit:
	var k := Kit.new()
	k.shade = false
	k.lit = false
	k.w = 0
	_fan(k, Kit.ring(0, 0, r, r, 0, 28), Kit.ring(0, 0, r - thick, r - thick, 0, 28), Color(FOAM), Color(FOAM), 1.0, 1.0)
	return k


# ---------------------------------------------------------------- the parrot

const WING := Facts.WING
const CARRY := Facts.CARRY

static func parrot() -> Kit:
	var k := Kit.new()
	k.bone = 3
	k.ink("2f7470", 3)
	k.puff("M-16 14L-46 48Q-42 55-35 51L-8 22Z", 4, -4)
	k.ink(MUST, 3)
	k.puff("M-10 18L-30 56Q-23 60-19 54L-2 24Z", 4, 0)
	k.bone = 0
	k.twig("M-2 30L-4 41", "8c7f72", 4.4, 0, 2)
	k.twig("M8 30L9 41", "8c7f72", 4.4, 2, 2)
	k.twig("M-10 42h11", "8c7f72", 4, 2, 2)
	k.twig("M3 42h11", "8c7f72", 4, 4, 2)
	k.ink(RED, 3.4)
	k.puff("M-8-14C10-18 22-2 18 16C14 32-2 36-12 28C-24 18-26-8-8-14Z", 16, 0)
	k.ink("e87a5a", 0)
	k.patch("M14 0C16 14 10 26-2 29C6 22 10 10 14 0Z")
	k.bone = 1
	k.ink(RED, 2.4)
	k.puff("M-2-38C-4-50 3-53 7-45C8-54 17-53 14-42Z", 4, 2)
	k.ink(RED, 3.4)
	k.ball(8, -26, 17, 17, 4, 15)
	k.ink(CREAM, 0)
	k.disc(13.5, -27, 9.2, 9)
	k.ink("d9c4a0", 0)
	k.stroke("M8-21q3 1 6 0", 1.6)
	k.ink("3b2723", 2)
	k.puff("M22-21C26-21 29-19 30-16C27-13 23-14 21-17Z", 3, 13)
	k.ink("efe0c2", 2.6)
	k.puff("M20-33C31-36 38-27 34-13C31-19 27-20 21-20Z", 6, 14)
	Art._eye(k, 13.6, -28.4, 4.4, 5.4, 0.8)
	k.ink(Kit.INK, 0)
	k.stroke("M8-36q5-3 11 0", 2.4)
	k.bone = WING
	k.ink("2f7470", 3)
	k.puff("M-6-8C-22-12-42-2-48 20C-38 16-30 18-24 20C-14 14-4 6-6-8Z", 5, 17)
	k.ink(MUST, 0)
	k.patch("M-8-7C-15-10-24-5-28 2C-20 3-12 0-8-7Z")
	k.ink("245a5e", 0)
	k.stroke("M-41 13l9-2", 2.2)
	k.stroke("M-34 17l8-3", 2.2)
	k.bone = CARRY
	k.ink("ecd7a4", 2.6)
	k.pipe([Vector3(-20, 48, 6), Vector3(20, 48, 6)], 8, 9, true)
	k.ink(RED, 0)
	k.stroke("M0 41V55", 4.4)
	k.ink("c49a5e", 2)
	k.ball(-25, 48, 3.4, 7.4, 6, 7)
	return k


# ---------------------------------------------------------------- grumpy but harmless

const SH := "9fb3c4"
const SHL := "cbd7e0"
const SHD := "8399ae"

static func _ripples(k: Kit, rx: float, ry: float, y := 0.0, dark := ""):
	k.shade = false
	k.lit = false
	var was := k.bone
	k.bone = NAIL
	k.w = 0
	_fan(k, Kit.ring(0, y, rx * 1.16, ry * 1.18, 0, 26), Kit.ring(0, y, rx * 0.94, ry * 0.9, 0, 26), Color("559a9e"), Color("80b9b0"), 0.6, 0.8)
	_fan(k, Kit.ring(0, y, rx * 0.94, ry * 0.9, 0, 26), Kit.ring(0, y, 1, 1, 0, 26), Color("80b9b0"), Color(dark if dark else "74ada8"), 0.8, 1.0)
	_fan(k, Kit.ring(0, y, rx * 0.95, ry * 0.93, 0, 26), Kit.ring(0, y, rx * 0.89, ry * 0.85, 0, 26), Color(FOAM), Color(FOAM), 1.6, 1.6, Vector2(1, 1))
	k.bone = was
	k.lit = true
	k.shade = true


## Only its fin shows. It swims to the right.
static func fin() -> Kit:
	var k := Kit.new()
	_ripples(k, 50, 24, 6)
	k.ink(FOAM, 0)
	k.lit = false
	k.shade = false
	k.tops = [func(_x, _y): return 2.0]
	for p in ["M-22 0Q-38-6-50-13Q-58-17-68-17", "M-22 14Q-38 20-50 26Q-58 30-68 30"]:
		k.stroke(p, 5, 0, true)
	k.disc(-56, 6, 3, 3)
	k.disc(-40, 5, 3.4, 3.4)
	k.lit = true
	k.shade = true
	var f := Kit.new()
	f.bone = 3
	f.ink(SH, 3.2)
	f.puff("M22 11C18-12 8-38-6-44C-14-47-17-38-16-29C-15-14-18 0-27 11Z", 6, 0, 5)
	f.ink(SHD, 0)
	f.patch("M-6-42C-14-45-16-37-15-29C-14-14-17 0-25 10H-12C-9-4-10-22-6-42Z")
	f.ink(SHL, 0)
	f.stroke("M13 2C9-14 2-30-4-37", 4.4, 0.2, true)
	f.ink(FOAM, 1.6)
	f.shade = false
	for p in [[-24, 9, 6], [-12, 12, 6], [2, 13, 7], [15, 12, 6], [25, 9, 5]]:
		f.ball(p[0], p[1], p[2] * 1.3, p[2] * 0.6, 4, p[2] * 0.7)
	k.put(f, Transform3D(World.flat().inverse() * World.lean(), Vector3(0, -2, 6)))
	return k


## A whole shark seen from above, just under the water
static func shark() -> Kit:
	var k := Kit.new()
	_ripples(k, 64, 32)
	k.ink(SH, 2.6)
	for s in [-1, 1]:
		k.puff("M14 %dC8 %d-2 %d-12 %dC-8 %d-6 %d-2 %dZ" % [s * 11, s * 26, s * 34, s * 36, s * 26, s * 18, s * 12], 3, 4)
	k.ink(SH, 3)
	k.puff("M54 0C50-12 28-18 2-17C-20-15-34-8-40 0C-34 8-20 15 2 17C28 18 50 12 54 0Z", 12, 4)
	k.ink(SHL, 0)
	k.patch("M50-3C40-12 26-15 8-15C20-11 34-8 50-3Z")
	k.patch("M50 3C40 12 26 15 8 15C20 11 34 8 50 3Z")
	k.ink(SHD, 2)
	k.puff("M10 0Q-6-6-22-1Q-6 4 10 0Z", 9, 14)
	for s in [-1, 1]:
		k.ink("fffaf0", 1.8)
		k.ball(38, s * 8, 4.2, 3.8, 12, 3)
		k.ink(Kit.INK, 0)
		k.disc(39.6, s * 8, 2.2, 2.2)
	k.bone = 3
	k.ink(SH, 2.6)
	k.puff("M-36 0C-45-4-53-15-62-26C-58-12-56-4-56 0C-56 4-58 12-62 26C-53 15-45 4-36 0Z", 4, 4)
	return k


static func croc() -> Kit:
	var k := Kit.new()
	_ripples(k, 74, 34, 0, "5f938c")
	var up := Kit.new()
	up.ink("6f8c5c", 2.6)
	up.puff("M-74 6Q-58-4-40 0L-40 12Q-58 14-74 6Z", 6, -4)
	up.ink("6f8c5c", 3)
	up.puff("M-46 12C-42-12 10-16 24-4L24 14Q-10 20-46 12Z", 15, 0)
	up.ink("8fac78", 0)
	up.stroke("M-38 6Q-10 0 18 4", 4, 0.2, true)
	up.ink("557457", 2)
	for x in [-35, -23, -11, 1]:
		up.puff("M%d %dQ%d %d %d %dZ" % [x - 7, 0 if x < -20 else -4, x, -13 if x < -20 else -17, x + 7, 0 if x < -20 else -4], 3, 3)
	up.ink("6f8c5c", 2.6)
	up.puff("M14 8Q40 5 64 9Q69 12 64 16Q40 18 14 16Z", 8, 6)
	# his top jaw, which yawns, with his eyes on it
	up.bone = 4
	up.ink("d98d80", 0)
	up.puff("M18 10Q40 8 62 11L62 13Q40 15 18 14Z", 7, 7)
	up.ink("6f8c5c", 3)
	up.puff("M10 10C10-8 26-16 40-11Q56-6 67 4Q70 11 62 12L14 13Z", 11, 8)
	up.ink("557457", 1.6)
	up.ball(59, 0, 3.4, 3, 14, 3)
	for e in [[23, -13, 9.5, 6.2], [40, -12, 8.6, 5.6]]:
		up.ink("6f8c5c", 2.6)
		up.ball(e[0], e[1], e[2], e[2], 10, 8)
		up.shade = false
		up.ink("fffaf0", 2)
		up.ball(e[0] + 0.5, e[1] + 0.8, e[3], e[3], 16, 3)
		up.ink(Kit.INK, 0)
		up.disc(e[0] + 2, e[1] + 2.0, e[3] * 0.48, e[3] * 0.5)
		# heavy, sleepy lids
		up.ink("8fac78", 1.8)
		up.puff([Vector2(e[0] - e[3] - 0.8, e[1] + 0.4), Vector2(e[0] - e[3] * 0.7, e[1] - e[3] * 0.8), Vector2(e[0], e[1] - e[3] * 1.12), Vector2(e[0] + e[3] * 0.85, e[1] - e[3] * 0.8), Vector2(e[0] + e[3] + 1.4, e[1] + 0.4)], 4, 17)
		up.shade = true
	k.put(up, Transform3D((World.flat().inverse() * World.lean()).scaled(Vector3.ONE), Vector3(0, -2, 5)))
	return k


## Bigger than he looks, and only wants to see who's there. He's two squares each way, and (0, 0) is their middle.
static func kraken() -> Kit:
	var k := Kit.new()
	_ripples(k, 128, 104, 4, "4c8580")
	var stand := func(o: Kit, x: float, y: float, size := 1.0, flip := false):
		var b: Basis = (World.flat().inverse() * World.lean()).scaled(Vector3.ONE * size)
		if flip:
			b = b * Basis(Vector3.UP, PI)
		k.put(o, Transform3D(b, Vector3(x, -y, 2)))
	var n := 0
	for t in [[-80, -40, 1], [84, -42, 0], [-104, 50, 1], [106, 50, 0], [-62, 108, 1]]:
		var o := Kit.new()
		o.bone = [3, 4, 5, 6, 0][n]
		o.ink("a487cf", 3.4)
		var pts := []
		var rs := []
		for p in [[0, 2, 14], [-2, -24, 12.5], [0, -48, 11], [8, -68, 9.6], [22, -80, 8.4], [36, -78, 7.2], [41, -66, 6], [36, -57, 4.8], [29, -61, 3.6]]:
			pts.append(Vector3(p[0], p[1], 0))
			rs.append(p[2])
		o.pipe(pts, rs, 9)
		o.two = true
		o.ink("efe3f8", 0)
		for p in [[8, -8, 5], [6, -25, 4.6], [7, -42, 4.2], [13, -56, 3.8], [22, -68, 3.2]]:
			o.disc(p[0], p[1], p[2], p[2] * 0.8)
		o.ink("c9b3e6", 0)
		o.stroke("M-8-6C-9-30-6-52 3-68", 4.4, 0, true)
		stand.call(o, t[0], t[1], 1.0 if n < 4 else 0.72, t[2] == 1)
		n += 1
	var h := Kit.new()
	h.bone = 1
	h.ink("a487cf", 3.6)
	h.puff("M-54 34C-70-10-60-54 0-56C60-54 70-10 54 34Q0 44-54 34Z", 40, 0, 9)
	h.ink("c9b3e6", 0)
	h.stroke("M-42-4C-40-26-26-40-8-44", 8, 0.4, true)
	h.ink("8467b3", 0)
	h.disc(32, -34, 5.4, 5)
	h.disc(2, -46, 4.4, 4)
	h.disc(44, -18, 3.8, 3.6)
	h.ink("e79aa8", 0)
	h.disc(-40, 14, 8, 4.6)
	h.disc(40, 14, 8, 4.6)
	h.ink(Kit.INK, 0)
	h.stroke("M-11 16Q0 26 11 16", 3.6)
	for s in [-1, 1]:
		h.shade = false
		h.bone = 2
		h.ink("fffaf0", 2.8)
		h.ball(s * 20, -4, 15, 16, h.seat(s * 20, -4) - 2, 6)
		h.ink(Kit.INK, 0)
		h.disc(s * 20 + 1.5, -2, 8, 9)
		h.ink("ffffff", 0)
		h.disc(s * 20 + 4.5, -6, 2.8, 2.8, 0, 0.3)
		h.bone = 1
	h.ink("8467b3", 0)
	h.stroke("M-34-24q12-8 24-2", 4)
	h.stroke("M34-24q-12-8-24-2", 4)
	stand.call(h, 0, 22, 1.12)
	# foam where he comes up
	k.shade = false
	k.ink(FOAM, 1.8)
	for i in 9:
		k.ball(-58 + i * 14.5, 26 + sin(i * 1.1) * 7, 10, 6, 6, 6)
	return k


# ---------------------------------------------------------------- clouds: three puffs that part to the sides

const CLOUDS := [[[0.17, 0.66, 0.30], [0.30, 0.42, 0.30], [0.10, 0.42, 0.21]], [[0.5, 0.34, 0.34], [0.5, 0.70, 0.31], [0.36, 0.64, 0.27], [0.64, 0.64, 0.27]], [[0.7, 0.42, 0.30], [0.84, 0.66, 0.29], [0.9, 0.40, 0.21]]]

static func cloud() -> Kit:
	var k := Kit.new()
	var W := 2.88 * 32                   # drawn at a quarter of its size, for fewer triangles
	var H := 1.94 * 32
	for n in 3:
		k.bone = 3 + n
		k.shade = true
		for c in CLOUDS[n]:
			k.ink("fbf0d6", 1.1)
			var r: float = c[2] * H
			k.ball((c[0] - 0.5) * W, (c[1] - 0.5) * H, r, r * 0.94, [0, 3, 0][n], r * 0.62, 0, 13)
		for c in CLOUDS[n]:
			var r: float = c[2] * H
			k.ink("fffdf6", 0)
			k.disc((c[0] - 0.5) * W - r * 0.26, (c[1] - 0.5) * H - r * 0.36, r * 0.40, r * 0.26, -14, -0.2)
			k.ink("dcc8a2", 0)
			k.stroke("M%f %fq%f %f %f %f" % [(c[0] - 0.5) * W - r * 0.55, (c[1] - 0.5) * H + r * 0.42, r * 0.5, r * 0.42, r * 1.1, 0.0], 1.3, -0.2, true, 2.0)
	var out := Kit.new()
	out.add(k, 0, 0, 0, 4.0)
	return out


static func gull() -> Kit:
	var k := Kit.new()
	for s in [-1, 1]:
		k.bone = 4 if s < 0 else 5
		k.ink(CREAM, 2.8)
		k.puff("M%d-4C%d-14 %d-16 %d-6C%d-4 %d 2 %d 9Z" % [s * 5, s * 18, s * 38, s * 58, s * 40, s * 22, s * 5], 2.4, 0)
		k.ink("6e7480", 0)
		k.patch("M%d-6C%d-6 %d-5 %d-4L%d-11Z" % [s * 57, s * 50, s * 46, s * 42, s * 46])
	k.bone = 0
	k.ink(CREAM, 2.4)
	k.puff("M-6 14L0 27L6 14Z", 3)
	k.ball(0, 2, 8, 15, 1, 7)
	k.ball(0, -12, 6.8, 6.8, 3, 6)
	k.ink(MUST, 1.8)
	k.puff("M-2.8-17L0-27L2.8-17Z", 2, 3)
	return k


# ---------------------------------------------------------------- the My ship page, and the launcher's pictures

## A wave cut out of card: a row of curling crests, standing up
static func wave(wide: float, high: float, step: float, colour: String, light: String, seed_: float) -> Kit:
	var k := Kit.new()
	var top := []
	var n := int(wide / 7)
	for i in n + 1:
		var x := -wide / 2 + wide * i / n
		var t := fposmod(x / step + seed_, 1.0)
		var y := -high * (0.35 + 0.65 * pow(sin(PI * pow(t, 0.8)), 1.5))
		top.append(Vector2(x, y))
	var body := top.duplicate()
	body.append(Vector2(wide / 2, 190))
	body.append(Vector2(-wide / 2, 190))
	k.w = 0
	k.lit = false
	k.col = Kit.INK
	k.prism(body.map(func(p): return p + Vector2(0.8, -3.2)), -7, 2)
	k.lit = true
	k.col = Color(colour)
	k.prism(body, -6, 6)
	k.lit = false
	k.ink(light, 0)
	for d in [[0.0, 11.0], [24.0, 3.6], [44.0, 2.4]]:
		var band := []
		for p in top:
			band.append(p + Vector2(0, 5 + d[0]))
		for i in range(top.size() - 1, -1, -1):
			var thick: float = d[1] * (0.4 + 0.6 * absf(sin(top[i].x * 0.021 + seed_ * 5 + d[0])))
			band.append(top[i] + Vector2(0, 5 + d[0] + thick))
		var tr := Geometry2D.triangulate_polygon(PackedVector2Array(band))
		var base := k.v.size()
		for p in band:
			k._p(Vector3(p.x, p.y, 7), Vector3.BACK)
		for i in range(0, tr.size(), 3):
			k._t(base + tr[i], base + tr[i + 1], base + tr[i + 2], false)
	return k


## The sun, with its rays: for the back of a scene seen from the side
static func sunburst() -> Kit:
	var k := Kit.new()
	k.lit = false
	k.ink("f0dfa0", 0)
	for i in 24:
		var a := TAU * i / 24
		k.prism([Vector2(cos(a - 0.05), sin(a - 0.05)) * 120, Vector2(cos(a + 0.05), sin(a + 0.05)) * 120, Vector2(cos(a + 0.068), sin(a + 0.068)) * 900, Vector2(cos(a - 0.068), sin(a - 0.068)) * 900], -9, -8)
	k.ink("fff3c9", 0)
	k.prism(Kit.ring(0, 0, 112, 112, 0, 48), -4, -3)
	return k
