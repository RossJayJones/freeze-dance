extends RefCounted
## Shapes, sounds and pictures are all worked out in code. That's slow on a TV, so bake/bake.gd works them out ahead of
## time and keeps them in baked/things.res. Without that file, or in the editor when the code behind it has changed,
## each thing is made here the first time it's wanted.

const Kit := preload("res://scripts/kit.gd")
const PATH := "res://baked/things.res"
const FROM := ["res://scripts/kit.gd", "res://scripts/models.gd", "res://scripts/extras.gd", "res://scripts/stuff.gd", "res://scripts/sand.gd", "res://scripts/crane.gd", "res://scripts/wall.gd",
	"res://scripts/sound.gd", "res://scripts/pictures.gd"]

static var things := {}
static var opened := false
static var from_file := false


static func stamp() -> String:
	var s := ""
	for f in FROM:
		s += FileAccess.get_file_as_string(f)
	return s.md5_text()


static func open():
	if opened:
		return
	opened = true
	if not ResourceLoader.exists(PATH):
		return
	var r: Resource = load(PATH)
	# an exported game doesn't have the code as text, so there's nothing to compare
	if FileAccess.file_exists(FROM[0]) and r.get_meta("stamp", "") != stamp():
		print("baked/things.res is out of date: run tools/bake.sh. Making everything now instead.")
		return
	things = r.get_meta("things")
	from_file = true


static func has(id: String) -> bool:
	open()
	return things.has(id)


static func thing(id: String, make: Callable):
	open()
	if not things.has(id):
		if from_file or not FileAccess.file_exists(FROM[0]):
			print("not baked: " + id)
		things[id] = make.call()
	return things[id]


## A shape made by a function that returns a Kit, as a node: the shape, with its ink outline as a child
static func model(id: String, make: Callable, mat: Material = null) -> MeshInstance3D:
	var m: Array = thing(id, func(): return make.call().meshes())
	Kit.mats()
	var o := MeshInstance3D.new()
	o.mesh = m[0]
	o.material_override = mat if mat else Kit.solid
	if m[1]:
		var k := MeshInstance3D.new()
		k.mesh = m[1]
		k.material_override = Kit.line
		k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		k.name = "Ink"
		o.add_child(k)
	return o
