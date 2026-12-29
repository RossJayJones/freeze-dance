extends Node3D
## What's laid on the squares: the trail being counted, the numbers left by the ball, the ring round the ball and the
## soft shadows. All the blocks are one draw call, and all the prints another.

const Things := preload("res://scripts/things.gd")
const Pictures := preload("res://scripts/pictures.gd")
const MOST := 30
const DASH := 11
const RING := 12
const SOFT := 13
const HOOP := 14
const CREAM := Color("fdf3dc")
const MUST := Color("ecb438")
const INK := Color("2b1d16")

var blocks: MultiMesh
var prints: MultiMesh
var tiles := []                 # the trail: {at, n, y, t, delay, far}
var badges := []                # numbers left as the ball goes by: {at, n, y, t, gone}
var num := 0                    # how many of the trail are lit
var nudge := 0.0
var nudge_way := Vector3.ZERO
var ring = null                 # where the dashed ring goes, or null
var hoops := []                 # ripples: {at, t, size}
var spots := []                 # soft shadows this frame: [where, size, strength]
var clock := 0.0


func _ready():
	var o := MultiMeshInstance3D.new()
	blocks = MultiMesh.new()
	blocks.transform_format = MultiMesh.TRANSFORM_3D
	blocks.use_colors = true
	blocks.mesh = Things.mesh("tile")
	blocks.instance_count = MOST
	blocks.visible_instance_count = 0
	o.multimesh = blocks
	Things.mats()
	o.material_override = Things.solid
	o.custom_aabb = AABB(Vector3(-20, -5, -20), Vector3(80, 20, 80))
	add_child(o)
	var q := PlaneMesh.new()
	q.size = Vector2.ONE
	prints = MultiMesh.new()
	prints.transform_format = MultiMesh.TRANSFORM_3D
	prints.use_colors = true
	prints.use_custom_data = true
	prints.mesh = q
	prints.instance_count = MOST * 2
	prints.visible_instance_count = 0
	o = MultiMeshInstance3D.new()
	o.multimesh = prints
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/print.gdshader")
	m.set_shader_parameter("prints", Pictures.pic("prints"))
	m.render_priority = 1
	o.material_override = m
	o.custom_aabb = AABB(Vector3(-20, -5, -20), Vector3(80, 20, 80))
	add_child(o)


## places: [square's middle, height] for each square the club could reach. The first n light up one after another.
func lay(places: Array, n: int):
	tiles.clear()
	badges.clear()
	num = n
	for i in places.size():
		tiles.append({at = places[i][0], y = places[i][1], n = i + 1, t = -i * 0.09, far = -n * 0.09 - 0.1})


func set_num(n: int):
	for i in range(num, n):
		tiles[i].t = -(i - num) * 0.06
	num = n
	if n > 0 and tiles[n - 1].t > 0.4:
		tiles[n - 1].t = 0.12


func shove(way: Vector3):
	nudge = 0.2
	nudge_way = way


func badge(at: Vector3, y: float, n: int):
	badges.append({at = at, y = y, n = n, t = 0.0, gone = -1.0})


func clear(fade := false):
	tiles.clear()
	num = 0
	if fade:
		for b in badges:
			b.gone = 0.0
	else:
		badges.clear()


## The last number goes, because something is about to happen on its square
func pick_up():
	if badges:
		badges[-1].gone = 0.0


static func pop(u: float) -> float:
	if u <= 0.0:
		return 0.0
	if u < 0.6:
		return lerpf(0.2, 1.2, 1.0 - pow(1.0 - u / 0.6, 2.0))
	return lerpf(1.2, 1.0, minf(1.0, (u - 0.6) / 0.4))


func _process(dt: float):
	dt = minf(dt, 0.1)
	clock += dt
	nudge = maxf(0.0, nudge - dt)
	var i := 0
	var j := 0
	for s in spots:
		j = _print(j, s[0], Vector2(s[1], s[1]), SOFT, Color(0.12, 0.12, 0.24, s[2]))
	spots.clear()
	if ring != null:
		j = _print(j, ring, Vector2(0.62, 0.62), RING, Color(CREAM, 0.95), clock * 1.05)
	for t in tiles:
		t.t += dt
		t.far += dt
		if t.n <= num:
			var last: bool = t.n == num
			var s := pop(t.t / 0.26)
			if s <= 0.0:
				continue
			var at: Vector3 = t.at + Vector3(0, t.y, 0)
			if last:
				at.y += 0.05 + 0.015 * sin(clock * 4.0)
				at += nudge_way * sin(nudge / 0.2 * PI) * 0.1
			blocks.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(s, s, s) * (1.06 if last else 0.94)), at))
			blocks.set_instance_color(i, CREAM if last else MUST)
			i += 1
			j = _print(j, at + Vector3(0, 0.122 * s, 0), Vector2.ONE * 0.92 * s, t.n, INK)
		else:
			j = _print(j, t.at + Vector3(0, t.y + 0.02, 0), Vector2.ONE * 0.98, DASH, Color(CREAM, clampf(t.far / 0.4, 0.0, 0.9)))
	var keep := []
	for b in badges:
		b.t += dt
		if b.gone >= 0.0:
			b.gone += dt
			if b.gone > 0.45:
				continue
		keep.append(b)
		# the square jumps up with its number as the ball passes, then settles into the grass
		var s := pop(b.t / 0.28) * (1.0 - clampf(b.gone / 0.45, 0.0, 1.0))
		var at: Vector3 = b.at + Vector3(0, b.y + 0.30 * sin(clampf(b.t / 0.42, 0.0, 1.0) * PI) - 0.05, 0)
		if i < MOST and s > 0.0:
			blocks.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * s * 0.9), at))
			blocks.set_instance_color(i, CREAM)
			i += 1
			j = _print(j, at + Vector3(0, 0.112 * s, 0), Vector2.ONE * 0.88 * s, b.n, INK)
	badges = keep
	var on := []
	for h in hoops:
		h.t += dt
		if h.t < 0.9:
			on.append(h)
			if h.t > 0.0:
				j = _print(j, h.at, Vector2.ONE * h.size * lerpf(0.3, 1.5, h.t / 0.9), HOOP, Color(0.93, 0.98, 0.97, 1.0 - h.t / 0.9))
	hoops = on
	blocks.visible_instance_count = i
	prints.visible_instance_count = j


func _print(j: int, at: Vector3, size: Vector2, which: int, col: Color, turn := 0.0) -> int:
	if j >= MOST * 2:
		return j
	prints.set_instance_transform(j, Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(Vector3(maxf(size.x, 0.001), 1, maxf(size.y, 0.001))), at))
	prints.set_instance_color(j, col)
	prints.set_instance_custom_data(j, Color(which, 0, 0, 0))
	return j + 1
