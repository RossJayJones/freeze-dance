extends Node3D
## One vehicle, or a car in the traffic: its shape, its springs, and what its lamps are doing. The wheels turn as it moves.

const Plan := preload("res://scripts/plan.gd")
const Store := preload("res://scripts/store.gd")
## Seconds for the left lamp to glow, then the right one, and back. That's two changes, and it must stay under 2 a second
const LIGHTS := 1.3

var kind := ""
var mat: ShaderMaterial
var ink: ShaderMaterial
var skins := []                          # the shape, its outline, and the plain blocks that cast its shadow
var blob := MeshInstance3D.new()         # in place of a shadow, on the lowest level
var lit := false                         # the emergency lights
var brake := 0.0
var dim := 1.0
var beat := [0.0, 0.0]
var rolled := 0.0
var spring := Vector3.ZERO               # how far the body is up, forward and sideways
var pushed := Vector3.ZERO
var lean := Vector3.ZERO                 # where that puts its roof
var speed := 0.0
var clock := 0.0
var lamp_clock := 0.0                    # the same for all of them


func _init(k: String, shade: Material):
	kind = k
	var made := shape(k)
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/solid.gdshader")
	ink = ShaderMaterial.new()
	ink.shader = load("res://shaders/ink.gdshader")
	mat.set_shader_parameter("hub", Plan.hub(k))
	for i in 3:
		var m := MeshInstance3D.new()
		m.mesh = made[i]
		m.material_override = [mat, ink, shade][i]
		m.custom_aabb = m.mesh.get_aabb().grow(0.3)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if i == 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		skins.append(m)
	var flat := PlaneMesh.new()
	flat.size = Vector2(Plan.long(k) * 1.3, Plan.wide(k) * 3.0)
	blob.mesh = flat
	blob.material_override = ShaderMaterial.new()
	blob.material_override.shader = load("res://shaders/blob.gdshader")
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blob.position.y = 0.03
	blob.visible = false
	add_child(blob)
	clock = randf() * 9.0


## part: "drive" or "rescue" has only the sides that are seen there. That's half the triangles
static func shape(k: String, part := "") -> Array:
	return Store.thing("vehicle_" + k + part, func(): return make(k, false, part))


## Only for the bake. whole: with the sides that the game never shows, for the icon
static func make(k: String, whole := false, part := "") -> Array:
	var V: GDScript = load("res://scripts/draw/vehicles.gd")
	var kit: RefCounted = V.make(k)
	var plain := k.trim_suffix("_bare")
	if not whole:
		kit.trim(Plan.eyes(plain, part), 0.10)
	return kit.meshes() + [V.shade(plain).mesh()]


## Put on another shape of the same vehicle
func wear(made: Array):
	for i in 2:
		skins[i].mesh = made[i]


## How brightly each lamp glows, 0 to 1. They swell and fade in turn, and never blink
static func glow(time: float) -> Array:
	var u := smoothstep(0.15, 0.85, 0.5 + 0.5 * sin(time / LIGHTS * TAU))
	return [u, 1.0 - u]


## It moved forward by so many metres in this time
func drive(by: float, dt: float):
	rolled += by / Plan.hub(kind)
	if dt > 0.0:
		var v := by / dt
		push(Vector3(0, (speed - v) * 0.055, 0))
		speed = v


func push(by: Vector3):
	pushed += by


func _process(dt: float):
	dt = minf(dt, 0.05)
	clock += dt
	pushed += (-spring * 90.0 - pushed * 9.0) * dt
	spring = (spring + pushed * dt).clampf(-0.16, 0.16)
	if not is_visible_in_tree():
		return
	beat = glow(lamp_clock) if lit else [0.0, 0.0]
	mat.set_shader_parameter("beat", Vector2(beat[0], beat[1]))
	mat.set_shader_parameter("roll", fmod(rolled, TAU))
	mat.set_shader_parameter("brake", brake)
	mat.set_shader_parameter("dim", dim)
	var s := spring + Vector3(0.006 * sin(clock * 31.0), 0, 0.005 * sin(clock * 23.0)) + Vector3(0.012 * sin(rolled * 0.9), 0, 0.010 * sin(rolled * 0.63)) * minf(1.0, speed)
	mat.set_shader_parameter("sway", s)
	ink.set_shader_parameter("sway", s)
	lean = Vector3(s.y, s.x, s.z)
