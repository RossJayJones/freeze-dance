extends RefCounted
## The things for sale in the garage, and what each does to the truck.

const SHOP := [
	["pattern", [["plain", "Plain", 0], ["flames", "Flames", 15], ["lightning", "Lightning", 15], ["stripes", "Stripes", 10], ["stars", "Stars", 10],
		["blocks", "Blocks", 70], ["shark", "Shark", 250], ["dragon", "Dragon", 800]]],
	["paint", [["red", "Red", 0], ["blue", "Blue", 5], ["green", "Green", 5], ["orange", "Orange", 5], ["purple", "Purple", 5], ["black", "Black", 5],
		["pink", "Pink", 10], ["gold", "Gold", 200]]],
	["rims", [["yellow", "Yellow wheels", 0], ["silver", "Silver wheels", 5], ["red", "Red wheels", 5], ["blue", "Blue wheels", 5],
		["spikes", "Spiky wheels", 100], ["glow", "Glowing wheels", 150]]],
	["top", [["none", "Nothing on top", 0], ["flag", "Pirate flag", 30], ["siren", "Siren", 50], ["crown", "Crown", 500]]],
	["trail", [["none", "Just dust", 0], ["bubbles", "Bubbles", 20], ["stars", "Star trail", 120], ["rainbow", "Rainbow smoke", 400]]]]
const FIRST := {pattern = "plain", paint = "red", rims = "yellow", top = "none", trail = "none"}

const PAINT := {red = Color("c93a24"), blue = Color("3478c0"), green = Color("46984a"), orange = Color("ee7f1c"), purple = Color("8450b4"), black = Color("47434f"), pink = Color("f06ba8"), gold = Color("ffc62c")}
const RIM := {yellow = Color("efa827"), silver = Color("c9d0d4"), red = Color("d8432c"), blue = Color("4a90d8"), spikes = Color("c9d0d4"), glow = Color("7be034")}
const CREAM := Color("fbf0d6")
# a pattern's two colours, picked to stand out on each paint
const FIRE := {red = ["ffa01f", "fff0a0"], orange = ["b3231a", "ffd84a"], any = ["ff8a1f", "ffe04a"]}
const BOLT := {orange = ["fffbe0", "8fd8f2"], any = ["ffdf3a", "fffbe0"]}
const BLOCKS := ["d8352a", "2f6fd0"]
const SHARK := ["f6f4ec", "f6f4ec"]
const DRAGON := {orange = ["a83ad0", "fff0a0"], gold = ["c8321e", "fff6d0"], red = ["ffb02e", "ffe98a"], any = ["ff8a2a", "ffe14a"]}


## The truck material's seven colours: see kit.gd's slots
static func tints(look: Dictionary) -> PackedVector3Array:
	var p: Color = PAINT[look.paint]
	var r: Color = RIM[look.rims]
	var ab := [CREAM, Color("efa827")]
	if look.pattern == "flames":
		ab = FIRE.get(look.paint, FIRE.any)
	elif look.pattern == "lightning":
		ab = BOLT.get(look.paint, BOLT.any)
	elif look.pattern == "blocks":
		ab = BLOCKS
	elif look.pattern == "shark":
		ab = SHARK
	elif look.pattern == "dragon":
		ab = DRAGON.get(look.paint, DRAGON.any)
	var out := PackedVector3Array()
	for c in [Color.WHITE, p, p.darkened(0.30), Color(ab[0]), Color(ab[1]), r, r.darkened(0.55)]:
		out.append(Vector3(c.r, c.g, c.b))
	return out
