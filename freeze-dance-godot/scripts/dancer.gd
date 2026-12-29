extends Node3D
## One dancer: a mesh moved by 32 bones, which are worked out here from a pose (moves.gd). Feet are planted and the knees
## find their own way, so weight shows. Ears, tails, scarf and aerial swing behind on springs. A statue stands quite still:
## once it has settled, nothing is worked out at all.

const Moves := preload("res://scripts/moves.gd")
const Dancers := preload("res://scripts/dancers.gd")
const Store := preload("res://scripts/store.gd")
const NONE := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)

static var shadows := true               # off on low, which has soft round ones instead (quality.gd)
static var mirrors := true               # its reflection in the floor
static var toon: Shader
static var shade: Shader
static var everyone := []
static var calm := 1.0                   # smaller movements, for a device set to show less motion

var id := ""
var who: Dictionary
var mat := ShaderMaterial.new()
var dark_mat := ShaderMaterial.new()
var body := MeshInstance3D.new()
var dark := MeshInstance3D.new()
var twin := MeshInstance3D.new()
var rows := PackedVector4Array()
var pivot: PackedVector3Array
var k := 1.0                             # how long its legs are
var hips0: Vector3                       # from dancers.gd, kept here with their types as they're used so often
var spine0: Vector3
var neck0: Vector3
var arm1: float
var arm2: float
var leg1: float
var leg2: float
var lag: float

var pose := Moves.rest()                 # what it's doing right now
var from := Moves.rest()                 # what it was doing when that changed, and how far it is from there to the new one
var mix := 1.0
var mix_len := 0.25
var hard := false                        # snaps into place, as a statue
var doing := "breathe"
var clock := 0.0
var blink := 2.0
var pulse := 0.0                         # the beat, for the bars on Beep's chest
var frost := 0.0
var frost_to := 0.0
var dim := 0.0
var dim_to := 0.0
var still := 0.0                         # how long it has been a statue
var swing := []                          # what dangles: [bone, resting tip, stiffness, drag, place, speed]
var wobble := 0.0                        # seconds of a wobble still to come
var root_y := 0.0
var ends := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]      # its head, hands and feet, and the top of its head


func _init(who_ := ""):
	if who_.is_empty():
		return
	id = who_
	who = Dancers.WHO[id]
	k = who.leg_k
	hips0 = who.hips
	spine0 = who.spine
	neck0 = who.neck
	arm1 = who.arm[1]
	arm2 = who.arm[2]
	leg1 = who.leg[1]
	leg2 = who.leg[2]
	lag = who.style.lag
	if toon == null:
		toon = load("res://shaders/toon.gdshader")
		shade = load("res://shaders/shade.gdshader")
	var m: Array = Store.thing(id, func(): return Dancers.make(id).meshes())
	pivot = Dancers.pivots(id)
	rows.resize(96)
	for i in 32:
		_bone(i, Transform3D.IDENTITY)
	mat.shader = toon
	dark_mat.shader = shade
	dark_mat.render_priority = -1
	for o in [body, twin, dark]:
		o.mesh = m[1] if o == dark else (m[2] if o == twin else m[0])
		o.material_override = dark_mat if o == dark else mat
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.custom_aabb = AABB(Vector3(-1.4, -0.3, -1.4), Vector3(2.8, 3.2, 2.8))
		add_child(o)
	twin.scale.y = -1.0
	clock = randf() * 5.0
	# what dangles: bone, where its tip is from where it's fixed, how stiff, how much it drags, what it's fixed to
	match id:
		"biscuit":
			_dangle(Dancers.EARL, Vector3(-0.09, -0.29, 0.02), 95, 6.5)
			_dangle(Dancers.EARR, Vector3(0.09, -0.29, 0.02), 95, 6.5)
			_dangle(Dancers.T1, Vector3(0, 0.03, -0.12), 160, 9)
			_dangle(Dancers.T2, Vector3(0, 0.10, -0.11), 130, 8)
			_dangle(Dancers.T3, Vector3(0, 0.21, -0.05), 110, 7)
			_dangle(Dancers.EXTRA, Vector3(0, -0.13, -0.04), 90, 6)
		"stomper":
			_dangle(Dancers.EARL, Vector3(-0.17, 0.03, -0.05), 420, 13)
			_dangle(Dancers.EARR, Vector3(0.17, 0.03, -0.05), 420, 13)
			_dangle(Dancers.T1, Vector3(0, -0.12, -0.235), 210, 13)
			_dangle(Dancers.T2, Vector3(0, -0.12, -0.18), 150, 10)
			_dangle(Dancers.T3, Vector3(0, -0.03, -0.245), 120, 8)
		"beep":
			_dangle(Dancers.EARL, Vector3(0, 0.15, 0), 330, 5)
		"pip":
			_dangle(Dancers.EXTRA, Vector3(0.02, -0.127, 0.05), 80, 5.5)
			_dangle(Dancers.EXTRA2, Vector3(0.005, -0.13, 0.008), 70, 5)
			_dangle(Dancers.T1, Vector3(0, -0.03, -0.18), 260, 11)
	step(0.0)


func _dangle(bone: int, tip: Vector3, stiff: float, drag: float):
	if bone in [Dancers.EARL, Dancers.EARR]:
		tip *= who.head
	swing.append([bone, tip, stiff, drag, Vector3.INF, Vector3.ZERO])


func _enter_tree():
	everyone.append(self)
	dress()


func _exit_tree():
	everyone.erase(self)


func dress():
	dark.visible = shadows
	twin.visible = mirrors
	_push()


func _bone(i: int, t: Transform3D):
	var b := t.basis
	rows[i * 3] = Vector4(b.x.x, b.y.x, b.z.x, t.origin.x)
	rows[i * 3 + 1] = Vector4(b.x.y, b.y.y, b.z.y, t.origin.y)
	rows[i * 3 + 2] = Vector4(b.x.z, b.y.z, b.z.z, t.origin.z)


## A part turned about its own turning point, which is now at `at`
func _part(i: int, basis_: Basis, at: Vector3):
	_bone(i, Transform3D(basis_, at - basis_ * pivot[i]))


func _push():
	mat.set_shader_parameter(&"bones", rows)
	if dark.visible:
		dark_mat.set_shader_parameter(&"bones", rows)


# ---------------------------------------------------------------- what it does

## Start another move or pose. It gets there in `secs`; hard is for statues, which snap into place and shiver to a stop.
func go(what: String, secs := 0.25, hard_ := false):
	if what == doing and not wobble > 0.0:
		return
	from = pose.duplicate()
	for i in Moves.ANGLES:               # the short way round
		from[i] = wrapf(from[i], -180.0, 180.0) if i in [Moves.TURN, Moves.ROLL] else wrapf(from[i], -90.0, 270.0)
	doing = what
	mix = 0.0
	mix_len = maxf(secs, 0.001)
	hard = hard_
	still = 0.0
	wobble = 0.0


func freeze(what: String):
	go(what, 0.10, true)
	frost_to = 1.0


func thaw():
	frost_to = 0.0


## Forget where it was: when it's put somewhere else
func settle(what: String):
	doing = what
	mix = 1.0
	hard = false
	still = 0.0
	wobble = 0.0
	frost = 0.0
	frost_to = 0.0
	for s in swing:
		s[4] = Vector3.INF
		s[5] = Vector3.ZERO


## t is beats for a dance or an exercise, seconds for anything else
func step(dt: float, t := 0.0):
	clock += dt
	frost = move_toward(frost, frost_to, dt * (7.0 if frost_to > 0.0 else 4.0))
	dim = move_toward(dim, dim_to, dt * 4.0)
	mat.set_shader_parameter(&"frost", frost)
	mat.set_shader_parameter(&"dim", dim)
	if hard and wobble <= 0.0:
		still += dt
		if still > 0.9:
			return                       # a statue
	mix = minf(1.0, mix + dt / mix_len)
	var p := Moves.rest()
	var time := t
	if who.style.snap > 0.4 and not hard:            # a robot moves in jerks: it gets there early, and waits
		var half := floorf(t * 2.0) / 2.0
		var u := (t - half) * 2.0
		time = half + lerpf(u, 1.0 - pow(1.0 - minf(1.0, u * 1.55), 3.0), 0.72 * who.style.snap) / 2.0
	Moves.by_name(doing, time, p)
	if doing == "toes":                  # short legs: their heads would touch the floor
		p[Moves.HPITCH] *= 0.45 + 0.55 * k
		p[Moves.CPITCH] *= 0.45 + 0.55 * k
	if not hard:
		for i in [Moves.Y, Moves.SQ]:
			p[i] *= who.style.bounce
		for i in [Moves.HROLL, Moves.CROLL, Moves.X, Moves.NROLL]:
			p[i] *= who.style.sway
		if calm < 1.0:
			var r := Moves.rest()
			for i in Moves.COUNT:
				if i != Moves.TURN and i != Moves.ROLL:
					p[i] = lerpf(r[i], p[i], calm)
	if wobble > 0.0:
		wobble -= dt
		if wobble > 1.3:                 # shaking, more and more
			p[Moves.ROLL] += (8.0 + 14.0 * (2.3 - wobble)) * sin(clock * 21.0)
			p[Moves.MOUTH] = -1.0
			p[Moves.BROW] = 1.0
			from = p.duplicate()
			mix = 1.0
		else:
			var over := smoothstep(1.3, 1.02, wobble) * smoothstep(0.0, 0.42, wobble)
			var q := Moves.rest()
			Moves.toppled(q)
			var r := Moves.rest()
			if wobble < 0.45:
				p = r if wobble > 0.22 else p
			for i in Moves.COUNT:
				p[i] = lerpf(p[i], q[i], over)
			p[Moves.ROLL] += 5.0 * exp(-6.0 * (1.02 - wobble)) * sin((1.02 - wobble) * 20.0) * float(wobble < 1.02)
		if wobble <= 0.0:
			still = 0.0
			from = pose.duplicate()
			mix = 0.0
	if mix < 1.0:
		var u := mix
		if hard:
			u = 1.0 - pow(1.0 - u, 3.0)
		else:
			u = u * u * (3.0 - 2.0 * u)
		for i in Moves.COUNT:
			var d: float = p[i] - from[i]
			if i == Moves.TURN:
				d = wrapf(d, -180.0, 180.0)
			p[i] = from[i] + d * u
	elif hard and still < 0.9:           # just frozen: one quick shiver
		var s := exp(-9.0 * still) * sin(still * 48.0)
		p[Moves.CROLL] += 3.5 * s
		p[Moves.SQ] -= 0.05 * exp(-10.0 * still) * cos(still * 40.0)
	pose = p
	_build(p, dt)
	_push()


static func _turn(yaw: float, pitch: float, roll: float) -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), deg_to_rad(-roll)))


## An arm hanging down, raised to the side by r and brought forward by f. side: -1 or 1
static func _raise(r: float, f: float, side: float) -> Basis:
	return Basis(Vector3.BACK, deg_to_rad(r) * side) * Basis(Vector3.RIGHT, deg_to_rad(-f))


func _build(p: Array, dt: float):
	# the whole body: turned, off the floor, tipped over
	var tip: float = p[Moves.ROLL]
	var lying := absf(sin(deg_to_rad(tip)))
	var root := Transform3D(Basis(Vector3.BACK, deg_to_rad(-tip)) * Basis(Vector3.UP, deg_to_rad(p[Moves.TURN])), Vector3(0, p[Moves.AIR] * k + lying * who.wide * 0.52, 0))
	if lying > 0.01:                     # fall to where it was standing, rather than off to one side
		root.origin.x -= signf(tip) * lying * who.size * 0.42
	root_y = root.origin.y
	var sq: float = p[Moves.SQ]
	var fat := Vector3(1.0 - sq * 0.5, 1.0 + sq, 1.0 - sq * 0.5)
	# hips, chest, head
	var hb := _turn(p[Moves.HYAW], p[Moves.HPITCH], p[Moves.HROLL])
	var hat: Vector3 = hips0 + Vector3(p[Moves.X], p[Moves.Y], p[Moves.Z]) * k
	hat.y = maxf(hat.y, 0.16)
	var hips := root * Transform3D(hb, hat)
	_part(Dancers.HIPS, hips.basis * Basis.from_scale(fat), hips.origin)
	var cat := hips * ((spine0 - hips0) * fat)
	var cb := hips.basis * _turn(p[Moves.CYAW], p[Moves.CPITCH], p[Moves.CROLL])
	_part(Dancers.CHEST, cb * Basis.from_scale(fat), cat)
	var nat := cat + cb * ((neck0 - spine0) * fat)
	var nb := cb * _turn(p[Moves.NYAW], p[Moves.NPITCH], p[Moves.NROLL])
	var head := Transform3D(nb * Basis.from_scale(Vector3(1.0 - sq * 0.3, 1.0 + sq * 0.6, 1.0 - sq * 0.3)), nat)
	_part(Dancers.HEAD, head.basis, nat)
	ends[0] = head * (Vector3(0, who.size - neck0.y, 0) * 0.5)
	ends[5] = head * Vector3(0, who.size - neck0.y + 0.03, 0)
	_face(p, head, dt)
	# arms
	for s in 2:
		var side := -1.0 if s == 0 else 1.0
		var o: int = Moves.LU + s * 4
		var u := Dancers.UAL + s * 3
		var at := cat + cb * ((pivot[u] - spine0) * fat)
		var a := cb * _raise(p[o], p[o + 1], side)
		var b := cb * _raise(p[o + 2], p[o + 3], side)
		var elbow := at - a.y * arm1
		var wrist := elbow - b.y * arm2
		_part(u, a, at)
		_part(u + 1, b, elbow)
		_part(u + 2, b * Basis(Vector3.BACK, deg_to_rad(clampf((p[o + 2] - p[o]) * 0.12, -16, 16)) * side), wrist)
		ends[1 + s] = wrist - b.y * 0.17
	# legs: the foot goes where it's told, and the knee bends to suit
	for s in 2:
		var side := -1.0 if s == 0 else 1.0
		var o: int = Moves.LX + s * 5
		var u := Dancers.ULL + s * 3
		var ankle: Vector3 = pivot[u + 2] + Vector3(p[o] * side, p[o + 1], p[o + 2]) * k
		var pitch: float = p[o + 3]
		ankle.y += maxf(0.0, sin(deg_to_rad(pitch))) * 0.10 * k          # up on its toes
		var fb := Basis(Vector3.UP, deg_to_rad(p[o + 4]) * side) * Basis(Vector3.RIGHT, deg_to_rad(pitch))
		var hip := hips * ((pivot[u] - hips0) * fat)
		var to := root * ankle
		var d := to - hip
		var l1 := leg1
		var l2 := leg2
		var long := d.length()
		var most := (l1 + l2) * 0.998
		if long > most:                  # too far to reach: stretch a little, then let the foot come
			var give := minf(long / most, 1.10)
			l1 *= give
			l2 *= give
			if long > most * 1.10:
				d *= most * 1.10 / long
				long = most * 1.10
				to = hip + d
		d = d.normalized()
		var bend := acos(clampf((l1 * l1 + long * long - l2 * l2) / (2.0 * l1 * long), -1.0, 1.0))
		var pole := root.basis * (Basis(Vector3.UP, deg_to_rad(p[o + 4] + 8.0) * side) * Vector3.BACK)
		var hinge := pole.cross(d)
		hinge = (hinge if hinge.length_squared() > 1e-4 else root.basis.x).normalized()
		var thigh := d.rotated(hinge, -bend)
		var knee := hip + thigh * l1
		var shin := (to - knee).normalized()
		_part(u, _along(thigh, hinge, l1 / leg1), hip)
		_part(u + 1, _along(shin, hinge, l2 / leg2), knee)
		_part(u + 2, root.basis * fb, to)
		ends[3 + s] = to + root.basis * fb * Vector3(0, 0, 0.12)
	_dangles(dt, hips, cb, cat, head, fat)


## A limb's frame, from which way it points and what it bends about
static func _along(d: Vector3, hinge: Vector3, stretch: float) -> Basis:
	return Basis(hinge, -d * stretch, hinge.cross(-d))


## The room it takes up, for the ice: round its head, hands and feet
func reach() -> AABB:
	var b := AABB(position + Vector3(0, 0.2, 0), Vector3.ZERO)
	for q in ends:
		b = b.expand(position + q)
	b.position.y = 0.0
	return b.grow(0.13)


func head_at() -> Vector3:
	return position + ends[0] - Vector3(0, ends[0].y, 0)


func _face(p: Array, head: Transform3D, dt: float):
	var put := func(i: int, b: Basis, off := Vector3.ZERO):
		_part(i, head.basis * b, head * (pivot[i] + off - neck0))
	blink -= dt
	if blink < -0.12:
		blink = randf_range(1.8, 5.0)
	var lid: float = p[Moves.LID]
	if blink < 0.0 and not hard:
		lid = 1.0
	var shut := lid > 0.6
	var open := Basis.from_scale(Vector3(1, maxf(0.05, 1.0 - lid), 1))
	var wide := 1.0 + 0.16 * maxf(0.0, p[Moves.BROW]) * float(p[Moves.MOUTH] < -0.5)
	put.call(Dancers.EYES, NONE.basis if shut else open.scaled(Vector3(wide, wide, 1)))
	var look := Vector3(p[Moves.LOOKX] * 0.020, p[Moves.LOOKY] * 0.018, 0)
	put.call(Dancers.PUPILS, NONE.basis if shut else open, look)
	put.call(Dancers.SHUT, Basis.IDENTITY if shut else NONE.basis)
	for s in 2:
		var side := -1.0 if s == 0 else 1.0
		var b: float = p[Moves.BROW]
		put.call(Dancers.BROWL + s, Basis(Vector3.BACK, side * (0.38 if b < 0.0 else -0.16) * absf(b)), Vector3(-side * 0.010 * maxf(0.0, -b), 0.020 * b, 0.004))
	var m: float = p[Moves.MOUTH]
	var grin := clampf(m, 0.0, 1.0)
	put.call(Dancers.SMILE, Basis.IDENTITY if absf(m) < 0.25 else NONE.basis)
	put.call(Dancers.OH, Basis.IDENTITY if m <= -0.25 else NONE.basis)
	if id in ["stomper", "pip"]:         # these have a jaw that drops
		var drop := deg_to_rad((19.0 if id == "stomper" else 26.0) * (grin if m > 0.0 else -m * 0.45))
		put.call(Dancers.JAW, Basis(Vector3.RIGHT, drop))
		put.call(Dancers.GRIN, Basis(Vector3.RIGHT, drop * 0.45))
	else:
		put.call(Dancers.GRIN, Basis.from_scale(Vector3(lerpf(0.7, 1.0, grin), grin, 1)) if m >= 0.25 else NONE.basis)
	if id == "beep":                     # the bars on its chest
		for i in 3:
			var h := 0.25 + 0.95 * pulse * (0.55 + 0.45 * sin(clock * (2.1 + i * 1.3) + i * 2.0))
			_part(Dancers.T1 + i, _chest * Basis.from_scale(Vector3(1, h, 1)), _chest_at + _chest * (pivot[Dancers.T1 + i] - spine0))

var _chest := Basis.IDENTITY
var _chest_at := Vector3.ZERO


## Springs. Each tip is pulled to where it would rest and falls behind when its root moves; the turn that takes the resting
## tip to the real one is the part's own.
func _dangles(dt: float, hips: Transform3D, cb: Basis, cat: Vector3, head: Transform3D, fat: Vector3):
	_chest = cb * Basis.from_scale(fat)
	_chest_at = cat
	var last := Transform3D.IDENTITY
	for s in swing:
		var i: int = s[0]
		var fixed: Transform3D            # where its root is and how it would rest
		if i in [Dancers.EARL, Dancers.EARR]:
			fixed = Transform3D(head.basis, head * (pivot[i] - neck0))
		elif i == Dancers.EXTRA:
			fixed = Transform3D(cb, cat + cb * ((pivot[i] - spine0) * fat))
		elif i == Dancers.T1:
			fixed = Transform3D(hips.basis, hips * (pivot[i] - hips0))
		else:                            # it hangs on the one before
			fixed = Transform3D(last.basis, last * pivot[i])
		var aim: Vector3 = fixed * s[1]
		var long: float = s[1].length()
		if s[4] == Vector3.INF or dt <= 0.0:
			s[4] = aim
			s[5] = Vector3.ZERO
		else:
			var left := minf(dt, 0.1)
			while left > 0.0:            # in small steps, so that a slow frame can't upset it
				var h := minf(left, 0.0125)
				left -= h
				var stiff: float = s[2] / maxf(0.3, lag)
				s[5] += ((aim - s[4]) * stiff + Vector3(0, -3.0, 0) * lag - s[5] * s[3]) * h
				s[4] += s[5] * h
			var out: Vector3 = s[4] - fixed.origin
			var far := (aim - fixed.origin).normalized()
			if out.length() < 0.001:
				out = far
			out = out.normalized()
			if out.dot(far) < 0.35:      # never folded right back
				out = (out + far * 0.8).normalized()
			s[4] = fixed.origin + out * long
		var turn := Quaternion((aim - fixed.origin).normalized(), (s[4] - fixed.origin).normalized())
		var b := Basis(turn) * fixed.basis
		_part(i, b, fixed.origin)
		last = Transform3D(b, fixed.origin - b * pivot[i])
