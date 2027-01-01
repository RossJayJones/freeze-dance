extends Node3D
## The truck you see. The game decides where it is; this makes it look heavy: each wheel follows the ground on its
## own, the body rides on springs, leans in turns, squats when it pulls away and nods when it stops.

const Models := preload("res://scripts/models.gd")
const Looks := preload("res://scripts/looks.gd")
const Extras := preload("res://scripts/extras.gd")
const SCALE := 1.25
const PIVOT := Vector3(0, 1.45, 0)      # what a backflip turns about

var frame := Node3D.new()               # tilts with the ground, and turns over in a flip
var body: MeshInstance3D
var wheels := []
var axles := []
var shocks := []
var flag: MeshInstance3D
var wheel_y := [0.0, 0.0, 0.0, 0.0]     # each wheel's travel
var spin := 0.0
var steer := 0.0
var g_pitch := 0.0
var g_roll := 0.0
var base := 0.0
# springs: [position, speed]
var heave := [0.0, 0.0]
var pitch := [0.0, 0.0]
var roll := [0.0, 0.0]
var whip := [0.0, 0.0]
var trick := 0.0                         # flip or wheelie angle, nose up
var on_rear := false                     # a wheelie turns about the back wheels
var ground_at: Callable                  # metres in, metres of height out
var clock := 0.0
var paint: ShaderMaterial                # the garage's colours
var tyres: ShaderMaterial                # the same again for what's low down, and for what's on the roof, as mud lies differently
var above: ShaderMaterial                # on them: see solid.gdshader
var mud := 0.0                           # 0 clean, 1 covered
var pattern := ""
var look := {}                           # what it has on, which in the garage may not be bought yet
var hat: MeshInstance3D                  # the thing on the roof, or null
var wings := []                          # the dragon's
var flap := 0.0


func _ready():
	scale = Vector3.ONE * SCALE
	add_child(frame)
	Models.Kit.mats()
	paint = Models.Kit.solid.duplicate()
	tyres = paint.duplicate()
	above = paint.duplicate()
	paint.set_shader_parameter("mud_at", Vector2(1, 0))
	tyres.set_shader_parameter("mud_at", Vector2(0, 1.5))
	above.set_shader_parameter("mud_at", Vector2(1, 2.3))
	body = Models.truck_body("plain", paint)
	frame.add_child(body)
	flag = Models.made("pennant", above)
	flag.position = Vector3(-2.05, 1.9, 0.7)
	body.add_child(flag)
	for i in 4:
		var w := Models.made("wheel", tyres)
		frame.add_child(w)
		wheels.append(w)
		var s := Models.made("shock", tyres)
		frame.add_child(s)
		shocks.append(s)
	for i in 2:
		var a := Models.made("axle", tyres)
		frame.add_child(a)
		axles.append(a)


## Dress it: the colours are only numbers for the shader, and a pattern is another body shape, already made
func wear(l: Dictionary):
	var was := look
	look = l
	for m in [paint, tyres, above]:
		m.set_shader_parameter("tint", Looks.tints(look))
		m.set_shader_parameter("gild", 0.45 if look.paint == "gold" else 0.0)
	if look.pattern != pattern:
		pattern = look.pattern
		_swap(body, Models.truck_body(pattern, paint))
		for w in wings:
			w.free()
		wings = []
		if pattern == "dragon":
			for side in ["wing_l", "wing_r"]:
				var w := Models.made(side, above)
				w.scale = Vector3.ONE * 1.25
				w.position = Vector3(-0.66, 2.02, -0.84 if side == "wing_l" else 0.84)
				body.add_child(w)
				wings.append(w)
	if was.get("rims") != look.rims:
		for w in wheels:
			_swap(w, Models.made("wheel_" + look.rims if "wheel_" + look.rims in Models.WHEELS else "wheel", tyres))
	if was.get("top", "none") != look.top:
		if hat:
			hat.free()
		hat = null
		if look.top != "none":
			hat = Models.made("hat_" + look.top, above)
			hat.scale = Vector3.ONE * (1.0 if look.top == "crown" else 1.25)
			body.add_child(hat)
	if hat:
		hat.position = Extras.seat(pattern)
	flag.visible = look.top != "flag"        # one flag is enough


## Cover it in mud, or clean it. It's an amount in the shader it always has, so there's nothing new to get ready.
func muddy(k: float):
	if washing:
		washing.kill()
		washing = null
	_mud(k)


func _mud(k: float):
	if k == mud:
		return
	mud = k
	for m in [paint, tyres, above]:
		m.set_shader_parameter("mud", k)


## Clean again, over a moment, with a sparkle
var washing: Tween
func wash():
	if mud == 0.0:
		return
	washing = create_tween()
	washing.tween_method(_mud, mud, 0.0, 0.6)
	washed.emit()


signal washed


## Another shape, with its outline, in the same place
func _swap(o: MeshInstance3D, by: MeshInstance3D):
	o.mesh = by.mesh
	o.get_node("Ink").mesh = by.get_node("Ink").mesh
	by.free()


func kick(v: float):
	heave[1] += v


static func spring(s: Array, to: float, k: float, d: float, dt: float):
	# two half steps keep it steady when a frame is long
	for i in 2:
		s[1] += ((to - s[0]) * k - s[1] * d) * dt * 0.5
		s[0] += s[1] * dt * 0.5


## at: metres on the floor and height; fwd and side: how hard it is speeding up and turning (m/s²)
func pose(dt: float, at: Vector3, yaw: float, air: bool, speed: float, fwd: float, side: float, nose: float, turning: float, idle: bool):
	clock += dt
	rotation.y = -yaw
	var f := Vector2(cos(yaw), sin(yaw))
	var r := Vector2(-f.y, f.x)
	var hs := []
	for i in 4:
		var wx := (Models.WHEELBASE if i < 2 else -Models.WHEELBASE) * SCALE
		var wz := (Models.TRACK if i % 2 else -Models.TRACK) * SCALE
		var p := Vector2(at.x, at.z) + f * wx + r * wz
		hs.append(ground_at.call(p.x, p.y))
	var ease := 1.0 - exp(-dt * 16.0)
	if air:
		g_pitch = lerp_angle(g_pitch, nose, 1.0 - exp(-dt * 7.0))
		g_roll = lerpf(g_roll, 0.0, ease * 0.5)
		base = lerpf(base, at.y, 1.0 - exp(-dt * 26.0)) if base < at.y - 0.02 else at.y
	else:
		var want_p := atan2((hs[0] + hs[1] - hs[2] - hs[3]) * 0.5, 2 * Models.WHEELBASE * SCALE)
		var want_r := atan2((hs[1] + hs[3] - hs[0] - hs[2]) * 0.5, 2 * Models.TRACK * SCALE)
		g_pitch = lerpf(g_pitch, want_p, ease)
		g_roll = lerpf(g_roll, want_r, ease)
		base = lerpf(base, (hs[0] + hs[1] + hs[2] + hs[3]) * 0.25, 1.0 - exp(-dt * 24.0))
	position = Vector3(at.x, base, at.z)
	# the whole vehicle: ground slope, then the trick about its own pivot
	var tilt := Basis(Vector3.BACK, g_pitch) * Basis(Vector3.RIGHT, -g_roll)
	var turn := Basis(Vector3.BACK, trick)
	var pv := Vector3(-Models.WHEELBASE, Models.WHEEL_R, 0) if on_rear else PIVOT
	frame.transform = Transform3D(tilt, Vector3.ZERO) * Transform3D(turn, pv - turn * pv)
	# wheels
	spin -= speed * dt / (Models.WHEEL_R * SCALE)
	steer = lerpf(steer, clampf(turning, -0.55, 0.55), 1.0 - exp(-dt * 14.0))
	var flat: bool = absf(trick) < 0.02
	for i in 4:
		var wx: float = Models.WHEELBASE if i < 2 else -Models.WHEELBASE
		var wz: float = Models.TRACK if i % 2 else -Models.TRACK
		var plane := base + (sin(g_pitch) * wx + sin(g_roll) * wz) * SCALE
		var want := -0.24
		if not air and (flat or (on_rear and i >= 2)):
			want = clampf((hs[i] - plane) / SCALE, -0.24, 0.26)
		wheel_y[i] = lerpf(wheel_y[i], want, 1.0 - exp(-dt * (30.0 if want > wheel_y[i] else 12.0)))
		var w: Node3D = wheels[i]
		w.position = Vector3(wx, Models.WHEEL_R + wheel_y[i], wz)
		w.basis = Basis(Vector3.UP, -steer if i < 2 else steer * 0.55) * Basis(Vector3.BACK, spin)
		if i % 2 == 0 and look.rims == "spikes":
			w.basis *= Basis(Vector3.UP, PI)    # its spikes are only on the outside
	# the body on its springs
	spring(heave, 0.0, 210.0, 9.5, dt)
	heave[0] = clampf(heave[0], -0.30, 0.34)
	spring(pitch, clampf(fwd * 0.0075, -0.13, 0.15), 130.0, 8.5, dt)
	spring(roll, clampf(-side * 0.0085, -0.17, 0.17), 120.0, 8.0, dt)
	var avg: float = (wheel_y[0] + wheel_y[1] + wheel_y[2] + wheel_y[3]) * 0.25
	var shake := sin(clock * 68.0) * 0.012 if idle else 0.0
	body.transform = Transform3D(Basis(Vector3.BACK, pitch[0] + sin(clock * 41.0) * (0.003 if idle else 0.0)) * Basis(Vector3.RIGHT, roll[0]), Vector3(0, heave[0] - avg * 0.15 + shake, 0))
	spring(whip, clampf(fwd * 0.02, -0.7, 0.7) + sin(clock * 9.0) * 0.05 + absf(speed) * 0.02, 90.0, 4.0, dt)
	flag.rotation = Vector3(sin(clock * 7.0) * 0.05, 0, whip[0])
	match look.top:
		"flag": hat.rotation = Vector3(sin(clock * 5.0) * 0.06, sin(clock * 3.4) * 0.16, whip[0] * 0.25)
		"siren": hat.rotation.y = clock * 2.6
		"crown":
			hat.rotation.y = clock * 1.5
			hat.position.y = Extras.seat(pattern).y + 0.06 + sin(clock * 2.4) * 0.05
	if wings:
		# slowly at rest, and hard in the air
		flap += dt * (13.0 if air else 2.4 + minf(absf(speed), 14.0) * 0.35)
		var up := 0.48 + sin(flap) * (0.42 if air else 0.16)
		wings[0].rotation.x = up
		wings[1].rotation.x = -up
	# axles and coil-overs join them up
	for i in 2:
		var a: Vector3 = wheels[i * 2].position
		var b: Vector3 = wheels[i * 2 + 1].position
		axles[i].position = (a + b) * 0.5
		axles[i].rotation.x = -atan2(b.y - a.y, b.z - a.z)
	for i in 4:
		var lo: Vector3 = wheels[i].position * Vector3(1, 1, 0.62)
		var hi: Vector3 = body.transform * Vector3((0.72 if i < 2 else -0.72), 1.62, (0.56 if i % 2 else -0.56))
		var t := Models.Kit.along(lo, hi)
		t.basis.y *= lo.distance_to(hi)
		shocks[i].transform = t


## Put it down somewhere without it bouncing in
func settle(at: Vector3):
	base = at.y
	g_pitch = 0.0
	g_roll = 0.0
	trick = 0.0
	steer = 0.0
	for s in [heave, pitch, roll, whip]:
		s[0] = 0.0
		s[1] = 0.0
