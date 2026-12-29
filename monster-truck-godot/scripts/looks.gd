extends RefCounted
## The things for sale in the garage, and what each does to the truck.

const SHOP := [
	["pattern", [["plain", "Plain", 0], ["flames", "Flames", 15], ["lightning", "Lightning", 15], ["stripes", "Stripes", 10], ["stars", "Stars", 10]]],
	["paint", [["red", "Red", 0], ["blue", "Blue", 5], ["green", "Green", 5], ["orange", "Orange", 5], ["purple", "Purple", 5], ["black", "Black", 5]]],
	["rims", [["yellow", "Yellow wheels", 0], ["silver", "Silver wheels", 5], ["red", "Red wheels", 5], ["blue", "Blue wheels", 5]]]]
const FIRST := {pattern = "plain", paint = "red", rims = "yellow"}

const PAINT := {red = Color("c93a24"), blue = Color("3478c0"), green = Color("46984a"), orange = Color("ee7f1c"), purple = Color("8450b4"), black = Color("47434f")}
const RIM := {yellow = Color("efa827"), silver = Color("c9d0d4"), red = Color("d8432c"), blue = Color("4a90d8")}
const CREAM := Color("fbf0d6")
# a pattern's two colours, picked to stand out on each paint
const FIRE := {red = ["ffa01f", "fff0a0"], orange = ["b3231a", "ffd84a"], any = ["ff8a1f", "ffe04a"]}
const BOLT := {orange = ["fffbe0", "8fd8f2"], any = ["ffdf3a", "fffbe0"]}


## The truck material's seven colours: see kit.gd's slots
static func tints(look: Dictionary) -> PackedVector3Array:
	var p: Color = PAINT[look.paint]
	var r: Color = RIM[look.rims]
	var ab := [CREAM, Color("efa827")]
	if look.pattern == "flames":
		ab = FIRE.get(look.paint, FIRE.any)
	elif look.pattern == "lightning":
		ab = BOLT.get(look.paint, BOLT.any)
	var out := PackedVector3Array()
	for c in [Color.WHITE, p, p.darkened(0.30), Color(ab[0]), Color(ab[1]), r, r.darkened(0.55)]:
		out.append(Vector3(c.r, c.g, c.b))
	return out
