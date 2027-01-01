extends Node3D
## Everything on the table: the board, what stands on it and round it, the road, and the camera. The rules are game.gd's; it
## tells this what to show. Things of one kind are drawn together, so the number of draws doesn't grow with the board.

const Store := preload("res://scripts/store.gd")
const Land := preload("res://scripts/land.gd")
const Shadows := preload("res://scripts/shadows.gd")
const Board := preload("res://scripts/board.gd")
const Actor := preload("res://scripts/actor.gd")

const GREENS := [Color("9aa153"), Color("b7bc70")]
const TILT := 37.0                       # how far the camera leans back from looking straight down
const FOV := 22.0
const STEP := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]     # east, south, west, north
const GEMS := [Color("cf4a2f"), Color("3f7fa6"), Color("3f9a86"), Color("86689f"), Color("e0782a")]


## Many of one thing, drawn at once
class Many extends MultiMeshInstance3D:
	func _init(mesh: Mesh, mat: Material, most: int, custom := false, colours := false):
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_custom_data = custom
		multimesh.use_colors = colours or custom     # the chip multiplies by black if one is there without the other
		multimesh.mesh = mesh
		multimesh.instance_count = most
		material_override = mat
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		custom_aabb = AABB(Vector3(-12, -2, -9), Vector3(24, 5, 18))
		clear()

	func clear():
		multimesh.visible_instance_count = 0
		visible = false

	func add(t: Transform3D, custom := Color.BLACK, colour := Color.WHITE) -> int:
		var i := multimesh.visible_instance_count
		if i >= multimesh.instance_count:
			print("no room for another ", name)      # test/maps.gd looks for these
			return -1
		multimesh.set_instance_transform(i, t)
		if multimesh.use_custom_data:
			multimesh.set_instance_custom_data(i, custom)
		if multimesh.use_colors:
			multimesh.set_instance_color(i, colour)
		multimesh.visible_instance_count = i + 1
		visible = true
		return i


var cam := Camera3D.new()
var env := WorldEnvironment.new()
var board: Board
var many := {}                           # by name
var ground_mat := ShaderMaterial.new()
var thing_mat := ShaderMaterial.new()
var road_mat := ShaderMaterial.new()
var spot_mat := ShaderMaterial.new()
var slabs := []
var tables := []
var style := 0
var road := {}                           # square: when each of its arms was laid (see shaders/road.gdshader)
var fresh := []                          # [when, square]: arms still on their way up
var tufts := {}                          # square: which tufts and flowers stand on it
var house := MeshInstance3D.new()
var house_at := Vector3.ZERO
var trim := true
var clock := 1.0
var home := Transform3D.IDENTITY         # the camera's place while playing
var moving := []                         # shadows of things that move, renewed every frame: [whose, x, z, size, strength]
var still_spots := 0
var own := {}                            # square: what stands there, [[which kind, its number], ...]
var fixes := {}                          # square: a bridge, or whatever else has been put there
var swell := []                          # things that have just been put down, and swell up: [kind, number, where, since when]
var folk := []                           # sheep, boulders, rabbits, gems and medals (folk.gd)
var people := []                         # the family, when they come out: [which, where, since when]
var show_place := Vector3(0, 0, 60)      # the workshop, out of sight of the board
var workshop := MeshInstance3D.new()
var from := Transform3D.IDENTITY         # the camera on its way somewhere
var towards := Transform3D.IDENTITY
var fov_from := FOV
var fov_now := FOV                       # as it would be on a 16:9 screen
var screen: Node
var fov_to := FOV
var cam_t := 9.0
var cam_dur := 1.0
const LIVE := ["sheep", "boulder", "rabbit", "gem", "medal:bridge", "medal:dirt", "medal:hammer", "medal:key", "medal:hat", "family:0", "family:1"]
var rng := RandomNumberGenerator.new()


func _init():
	add_child(cam)
	cam.fov = FOV
	cam.near = 0.5
	cam.far = 60.0
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("3f5250")
	add_child(env)


func build():
	var grain: Texture2D = Store.thing("grain", Land.grain)
	ground_mat.shader = load("res://shaders/ground.gdshader")
	road_mat.shader = load("res://shaders/road.gdshader")
	thing_mat.shader = load("res://shaders/thing.gdshader")
	spot_mat.shader = load("res://shaders/spot.gdshader")
	for m in [ground_mat, road_mat]:
		m.set_shader_parameter("grain", grain)
	var sh: Dictionary = Shadows.sheet()
	spot_mat.set_shader_parameter("sheet", sh.picture)
	spot_mat.render_priority = 1
	for s in 2:
		var z: Dictionary = Board.SIZES[s]
		for k in [["slab", slabs], ["table", tables]]:
			var m := MeshInstance3D.new()
			m.mesh = Store.thing(k[0] + str(s), Callable(Land, k[0]).bind(z.cols, z.rows))
			m.material_override = ground_mat
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.visible = false
			add_child(m)
			k[1].append(m)
	_many("grass", Store.thing("grass", Land.grass), ground_mat, 72, true)
	_many("hole", Store.thing("hole", Land.hole), ground_mat, 20, true)
	for k in ["outer", "along_x", "along_z", "inner", "full"]:
		_many("pond_" + k, Store.thing("pond_" + k, Land.pond.bind(k)), ground_mat, 100, true)
	for k in Land.KINDS:
		_many("road_" + k, road_piece(k, 0), road_mat, 72, true)
	for k in [["rock_a", 20], ["rock_b", 20], ["rubble", 20], ["filled", 24], ["island", 24], ["bridge:1", 24], ["bridge:0", 24], ["hedge", 24], ["hedge_join", 30],
			["gate", 6], ["gate_open", 6], ["mound:0", 2], ["mound:1", 2], ["mound:2", 2], ["fir", 32], ["oak", 26], ["bush", 26], ["fence", 24], ["cone", 6], ["sign_dig", 2],
			["barrier", 3], ["tuft", 150], ["pot", 4], ["brush", 2], ["pencil", 2]]:
		_many(k[0], Store.model(k[0])[0], thing_mat, k[1])
	_many("daisy", Store.model("daisy")[0], thing_mat, 60, false, true)
	_many("gem", Store.model("gem")[0], thing_mat, 8, false, true)
	_many("spot", _patch(), spot_mat, 140, true, true)
	for k in [["sheep", 4], ["boulder", 6], ["rabbit", 6], ["medal:bridge", 4], ["medal:dirt", 4], ["medal:hammer", 4], ["medal:key", 4], ["medal:hat", 4], ["family:0", 1], ["family:1", 1]]:
		_many(k[0], Store.model(k[0])[0], thing_mat, k[1])
	_many("show_road", road_piece("straight", 0), road_mat, 2, true)
	many.show_road.custom_aabb = AABB(show_place - Vector3(3, 1, 3), Vector3(6, 3, 6))
	workshop.mesh = Store.model("workshop")[0]
	workshop.material_override = thing_mat
	workshop.position = show_place
	workshop.scale = Vector3.ONE * 0.01
	workshop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	workshop.visible = false
	add_child(workshop)
	house.mesh = Store.model("house")[0]
	house.material_override = thing_mat
	house.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(house)


static func road_piece(kind: String, st: int) -> Mesh:
	return Store.thing("road_%s%d" % [kind, st], Land.piece.bind(kind, st))


func _many(k: String, mesh: Mesh, mat: Material, most: int, custom := false, colours := false):
	many[k] = Many.new(mesh, mat, most, custom, colours)
	many[k].name = k.replace(":", "_")
	many[k].name = k.replace(":", "_")
	add_child(many[k])


static func _patch() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
		st.set_uv(Vector2(q[0], q[1]))
		st.add_vertex(Vector3(q[0] - 0.5, 0, q[1] - 0.5))
	return st.commit()


## How a model is placed: in metres, turned about the upright, and scaled
static func at(x: float, y: float, z: float, turn := 0.0, k := 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(Vector3.ONE * 0.01 * k), Vector3(x, y, z))


## The middle of a square
func spot(i: int) -> Vector3:
	return Vector3(i % board.cols + 0.5 - board.cols / 2.0, 0, i / board.cols + 0.5 - board.rows / 2.0)


## The middle of the edge of the goal's square where the house is
func door() -> Vector3:
	return spot(board.goal) + Vector3(0.5 if board.side == "r" else 0.0, 0, {r = 0.0, t = -0.5, b = 0.5}[board.side])


# ---------------------------------------------------------------- the camera

## High up, leaning back a little, and as close as still shows the whole slab
func frame():
	var x := board.cols / 2.0 + Land.SIDE + 0.12
	var z0 := -board.rows / 2.0 - Land.BACK - 0.08
	var z1 := board.rows / 2.0 + Land.NEAR + 0.12
	var pts := [Vector3(-x, 0, z0), Vector3(x, 0, z0), Vector3(x, 0, z1), Vector3(-x, 0, z1), Vector3(0, -0.50, z1)]
	if screen.size.aspect() > 1.9:       # a wide screen has room at the sides, but the treetops need some too
		pts += [Vector3(-x, 1.15, z0 + 0.5), Vector3(x, 1.15, z0 + 0.5)]
	var turn := Basis(Vector3.RIGHT, -deg_to_rad(90.0 - TILT))
	var tall: float = tan(deg_to_rad(FOV) / 2) * screen.spread
	var shape: float = 9.0 / 16.0 if absf(screen.size.aspect() - 16.0 / 9.0) < 0.01 else 1.0 / screen.size.aspect()
	var far := 8.0
	var mid := 0.0
	for go in 40:
		var from := Vector3(0, 0, mid) + turn * Vector3(0, 0, far)
		var top := -INF
		var low := INF
		var wide := 0.0
		for p in pts:
			var q: Vector3 = turn.inverse() * (p - from)
			top = maxf(top, q.y / -q.z / tall)
			low = minf(low, q.y / -q.z / tall)
			wide = maxf(wide, absf(q.x) / -q.z / tall * shape)
		mid += -(top + low) * 0.5 * far * tall * 0.9
		far *= maxf(wide, (top - low) / 2.0)
	home = Transform3D(turn, Vector3(0, 0, mid) + turn * Vector3(0, 0, far))
	cam.transform = home


## Where on the ground a point of the screen is, in the units of screen.gd
func under(p: Vector2) -> Vector3:
	var o := cam.project_ray_origin(p)
	var d := cam.project_ray_normal(p)
	return o - d * (o.y / d.y)


# ---------------------------------------------------------------- setting out a map

func lay_out(b: Board, now: PackedByteArray, seed_: int):
	board = b
	rng.seed = seed_
	for m in many.values():
		m.clear()
	own.clear()
	fixes.clear()
	swell.clear()
	people.clear()
	workshop.visible = false
	house.visible = true
	for s in 2:
		slabs[s].visible = s == b.size
		tables[s].visible = s == b.size
	tufts.clear()
	for i in now.size():
		_square(i, now)
	_round_about()
	still_spots = many.spot.multimesh.visible_instance_count
	road.clear()
	fresh.clear()
	road[b.start] = [0.0, 0.0, -999.0, 0.0]
	var out: int = {r = 0, b = 1, t = 3}[b.side]
	if not road.has(b.goal):
		road[b.goal] = [0.0, 0.0, 0.0, 0.0]
	road[b.goal][out] = -999.0
	show_road()


func shadow(who: String, x: float, z: float, k := 1.0, dark := 0.40, y := 0.012):
	var w: Array = Shadows.sheet().where[who]
	many.spot.add(Transform3D(Basis.from_scale(Vector3(w[2].x * k, 1, w[2].y * k)), Vector3(x + w[1].x * k, y, z + w[1].y * k)), w[0], Color(1, 1, 1, dark))


func _put(who: String, p: Vector3, k := 1.0, turn := 0.0, dark := 0.40, square := -1):
	var n: int = many[who].add(at(p.x, p.y, p.z, turn, k))
	if square >= 0:
		own[square] = [[who, n], ["spot", many.spot.multimesh.visible_instance_count]]
	if dark > 0.0:
		var s := who if not who.begins_with("mound") else "mound:0"
		shadow(s, p.x, p.z, k, dark)


## Take away what stands on a square
func take(i: int):
	for o in own.get(i, []):
		if o[1] >= 0:
			many[o[0]].multimesh.set_instance_transform(o[1], Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -1, 0)))
	own.erase(i)


## Put something new on a square, which swells up into place
func set_down(who: String, i: int, turn := 0.0, y := 0.0, square := true):
	var p := spot(i)
	var where := at(p.x, y, p.z, turn)
	var n: int = many[who].add(where)
	if n < 0:
		return
	swell.append([who, n, where, clock])
	if square:
		fixes[i] = [who, n, turn]


## A shadow for something that has come to stay
func still_shadow(who: String, i: int, dark := 0.4, y := 0.012):
	many.spot.multimesh.visible_instance_count = still_spots
	shadow(who, spot(i).x, spot(i).z, 1.0, dark, y)
	still_spots = many.spot.multimesh.visible_instance_count


## For a close-up: nothing big in front of square i, or over it
func clear_view(i: int):
	var c := board.at(i)
	for f in folk:
		var q := board.at(f.i)
		if f.kind != "rabbit" and q.y >= c.y and q.y <= c.y + 3 and absi(q.x - c.x) <= 2:
			f.gone = true
	for y in range(1, 4):
		for x in range(-1, 2):
			var q := c + Vector2i(x, y)
			if board.inside(q):
				take(board.id(q))


## A power-up has been used on a square
func mend(kind: String, i: int, d: Vector2i):
	match kind:
		"bridge": set_down("bridge:1", i, 0.0 if d.x else PI / 2)
		"dirt": set_down("filled", i)
		"hammer":
			take(i)
			set_down("rubble", i)
		"key":
			var turn := gate_turn(i, board.g)
			take(i)
			set_down("gate_open", i, turn)
			still_shadow("gate_open", i)


func _square(i: int, g: PackedByteArray):
	var p := spot(i)
	var c := board.at(i)
	var tint: Color = GREENS[(c.x + c.y) % 2] * rng.randf_range(0.985, 1.015)
	var here := Transform3D(Basis.IDENTITY, p)
	match int(g[i]):
		Board.WATER:
			_pond(i, g, tint)
			return
		Board.PIT:
			many.hole.add(Transform3D(Basis(Vector3.UP, PI / 2 * (i % 4)), p), tint)
			return
	many.grass.add(here, tint)
	match int(g[i]):
		Board.ROCK:
			_put("rock_a" if rng.randf() < 0.5 else "rock_b", p, 1.04, 0.0, 0.40, i)
		Board.FENCE:
			_hedge(i, g)
		Board.GATE:
			_gate("gate", i, g)
		Board.DRAGON:
			shadow("dragon", p.x, p.z)
		Board.LION:
			shadow("lion", p.x, p.z)
		Board.GRASS:
			if board.port_of.has(i):
				var n := 0
				for k in board.ports.size():
					if board.ports[k].has(i):
						n = k
				_put("mound:%d" % (n % 3), p, 0.94)
			else:
				_dress(i, p)


## A pond's square, a quarter at a time
func _pond(i: int, g: PackedByteArray, tint: Color):
	var c := board.at(i)
	var wet := func(dx: int, dy: int) -> bool:
		var q := c + Vector2i(dx, dy)
		return board.inside(q) and board.g[board.id(q)] == Board.WATER
	for q in 4:                          # this quarter's own x and z, turned
		var x: Vector2i = STEP[q]
		var z: Vector2i = STEP[(q + 1) % 4]
		var a: bool = wet.call(x.x, x.y)
		var b: bool = wet.call(z.x, z.y)
		var kind := "outer"
		if a and b:
			kind = "full" if wet.call(x.x + z.x, x.y + z.y) else "inner"
		elif a:
			kind = "along_x"
		elif b:
			kind = "along_z"
		many["pond_" + kind].add(Transform3D(Basis(Vector3.UP, -PI / 2 * q), spot(i)), tint)


func _is_hedge(c: Vector2i, g: PackedByteArray) -> bool:
	return board.inside(c) and g[board.id(c)] in [Board.FENCE, Board.GATE]


func _hedge(i: int, g: PackedByteArray):
	var p := spot(i)
	var c := board.at(i)
	var up := _is_hedge(c + Vector2i(0, 1), g) or _is_hedge(c - Vector2i(0, 1), g)
	var across := _is_hedge(c + Vector2i(1, 0), g) or _is_hedge(c - Vector2i(1, 0), g)
	many.hedge.add(at(p.x, 0, p.z, PI / 2 if up and not across else 0.0))
	shadow("hedge", p.x, p.z)
	for d in 2:
		if _is_hedge(c + STEP[d], g) and g[board.id(c + STEP[d])] == Board.FENCE:
			many.hedge_join.add(at(p.x, 0, p.z, -PI / 2 * d))


## Shut, a gate always faces us, so that its lock can be seen. Open, it stands across the way through its hedge.
func _gate(who: String, i: int, g: PackedByteArray):
	_put(who, spot(i), 1.0, 0.0, 0.40, i)


func gate_turn(i: int, g: PackedByteArray) -> float:
	var c := board.at(i)
	var up := _is_hedge(c + Vector2i(0, 1), g) or _is_hedge(c - Vector2i(0, 1), g)
	var across := _is_hedge(c + Vector2i(1, 0), g) or _is_hedge(c - Vector2i(1, 0), g)
	return deg_to_rad(-90) if up and not across else 0.0


## A few tufts and flowers, near the corners. They go when the road comes.
func _dress(i: int, p: Vector3):
	var l := []
	for k in rng.randi_range(1, 3):
		var o := Vector3((1 if rng.randf() < 0.5 else -1) * rng.randf_range(0.22, 0.40), 0, (1 if rng.randf() < 0.5 else -1) * rng.randf_range(0.22, 0.40))
		l.append(["tuft", many.tuft.add(at(p.x + o.x, 0, p.z + o.z, 0, rng.randf_range(0.9, 1.4)))])
	if rng.randf() < 0.42:
		var o := Vector3(rng.randf_range(-0.36, 0.36), 0, rng.randf_range(-0.36, 0.36))
		l.append(["daisy", many.daisy.add(at(p.x + o.x, 0, p.z + o.z, rng.randf() * 3, rng.randf_range(0.9, 1.2)), Color.BLACK, [Color("fbf0d6"), Color("e6a67a"), Color("f0cf5e")][rng.randi() % 3])])
	tufts[i] = l


func flatten(i: int):
	for t in tufts.get(i, []):
		if t[1] >= 0:
			many[t[0]].multimesh.set_instance_transform(t[1], Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -1, 0)))
	tufts.erase(i)


## The house, and round the edge of the slab: trees, fences, and a builder's bits and pieces
func _round_about():
	var x := board.cols / 2.0
	var z := board.rows / 2.0
	var d := door()
	var k := 0.98
	match board.side:
		"r": house_at = Vector3(x + 0.50, 0, clampf(d.z - 0.42, -z - 0.5, z))
		"t": house_at = Vector3(d.x, 0, -z - 0.56)
		"b":
			house_at = Vector3(d.x, 0, z + 0.66)
			k = 0.86
	house.transform = at(house_at.x, 0, house_at.z, 0, k)
	house.set_meta("k", k)
	shadow("house", house_at.x, house_at.z, k, 0.42)
	var gap := func(p: Vector3, r: float) -> bool:      # is there room for something?
		var s := spot(board.start)
		if p.x < -x and absf(p.z - s.z) < 0.55 + r:
			return false
		if absf(p.x - house_at.x) < 0.62 + r and p.z > house_at.z - 0.55 - r and p.z < house_at.z + 0.65 + r:
			return false
		return not (board.side == "r" and p.x > x and absf(p.z - d.z) < 0.5 + r)
	# along the back: a wood, tallest in the corners
	var px := -x - 0.7
	while px < x + 0.9:
		var p := Vector3(px + rng.randf_range(-0.1, 0.1), 0, -z - rng.randf_range(0.50, 0.86))
		if gap.call(p, 0.26):
			var r := rng.randf()
			_put("fir" if r < 0.58 else ("oak" if r < 0.85 else "bush"), p, rng.randf_range(0.74, 0.98), rng.randf() * 0.4)
		px += rng.randf_range(0.46, 0.72)
	# down the sides: lower, and further apart
	for s in [-1.0, 1.0]:
		var pz := -z - 0.1
		while pz < z + 0.4:
			var p := Vector3(s * (x + rng.randf_range(0.42, 0.68 if s < 0.0 else 0.54)), 0, pz)
			if gap.call(p, 0.24):
				var r := rng.randf()
				_put("fir" if r < 0.3 else ("oak" if r < 0.6 else "bush"), p, rng.randf_range(0.66, 0.86), rng.randf() * 0.4)
			pz += rng.randf_range(0.62, 1.0)
	# along the front nothing tall, or it would stand in front of the squares: a fence, cones, signs
	var fx := -x + 0.02
	while fx < x - 0.5:
		var p := Vector3(fx + 0.5, 0, z + 0.52)
		if gap.call(p, 0.5):
			_put("fence", Vector3(fx, 0, z + 0.52), 1.0, 0.0, 0.34)
		fx += 1.0
	var bits := ["sign_dig", "cone", "cone", "barrier", "bush", "cone", "bush"]
	for b in bits:
		for go in 8:
			var p := Vector3(rng.randf_range(-x - 0.6, x + 0.6), 0, z + rng.randf_range(0.74, 0.86))
			if gap.call(p, 0.34) and not tufts.get("bits", []).any(func(q): return absf(q - p.x) < 0.8):
				_put(b, p, 0.85, 0.0 if b != "bush" else rng.randf())
				tufts["bits"] = tufts.get("bits", []) + [p.x]
				break
	var s := spot(board.start)           # cones where the road comes in
	for q in [-0.56, 0.56]:
		_put("cone", Vector3(-x - 0.18, 0, s.z + q), 0.72)
	# and the modeller's things, left on the table
	var y := -0.60
	many.pot.add(at(-x - 1.55, y, -z - 0.5, 0, 0.9))
	many.brush.add(at(x + 1.62, y, z - 0.4, 1.35, 0.9))
	many.pencil.add(at(-x - 1.5, y, z - 0.7, 1.75, 0.9))


# ---------------------------------------------------------------- the road

func arm_to(a: int, b: int) -> int:
	return STEP.find(board.at(b) - board.at(a))


## Lay road from the middle of one square to the middle of the next, starting now
func lay(a: int, b: int):
	var d := arm_to(a, b)
	if d < 0:
		return
	for q in [[a, d, 1.0], [b, (d + 2) % 4, -1.0]]:
		if not road.has(q[0]):
			road[q[0]] = [0.0, 0.0, 0.0, 0.0]
		if road[q[0]][q[1]] == 0.0:
			road[q[0]][q[1]] = q[2] * (clock + (0.0 if q[2] > 0 else 0.12))
			fresh.append([clock, q[0]])
	flatten(a)
	flatten(b)
	show_road()


## An arm is 0 if there's none, about -999 if it's old, and otherwise when it was laid
func show_road():
	for k in Land.KINDS:
		many["road_" + k].clear()
	var piece := func(p: Vector3, arms: Array):
		var have := []
		for i in 4:
			if arms[i] != 0.0:
				have.append(i)
		var kind := ""
		var r := 0
		match have.size():
			0: return
			1:
				kind = "end"
				r = have[0]
			2:
				if have[1] - have[0] == 2:
					kind = "straight"
					r = have[0]
				else:
					kind = "corner"
					r = 3 if have == [0, 3] else have[0]
			3:
				kind = "tee"
				r = (6 - have[0] - have[1] - have[2] + 1) % 4
			4: kind = "cross"
		var born := Color(0, 0, 0, 0)
		for i in 4:
			var t: float = arms[(i + r) % 4]
			born[i] = 0.0 if t < -900.0 else t
		many["road_" + kind].add(Transform3D(Basis(Vector3.UP, -PI / 2 * r), p), born)
	for i in road:
		piece.call(spot(i), road[i])
		if fixes.has(i) and fixes[i][0] == "bridge:1":      # its rails go if a road turns off there
			var side := 0 if fixes[i][2] != 0.0 else 1
			if road[i][side] != 0.0 or road[i][side + 2] != 0.0:
				var f: Array = fixes[i]
				many["bridge:1"].multimesh.set_instance_transform(f[1], Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -1, 0)))
				swell = swell.filter(func(w): return w[0] != "bridge:1" or w[1] != f[1])
				many["bridge:0"].add(at(spot(i).x, 0, spot(i).z, f[2]))
				f[0] = "bridge:0"
	var old := -999.0
	piece.call(spot(board.start) - Vector3(1, 0, 0), [old, 0.0, old, 0.0])
	match board.side:                    # up to the house
		"r": piece.call(door() + Vector3(0.5, 0, 0), [0.0, 0.0, old, 0.0])
		"b": piece.call(door() + Vector3(0, 0, 0.5), [0.0, 0.0, 0.0, old])
		"t": piece.call(door() - Vector3(0, 0, 0.5), [0.0, old, 0.0, 0.0])


func set_style(st: int):
	style = st
	many.show_road.multimesh.mesh = road_piece("straight", st)
	for k in Land.KINDS:
		many["road_" + k].multimesh.mesh = road_piece(k, st)


func _process(dt: float):
	clock += minf(dt, 0.05)
	if clock > 60.0:                     # small numbers only: that's all the chip keeps of them
		clock -= 59.0
		for i in road:
			for k in 4:
				if road[i][k] != 0.0:
					road[i][k] = -999.0
		fresh.clear()
		if board:
			show_road()
	RenderingServer.global_shader_parameter_set("rb_now", clock)
	if fresh and clock - fresh[0][0] > 1.6:
		while fresh and clock - fresh[0][0] > 1.6:
			var i: int = fresh.pop_front()[1]
			for k in 4:
				if road.has(i) and road[i][k] > -900.0 and road[i][k] != 0.0 and clock - absf(road[i][k]) > 1.4:
					road[i][k] = -999.0
		show_road()
	var i := 0
	while i < swell.size():
		var w: Array = swell[i]
		var k := clampf((clock - w[3]) / 0.38, 0.0, 1.0) if clock >= w[3] else 1.0
		var q := k - 1.0
		many[w[0]].multimesh.set_instance_transform(w[1], w[2] * Transform3D(Basis.from_scale(Vector3.ONE * maxf(0.001, 1.0 + 2.7 * q * q * q + 1.7 * q * q)), Vector3.ZERO))
		if k >= 1.0:
			swell.remove_at(i)
		else:
			i += 1
	_live(dt)
	_shadows()
	_glide(dt)


## Everybody who moves
func _live(dt: float):
	for k in LIVE:
		many[k].clear()
	if board == null or workshop.visible:
		return
	for f in folk:
		f.step(dt)
		if f.gone:
			continue
		var t: float = clock * 1.0 + f.phase
		var b: Basis = Basis(Vector3.UP, f.yaw)
		var p: Vector3 = f.p
		var k := smoothstep(0.0, 0.35, clock - f.born) if clock >= f.born else 1.0
		match f.kind:
			"sheep":
				f.nod += dt
				p.y += 0.16 * sin(minf(f.nod / 0.4, 1.0) * PI)
				b = b * Basis(Vector3.RIGHT, 0.05 * sin(t * 3.4)) * Basis(Vector3.BACK, 0.05 * sin(t * 2.3) + 0.5 * sin(minf(f.nod / 0.4, 1.0) * PI))
				moving.append(["sheep", p.x, p.z, 1.0 - p.y * 0.3, 0.36])
			"boulder":
				b = f.basis
				if f.fall >= 0.0:
					f.fall += dt
					p.y -= 0.9 * f.fall * f.fall * 9.0
					if f.fall > 0.3:
						f.gone = true
				else:
					moving.append(["boulder", p.x, p.z, 1.0, 0.40])
				p.y += 0.36
			"rabbit":
				var up := 0.0
				if f.up >= 0.0:
					f.up += dt
					up = smoothstep(0.0, 0.22, f.up) * (1.0 - smoothstep(1.2, 1.45, f.up))
					if f.up > 1.5:
						f.up = -1.0
						f.next = clock + 2.5 + randf() * 5.0
				elif clock > f.next or f.next > clock + 12.0:
					f.up = 0.0
				if up <= 0.01:
					continue
				p += Vector3(0.0, 0.31 - 0.42 * (1.0 - up), 0.075)
				b = Basis(Vector3.UP, 0.25 * sin(t * 2.2)) * Basis(Vector3.BACK, 0.06 * sin(t * 5.0))
				k = 0.94
			"gem":
				p.y += 0.05 + 0.04 * sin(t * 3.4)
				b = Basis(Vector3.UP, 0.5 * sin(t * 1.9)) * Basis(Vector3.BACK, 0.12 * sin(t * 3.4))
				many.gem.add(Transform3D(b * Basis.from_scale(Vector3.ONE * 0.0118 * k), p), Color.BLACK, GEMS[f.colour])
				moving.append(["gem", p.x, p.z, 1.1 * k, 0.34])
				continue
			_:                           # a medal
				p.y += 0.06 + 0.05 * sin(t * 4.0)
				b = Basis(Vector3.UP, 0.16 * sin(t * 2.0))
				k *= 1.0 + 0.03 * sin(t * 4.0)
				moving.append(["medal:key", p.x, p.z, k, 0.36])
		many[f.kind].add(Transform3D(b * Basis.from_scale(Vector3.ONE * 0.01 * k), p))
	for w in people:
		var a: float = clock - w[2] if clock >= w[2] else 9.0
		if a < 0.0:
			continue
		var k := smoothstep(0.0, 0.25, a)
		many["family:%d" % w[0]].add(Transform3D(Basis.from_scale(Vector3.ONE * 0.0135 * k), w[1] + Vector3(0, absf(sin(a * 7.0 + w[0])) * 0.16, 0)))
		moving.append(["blob", w[1].x, w[1].z, 0.30 * k, 0.3])


func _shadows():
	if board == null:
		return
	many.spot.multimesh.visible_instance_count = still_spots
	for s in moving:
		var w: Array = Shadows.sheet().where[s[0]]
		var big: Vector2 = w[2] * s[3]
		many.spot.add(Transform3D(Basis.from_scale(Vector3(big.x, 1, big.y)), Vector3(s[1] + w[1].x * s[3], 0.072, s[2] + w[1].y * s[3])), w[0], Color(1, 1, 1, s[4]))
	moving.clear()


# ---------------------------------------------------------------- where the camera goes

## A squarer screen sees more above and below, so that as much fits across it as on a TV
func lens(fov: float):
	fov_now = fov
	cam.fov = fov if screen.spread == 1.0 else rad_to_deg(atan(tan(deg_to_rad(fov) / 2) * screen.spread)) * 2.0


func see(to: Transform3D, fov := FOV, secs := 0.0):
	cam.h_offset = 0.0
	from = cam.transform
	fov_from = fov_now
	towards = to
	fov_to = fov
	cam_t = 0.0
	cam_dur = secs
	if secs <= 0.0:
		cam.transform = to
		lens(fov)
		cam_t = 9.0


## The camera at p, looking at q
static func eye(p: Vector3, q: Vector3) -> Transform3D:
	return Transform3D(Basis.looking_at(q - p), p)


func _glide(dt: float):
	if cam_t >= cam_dur:
		return
	cam_t += dt
	var k := clampf(cam_t / cam_dur, 0.0, 1.0)
	k = k * k * (3.0 - 2.0 * k)
	cam.transform = Transform3D(Basis(from.basis.get_rotation_quaternion().slerp(towards.basis.get_rotation_quaternion(), k)), from.origin.lerp(towards.origin, k))
	lens(lerpf(fov_from, fov_to, k))


## The garage: only the workshop, with a stretch of road on the stand
func to_workshop():
	for m in many.values():
		m.visible = false
	for m in slabs + tables:
		m.visible = false
	house.visible = false
	workshop.visible = true
	folk.clear()
	people.clear()
	still_spots = 0
	many.show_road.clear()
	many.show_road.add(Transform3D(Basis.from_scale(Vector3(1.24, 1, 1.24)), show_place + Vector3(0, 0.176, 0)), Color(0, 0, 0, 0))
