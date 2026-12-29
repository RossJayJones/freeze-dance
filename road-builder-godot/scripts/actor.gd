extends Node3D
## Something that moves: one mesh with its outline in it (scripts/kit.gd), whose parts follow up to 16 bones, and a flat
## shadow. The bones are given in the drawing's units, a hundredth of a square.

const Store := preload("res://scripts/store.gd")
const NONE := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)
const UNIT := 0.01

static var shadows := true               # crisp ones; off on low, which makes do with soft ones (stage.gd)
static var toon: Shader
static var shade: Shader
static var everyone := []

var rows := PackedVector4Array()
var mat := ShaderMaterial.new()
var dark_mat := ShaderMaterial.new()
var body := MeshInstance3D.new()
var dark: MeshInstance3D


func _init(id := "", casts := true):
	if id.is_empty():
		return
	if toon == null:
		toon = load("res://shaders/toon.gdshader")
		shade = load("res://shaders/shade.gdshader")
	var m: Array = Store.model(id)
	rows.resize(48)
	for i in 16:
		bone(i, Transform3D.IDENTITY)
	mat.shader = toon
	body.mesh = m[0]
	body.material_override = mat
	body.scale = Vector3.ONE * UNIT
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(body)
	if casts:
		dark = MeshInstance3D.new()
		dark.mesh = m[1]
		dark_mat.shader = shade
		dark_mat.render_priority = 1
		dark.material_override = dark_mat
		dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dark.extra_cull_margin = 200.0
		dark.scale = body.scale
		dark.visible = shadows
		add_child(dark)
	send()


func _enter_tree():
	everyone.append(self)
	if dark:
		dark.visible = shadows


func _exit_tree():
	everyone.erase(self)


func bone(i: int, t: Transform3D):
	var b := t.basis
	rows[i * 3] = Vector4(b.x.x, b.y.x, b.z.x, t.origin.x)
	rows[i * 3 + 1] = Vector4(b.x.y, b.y.y, b.z.y, t.origin.y)
	rows[i * 3 + 2] = Vector4(b.x.z, b.y.z, b.z.z, t.origin.z)


## A turn and a stretch about a point
static func about(p: Vector3, turn := Basis.IDENTITY, move := Vector3.ZERO) -> Transform3D:
	return Transform3D(turn, p + move - turn * p)


func send():
	mat.set_shader_parameter(&"bones", rows)
	if dark and dark.visible:
		dark_mat.set_shader_parameter(&"bones", rows)
