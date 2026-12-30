extends Node3D
## A golfer who moves: stands and fidgets, turns, hops along, swings a club, cheers and shrugs. The whole animal is one
## mesh, and the parts are moved in its shader, so each costs one draw call however much it does.
##
## Facing is an angle round Y: 0 looks at the camera. `left` mirrors the animal, so the club is on its other side.

const Animals := preload("res://scripts/animals.gd")
const Store := preload("res://scripts/store.gd")
const S := Animals.S
## Back, pause, down and follow-through in ms, then how far back and forward the club goes, in degrees
const SWING := {
	putter = [420, 110, 170, 220, 24.0, 30.0],
	iron = [640, 280, 150, 260, 165.0, 130.0],
	driver = [640, 280, 150, 260, 195.0, 150.0],
	wedge = [640, 280, 150, 260, 140.0, 120.0]}
const CLUBS := ["putter", "iron", "driver", "wedge"]

static var shader: Shader
static var shader2: Shader

var kind := "fox"
var skin := ShaderMaterial.new()
var shadow := ShaderMaterial.new()
var body := MeshInstance3D.new()
var shade := MeshInstance3D.new()
var pivot := {}
var club := "iron"
var left := false
var face := 0.0                  # which way it's looking, and which way it wants to
var want := 0.0
var look := 0.0                  # the head turns this much further, towards the camera
var tip := 0.0                   # and tips back this much
var floor_y := 0.0
var on_air := false             # standing on a small block, with nothing round it to throw a long shadow on

var act := "idle"                # idle, walk, swing, cheer, shrug, bounce, wave
var t := 0.0                     # seconds into it
var life := randf() * 9.0
var pace := randf_range(0.85, 1.15)
var from := Vector3.ZERO
var to := Vector3.ZERO
var secs := 1.0
var hops := 1
var arrive := 0.0                # the way to face on arrival
var arrive_left := false

# the pose, eased from frame to frame
var hop := 0.0
var fat := 0.0                   # squash (above 0) and stretch
var lean := 0.0
var twist := 0.0
var nod := Vector3.ZERO
var arm := 0.0                   # the club arms, in degrees: above 0 is back and up
var open := 0.0                  # 1: arms apart instead of on the club
var wide := 0.0                  # how far apart
var feet := 0.0
var joy := 0.0                    # 1: cheering, with both arms up
var tail := 0.0
var shut := false
var happy := false
var rows := PackedVector4Array()


func _init(which := "fox"):
	kind = which


func _ready():
	scale = Vector3.ONE * 0.88
	if shader == null:
		shader = load("res://shaders/rig.gdshader")
		shader2 = load("res://shaders/shade.gdshader")
	var mesh: Mesh = Store.thing("animal_" + kind, func(): return Animals.golfer(kind))
	pivot = Animals.PIVOT[kind]
	skin.shader = shader
	shadow.shader = shader2
	shadow.render_priority = -1
	body.mesh = mesh
	body.material_override = skin
	add_child(body)
	shade.mesh = mesh
	shade.material_override = shadow
	shade.extra_cull_margin = 2.0
	add_child(shade)
	rows.resize(Animals.PARTS * 3)
	face = want
	_pose(1.0)


func colours(cap: Color, brim: Color):
	skin.set_shader_parameter("cap", cap)
	skin.set_shader_parameter("brim", brim)


## Turn round to a new way at once, or by itself over a moment
func turn_to(angle: float, mirrored: bool, now := false):
	want = angle
	left = mirrored
	if now:
		face = angle


func stand(at: Vector3, angle: float, mirrored: bool):
	position = at
	to = at
	act = "idle"
	t = 0.0
	turn_to(angle, mirrored, true)


## Hop along to a place, looking where it's going, and face the given way on arrival
func walk(at: Vector3, angle: float, mirrored: bool, time: float, far: bool):
	from = position
	to = at
	secs = maxf(time, 0.05)
	hops = maxi(1, roundi(time / 0.26))
	act = "walk"
	t = 0.0
	arrive = angle
	arrive_left = mirrored
	happy = false
	if far:
		want = atan2(to.x - from.x, to.z - from.z)
	else:
		want = angle
		left = mirrored


func swing(which: String) -> float:
	club = which
	act = "swing"
	t = 0.0
	face = want
	var s: Array = SWING[which]
	return (s[0] + s[1] + s[2]) / 1000.0


func cheer():
	act = "cheer"
	t = 0.0
	happy = true


func shrug():
	act = "shrug"
	t = 0.0


func bounce():                   # the one being chosen
	act = "bounce"
	t = 0.0


func relax():
	if act != "walk":
		act = "idle"
		t = 0.0
	happy = false


static func ease_io(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


func _process(dt: float):
	if not visible:
		return
	dt = minf(dt, 0.1)
	life += dt
	t += dt
	# the camera looks down on them, so they look up at it a little: it's what makes the faces readable
	var off := wrapf(face, -PI, PI)
	var see := clampf((2.6 - absf(off)) / 0.6, 0.0, 1.0)
	look = clampf(-rad_to_deg(off), -42.0, 42.0) * see
	tip = -20.0 * see * maxf(0.3, cos(off + deg_to_rad(look)))
	# what the pose should be now
	var h := 0.0
	var f := sin(life * 2.4 * pace) * 0.012
	var ln := 0.0
	var tw := 0.0
	var nd := Vector3(tip + sin(life * 1.3 * pace) * 2.0, look, sin(life * 2.4 / pace) * 2.5)
	var a := 0.0
	var op := 0.0
	var wd := 0.0
	var ft := 0.0
	var k := 1.0 - exp(-dt * 18.0)
	match act:
		"idle":
			var w := fmod(life / pace, 3.2)          # a waggle of the club now and then
			a = maxf(0.0, sin(w / 0.256 * PI)) * 7.0 if w < 1.024 else 0.0
		"walk":
			var u := clampf(t / secs, 0.0, 1.0)
			position = from.lerp(to, u)
			position.y = lerpf(from.y, to.y, ease_io(u))
			var p := u * hops
			h = sin(fmod(p, 1.0) * PI) * 0.2 if u < 1.0 else 0.0
			f = -0.10 * sin(fmod(p, 1.0) * PI) + 0.07
			ln = 7.0
			a = 12.0 * sin(p * PI)
			ft = sin(p * PI) * 1.0
			k = 1.0 - exp(-dt * 40.0)
			if u >= 1.0:
				act = "idle"
				t = 0.0
				want = arrive
				left = arrive_left
		"swing":
			var s: Array = SWING[club]
			var ms := t * 1000.0
			var putt := club == "putter"
			var b: float = s[4]
			if ms < s[0]:
				a = ease_io(ms / s[0]) * b
			elif ms < s[0] + s[1]:
				a = b
			elif ms < s[0] + s[1] + s[2]:
				var u: float = (ms - s[0] - s[1]) / s[2]
				a = b * (1.0 - u * u)
			else:
				var u := minf(1.0, (ms - s[0] - s[1] - s[2]) / s[3])
				a = -s[5] * (1.0 - (1.0 - u) * (1.0 - u))
			if not putt:
				var share := clampf(a / b, -1.0, 1.0)
				tw = share * 26.0
				ln = 6.0 - share * 5.0
				f = share * 0.05 if share > 0.0 else 0.04 * share
				nd = Vector3(tip + 6, look - tw * 0.8, 0)
			else:
				ln = 5.0
				nd = Vector3(tip + 10, look, 0)
			k = 1.0
			if ms > s[0] + s[1] + s[2] + s[3] + 700:
				act = "idle"
				t = 0.0
		"cheer":
			# up, up, and one more, with the club held high
			var j := fmod(t, 0.62) / 0.62
			var going := t < 1.86
			if going:
				h = sin(minf(1.0, j / 0.72) * PI) * 0.52
				f = 0.14 * (1.0 - minf(1.0, j / 0.10)) + (-0.10 if j < 0.6 else 0.10)
				ft = sin(j * TAU) * 0.5
			a = 172.0 + sin(t * 16.0) * 9.0 if t < 2.2 else 0.0
			nd = Vector3(tip - 6, look, sin(t * 10.0) * 9.0)
			if t > 2.6:
				act = "idle"
				t = 0.0
				happy = false
		"shrug":
			op = 1.0 if t < 1.35 else 0.0
			wd = 1.0 if fmod(t, 0.7) < 0.42 else 0.45
			h = 0.0
			f = -0.05 * wd
			nd = Vector3(tip, look, 13.0 if t < 0.7 else -13.0)
			if t > 1.5:
				act = "idle"
				t = 0.0
		"bounce":
			var j := fmod(t, 1.0)
			h = sin(minf(1.0, j / 0.42) * PI) * 0.24 if j < 0.42 else 0.0
			f = -0.08 if j < 0.3 else (0.10 if j < 0.52 else 0.0)
			a = 10.0 * sin(minf(1.0, j / 0.42) * PI)
		"wave":
			op = 1.0
			wd = 0.6 + 0.4 * sin(t * 12.0)
			nd.z = sin(t * 5.0) * 7.0
	hop = lerpf(hop, h, k)
	fat = lerpf(fat, f, k)
	lean = lerpf(lean, ln, k)
	twist = lerpf(twist, tw, k)
	nod = nod.lerp(nd, k)
	arm = lerpf(arm, a, k)
	open = lerpf(open, op, k)
	wide = lerpf(wide, wd, k)
	feet = lerpf(feet, ft, k)
	joy = lerpf(joy, 1.0 if act == "cheer" and t < 2.2 else 0.0, k)
	tail = sin(life * 2.4 * pace) * 10.0 + twist * 0.5 + (sin(t * 14.0) * 14.0 if act == "cheer" else 0.0)
	shut = fmod(life, 4.2 * pace) < 0.13
	_pose(1.0 - exp(-dt * 14.0))


func _pose(k: float):
	face = lerp_angle(face, want, k)
	body.position.y = hop
	var sq := Vector3((1.0 + fat * 0.6) * (-1.0 if left else 1.0), 1.0 - fat, 1.0 + fat * 0.6)
	body.basis = Basis(Vector3.UP, face) * Basis.from_scale(sq)
	shade.transform = body.transform
	shadow.set_shader_parameter("floor_y", floor_y + position.y if floor_y == 0.0 else floor_y)
	var hip := Vector3(0, 0.15, 0)
	var bod := _about(hip, Basis(Vector3.UP, deg_to_rad(twist)) * Basis(Vector3.RIGHT, deg_to_rad(lean)))
	var head := bod * _about(pivot.head * S, Basis.from_euler(Vector3(deg_to_rad(nod.x), deg_to_rad(-nod.y if left else nod.y), deg_to_rad(nod.z))))
	var grip := bod * _about(pivot.arm * S, Basis(Vector3.RIGHT, deg_to_rad(arm)))
	var none := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, 0.3, 0))
	var free := open > 0.4
	_bone(Animals.BODY, bod)
	_bone(Animals.HEAD, head)
	_bone(Animals.GRIP, none if free else grip)
	for i in 4:
		_bone(Animals.PUTTER + i, grip if not free and CLUBS[i] == club else none)
	for i in 2:
		var sgn := 1.0 if i == 0 else -1.0
		var at := Vector3(pivot.side * sgn, pivot.arm.y - 0.4, 0) * S
		if free:
			_bone(Animals.ARM_L + i, bod * _about(at, Basis(Vector3.BACK, deg_to_rad(sgn * (55.0 + 60.0 * wide)))))
		else:             # the arm without the club swings a little the other way, and goes up too for a cheer
			_bone(Animals.ARM_L + i, bod * _about(at, Basis(Vector3.BACK, deg_to_rad(6.0 + 125.0 * joy)) * Basis(Vector3.RIGHT, deg_to_rad(-arm * 0.22 * (1.0 - joy)))) if i == 0 else none)
	_bone(Animals.TAIL, bod * _about(pivot.tail * S, Basis(Vector3.UP, deg_to_rad(tail))))
	_bone(Animals.FOOT_L, Transform3D(Basis.IDENTITY, Vector3(0, maxf(0, feet) * 0.05, feet * 0.09)))
	_bone(Animals.FOOT_R, Transform3D(Basis.IDENTITY, Vector3(0, maxf(0, -feet) * 0.05, -feet * 0.09)))
	# a blink squashes the eyes flat, and being happy opens them wide
	_bone(Animals.EYES, head * _about(Vector3(0, pivot.eyes, 0) * S, Basis.from_scale(Vector3(1.0, 0.16 if shut else (1.3 if happy else 1.0), 1.0))))
	skin.set_shader_parameter("bone", rows)
	shadow.set_shader_parameter("bone", rows)


func _about(p: Vector3, b: Basis) -> Transform3D:
	return Transform3D(b, p - b * p)


func _bone(i: int, x: Transform3D):
	var b := x.basis
	rows[i * 3] = Vector4(b.x.x, b.y.x, b.z.x, x.origin.x)
	rows[i * 3 + 1] = Vector4(b.x.y, b.y.y, b.z.y, x.origin.y)
	rows[i * 3 + 2] = Vector4(b.x.z, b.y.z, b.z.z, x.origin.z)
