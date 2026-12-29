extends Node3D
## Everything that flies about is a little cube: grass, sand, splashes, leaves, sparkles and confetti. One draw call.

const Things := preload("res://scripts/things.gd")
const MOST := 220
const PARTY := [Color("cf4a2f"), Color("e8b33a"), Color("2f8a84"), Color("fbf0d6"), Color("4a86d6"), Color("7cae4a")]

class Bit:
	var p: Vector3
	var v: Vector3
	var t := 0.0
	var life := 1.0
	var size := 0.1
	var g := 0.0
	var drag := 0.0
	var rot := Vector3.ZERO
	var spin := Vector3.ZERO
	var col: Color
	var floor_y := -100.0
	var grow := false
	var flat := 1.0
	var pull := Vector3.DOWN

var live := []
var mm: MultiMesh


func _ready():
	var o := Things.many(Things.mesh("bit"), [])
	mm = o.multimesh
	mm.instance_count = MOST
	mm.visible_instance_count = 0
	o.custom_aabb = AABB(Vector3(-300, -50, -300), Vector3(600, 200, 600))
	add_child(o)


func _add(at: Vector3, vel: Vector3, life: float, size: float, col: Color) -> Bit:
	if live.size() >= MOST:
		live.pop_front()
	var b := Bit.new()
	b.p = at
	b.v = vel
	b.life = life
	b.size = size
	b.col = col
	b.rot = Vector3(randf(), randf(), randf()) * TAU
	b.spin = Vector3(randf_range(-7, 7), randf_range(-7, 7), randf_range(-7, 7))
	live.append(b)
	return b


func clear():
	live.clear()


## Bits of grass flying from the club
func grass(at: Vector3, way: Vector3):
	for i in 12:
		var b := _add(at + Vector3(randf_range(-0.1, 0.1), 0.05, randf_range(-0.1, 0.1)), way * randf_range(0.6, 2.4) + Vector3(randf_range(-0.9, 0.9), randf_range(1.6, 3.4), randf_range(-0.9, 0.9)), 0.75, randf_range(0.05, 0.09), [Color("5d9a3e"), Color("7cae4a"), Color("9cc564")][i % 3])
		b.g = 8.0
		b.floor_y = at.y + 0.03


func sand(at: Vector3, n := 18):
	for i in n:
		var a := randf() * TAU
		var b := _add(at + Vector3(cos(a), 0, sin(a)) * 0.12, Vector3(cos(a) * randf_range(0.5, 1.5), randf_range(1.4, 3.2), sin(a) * randf_range(0.5, 1.5)), 0.8, randf_range(0.05, 0.11), [Color("f0d79d"), Color("e3c684"), Color("d3b06c")][i % 3])
		b.g = 9.0
		b.floor_y = at.y + 0.03


func splash(at: Vector3, small := false):
	for i in 10 if small else 26:
		var a := randf() * TAU
		var r := randf_range(0.3, 1.5) * (0.6 if small else 1.0)
		var b := _add(at + Vector3(cos(a), 0, sin(a)) * 0.15, Vector3(cos(a) * r, randf_range(2.0, 4.6) * (0.6 if small else 1.0), sin(a) * r), 0.95, randf_range(0.06, 0.14), [Color("bfe3e6"), Color("8fcbd3"), Color("f2fbfa")][i % 3])
		b.g = 9.5
		b.floor_y = at.y


func leaves(at: Vector3):
	for i in 14:
		var a := randf() * TAU
		var b := _add(at, Vector3(cos(a) * randf_range(0.4, 1.6), randf_range(0.6, 2.2), sin(a) * randf_range(0.4, 1.6)), randf_range(0.8, 1.3), randf_range(0.07, 0.12), [Color("6ea85f"), Color("84ba68"), Color("4f8a4c")][i % 3])
		b.g = 3.5
		b.drag = 1.4
		b.flat = 0.35


func sparkle(at: Vector3, n := 8, r := 1.0):
	for i in n:
		var a := TAU * i / n
		var b := _add(at, Vector3(cos(a) * 1.5 * r, 0.9 * r, sin(a) * 1.5 * r), 0.9, 0.11, [Color("fff6dc"), Color("f4cd5e")][i % 2])
		b.drag = 2.6
		b.grow = true


## Bits popping off the ground as something appears
func puff(at: Vector3, col: Color, n := 8):
	for i in n:
		var a := TAU * i / n
		var b := _add(at + Vector3(cos(a), 0, sin(a)) * 0.3, Vector3(cos(a) * 0.9, randf_range(0.8, 1.6), sin(a) * 0.9), 0.6, 0.09, col)
		b.g = 5.0


## Confetti falls between the camera and the course, across the whole picture
func confetti(cam: Camera3D, n: int, away := 14.0):
	var h := tan(deg_to_rad(cam.fov / 2.0)) * away
	var up := cam.global_basis.y
	for i in n:
		var at := cam.global_position - cam.global_basis.z * (away + randf_range(-2, 2)) + cam.global_basis.x * randf_range(-1.75, 1.75) * h + up * h * randf_range(1.1, 2.0)
		var b := _add(at, up * h * randf_range(-0.55, -0.25) + cam.global_basis.x * randf_range(-0.2, 0.2) * h, randf_range(3.2, 4.6), h * randf_range(0.028, 0.045), PARTY[i % 6])
		b.g = h * 0.16
		b.pull = -up
		b.flat = 0.45


func _process(dt: float):
	dt = minf(dt, 0.05)
	var keep := []
	var i := 0
	for b: Bit in live:
		b.t += dt
		if b.t >= b.life:
			continue
		b.v += b.pull * b.g * dt
		b.v *= exp(-b.drag * dt)
		b.p += b.v * dt
		b.rot += b.spin * dt
		if b.p.y < b.floor_y:
			b.p.y = b.floor_y
			b.v = Vector3(b.v.x * 0.4, -b.v.y * 0.3, b.v.z * 0.4)
			b.spin *= 0.4
		var u := b.t / b.life
		var s := b.size * (sin(minf(1.0, u * 1.4) * PI * 0.72) * 1.2 if b.grow else 1.0 - u * u * u)
		mm.set_instance_transform(i, Transform3D(Basis.from_euler(b.rot) * Basis.from_scale(Vector3(s, s * b.flat, s)), b.p))
		mm.set_instance_color(i, b.col)
		i += 1
		keep.append(b)
	live = keep
	mm.visible_instance_count = i
