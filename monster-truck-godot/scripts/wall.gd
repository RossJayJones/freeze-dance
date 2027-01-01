extends Node3D
## A wall of big red and blue blocks to bash through. The blocks fly along paths worked out here, and one MultiMesh draws them
## all (and another their outlines). They lie about for a moment, sink away, and later the wall builds itself again.

const Kit := preload("res://scripts/kit.gd")
const Store := preload("res://scripts/store.gd")
# One for each of the game's layouts, then the stunt jobs': where it stands and which way it runs, in degrees from left-right.
# There's room to run up on both sides, and it's off the straight way between things. test/arena.gd checks.
const PLACES := [[Vector2(1206, 1222), 0.0], [Vector2(2420, 1280), 40.0], [Vector2(2580, 1360), 140.0], [Vector2(2420, 1280), 40.0]]
const BLOCK := Vector3(1.4, 0.8, 1.1)
const ACROSS := 5
const ROWS := 4
const HALF := 175.0                     # truck units: half its length
const COLOURS := ["d92f26", "2166c8"]   # the player chose them
const LIE := 2.7                        # seconds after a hit when the blocks start to sink away
const AGAIN := 8.5                      # and when the wall starts to come back
const CLEAR := 420.0                    # but only with the truck this far from its middle
const EACH := 0.09                      # seconds from one block to the next

enum {STAND, FLY, GONE, DROP}
var game: Node3D
var on := false
var at := Vector2.ZERO
var ang := 0.0
var blocks := []                        # each: {home, half, how, p, v, q, w, t, size}
var since := 0.0                        # since it was last hit
var whole := true
var beat := 0.0
var bricks := MultiMesh.new()
var ink := MultiMeshInstance3D.new()
var smashed := 0                        # how many times, for the tests


static func make() -> Kit:
	var k := Kit.new()
	k.paint("ffffff", 0.35)
	k.box(-BLOCK / 2 + Vector3.ONE * 0.015, BLOCK / 2 - Vector3.ONE * 0.015, 0.09)
	return k


func _ready():
	var m: Array = Store.thing("wall_block", func(): return make().meshes())
	Kit.mats()
	for r in ROWS:
		for i in ACROSS + r % 2:
			# every other row starts and ends with half a block, as bricks do
			var x := (i - (ACROSS - 1) / 2.0) * BLOCK.x
			var half := false
			if r % 2:
				x = (i - ACROSS / 2.0) * BLOCK.x
				half = i == 0 or i == ACROSS
				if half:
					x += BLOCK.x * (0.25 if i == 0 else -0.25)
			blocks.append({home = Vector3(x, (r + 0.5) * BLOCK.y, 0), half = half, how = STAND, colour = Color(COLOURS[(i + int(r / 2)) % 2]),
				p = Vector3.ZERO, v = Vector3.ZERO, q = Quaternion.IDENTITY, w = Vector3.ZERO, t = 0.0, size = 1.0})
	var lines := MultiMesh.new()
	for mm: MultiMesh in [bricks, lines]:
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = mm == bricks
		mm.mesh = m[0 if mm == bricks else 1]
		mm.instance_count = blocks.size()
	for i in blocks.size():
		bricks.set_instance_color(i, blocks[i].colour)
	var o := MultiMeshInstance3D.new()
	o.multimesh = bricks
	o.material_override = Kit.solid
	ink.multimesh = lines
	ink.material_override = Kit.line
	ink.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for n in [o, ink]:
		n.custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 40, 120))
		add_child(n)


## Stand it in its place for a round, whole
func place(layout: int):
	on = true
	visible = true      # at once, and not at the next _process: nothing moves while warm() draws it
	at = PLACES[layout][0]
	ang = deg_to_rad(PLACES[layout][1])
	var m: Vector2 = game.metres(at.x, at.y)
	position = Vector3(m.x, 0, m.y)
	rotation.y = -ang
	whole = true
	since = 99.0
	for b in blocks:
		b.how = STAND
	_draw_all()


func off():
	place(0)
	on = false
	visible = false


## Where the truck is from the wall's middle: along it, and out from it, in truck units on the ground
func from() -> Vector2:
	return Vector2(game.sx - at.x, (game.sy - at.y) / game.KY).rotated(-ang)


func standing() -> int:
	return blocks.reduce(func(n, b): return n + int(b.how in [STAND, DROP]), 0)


## Has the truck run into it, or come down on it?
func meet():
	if not on or game.sz * game.U > ROWS * BLOCK.y - 0.2:
		return
	var p := from()
	if absf(p.x) > HALF + 140.0 or absf(p.y) > 160.0:
		return
	var turn: float = game.yaw - ang
	var deep := absf(sin(turn)) * 118.0 + absf(cos(turn)) * 78.0
	var wide := absf(cos(turn)) * 118.0 + absf(sin(turn)) * 78.0
	if absf(p.y) > deep + BLOCK.z / 2 / game.U:
		return
	var per: float = 1.0 / game.U
	if not blocks.any(func(b): return b.how in [STAND, DROP] and absf(b.home.x * per - p.x) < wide + (17.0 if b.half else 35.0)):
		return
	_smash(p)


func _smash(p: Vector2):
	var g := game
	var v := Vector2(g.vx, g.vy)
	var power := clampf(v.length() / 700.0, 0.0, 1.0)
	# in the wall's own directions, in metres a second. At a crawl it still topples away from the truck
	var push: Vector2 = (v * g.U).rotated(-ang)
	if push.length() < 2.4:
		push = Vector2(0, -2.4 if p.y > 0 else 2.4)
	# in the middle it all goes; near an end, that end does, unless there'd be hardly any left
	# (judged by where the truck will go through, which at an angle isn't where it first touches)
	if absf(push.y) > 0.3 * push.length():
		p.x += absf(p.y) * push.x / absf(push.y)
	var goes := func(b) -> bool: return absf(p.x) < HALF * 0.45 or b.home.x * signf(p.x) / g.U > absf(p.x) - 95.0
	var left := blocks.filter(func(b): return b.how in [STAND, DROP] and not goes.call(b)).size()
	var n := 0
	for b in blocks:
		if not b.how in [STAND, DROP] or (left >= 7 and not goes.call(b)):
			continue
		var off_: float = b.home.x - p.x * g.U
		var near := exp(-off_ * off_ / 4.0)
		b.p = b.home
		b.how = FLY
		b.t = 0.0
		b.size = 1.0
		b.q = Quaternion.IDENTITY
		var k := (0.40 + 0.75 * near) * randf_range(0.7, 1.15)
		b.v = Vector3(push.x * k + off_ * randf_range(0.3, 1.0) * (0.5 + 1.6 * power), 1.2 + randf_range(2.0, 8.5) * (0.12 + power) + b.home.y * 0.5, push.y * k)
		b.w = Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)) * (2.0 + 9.0 * power)
		n += 1
	whole = false
	since = 0.0
	smashed += 1
	g.vx *= 0.95
	g.vy *= 0.95
	g.last_in = g.clock
	var mid := Vector3(g.metres(g.sx, g.sy).x, 0, g.metres(g.sx, g.sy).y)
	g.sound.play("smash", lerpf(-9.0, 0.0, power), randf_range(0.93, 1.06))
	g.fx.ring(mid, 6 + int(8 * power), 3.0 + 4.0 * power, 1.4, 1.8)
	g.fx.clods(mid + Vector3(0, 0.6, 0), Vector3(g.vx, 0, g.vy) * g.U * 0.5, 4 + int(6 * power))
	g.shake = maxf(g.shake, 0.3 + 0.45 * power)
	g.truck.kick(1.0 + power)
	if n > 5:
		g.sound.play("cheer", lerpf(-14.0, -8.0, power))
		g.roar(1.0 + power)
		if not g.speech.busy():
			g.remark("Smash!")


func _process(dt: float):
	visible = on and game.props.visible
	if not visible or whole:
		return
	dt = minf(dt, 0.05)
	since += dt
	var moved := false
	for b in blocks:
		if b.how == FLY:
			_fly(b, dt)
			moved = true
		elif b.how == DROP:
			b.t += dt / 0.17
			moved = true
			if b.t >= 1.0:
				b.how = STAND
				game.sound.play("clack", -9, 0.85 + b.home.y * 0.13)
	if moved:
		_draw_all()
	if since > AGAIN:
		_build(dt)


func _fly(b: Dictionary, dt: float):
	b.t += dt
	b.v.y -= 25.0 * dt
	b.p += b.v * dt
	if b.p.y < BLOCK.y / 2 and b.v.y < 0:
		b.p.y = BLOCK.y / 2
		b.v = Vector3(b.v.x * 0.62, -b.v.y * 0.36 if b.v.y < -2.2 else 0.0, b.v.z * 0.62)
		b.w *= 0.55
		if b.v.y > 1.6 and randf() < 0.3:
			game.sound.play("clack", -11, randf_range(0.55, 0.8))
	# stay inside the arena's own walls
	var o: Vector3 = to_global(b.p)
	if absf(o.x) > 28.0 or absf(o.z) > 15.6:
		var v: Vector3 = global_basis * b.v
		if absf(o.x) > 28.0:
			v.x = -signf(o.x) * absf(v.x) * 0.5
		if absf(o.z) > 15.6:
			v.z = -signf(o.z) * absf(v.z) * 0.5
		b.p = to_local(Vector3(clampf(o.x, -28.0, 28.0), o.y, clampf(o.z, -15.6, 15.6)))
		b.v = global_basis.inverse() * v
	if b.w.length() > 0.01:
		b.q = (Quaternion(b.w.normalized(), b.w.length() * dt) * b.q).normalized()
	if b.v.y == 0.0 and b.p.y <= BLOCK.y / 2 + 0.01:
		# it comes to rest lying flat
		b.w = Vector3.ZERO
		b.v *= exp(-dt * 7.0)
		b.q = b.q.slerp(Quaternion(Vector3.UP, b.q.get_euler().y), 1.0 - exp(-dt * 14.0))
	if b.t > LIE:
		b.size = 1.0 - (b.t - LIE) / 0.5
		b.p.y -= dt * 0.8
		if b.size <= 0.0:
			b.how = GONE


## One block at a time from the bottom, and only while the truck is well away
func _build(dt: float):
	if blocks.any(func(b): return b.how == FLY) or from().length() < CLEAR:
		return
	beat -= dt
	if beat > 0.0:
		return
	beat = EACH
	for b in blocks:
		if b.how == GONE:
			b.how = DROP
			b.t = 0.0
			return
	if not blocks.any(func(b): return b.how == DROP):
		whole = true
		game.sound.play("thud", -12)


func _draw_all():
	for i in blocks.size():
		var b: Dictionary = blocks[i]
		var size := Vector3(0.5 if b.half else 1.0, 1, 1)
		var x := Transform3D.IDENTITY
		match b.how:
			STAND: x = Transform3D(Basis.from_scale(size), b.home)
			FLY: x = Transform3D(Basis(b.q) * Basis.from_scale(size * maxf(b.size, 0.001)), b.p)
			GONE: x = Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(b.home.x, -2, 0))
			DROP: x = Transform3D(Basis.from_scale(size * minf(1.0, 0.4 + b.t * 2.0)), b.home + Vector3(0, 1.7 * (1.0 - b.t * b.t), 0))
		bricks.set_instance_transform(i, x)
		ink.multimesh.set_instance_transform(i, x)
