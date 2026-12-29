extends RefCounted
## Puts an island together from what levels.gd says about it: the land with its hut, tub or rock, and the animal in, on or
## beside it. Everything the clues can ask about is here, so check any change with test/sheet.tscn.

const Facts := preload("res://scripts/facts.gd")
const Store := preload("res://scripts/store.gd")
const World := preload("res://scripts/world.gd")
const Levels := preload("res://scripts/levels.gd")
const Thing := preload("res://scripts/thing.gd")
const WIDE := ["pig", "dog"]
const ANIMALS := ["pig", "dog", "cat", "hen", "frog", "crab"]


## What stands on its sand, as sea_art.gd calls it
static func place_of(o: Dictionary) -> String:
	if o.get("decoy", false):
		return "decoy_palm" if o.place == "palm" else "decoy_rocks"
	if o.x:
		return "hill"
	if o.place:
		return o.place
	return "" if o.animal else "sand"


static func land(w: int, place: String, big := false) -> Thing:
	var t := Thing.new("isle_%d_%s_%d" % [w, place, int(big)], Store.maker("sea_art", "island", [w, place, big]), Facts.water_life(), World.flat())
	t.ground(World.LAND)
	return t


static func animal_id(o: Dictionary) -> String:
	if o.animal == "pig" and o.place == "tub":
		return "pig_bath"
	if o.animal == "dog" and o.place == "mud":
		return "dog_mud"
	return o.animal


static func animal(o: Dictionary) -> Thing:
	var id := animal_id(o)
	var wide: bool = o.animal in WIDE
	var size: Array = Facts.SIZE[o.animal]
	var up := Vector2.ZERO
	var add := Vector3(0, 0, 0.27)
	var k: float = size[0]
	match o.place:
		"tub":
			# low enough to be in it, and to stay on the screen in the top row
			up = Vector2(0, 6 if o.animal in ["pig", "dog"] else 4)
			add = Vector3(0, 0.27, 0.33)
			k = size[1] * (1.05 if id == "pig_bath" else 1.0)
		"mud":
			k = size[1]
			add.z = 0.32
		"hut":
			up = Vector2(0, 82) if wide else Vector2(30, 60)
			k = size[2]
		"rock":
			up = Vector2(-2, 70) if wide else Vector2(-4, 66)
			k = size[2]
	if o.big:
		k *= 1.3 if o.place == "" else 1.14
		up *= 1.08 if o.place == "hut" else 1.16
	var t := Thing.new(id, Store.maker("art", "make", [id]), Facts.life(id), World.lean(), k)
	t.position = Vector3(up.x / 128, World.LAND, 0) + World.lean() * Vector3(0, up.y / 128, 0.1) + add
	t.ground(World.LAND)
	return t


static func cross() -> Thing:
	var x := Thing.new("xmark", Store.maker("art", "make", ["xmark"]), [], World.lean(), 0.95)
	x.position = Vector3(0, World.LAND, 0.32) + World.lean() * Vector3(0, 0.46, 0.33)
	return x


## The whole island, for the chart. bare: without the water round it
static func whole(o: Dictionary, bare := false) -> Node3D:
	var n := Node3D.new()
	var l := land(Levels.width(o), place_of(o), o.big)
	if bare:
		l.move(Facts.NAIL, Vector3.ZERO, 1.0)
	n.add_child(l)
	if o.animal:
		n.add_child(animal(o))
	return n
