extends RefCounted
## What the gems are for: every tenth unlocks the next gift for the bulldozer, in this order

const ROWS := [["paint", "Paint"], ["hat", "Hat"], ["horn", "Horn"], ["road", "Road"]]
const ALL := {                           # [its name, what it's called when it's given]
	paint = [["Yellow", "yellow paint"], ["Red", "red paint"], ["Blue", "blue paint"], ["Pink", "pink paint"], ["Green", "green paint"], ["Purple", "purple paint"], ["Rainbow", "rainbow paint"]],
	hat = [["Hard hat", "a hard hat"], ["Crown", "a crown"], ["Cowboy hat", "a cowboy hat"], ["Party hat", "a party hat"], ["Pirate hat", "a pirate hat"]],
	horn = [["Beep beep", "a beep horn"], ["Quack", "a quack horn"], ["Moo", "a moo horn"], ["Trumpet", "a trumpet horn"], ["Siren", "a siren"]],
	road = [["Road", "a grey road"], ["Rainbow road", "a rainbow road"], ["Brick road", "a brick road"], ["Candy road", "a candy road"]]}
const PAINTS := [                        # the main colour, its shade, its shine
	["e8b33a", "b98524", "f8dc8c"], ["cf4a2f", "96321f", "ea8566"], ["3f7fa6", "2a5a78", "86b8d0"], ["d9839a", "a85a72", "f1bcc6"],
	["6f9a4e", "4c7034", "a9c583"], ["86689f", "5f4776", "b79fca"], ["ffffff", "4a3a34", "fbf0d6"]]
const RAINBOW := 6
const UNLOCK := [["paint", 1], ["hat", 1], ["horn", 1], ["road", 1], ["paint", 2], ["hat", 2], ["horn", 2], ["road", 2], ["paint", 3], ["hat", 3], ["horn", 3],
	["road", 3], ["paint", 4], ["hat", 4], ["horn", 4], ["paint", 5], ["paint", 6]]


## How many gems something needs: 0 for the first of each kind
static func need(cat: String, i: int) -> int:
	return 0 if i == 0 else 10 * (UNLOCK.find([cat, i]) + 1)


static func paint(i: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for h in PAINTS[i]:
		var c := Color(h)
		out.append(Vector3(c.r, c.g, c.b))
	return out
