extends Node3D
## The quicksand: a round pool that the truck sinks into, up to the tops of its wheels. Pushing any way or pressing OK rocks
## it, and after a couple of seconds of that it bursts out. If nobody does anything it comes out by itself.

const Kit := preload("res://scripts/kit.gd")
const Store := preload("res://scripts/store.gd")
const R := 3.3                          # metres
const CATCH := 150.0                    # truck units from the middle to the middle of the truck
# One for each of the game's layouts, then the stunt jobs': away from every letter, thing, car and landing, and from the
# straight way between any two of them. test/arena.gd checks.
const PLACES := [Vector2(265, 745), Vector2(265, 745), Vector2(700, 1110), Vector2(700, 1110)]
const DEEP := 1.5                       # how far it sinks, in metres
const WORK := 2.4                       # seconds of trying that get it out
const LONGEST := 6.0                    # and the longest it's ever held

var game: Node3D
var on := false
var at := Vector2.ZERO                  # the middle, in truck units
var stuck := false
var thrown := false                     # on its way out: it can't be steered until it lands
var t := 0.0
var work := 0.0
var try_until := 0.0
var sunk := 0.0
var rock := 0.0                         # how far it's tipped, nose up
var safe_until := 0.0                   # it can't be caught again before this
var ok_quiet := 0.0                     # OK does nothing until it has been left alone for a moment
var drip_until := 0.0
var drip := 0.0
var glug := 0.0
var told := false
var turn := 0.0
var wheels := 0.0                       # how fast the wheels spin, m/s
var way_out := Vector2.RIGHT
var mat := ShaderMaterial.new()
var bubbles := MultiMeshInstance3D.new()
var pops := []                          # each bubble: [x, z, age, life, size]


static func make(id: String) -> Kit:
	var k := Kit.new()
	var edge := func(r: float) -> Array:
		return range(36).map(func(i: int):
			var a := TAU * i / 36.0
			return Vector2.from_angle(a) * r * (1.0 + 0.025 * sin(a * 3 + 0.6) + 0.02 * sin(a * 7 + 2.0)))
	match id:
		"pool":
			k.outlined = false
			k.decal(edge.call(R), Vector3(0, 0.055, 0), Vector3.RIGHT, Vector3.BACK, Vector3.UP)
		"rim":
			k.paint("96633a", 0.5)
			k.decal(edge.call(R + 0.42), Vector3(0, 0.03, 0), Vector3.RIGHT, Vector3.BACK, Vector3.UP)
			for i in 22:
				var a := TAU * i / 22.0
				var r := R + 0.16 + 0.12 * sin(i * 2.4)
				var s := 0.27 + 0.09 * sin(i * 1.7)
				k.paint("c08a52" if i % 3 else "a9743f", 0.4)
				k.ball(Vector3(cos(a) * r, 0.03, sin(a) * r), Vector3(s * 1.5, s * 0.75, s * 1.2), 8, 5)
		"bubble":
			k.outlined = false
			k.paint("d8b67a", 1.0)
			k.ball(Vector3.ZERO, Vector3.ONE, 12, 7)
	return k


func _ready():
	add_child(Store.model("sand_rim", make.bind("rim")))
	mat.shader = load("res://shaders/quicksand.gdshader")
	mat.set_shader_parameter("size", R)
	var pool := Store.model("sand_pool", make.bind("pool"), mat)
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pool)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = Store.thing("sand_bubble", func(): return make("bubble").meshes())[0]
	mm.instance_count = 5
	for i in 5:
		pops.append([0.0, 0.0, 9.0, 0.0, 0.0])
		mm.set_instance_color(i, Color.WHITE)
	bubbles.multimesh = mm
	bubbles.material_override = Kit.solid
	bubbles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bubbles.custom_aabb = AABB(Vector3(-R, -1, -R), Vector3(R * 2, 3, R * 2))
	add_child(bubbles)


## Put it in its place for a round, with nobody in it
func place(layout: int):
	on = true
	visible = true      # at once, and not at the next _process: nothing moves while warm() draws it
	at = PLACES[layout]
	var m: Vector2 = game.metres(at.x, at.y)
	position = Vector3(m.x, 0, m.y)
	stuck = false
	thrown = false
	sunk = 0.0
	rock = 0.0
	safe_until = 0.0
	ok_quiet = 0.0
	drip_until = 0.0


func off():
	place(0)
	on = false
	visible = false


## How far the middle of the truck is from the middle of the pool, in truck units on the ground
func away() -> float:
	return Vector2(game.sx - at.x, (game.sy - at.y) / game.KY).length()


## Is the truck over it, and may it be caught?
func waiting() -> bool:
	return on and not stuck and game.clock > safe_until and not game.busy and not game.stunts.helping() and away() < CATCH


## In it goes. `fall`: how fast it came down, if it was in the air
func catch(fall := 0.0):
	stuck = true
	thrown = false
	told = false
	t = 0.0
	work = 0.0
	try_until = 0.0
	glug = 0.0
	wheels = 8.0
	var g := game
	g.air = false
	g.sz = 0.0
	g.vz = 0.0
	g.flip = {}
	g.spin = {}
	g.wheelie = {}
	g.spin_at = -9.0
	g.tri_held = false
	g.brief.clear()
	if g.target and in_pool(g.target):
		g.target = {}
	g.prints = [null, null, null, null]
	g.truck.kick(-minf(4.0, 1.2 + fall * 0.004))
	var big := clampf(fall / 600.0, 0.0, 1.0)
	g.fx.splash(g.here(), 10 + int(14 * big), 3.0 + 5.0 * big)
	g.sound.play("glug", -3 + 3 * big)
	if big > 0.4:
		g.sound.play("burst", -6, 0.7)
		g.shake = maxf(g.shake, 0.55)
	g.roar(1.2, 0.7)


## Is where a finger points in it?
func in_pool(p: Dictionary) -> bool:
	return Vector2(p.x - at.x, (p.y - at.y) / game.KY).length() < 230.0


## A press of OK, an arrow, a trick or a tap: each one rocks it
func push():
	if stuck and t > 0.25:
		try_until = maxf(try_until, game.clock + 0.55)
		game.truck.kick(1.3)


## OK belongs to the quicksand while the truck is in it, and then until it has been let go for a moment, so that somebody
## still pressing doesn't sound the horn or open the help
func takes_ok() -> bool:
	if stuck:
		push()
		return true
	if game.clock < ok_quiet:
		ok_quiet = game.clock + 0.8
		return true
	return false


## Instead of driving, while it's stuck
func hold(dt: float):
	var g := game
	t += dt
	g.last_in = g.clock
	var d: Vector2 = g.steer()[0]
	var trying: bool = d != Vector2.ZERO or g.clock < try_until or _ok_down()
	if trying and t > 0.3:
		work += dt
	g.vx *= exp(-dt * 6.0)
	g.vy *= exp(-dt * 6.0)
	g.sx += g.vx * dt
	g.sy += g.vy * g.KY * dt
	var off_ := Vector2(g.sx - at.x, (g.sy - at.y) / g.KY)
	if off_.length() > 40.0:
		var in_ := off_.lerp(off_.normalized() * 40.0, 1.0 - exp(-dt * 4.5))
		g.sx = at.x + in_.x
		g.sy = at.y + in_.y * g.KY
	var how := clampf(work / WORK, 0.0, 1.0)
	if d != Vector2.ZERO:
		g.want_yaw = atan2(d.y, d.x)
	g.yaw += clampf(wrapf(g.want_yaw - g.yaw, -PI, PI), -1.0, 1.0) * dt * 1.6
	sunk = lerpf(sunk, DEEP - 0.35 * how, 1.0 - exp(-dt * 3.2))
	# it wobbles as it goes down, then rocks harder the longer they try
	var want := sin(t * (10.5 if trying else 3.2)) * ((0.10 + 0.14 * how) if trying else 0.045)
	rock = lerpf(rock, want, 1.0 - exp(-dt * 18.0))
	wheels = lerpf(wheels, (15.0 * signf(cos(t * 10.5) + 0.35)) if trying else 0.8, 1.0 - exp(-dt * 12.0))
	g.truck.roll[1] += sin(t * 7.3) * dt * (9.0 if trying else 4.0)
	glug -= dt * (1.0 if trying else 0.35)
	if glug < 0.0 and t > 0.3:
		glug = 0.30
		g.sound.play("slurp", -5 if trying else -10, randf_range(0.8, 1.25) + how * 0.25)
		if trying:
			var f := Vector3(cos(g.yaw), 0, sin(g.yaw))
			for s in [-1.0, 1.0]:
				var side: Vector3 = Vector3(-f.z, 0, f.x) * s * 1.3
				g.fx.sand(g.here() - f * 1.7 + side + Vector3(0, 0.2, 0), -f * randf_range(3, 7) + side * 1.5, 3, 0.34)
	# never over a letter's sound or a word
	if not told and t > 0.35:
		if t > 1.6:
			told = true
		elif not g.speech.busy():
			told = true
			g.remark("Quicksand! Wiggle, wiggle!")
	if work >= WORK or t >= LONGEST:
		burst(d)


func _ok_down() -> bool:
	for k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		if Input.is_physical_key_pressed(k):
			return true
	for j in Input.get_connected_joypads():
		if Input.is_joy_button_pressed(j, JOY_BUTTON_A) or Input.is_joy_button_pressed(j, JOY_BUTTON_START):
			return true
	return false


## Out with a pop, and a jump that lands well clear
func burst(d := Vector2.ZERO):
	var g := game
	stuck = false
	thrown = true
	safe_until = g.clock + 1.7
	ok_quiet = g.clock + 1.2
	drip_until = g.clock + 2.2
	way_out = open_way(d if d != Vector2.ZERO else Vector2.from_angle(g.yaw))
	g.vx = way_out.x * 430.0
	g.vy = way_out.y * 430.0
	g.vz = 640.0
	g.sz = 12.0
	g.air = true
	g.want_yaw = way_out.angle()
	g.last_in = g.clock
	if g.target and in_pool(g.target):
		g.target = {}
	sunk = 0.0
	rock = 0.0
	g.truck.kick(3.2)
	g.sound.play("burst", 0)
	g.sound.play("boing", -9)
	g.sound.play("cheer", -7)
	g.roar(1.8)
	g.shake = maxf(g.shake, 0.6)
	g.fx.splash(g.here(), 24, 8.0)
	g.fx.stars(g.here() + Vector3(0, 1.8, 0), 12)
	g.after(0.35, func():
		if not g.speech.busy():
			g.remark("You got out!"))


## The way out nearest to the one they want that has nothing in it
func open_way(want: Vector2) -> Vector2:
	want = want.normalized()
	if _trouble(want) == 0.0:
		return want
	var best := want
	var least := 99.0
	for i in 16:
		var d := Vector2.from_angle(TAU * i / 16.0)
		var s := _trouble(d) * 3.0 - d.dot(want)
		if s < least:
			least = s
			best = d
	return best


## How much stands in the way out in one direction, where it lands and rolls on
func _trouble(d: Vector2) -> float:
	var g := game
	var bad := 0.0
	for far in [260.0, 340.0, 420.0, 500.0]:
		var p: Vector2 = at + Vector2(d.x, d.y * g.KY) * far
		if p.x < g.BOX[0] + 10 or p.x > g.BOX[1] - 10 or p.y < g.BOX[2] + 10 or p.y > g.BOX[3] - 10:
			bad += 3.0
		var near := func(x: float, y: float, r: float) -> bool: return Vector2(p.x - x, (p.y - y) / g.KY).length() < r
		for c in g.cars:
			if not c.crushed and near.call(c.x, c.y, 135.0):
				bad += 1.0
		for r in g.RAMPS:
			if near.call(r.x, r.y, 170.0):
				bad += 1.0
		for l in g.letters:
			if not l.gone and near.call(l.x, l.y, 170.0):
				bad += 2.0
		for o in g.stunts.things:
			if not o.gone and near.call(o.x, o.y, 190.0):
				bad += 2.0
	return bad


## The floor under the truck while it's stuck, in metres: down in the sand, and tipping as it rocks
func floor_at(x: float, z: float) -> float:
	var h: Vector3 = game.here()
	return -sunk + ((x - h.x) * cos(game.yaw) + (z - h.z) * sin(game.yaw)) * tan(rock)


func _process(dt: float):
	visible = on and game.props.visible
	if not visible:
		return
	dt = minf(dt, 0.05)
	turn = fposmod(turn + dt * (1.5 if stuck else 0.42), TAU)
	mat.set_shader_parameter("turn", turn)
	for i in pops.size():
		var b: Array = pops[i]
		b[2] += dt * (2.0 if stuck else 1.0)
		if b[2] > b[3] + 0.12:
			var p := Vector2.from_angle(randf() * TAU) * sqrt(randf_range(0.10, 0.5)) * R
			pops[i] = [p.x, p.y, -randf_range(0.1, 1.6), randf_range(0.9, 1.7), randf_range(0.36, 0.66)]
			b = pops[i]
		# it swells slowly, then goes in a blink
		var u := clampf(b[2] / b[3], 0.0, 1.0)
		var s: float = b[4] * (sqrt(u) if b[2] < b[3] else 1.25 * (1.0 - (b[2] - b[3]) / 0.12))
		s = maxf(s, 0.001)
		bubbles.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(s, s * 0.8, s)), Vector3(b[0], 0.03, b[1])))
	if game.clock < drip_until and not stuck:
		drip -= dt
		if drip < 0.0:
			drip = 0.07
			var p: Vector3 = game.here() + Vector3(randf_range(-1.6, 1.6), 1.0, randf_range(-1.1, 1.1))
			game.fx.sand(p, Vector3(0, -2.5, 0), 1, 0.26)
