extends Node3D
## One hole as a diorama: a block of land floating in the sky, with the squares of the course on top.
##
## Square (x, y) of the map has its middle at (x, 0, y). Every square is a block of its own, so they can pop into place.
## The shadows and the soft shading round the trees are worked out once, into a small picture (`light`).

const Vox := preload("res://scripts/vox.gd")
const Shape := preload("res://scripts/shape.gd")
const Store := preload("res://scripts/store.gd")
const Things := preload("res://scripts/things.gd")
const Levels := preload("res://scripts/levels.gd")

const SIDE := 2.0                     # rough round the course: left and right, top, bottom
const BACK := 2.0
const FRONT := 1.25
const DEEP := {"." : 0.0, "^": 0.0, ":": -0.09, "~": -0.17}   # how high the top of a square is
const ROUGH := -0.12
const DOTS := 10                      # dots of the light picture to a square
const SUN := Vector3(-0.62, 0.71, 0.33)      # the same as in day.gdshaderinc
## What marks a surface: COLOR.a in the ground's shader
const GRASS := 1.0
const SAND := 0.75
const WATER := 0.5
const PLAIN := 0.25

var g: Dictionary
var ground: MeshInstance3D
var land: MeshInstance3D
var trees := []                       # {mm, i, at, size, yaw, cell, tint, down, want, delay, up}
var extras := []                      # nodes that low quality leaves out
var flag := Node3D.new()
var cloth := Node3D.new()
var pin := Node3D.new()               # the pole and the cloth: they shrink when they'd hide a square
var markers := []
var up := 0.0                         # seconds since it began to pop up; above BUILT it's all in place
var last_tree := 0.0
var pin_want := 1.0
var pin_aside := false                 # to the corner of its square, off the number that's there
var building := false
var still := 0                      # frames since anything last moved: then there's nothing to do
const BUILT := 2.2

static var ground_shader: Shader


static func id_of(hole: Dictionary) -> String:
	return "hole_%s_%d" % [Levels.key(hole), hole.look]


## Everything slow about a hole. Baked for the holes in levels.md; made on a spare thread for any others.
static func prepare(hole: Dictionary) -> Dictionary:
	return Store.thing(id_of(hole), func(): return _make(hole))


static func _rng(hole: Dictionary) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash(hole.title + "".join(hole.rows))
	return r


static func _is_tree(hole: Dictionary, x: int, y: int) -> bool:
	return Levels.cell(hole, Vector2i(x, y)) in ["^", ""]


static func _make(hole: Dictionary) -> Dictionary:
	var r := _rng(hole)
	var plan := _plan(hole, r)
	return {plan = plan, ground = _ground(hole, r), land = _land(hole, r), light = _light(hole, plan)}


# ---------------------------------------------------------------- what stands where

## Trees never stand taller than the camera can see over: the square behind a tree must stay in view
static func _plan(hole: Dictionary, r: RandomNumberGenerator) -> Dictionary:
	var kinds: Array = Things.WOODS[hole.look]
	var w: int = hole.w
	var h: int = hole.h
	var out := {trees = [], hedge = [], tuft = [], flower = [], lily = []}
	for y in h:
		for x in w:
			var c: String = hole.rows[y][x]
			if c == "^":
				var room := 1.0
				if _is_tree(hole, x, y - 1):
					room = 1.18 if _is_tree(hole, x, y - 2) else 1.08
				var tall := room * r.randf_range(0.92, 1.04)
				if hole.look == 2:
					tall *= 0.92
				out.trees.append([kinds[int(r.randf() < 0.36)], Vector3(x, 0, y), Vector3(1.0, tall * 0.80, 1.0) * 1.08, r.randi() % 4, _tint(r), Vector2i(x, y)])
			elif c == "~" and r.randf() < 0.3:
				out.lily.append([Vector3(x + r.randf_range(-0.22, 0.22), DEEP["~"] + 0.012, y + r.randf_range(-0.22, 0.22)), r.randf_range(0.8, 1.15), r.randi() % 4])
	var x0 := -0.5 - SIDE
	var x1 := w - 0.5 + SIDE
	var z0 := -0.5 - BACK
	var z1 := h - 0.5 + FRONT
	# a line of trees at the back, tall, and one down each side
	var x := x0 + 0.6
	while x < x1 - 0.4:
		if r.randf() < 0.86:
			out.trees.append([kinds[int(r.randf() < 0.36)], Vector3(x, ROUGH, z0 + 0.75 + r.randf_range(-0.16, 0.2)), Vector3(1.1, r.randf_range(1.05, 1.45), 1.1) * r.randf_range(0.95, 1.12), r.randi() % 4, _tint(r), null])
		x += r.randf_range(1.0, 1.35)
	for side in [-1, 1]:
		var z := z0 + 1.75
		while z < z1 - 0.8:
			var sx: float = (x0 + 0.72 if side < 0 else x1 - 0.72) + r.randf_range(-0.12, 0.12)
			if r.randf() < 0.72:
				out.trees.append([kinds[int(r.randf() < 0.36)], Vector3(sx, ROUGH, z), Vector3(1.0, r.randf_range(0.85, 1.1), 1.0), r.randi() % 4, _tint(r), null])
			else:
				out.trees.append(["bush", Vector3(sx, ROUGH, z), Vector3.ONE * r.randf_range(0.8, 1.1), r.randi() % 4, _tint(r), null])
			z += r.randf_range(1.0, 1.4)
	# the hedge the ball bounces off, all the way round
	var hx := -0.5 - 0.33
	for i in w + 1:
		for z in [-0.5 - 0.33, h - 0.5 + 0.40]:
			out.hedge.append([Vector3(i - 0.5, ROUGH if z < 0 else ROUGH - 0.06, z), 0, _tint(r)])
	for i in h + 1:
		for q in [hx, w - 0.5 + 0.33]:
			out.hedge.append([Vector3(q, ROUGH, i - 0.5), 1, _tint(r)])
	# flowers and tufts in the rough, most of them in front
	for i in int((w + h) * 1.6):
		var p := Vector3(r.randf_range(x0 + 0.15, x1 - 0.15), ROUGH, r.randf_range(h - 0.5 + 0.62, z1 - 0.12))
		if i % 3 == 0:
			p = Vector3((x0 + r.randf_range(0.15, 0.9)) if r.randf() < 0.5 else (x1 - r.randf_range(0.15, 0.9)), ROUGH, r.randf_range(z0 + 1.4, z1 - 0.15))
		if r.randf() < 0.42:
			out.flower.append([p, r.randf_range(0.9, 1.25), [Color("fbf0d6"), Color("f2a7a0"), Color("f7d774")][r.randi() % 3]])
		else:
			out.tuft.append([p, r.randf_range(0.8, 1.3), Color.WHITE])
	for i in 3:                              # a bush or two at the front corners, low
		out.trees.append(["bush", Vector3([x0 + 0.5, x1 - 0.5, x1 - 1.6][i], ROUGH, z1 - 0.42), Vector3(1.0, 0.85, 1.0), r.randi() % 4, _tint(r), null])
	return out


static func _tint(r: RandomNumberGenerator) -> Color:
	var v := r.randf_range(0.93, 1.05)
	return Color(v * r.randf_range(0.97, 1.04), v, v * r.randf_range(0.94, 1.02))


# ---------------------------------------------------------------- the squares

static func _ground(hole: Dictionary, r: RandomNumberGenerator) -> ArrayMesh:
	var s := Shape.new()
	var ids := PackedVector2Array()
	var earth := Color("8d5f3a", PLAIN)
	for y in hole.h:
		for x in hole.w:
			var c: String = hole.rows[y][x]
			var odd: bool = (x + y) % 2 == 1
			var top: float = DEEP[c]
			var col := Color("8ab853") if odd else Color("9fc966")
			var kind := GRASS
			var near: int = maxi(absi(x - hole.H.x), absi(y - hole.H.y))
			if c == ":":
				col = Color("e3c684") if odd else Color("f0d79d")
				kind = SAND
			elif c == "~":
				col = Color("4b9bab") if odd else Color("5cadb9")
				kind = WATER
			elif near <= 1 and c == ".":              # the green
				col = Color("abd873") if odd else Color("bde488")
			if Vector2i(x, y) == hole.S:
				col = Color("c6e69a")
			col.a = kind
			var a := Vector3(x - 0.5, top, y - 0.5)
			var b := Vector3(x + 0.5, top, y + 0.5)
			_patch(s, a, b, col)
			# sides: only seen where a neighbour is lower, or while the squares pop up
			var low := top - 0.55
			var o := [0.55, 0.55, 1.0, 1.0]
			var side := earth if kind != WATER else Color("3d7f90", PLAIN)
			s.quad([Vector3(a.x, low, b.z), Vector3(b.x, low, b.z), b, Vector3(a.x, top, b.z)], Vector3.BACK, side, o, -9)
			s.quad([Vector3(a.x, low, a.z), Vector3(a.x, low, b.z), Vector3(a.x, top, b.z), a], Vector3.LEFT, side, o, -9)
			s.quad([Vector3(b.x, low, a.z), Vector3(b.x, low, b.z), b, Vector3(b.x, top, a.z)], Vector3.RIGHT, side, o, -9)
			for k in 16:
				ids.append(Vector2(x, y))
	# the rough: plain darker grass, with no squares to count
	var x0 := -0.5 - SIDE
	var x1: float = hole.w - 0.5 + SIDE
	var z0 := -0.5 - BACK
	var z1: float = hole.h - 0.5 + FRONT
	var inner := [-0.5, hole.w - 0.5, -0.5, hole.h - 0.5]
	var rough := Color("6f9f4a", PLAIN)
	for q in [[x0, x1, z0, inner[2]], [x0, x1, inner[3], z1], [x0, inner[0], inner[2], inner[3]], [inner[1], x1, inner[2], inner[3]]]:
		_patch(s, Vector3(q[0], ROUGH, q[2]), Vector3(q[1], ROUGH, q[3]), rough)
		for k in 4:
			ids.append(Vector2(-99, -99))
	return s.mesh([ids])


static func _patch(s: Shape, a: Vector3, b: Vector3, col: Color):
	var at := s.uv.size()
	s.quad([a, Vector3(b.x, a.y, a.z), b, Vector3(a.x, a.y, b.z)], Vector3.UP, col)
	for i in 4:
		s.uv[at + i] = Vector2(s.v[at + i].x + 0.5, s.v[at + i].z + 0.5)      # whole numbers on the squares' edges


# ---------------------------------------------------------------- the land it stands on

static func _land(hole: Dictionary, r: RandomNumberGenerator) -> ArrayMesh:
	var q := 0.25
	var nx := int(round((hole.w + 2 * SIDE) / q))
	var nz := int(round((hole.h + BACK + FRONT) / q))
	var v := Vox.new(Vector3i(0, -11, 0), Vector3i(nx - 1, -1, nz - 1))
	var noise := FastNoiseLite.new()
	noise.seed = r.randi() % 9999
	noise.frequency = 0.09
	var grass := v.ink(Color("7fb054"))
	var soils := [v.ink(Color("a06c42")), v.ink(Color("8f5e39")), v.ink(Color("7c5033")), v.ink(Color("69442e"))]
	var stone := v.ink(Color("b79a7a"))
	for z in nz:
		for x in nx:
			var edge := mini(mini(x, nx - 1 - x), nz - 1 - z)
			if edge > 4:
				continue
			var n := noise.get_noise_2d(x, z * 1.7)
			var step := noise.get_noise_2d(x * 2.3 + 300, z * 2.3)
			var deep := int(5.2 + n * 5.0 + edge * 0.9)
			for y in range(1, mini(deep, 11) + 1):
				# lower down it draws in a little, so the block looks carved
				if edge < (y - 1) / 4 or (edge < 1 and y in [3, 4] and step > 0.12):
					continue
				var band := clampi((y - 2 + int(step * 3.0)) / 3, 0, 3)
				v._one(x, -y, z, grass if y == 1 or (y == 2 and step > -0.05 and edge == 0) else soils[band])
			if edge == 0 and r.randf() < 0.05:
				v._one(x, -r.randi_range(3, 5), z, stone)
	var s := Shape.new()
	v.into(s, q, Vector3(-0.5 - SIDE, ROUGH - 0.004, -0.5 - BACK), 0, [Vector3i.DOWN, Vector3i.FORWARD])
	return s.mesh()


# ---------------------------------------------------------------- light and shade

## Red: how much sun and sky reaches the ground. Green: how near the water's edge is, for the foam.
static func _light(hole: Dictionary, plan: Dictionary) -> Image:
	var W := int((hole.w + 2 * SIDE) * DOTS)
	var H := int((hole.h + BACK + FRONT) * DOTS)
	var off := Vector2(0.5 + SIDE, 0.5 + BACK)
	var sun := PackedFloat32Array()
	sun.resize(W * H)
	sun.fill(1.0)
	var sky := sun.duplicate()
	var slant := Vector2(-SUN.x / SUN.y, -SUN.z / SUN.y)
	var forms := {}
	for t in plan.trees:
		if t[0] == "bush":
			forms[t[0]] = [[Vector3(-0.35, 0, -0.35), Vector3(0.35, 0.45, 0.35)]]
		elif not forms.has(t[0]):
			forms[t[0]] = _boxes(Things.tree(t[0]))
	var all := []
	for t in plan.trees:
		all.append([t[1], t[2], forms[t[0]], 0.62 if t[0] != "bush" else 0.5])
	for h in plan.hedge:
		var b := Vector3(0.5, 0.36, 0.2) if h[1] == 0 else Vector3(0.2, 0.36, 0.5)
		all.append([h[0], Vector3.ONE, [[Vector3(-b.x, 0, -b.z), b]], 0.0])
	for t in all:
		var at: Vector3 = t[0]
		var base := at.y
		for b in t[2]:
			var lo: Vector3 = b[0] * t[1]
			var hi: Vector3 = b[1] * t[1]
			var n := maxi(1, int(ceil((hi.y - lo.y) / 0.09)))
			for k in n + 1:
				var y := lerpf(lo.y, hi.y, float(k) / n)
				var cx := at.x + slant.x * y + off.x
				var cz := at.z + slant.y * y + off.y
				for j in range(maxi(0, int((cz + lo.z) * DOTS)), mini(H, int((cz + hi.z) * DOTS))):
					for i in range(maxi(0, int((cx + lo.x) * DOTS)), mini(W, int((cx + hi.x) * DOTS))):
						sun[i + j * W] = 0.0
		if t[3] > 0.0:                    # the soft dark round its foot
			var R: float = t[3] * 1.35
			for j in range(maxi(0, int((at.z + off.y - R) * DOTS)), mini(H, int((at.z + off.y + R) * DOTS))):
				for i in range(maxi(0, int((at.x + off.x - R) * DOTS)), mini(W, int((at.x + off.x + R) * DOTS))):
					var d := Vector2((i + 0.5) / DOTS - off.x - at.x, (j + 0.5) / DOTS - off.y - at.z).length() / R
					sky[i + j * W] *= 1.0 - 0.42 * maxf(0.0, 1.0 - d)
	sun = _blur(_blur(sun, W, H), W, H)
	var data := PackedByteArray()
	data.resize(W * H * 2)
	for j in H:
		for i in W:
			var x := (i + 0.5) / DOTS - off.x
			var z := (j + 0.5) / DOTS - off.y
			var c := Vector2i(roundi(x), roundi(z))
			var here := Levels.cell(hole, c)
			var shade := sky[i + j * W]
			var foam := 0.0
			var top: float = DEEP[here] if here else ROUGH
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
				var there := Levels.cell(hole, c + d)
				var wall: float = (DEEP[there] if there else ROUGH) - top
				if wall > 0.01:
					var gap := Vector2(maxf(0.0, 0.5 - (x - c.x) * d.x) if d.x else 0.0, maxf(0.0, 0.5 - (z - c.y) * d.y) if d.y else 0.0).length()
					var reach := 0.12 + wall * 1.3
					shade = minf(shade, 1.0 - 0.36 * maxf(0.0, 1.0 - gap / reach))
					# the sun is on the left and in front, so walls there throw a shadow
					if (d.x < 0 and gap < wall * slant.x) or (d.y > 0 and gap < -wall * slant.y):
						sun[i + j * W] = minf(sun[i + j * W], 0.25)
					if here == "~":
						foam = maxf(foam, 1.0 - gap / 0.42)
			data[(i + j * W) * 2] = int(clampf(shade * (0.60 + 0.40 * sun[i + j * W]), 0.0, 1.0) * 255.0)
			data[(i + j * W) * 2 + 1] = int(clampf(foam, 0.0, 1.0) * 255.0)
	return Image.create_from_data(W, H, false, Image.FORMAT_RG8, data)


## A tree as a few boxes, layer by layer: enough for its shadow
static func _boxes(v: Vox) -> Array:
	var out := []
	for y in v.dim.y:
		var lo := Vector2(99, 99)
		var hi := Vector2(-99, -99)
		for z in range(v.lo.z, v.lo.z + v.dim.z):
			for x in range(v.lo.x, v.lo.x + v.dim.x):
				if v.at(x, y, z):
					lo = lo.min(Vector2(x, z))
					hi = hi.max(Vector2(x + 1, z + 1))
		if hi.x > lo.x:
			var trim := 0.05 if hi.x - lo.x > 4 else 0.0        # rounder corners
			out.append([Vector3(lo.x * 0.1 + trim, y * 0.1, lo.y * 0.1), Vector3(hi.x * 0.1 - trim, y * 0.1 + 0.1, hi.y * 0.1)])
	return out


static func _blur(a: PackedFloat32Array, W: int, H: int) -> PackedFloat32Array:
	var b := a.duplicate()
	for j in H:
		for i in range(1, W - 1):
			var k := i + j * W
			b[k] = (a[k - 1] + a[k] + a[k + 1]) / 3.0
	var c := b.duplicate()
	for j in range(1, H - 1):
		for i in W:
			var k := i + j * W
			c[k] = (b[k - W] + b[k] + b[k + W]) / 3.0
	return c


# ---------------------------------------------------------------- putting it together

func _init(hole: Dictionary):
	g = hole


func _ready():
	Things.mats()
	if ground_shader == null:
		ground_shader = load("res://shaders/ground.gdshader")
	var made := prepare(g)
	var mat := ShaderMaterial.new()
	mat.shader = ground_shader
	mat.set_shader_parameter("light", ImageTexture.create_from_image(made.light))
	mat.set_shader_parameter("place", Vector4(SIDE, BACK, g.w + 2 * SIDE, g.h + BACK + FRONT))
	mat.set_shader_parameter("tee", Vector2(g.S))
	ground = MeshInstance3D.new()
	ground.mesh = made.ground
	ground.material_override = mat
	ground.extra_cull_margin = 3.0
	add_child(ground)
	land = MeshInstance3D.new()
	land.mesh = made.land
	land.material_override = Things.solid
	add_child(land)
	var by := {}
	for t in made.plan.trees:
		if not by.has(t[0]):
			by[t[0]] = []
		by[t[0]].append(t)
	for kind in by:
		var places := []
		for t in by[kind]:
			places.append([Transform3D(Basis(Vector3.UP, t[3] * PI / 2) * Basis.from_scale(t[2]), t[1]), t[4]])
		var o := Things.many(Things.mesh(kind), places)
		add_child(o)
		for i in by[kind].size():
			var t: Array = by[kind][i]
			trees.append({mm = o.multimesh, i = i, at = t[1], size = t[2], turn = t[3] * PI / 2, cell = t[5], duck = 1.0, want = 1.0,
				delay = 0.35 + Vector2(t[1].x - g.S.x, t[1].z - g.S.y).length() * 0.055})
	var places := []
	for h in made.plan.hedge:
		places.append([Transform3D(Basis(Vector3.UP, h[1] * PI / 2), h[0]), h[2]])
	add_child(Things.many(Things.mesh("hedge"), places))
	for id in ["tuft", "flower"]:
		places = []
		for t in made.plan[id]:
			places.append([Transform3D(Basis.from_scale(Vector3.ONE * t[1]), t[0]), t[2]])
		if places.size():
			var o := Things.many(Things.mesh(id), places)
			add_child(o)
			extras.append(o)
	if made.plan.lily.size():
		places = []
		for t in made.plan.lily:
			places.append([Transform3D(Basis(Vector3.UP, t[2] * PI / 2).scaled(Vector3.ONE * t[1]), t[0]), Color.WHITE])
		add_child(Things.many(Things.mesh("lily"), places))
	add_child(flag)
	flag.position = Vector3(g.H.x, 0, g.H.y)
	flag.add_child(Things.node("cup"))
	flag.add_child(pin)
	pin.add_child(Things.node("pole"))
	pin.add_child(cloth)
	cloth.add_child(Things.node("cloth", Things.flutter))
	for sx in [-1, 1]:
		var m := Things.node("marker")
		m.position = Vector3(g.S.x + sx * 0.36, 0, g.S.y - 0.36)
		add_child(m)
		markers.append(m)
	finish()


## How high the top of the ground is at a point
func height(x: float, z: float) -> float:
	var c := Levels.cell(g, Vector2i(roundi(x), roundi(z)))
	return DEEP[c] if c else ROUGH


## Pop up from nothing, square by square from the tee
func build():
	up = 0.0
	building = true
	_place(0.0)


func finish():
	up = 99.0
	building = false
	_place(0.0)


## Trees on these squares bob down out of the way, so nothing that's being counted is hidden
func duck(cells: Dictionary):
	still = 0
	for t in trees:
		t.want = 1.0
		if t.cell != null and cells.has(t.cell):
			t.want = 0.0 if cells[t.cell] == 2 else 0.42
	pin_want = 0.45 if cells.has("flag") else 1.0
	pin_aside = cells.get("flag", 0) == 2


static func _pop(u: float) -> float:
	if u <= 0.0:
		return 0.0
	if u >= 1.0:
		return 1.0
	return 1.0 + 2.4 * pow(u - 1.0, 3.0) + 1.4 * pow(u - 1.0, 2.0)


func _process(dt: float):
	still = 0 if building else still + 1
	if still > 60 or not visible:
		return
	dt = minf(dt, 0.05)
	if building:
		up += dt
		if up > 4.0:
			building = false
	_place(dt)
	var p := move_toward(pin.scale.y, pin_want, dt * 5.0)
	if p != pin.scale.y:
		pin.scale = Vector3(1, p, 1)
	pin.position = pin.position.move_toward(Vector3(0.36, 0, -0.36) if pin_aside else Vector3.ZERO, dt * 3.0)


func _place(dt: float):
	if building or up > 90.0:
		ground.material_override.set_shader_parameter("up", up)
		flag.position.y = 6.0 * maxf(0.0, 1.0 - _pop((up - 1.2) / 0.5)) if up < 1.7 else 0.0
		flag.visible = up > 1.2
		for m in markers:
			m.visible = up > 0.6
		if up > 90.0:
			up = 90.0
	for t in trees:
		var s: float = _pop((up - t.delay) / 0.42) if building else 1.0
		var moving: bool = building or t.duck != t.want or dt == 0.0
		if not moving:
			continue
		t.duck = move_toward(t.duck, t.want, dt * 6.0)
		var d: float = t.duck
		var b := Basis(Vector3.UP, t.turn) * Basis.from_scale(Vector3(t.size.x * (1.0 + (1.0 - d) * 0.06), t.size.y * lerpf(0.13, 1.0, d), t.size.z) * maxf(s, 0.001))
		t.mm.set_instance_transform(t.i, Transform3D(b, t.at))
