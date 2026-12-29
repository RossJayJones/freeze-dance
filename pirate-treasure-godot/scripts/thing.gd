extends Node3D
## Something made of the drawings: one mesh with its outline (scripts/kit.gd) and a flat shadow. What its parts do by
## themselves is worked out on the graphics chip (shaders/life.gdshaderinc).

const Store := preload("res://scripts/store.gd")
const World := preload("res://scripts/world.gd")

static var toon: Shader
static var shade: Shader
static var shadows := true
static var everyone := []

var mat := ShaderMaterial.new()
var dark_mat: ShaderMaterial
var body := MeshInstance3D.new()
var dark: MeshInstance3D
var shift := PackedVector4Array()
var rest := PackedFloat32Array()
var turns := PackedVector4Array()
var hows := PackedVector4Array()


## make gives the Kit. life is [at, how, rest]. basis is how the drawing stands: World.lean() or World.flat().
func _init(id := "", make := Callable(), life := [], stand := Basis.IDENTITY, size := 1.0, casts := true):
	if id.is_empty():
		return
	if toon == null:
		toon = load("res://shaders/toon.gdshader")
		shade = load("res://shaders/shade.gdshader")
	var m: Array = Store.thing(id, func(): return make.call().meshes())
	mat.shader = toon
	body.mesh = m[0]
	body.material_override = mat
	body.basis = stand.scaled(Vector3.ONE * World.UNIT * size)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.extra_cull_margin = 60.0
	add_child(body)
	if casts and m[1]:
		dark = MeshInstance3D.new()
		dark.mesh = m[1]
		dark_mat = ShaderMaterial.new()
		dark_mat.shader = shade
		dark.material_override = dark_mat
		dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dark.extra_cull_margin = 200.0
		dark.basis = body.basis
		dark.visible = shadows
		add_child(dark)
	shift.resize(8)
	rest.resize(8)
	turns.resize(8)
	hows.resize(8)
	if life:
		turns = life[0]
		hows = life[1]
		if life.size() > 2:
			rest = life[2]
	both(&"at", turns)
	both(&"how", hows)
	both(&"rest", rest)
	both(&"shift", shift)
	both(&"phase", randf() * 6.0)


func both(k: StringName, v):
	mat.set_shader_parameter(k, v)
	if dark_mat:
		dark_mat.set_shader_parameter(k, v)


func ground(y: float):
	if dark_mat:
		dark_mat.set_shader_parameter(&"ground", y)
	return self


func near(k: float):
	mat.set_shader_parameter(&"near", k)
	return self


## Move a part along by some of the drawing's units, and make it smaller: gone is 0 to 1
func move(part: int, by: Vector3, gone := 0.0):
	shift[part] = Vector4(by.x, by.y, by.z, gone)
	both(&"shift", shift)


func _enter_tree():
	everyone.append(self)
	if dark:
		dark.visible = shadows


func _exit_tree():
	everyone.erase(self)
