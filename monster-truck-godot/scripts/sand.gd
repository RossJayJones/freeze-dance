extends Node3D
## The quicksand: a round pool that the truck sinks into until only its top shows. Then a crane truck comes out of its gate,
## lifts it out, muddy all over, and sets it down on firm ground. The whole rescue runs by one clock, `t`, so nothing that's
## pressed can hold it up. Pushing any way makes the truck wobble, and OK makes the clock run faster.

const Kit := preload("res://scripts/kit.gd")
const Store := preload("res://scripts/store.gd")
const Crane := preload("res://scripts/crane.gd")
const R := 3.3                          # metres
const CATCH := 150.0                    # truck units from the middle to the middle of the truck
# One for each of the game's layouts, then the stunt jobs': away from every letter, thing, car and landing, and from the
# straight way between any two of them. test/arena.gd checks.
const PLACES := [Vector2(265, 745), Vector2(265, 745), Vector2(700, 1110), Vector2(700, 1110)]
# where the crane sets the truck down, and the way it then faces. The crane's gate is in the wall behind the pool, and nothing
# stands between them.
const DOWN := [[Vector2(595, 805), 0.0], [Vector2(595, 805), 0.0], [Vector2(1035, 1156), 0.0], [Vector2(1035, 1156), 0.0]]
# what the camera looks at meanwhile, and how wide
const VIEWS := [[Vector3(-19.6, 2.0, -9.2), 15.0], [Vector3(-19.6, 2.0, -9.2), 15.0], [Vector3(-12.5, 2.0, -5.0), 18.5], [Vector3(-12.5, 2.0, -5.0), 18.5]]
const DEEP := 2.1                       # how far it sinks, in metres: the cab, the top of the hood and any eyes still show
const HANG := 2.6                       # how high it's lifted
const WALL := -17.55                    # the gate's mouth
const REACH := 7.5                      # from the crane's middle to the pool's
# the rescue, in seconds from falling in
const SUNK := 2.0
const COME := 0.7                       # the crane starts out, and arrives
const HERE := 3.1
const OVER := 4.1                       # its hook is over the truck, and then on it
const HOOKED := 4.6
const STRAIN := 4.95                    # the cable is tight, and pulls
const POP := 5.7
const SWING := 6.15
const LOWER := 7.35
const SET := 7.95                       # down, and the player drives again
const AWAY := 8.9                       # the crane has folded up, and backs away
const GONE := 11.0
const FAST := 2.7                       # how much faster it all goes with OK

var game: Node3D
var on := false
var at := Vector2.ZERO                  # the middle, in truck units
var which := 0
var stuck := false
var t := 0.0
var fast_until := 0.0
var wiggle_until := 0.0
var lift := 0.0                         # how high the truck is, in metres: below nothing in the sand
var from_yaw := 0.0
var rock := 0.0                         # how far it's tipped, nose up
var left := true                        # it has been clear of the sand since the last time
var ok_quiet := 0.0                     # OK does nothing until it has been left alone for a moment
var drip_until := 0.0
var drip := 0.0
var glug := 0.0
var told := 0
var done := {}                          # the moments of the rescue that have been
var turn := 0.0
var wheels := 0.0                       # how fast the wheels spin, m/s
var near := 0.0                         # how far the camera has moved in
var toot := 0.0
var out_at := -99.0                     # when it was last set down: the next job leaves time to drive about muddy
var mat := ShaderMaterial.new()
var bubbles := MultiMeshInstance3D.new()
var pops := []                          # each bubble: [x, z, age, life, size]
var crane: Node3D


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
	mm.instance_count = 9
	for i in 9:
		pops.append([0.0, 0.0, 9.0, 0.0, 0.0])
		mm.set_instance_color(i, Color.WHITE)
	bubbles.multimesh = mm
	bubbles.material_override = Kit.solid
	bubbles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bubbles.custom_aabb = AABB(Vector3(-R, -1, -R), Vector3(R * 2, 3, R * 2))
	add_child(bubbles)
	crane = Crane.new()
	add_child(crane)


## Put it in its place for a round, with nobody in it
func place(layout: int):
	on = true
	visible = true      # at once, and not at the next _process: nothing moves while warm() draws it
	which = layout
	at = PLACES[layout]
	var m: Vector2 = game.metres(at.x, at.y)
	position = Vector3(m.x, 0, m.y)
	stuck = false
	t = GONE
	near = 0.0
	out_at = -99.0
	lift = 0.0
	rock = 0.0
	left = true
	ok_quiet = 0.0
	drip_until = 0.0
	crane.visible = false
	crane.rotation.y = -PI / 2
	crane.stow()
	crane.gate.position = Vector3(0, 0, WALL - position.z)


func off():
	place(0)
	on = false
	visible = false


## How far the middle of the truck is from the middle of the pool, in truck units on the ground
func away() -> float:
	return Vector2(game.sx - at.x, (game.sy - at.y) / game.KY).length()


## Is the truck over it, and may it be caught? Not while the crane is still about, nor until the truck has been clear of it
func waiting() -> bool:
	return on and not stuck and left and not crane.visible and not game.busy and not game.stunts.helping() and away() < CATCH


## In it goes. `fall`: how fast it came down, if it was in the air
func catch(fall := 0.0):
	stuck = true
	left = false
	told = 0
	done = {}
	t = 0.0
	fast_until = 0.0
	wiggle_until = 0.0
	glug = 0.0
	lift = 0.0
	wheels = 8.0
	var g := game
	from_yaw = g.yaw
	g.air = false
	g.sz = 0.0
	g.vz = 0.0
	g.flip = {}
	g.spin = {}
	g.wheelie = {}
	g.spin_at = -9.0
	g.tri_held = false
	g.brief.clear()
	g.target = {}
	g.pilot = -1          # a finger that's still down leads it again once it slides, and not straight back in
	g.prints = [null, null, null, null]
	g.truck.kick(-minf(4.0, 1.2 + fall * 0.004))
	var big := clampf(fall / 600.0, 0.0, 1.0)
	g.fx.splash(g.here(), 10 + int(14 * big), 3.0 + 5.0 * big)
	g.sound.play("glug", -3 + 3 * big)
	if big > 0.4:
		g.sound.play("burst", -6, 0.7)
		g.shake = maxf(g.shake, 0.55)
	g.roar(1.2, 0.7)


## An arrow, a trick or a tap makes it wobble. OK and a tap also hurry things along.
func push(hurry := false):
	if not stuck or t < 0.25:
		return
	wiggle_until = game.clock + 0.55
	if hurry and t > 0.6:
		fast_until = game.clock + 0.7
	if t < STRAIN:
		game.truck.kick(1.3)


## OK belongs to the quicksand while the truck is in it, and then until it has been let go for a moment, so that somebody
## still pressing doesn't sound the horn or open the help
func takes_ok() -> bool:
	if stuck:
		push(true)
		return true
	if game.clock < ok_quiet:
		ok_quiet = game.clock + 0.8
		return true
	return false


func _ok_down() -> bool:
	for k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		if Input.is_physical_key_pressed(k):
			return true
	for j in Input.get_connected_joypads():
		if Input.is_joy_button_pressed(j, JOY_BUTTON_A) or Input.is_joy_button_pressed(j, JOY_BUTTON_START):
			return true
	return false


## True once, when the clock passes a moment
func _when(moment: float, name_: String) -> bool:
	if t < moment or done.has(name_):
		return false
	done[name_] = true
	return true


static func part(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


## Where the crane stands at work, in metres
func post() -> Vector3:
	return Vector3(position.x, 0, position.z - REACH)


func down() -> Vector3:
	var p: Vector2 = game.metres(DOWN[which][0].x, DOWN[which][0].y)
	return Vector3(p.x, 0, p.y)


## Instead of driving, while it's stuck: everything here follows from the clock
func hold(dt: float):
	var g := game
	var hurry: bool = t > 0.6 and (g.clock < fast_until or _ok_down() or g.fingers.values().any(func(f): return f.hurry))
	t += dt * (FAST if hurry else 1.0)
	g.last_in = g.clock
	var d: Vector2 = g.steer()[0]
	var trying: bool = (d != Vector2.ZERO or hurry or g.clock < wiggle_until) and t < STRAIN
	g.vx *= exp(-dt * 6.0)
	g.vy *= exp(-dt * 6.0)
	g.vz = 0.0
	var deep := smoothstep(0.0, SUNK, t)
	g.truck.muddy(maxf(g.truck.mud, smoothstep(0.3, SUNK, t)))
	if t < POP:
		# down it goes, and a little way up when the cable pulls
		var pull := part(STRAIN, POP, t)
		lift = -(DEEP * deep - 0.45 * pull * pull)
		g.sx += g.vx * dt
		g.sy += g.vy * g.KY * dt
		var off_ := Vector2(g.sx - at.x, (g.sy - at.y) / g.KY)
		var in_ := off_ * exp(-dt * 3.0)
		g.sx = at.x + in_.x
		g.sy = at.y + in_.y * g.KY
		var want := sin(t * (10.5 if trying else 3.4)) * (0.11 if trying else 0.055) + 0.07 * deep
		if t > STRAIN:
			want = 0.05 + sin(t * 46.0) * 0.022 * pull
		rock = lerpf(rock, want, 1.0 - exp(-dt * 16.0))
		wheels = lerpf(wheels, (15.0 * signf(cos(t * 10.5) + 0.35)) if trying else 1.5, 1.0 - exp(-dt * 12.0))
		g.truck.roll[1] += sin(t * 7.3) * dt * (9.0 if trying else 5.0)
		glug -= dt * (1.6 if hurry else 1.0)
		if glug < 0.0 and t > 0.3:
			glug = 0.42 if t < SUNK or t > STRAIN else 0.9
			g.sound.play("slurp" if t > STRAIN or trying else "glug", -7 if t < SUNK or t > STRAIN else -14, randf_range(0.8, 1.25))
			g.fx.sand(g.here() + Vector3(randf_range(-2.4, 2.4), 0.2, randf_range(-1.9, 1.9)), Vector3(0, 0.5, 0), 2, 0.34)
	else:
		_carry()
	_talk()
	if t >= SET:
		_free()


## Hanging from the hook: up, round to the side and down
func _carry():
	var g := game
	rock = 0.0
	wheels = 2.0 * (1.0 - part(POP, SWING, t))
	if _when(POP, "pop"):
		g.truck.kick(3.2)
		g.sound.play("burst", 0)
		g.sound.play("boing", -9)
		g.sound.play("cheer", -7)
		g.roar(2.4)
		g.shake = maxf(g.shake, 0.5)
		g.fx.splash(g.here(), 24, 8.0)
		g.fx.stars(g.here() + Vector3(0, 2.2, 0), 12)
		drip_until = g.clock + 5.5
	var up := clampf((t - POP) / (SWING - POP), 0.0, 1.0)
	lift = lerpf(-DEEP + 0.45, HANG, 1.0 - pow(1.0 - up, 3))
	lift = lerpf(lift, 0.0, part(LOWER, SET, t))
	# round the crane, in step with its boom
	var u := part(SWING - 0.1, LOWER + 0.15, t)
	var c := post()
	var a := Vector2(0, REACH)
	var b := Vector2(down().x - c.x, down().z - c.z)
	var p := Vector2.from_angle(lerp_angle(a.angle(), b.angle(), u)) * lerpf(a.length(), b.length(), u)
	g.sx = (c.x + p.x) / g.U + g.MID.x
	g.sy = (c.z + p.y) / g.U * g.KY + g.MID.y
	g.yaw = lerp_angle(from_yaw, DOWN[which][1], u) + sin((t - POP) * 4.0) * 0.07 * (1.0 - part(LOWER, SET, t))
	g.want_yaw = g.yaw
	g.air = lift > 0.0
	g.sz = maxf(0.0, lift) / g.U


## Short, and never over a letter's sound or a word
func _talk():
	if game.speech.busy():
		return
	if told == 0 and t > 0.35 and t < 1.5:
		told = 1
		game.remark("Uh oh! Stuck in the sand!")
	elif told < 2 and t > 2.0 and t < 4.5:
		told = 2
		game.remark("Here comes the crane!")
	elif told < 3 and t > POP + 0.5:
		told = 3
		game.remark("All muddy!")


## Down on firm ground: drive!
func _free():
	var g := game
	stuck = false
	lift = 0.0
	ok_quiet = g.clock + 1.2
	out_at = g.clock
	for f in g.fingers.values():
		f.hurry = false
	g.air = false
	g.sz = 0.0
	g.vx = 0.0
	g.vy = 0.0
	g.was_v = Vector2.ZERO
	g.want_yaw = g.yaw
	g.last_in = g.clock
	g.nag_at = g.clock
	g.brief.clear()
	g.truck.kick(-3.4)
	g.sound.play("thud", -5)
	g.fx.ring(g.here(), 9, 4.0, 1.1, 1.7)


## The floor under the truck while it's in the sand, in metres, tipping as it rocks
func floor_at(x: float, z: float) -> float:
	var h: Vector3 = game.here()
	return lift + ((x - h.x) * cos(game.yaw) + (z - h.z) * sin(game.yaw)) * tan(rock)


## What the game's camera does: in close for the rescue, and back out as the truck is set down
func view(s: Array) -> Array:
	if near < 0.001:
		return s
	var k := near * near * (3.0 - 2.0 * near)
	return [s[0], s[1].lerp(VIEWS[which][0], k), lerpf(s[2], VIEWS[which][1], k)]


# ---------------------------------------------------------------- the crane

## Wherever the clock says it should be. This comes after the truck has been drawn, so the hook is always on its roll bar.
func _crane(dt: float):
	var g := game
	var c := post()
	var inside := WALL - Crane.SHORT - 0.4
	if t >= GONE:
		crane.visible = false
		return
	if not stuck:
		# the player is driving: it folds up and backs away, and waits if the truck is behind it
		var behind: bool = t > AWAY - 0.1 and absf(g.here().x - c.x) < Crane.HALF + 2.2 and g.here().z < crane.global_position.z - 1.0
		toot -= dt
		if not behind:
			t += dt
		elif toot < 0.0:
			toot = 2.2
			g.sound.play("toot", -9)
	crane.visible = t > COME - 0.3
	if not crane.visible:
		return
	if _when(COME, "come") or _when(COME + 1.1, "come2") or _when(AWAY + 0.1, "back"):
		g.sound.play("beep", -5)
	if _when(SET + 0.35, "toot"):
		g.sound.play("toot", -4)
	if _when(OVER - 0.9, "winch") or _when(STRAIN - 0.2, "winch2") or _when(LOWER - 0.2, "winch3"):
		g.sound.play("winch", -10)
	if _when(HOOKED, "clunk"):
		g.sound.play("clack", -2, 0.8)
		g.truck.kick(1.6)
	var z := lerpf(inside, c.z, part(COME, HERE, t))
	z = lerpf(z, inside, part(AWAY, GONE, t))
	crane.position = Vector3(0, 0.05 * absf(sin(z * 2.0)) * float(t < HERE or t > AWAY), z - position.z)
	# it leans into its brakes, and when it pulls
	crane.rotation.z = -0.03 * sin(clampf((t - HERE) / 0.35, 0.0, 1.0) * PI) - 0.035 * part(STRAIN, POP - 0.1, t) * (1.0 - part(POP, POP + 0.15, t))
	var bar: Vector3 = g.truck.body.global_transform * Vector3(-0.86, 2.62, 0)
	var flat := Vector2(bar.x - c.x, bar.z - c.z)
	var stow: Vector2 = crane.stowed_out()
	var work := part(HERE - 0.1, OVER, t) * (1.0 - part(SET + 0.05, AWAY, t))
	if not stuck:
		flat = last
	last = flat
	var round_ := wrapf(flat.angle() - PI / 2, -PI, PI)
	# up and across in a curve, so that it clears the cab
	crane.reach(round_ * work - 0.45 * sin(work * PI) * float(t < OVER), lerpf(stow.x, flat.length(), work), lerpf(stow.y, Crane.HIGH, minf(1.0, work * 1.25)))
	var hooked := Vector3(bar.x, bar.y + Crane.SLING, bar.z)
	var tip: Vector3 = crane.tip() + Vector3(0, -0.75, 0)
	var on_ := part(OVER - 0.25, HOOKED, t) if stuck else 1.0 - part(SET, SET + 0.35, t)
	if not stuck:
		hooked = tip + (last_hook - tip) * on_
		hooked.x = lerpf(tip.x, hooked.x, on_)
		on_ = 1.0
	else:
		last_hook = hooked
	var at_ := tip.lerp(hooked, on_)
	if stuck and t < HOOKED:
		at_.x = lerpf(tip.x, hooked.x, minf(1.0, on_ * 1.6))
		at_.z = lerpf(tip.z, hooked.z, minf(1.0, on_ * 1.6))
	crane.hang(at_, g.yaw if t > OVER - 0.25 and t < SET + 0.2 else 0.0, lerpf(0.55, 1.0, on_) if stuck else 0.7)


var last := Vector2(0, REACH)
var last_hook := Vector3.ZERO


## The crane is solid: push the truck out of it, by the nearer side
func bump():
	if stuck or not crane.visible or game.sz * game.U > 3.0:
		return
	var g := game
	var p: Vector3 = g.here()
	var dx: float = p.x - crane.global_position.x
	var dz: float = p.z - crane.global_position.z
	var r := 1.55
	var ox: float = Crane.HALF + r - absf(dx)
	var oz: float = minf(Crane.FRONT + r - dz, dz + Crane.REAR + r)
	if ox <= 0.0 or oz <= 0.0:
		return
	if ox < oz:
		g.sx += signf(dx if dx else 1.0) * ox / g.U
		g.vx = 0.0
	else:
		g.sy += (oz if dz > 0.0 else -oz) / g.U * g.KY
		g.vy = 0.0


func _process(dt: float):
	visible = on and game.props.visible
	if not visible:
		return
	dt = minf(dt, 0.05)
	if away() > CATCH + 45.0 and not stuck:
		left = true
	near = move_toward(near, 1.0 if stuck and t < SET - 0.5 else 0.0, dt / (0.9 if stuck else 0.8))
	_crane(dt)
	turn = fposmod(turn + dt * (1.5 if stuck and t < POP else 0.42), TAU)
	mat.set_shader_parameter("turn", turn)
	var full: bool = stuck and t < POP
	for i in pops.size():
		var b: Array = pops[i]
		b[2] += dt * (1.6 if full else 1.0)
		if b[2] > b[3] + 0.12:
			# round the truck while it's in there, and fewer when it isn't
			var p := Vector2.from_angle(randf() * TAU) * sqrt(randf_range(0.36, 0.74) if full else randf_range(0.10, 0.5)) * R
			pops[i] = [p.x, p.y, -randf_range(0.1, 0.7 if full else 1.6), randf_range(0.7, 1.3) if full else randf_range(0.9, 1.7), randf_range(0.36, 0.66) * (1.0 if full or i < 5 else 0.0)]
			b = pops[i]
		# it swells slowly, then goes in a blink
		var u := clampf(b[2] / b[3], 0.0, 1.0)
		var s: float = b[4] * (sqrt(u) if b[2] < b[3] else 1.25 * (1.0 - (b[2] - b[3]) / 0.12))
		s = maxf(s, 0.001)
		bubbles.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(s, s * 0.8, s)), Vector3(b[0], 0.03, b[1])))
	if game.clock < drip_until and (not stuck or t > POP):
		drip -= dt
		if drip < 0.0:
			drip = 0.06 if stuck else 0.12
			var p: Vector3 = game.here() + Vector3(randf_range(-1.8, 1.8), 1.0, randf_range(-1.2, 1.2))
			game.fx.mud(p, Vector3(0, -2.0, 0))


## Draw all of the crane at once, for warm(): folded out beside the pool, near the middle of the picture
func show_off():
	crane.visible = true
	crane.position = Vector3(-4, 0, -3)
	crane.reach(0.3, 8.0, 7.0)
	crane.hang(crane.tip() - Vector3(0, 3, 0), 0.0)
	crane.gate.position = Vector3(5, 0, -5)
