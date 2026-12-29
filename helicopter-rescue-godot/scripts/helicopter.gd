extends Node3D
## The helicopter, its rescue line and whoever is holding on to it. The game (game.gd) says where it is, in the stage's
## pixels; this makes it lean, turn, swing and spin.

const Actor := preload("res://scripts/actor.gd")
const Machines := preload("res://scripts/machine_facts.gd")
const Creature := preload("res://scripts/creature.gd")
const Pose := preload("res://scripts/pose.gd")
const Fx := preload("res://scripts/fx.gd")
const U := 0.02
const HOOK := 30.0                       # from the end of the line to the crook of the hook, in pixels
const SPRINGY := [0.3, 1.25, 0.55, 1.0]
const REST := 16.0

var body: Actor
var rope: Actor
var stars := MultiMeshInstance3D.new()
var cargo: Creature
var at := Vector2(300, 170)              # in pixels, y down
var deep := 0.0                          # towards us, in metres: only on the title
var extra_yaw := 0.0
var speed := 0.0                         # -1..1 along
var was := 0.0
var face := 1.0
var yaw := 0.0
var tilt := 0.0                          # degrees
var clock := 0.0
var spin := 0.0
var length := REST
var line := {}                           # {from, to, t, ms, ease}
var swing := 0.0                         # the line's angle and how fast it's changing; + is its end off to the left
var swing_v := 0.0
var hang := 0.0                          # the animal's own
var hang_v := 0.0
var frames := []
var frames_t := 0.0
var frames_len := 1.0
var roll_t := 9.0                        # seconds since a bump
var roll_dir := 1.0
var smear_t := 9.0
var hook_t := 9.0
var tip := Vector3.ZERO                  # the hook's crook, in the world
var grabbing := {}                       # {from: where it stood, t}


func _init():
	body = Actor.new("helicopter", Actor.Store.maker("machines", "helicopter"), U)
	body.wide = 3.0
	body.position = Vector3(-130, 85, 0) * U
	add_child(body)
	rope = Actor.new("line", Actor.Store.maker("machines", "line"), U)
	rope.top_level = true
	add_child(rope)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = Fx._star()
	mm.instance_count = 5
	for i in 5:
		mm.set_instance_color(i, [Color("e8b33a"), Color("fbf0d6"), Color("f0a07a"), Color("e8b33a"), Color("fbf0d6")][i])
	stars.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/bits.gdshader")
	stars.material_override = mat
	stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stars.top_level = true
	stars.custom_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
	stars.visible = false
	add_child(stars)


## How far the line goes for the hook to reach the hand of an animal standing on the ground
func reach(id := "") -> float:
	var up := 50.0
	if id:
		up = -Creature.Animals.WHO[id].hang[1] * 1.3
	return 770.0 - up - HOOK - (at.y + 48.0)


func let_out(to: float, ms: float, ease := SPRINGY):
	line = {from = length, to = to, t = 0.0, ms = ms / 1000.0, ease = ease}


func play(f: Array, ms: float):
	frames = f
	frames_t = 0.0
	frames_len = ms / 1000.0


## It leans back before it sets off, and leaves a smear when it zips away
func lean():
	play([[0, 0, 0, 0, 1, 1], [0.4, 0, 0, -9, 0.95, 1.05], [1, 0, 0, 0, 1, 1]], 280)


func dip(y := 8.0):
	play([[0, 0, 0, 0, 1, 1], [0.35, 0, -y, 0, 1.05, 0.95], [0.7, 0, y * 0.4, 0, 0.98, 1.02], [1, 0, 0, 0, 1, 1]], 520)


func bump(dir: float):
	roll_t = 0.0
	roll_dir = dir
	swing_v += dir * 5.0
	hang_v -= dir * 4.0


func reset():
	length = REST
	line = {}
	swing = 0.0
	swing_v = 0.0
	hang = 0.0
	hang_v = 0.0
	face = 1.0
	yaw = 0.0
	frames = []
	roll_t = 9.0
	smear_t = 9.0
	drop_cargo()


func drop_cargo():
	if cargo:
		cargo.queue_free()
	cargo = null
	grabbing = {}


## An animal that was standing at `from` takes hold of the hook
func take(c: Creature, from: Vector3):
	cargo = c
	grabbing = {from = from, t = 0.0}
	hang = 0.0
	hang_v = 0.0


## Hand the animal back, wherever it is
func give() -> Creature:
	var c := cargo
	cargo = null
	grabbing = {}
	return c


static func _spring(x: float, v: float, to: float, secs: float, calm: float, dt: float) -> Array:
	var w := TAU / secs
	for i in 2:
		v += (w * w * (to - x) - 2.0 * calm * w * v) * dt / 2.0
		x += v * dt / 2.0
	return [x, v]


func step(dt: float, still := false):
	clock += dt
	var x := (at.x - 800.0) * U
	var y := (830.0 - at.y) * U
	var push := (speed - was) / maxf(dt, 0.001) / 3.5       # how hard it's speeding up, about -1..1
	was = speed
	tilt = speed * 10.0
	# turning round, nose towards us
	var want := 0.0 if face > 0 else -PI
	yaw = move_toward(yaw, want, dt * (4.0 + 9.0 * sin(PI * clampf(-yaw / PI, 0.02, 0.98))))
	var p := [0.0, 0.0, 0.0, 1.0, 1.0]
	if frames:
		frames_t += dt
		if frames_t >= frames_len:
			frames = []
		else:
			p = Pose.at(frames, frames_t / frames_len)
	var bob := sin(clock * 2.3) * 0.045
	position = Vector3(x + p[0] * U, y + p[1] * U + bob, deep)
	var turn := deg_to_rad(-tilt)
	var sq := Vector3(p[3], p[4], 1)
	if roll_t < 1.15:
		var f := Pose.at([[0, 0, 0, 0, 1, 1], [0.08, 0, 0, -20, 1.1, 0.9], [0.45, 0, 0, 360, 0.92, 1.08], [0.6, 0, 0, 348, 1, 1], [0.75, 0, 0, 369, 1, 1], [0.88, 0, 0, 355, 1, 1], [1, 0, 0, 360, 1, 1]], roll_t / 1.15)
		turn -= deg_to_rad(f[2]) * roll_dir
		sq = Vector3(f[3], f[4], 1)
	roll_t += dt
	# a little of its nose shows, so that it's solid even when it flies straight across
	var show := yaw + extra_yaw - 0.16 * (1.0 if face > 0 else -1.0)
	basis = Basis(Vector3.BACK, turn) * Basis.from_scale(sq) * Basis(Vector3.UP, show) * Basis(Vector3.BACK, deg_to_rad(-p[2]))
	# the moving parts
	spin += dt * (17.0 + 9.0 * absf(speed))
	body.bone(1, Actor.about(Machines.MAST.x, Machines.MAST.y, Basis(Vector3.UP, spin)))
	body.bone(2, Actor.about(Machines.TAIL_HUB.x, Machines.TAIL_HUB.y, Basis(Vector3.BACK, spin * 1.3)))
	var nod := Basis(Vector3.BACK, sin(clock * 3.1) * 0.05 - speed * 0.10)
	body.bone(3, Actor.about(Machines.PILOT.x, 104, Basis(Vector3.UP, -show + 0.25 * clampf(speed, -1, 1)) * nod))
	var fast := clampf((absf(speed) - 0.6) * 2.5, 0.0, 1.0)
	body.bone(5, Actor.about(28, 70, Basis.from_scale(Vector3(0.6 + fast * 0.5 + 0.08 * sin(clock * 40.0), minf(1.0, fast * 1.6), 1))) if fast > 0.05 else Actor.NONE)
	smear_t += dt
	body.bone(6, Actor.about(60, 105, Basis.from_scale(Vector3(lerpf(0.2, 1.4, smear_t / 0.34), sin(PI * smear_t / 0.34), 1))) if smear_t < 0.34 else Actor.NONE)
	body.push()
	body.fall(Vector3(0, 0, -0.1))
	# the line lets out or reels in, and swings
	if line:
		line.t += dt
		var u: float = clampf(line.t / line.ms, 0.0, 1.0)
		length = lerpf(line.from, line.to, Pose.bezier(u, line.ease))
		if u >= 1.0:
			line = {}
	var to := deg_to_rad(tilt * 1.3 + clampf(push, -1.2, 1.2) * 9.0)
	if cargo and not still:
		to += deg_to_rad(4.0) * sin(clock * PI / 1.4)
	var s := _spring(swing, swing_v, 0.0 if still else to, 0.9 if still else (1.7 if length > 40 else 1.1), 0.5 if still else 0.18, dt)
	swing = clampf(s[0], -0.6, 0.6)
	swing_v = s[1]
	var bow := clampf(swing_v * 0.10, -0.35, 0.35) * clampf(length / 90.0, 0.0, 1.0)
	var top := Vector3(x, y - 48 * U + p[1] * U + bob, deep)
	rope.position = top
	var q := Vector3.ZERO
	var each := length / 8.0
	var a := swing
	for i in 9:
		a = swing + bow * (1.0 - i / 4.0)
		rope.bone(i, Transform3D(Basis(Vector3.BACK, -a), q))
		if i < 8:
			q += Vector3(-sin(a), -cos(a), 0) * each
	hook_t += dt
	var hk: Array = Pose.at([[0, 0, 0, 0, 1, 1], [0.3, 0, 0, 0, 1.3, 0.72], [0.65, 0, 0, 0, 0.88, 1.14], [1, 0, 0, 0, 1, 1]], hook_t / 0.3) if hook_t < 0.3 else [0, 0, 0, 1, 1]
	var hb := Basis(Vector3.BACK, -a)
	rope.bone(9, Transform3D(hb * Basis.from_scale(Vector3(hk[3], hk[4], 1)), q))
	rope.push()
	rope.fall(Vector3(0, 0, -0.1))
	tip = top + (q + hb * Vector3(0, -HOOK, 0)) * U
	# whoever is on it
	if cargo:
		var h := _spring(hang, hang_v, swing * 1.15, 0.85, 0.16, dt)
		hang = clampf(h[0], -0.9, 0.9)
		hang_v = h[1]
		cargo.a.lag = Vector2(clampf(hang_v * 4.5, -11, 11), 0)
		var b := Basis(Vector3.BACK, -hang)
		var hung := tip - b * cargo.grip()
		var k := 1.0
		if grabbing:
			grabbing.t += dt
			k = clampf(grabbing.t / 0.22, 0.0, 1.0)
			if k < 1.0:
				hung = grabbing.from.lerp(hung, k) + Vector3(0, sin(PI * k) * 0.35, 0)
				b = Basis(Vector3.BACK, -hang * k)
			else:
				grabbing = {}
		cargo.hanging = k
		cargo.fall = Vector3(-0.35, 0, -0.2).lerp(Vector3(0, 0, -0.1), clampf(hung.y / 4.0, 0.0, 1.0))
		cargo.position = hung
		cargo.basis = b * Basis.from_scale(Vector3.ONE * cargo.size)
		cargo.step(dt)
	# seeing stars
	stars.visible = roll_t < 1.8
	if stars.visible:
		stars.position = Vector3(x + 20 * face * U, y + 81 * U, 0)
		var grow := smoothstep(0.0, 0.14, roll_t) * (1.0 - smoothstep(1.45, 1.8, roll_t))
		for i in 5:
			var t := roll_t / 0.64 * TAU + i * TAU / 5
			stars.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.BACK, 0.4 * sin(t)).scaled(Vector3.ONE * 0.36 * (0.9 + 0.3 * sin(t)) * maxf(grow, 0.001)), Vector3(cos(t) * 1.5, -sin(t) * 0.22, sin(t) * 1.2)))
