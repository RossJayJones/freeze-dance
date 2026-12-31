extends Node3D
## An animal in need, on the line, or safe at the shelter. Its middle is this node; the drawing is 100 units across
## and U * size metres to a unit.

const Actor := preload("res://scripts/actor.gd")
const Animals := preload("res://scripts/animal_facts.gd")
const Pose := preload("res://scripts/pose.gd")
const S := 1.3 * 0.02

var id := ""
var who: Dictionary
var a: Actor
var size := 1.0
var wave := true                        # waving hello
var wave_ms := 420.0
var hanging := 0.0                      # 0 standing, 1 holding on to the hook
var face := "worry"                     # worry, joy, whoa
var look := Vector2.ZERO                # which way its eyes go, -1..1
var clock := 0.0
var blink := 1.5
var stretch := 1.0                      # how long the arm on the hook is, on top of what it needs
var frames := []                        # what it's doing: [when, along, up, turn in degrees, wide, high], in units
var frames_t := 0.0
var frames_len := 1.0
var frames_foot := 46.0                 # what the squash and the turn are about: its feet, or the hook
var frames_n := 1
var foot := Vector2(0, 46)
var whoa_until := 0.0
var fall := Vector3(-0.35, 0, -0.2)
var rig: Dictionary                      # how it moves, if it's one of the redrawn ones
var up := 0.0                            # how far its paw is up to wave, 0 to 1
var lift := 0.0                          # hanging, more slowly
var twitch := [1.0, 2.0]                 # when each ear flicks next
var reach := 0.0                         # both arms up for the hook as it comes, 0 to 1
var warp := 0.0                         # the face pops a little when it changes


func _init(id_ := "", size_ := 1.0):
	if id_.is_empty():
		return
	id = id_
	size = size_
	who = Animals.WHO[id]
	rig = Animals.REDRAWN.get(id, {})
	up = 1.0
	a = Actor.new(id, Actor.Store.maker("animals", "make", [id]), S)
	a.wide = 1.1 * size
	add_child(a)
	scale = Vector3.ONE * size
	clock = randf() * 3.0
	step(0.0)


## Play a list of poses, evenly eased out. frames: see above
func play(f: Array, ms: float, delay := 0.0, about := 46.0, times := 1):
	frames = f
	frames_len = ms / 1000.0
	frames_t = -delay / 1000.0
	frames_foot = about
	frames_n = times


func hop(h := 40.0, ms := 420.0):
	h /= 1.3
	play([[0, 0, 0, 0, 1, 1], [0.15, 0, 0, 0, 1.18, 0.8], [0.45, 0, h, 0, 0.88, 1.14], [0.82, 0, 0, 0, 1.15, 0.85], [1, 0, 0, 0, 1, 1]], ms)


func squash(delay := 0.0):
	play([[0, 0, 0, 0, 1, 1], [0.3, 0, 0, 0, 1.25, 0.75], [0.65, 0, 0, 0, 0.92, 1.08], [1, 0, 0, 0, 1, 1]], 380, delay)


func pop_in():
	play([[0, 0, -46, 0, 0.3, 0.3], [0.6, 0, 18, 0, 0.86, 1.18], [0.82, 0, 0, 0, 1.14, 0.86], [1, 0, 0, 0, 1, 1]], 600)


## Holding on tight while the helicopter spins, or as something brushes past
func whoa(big: bool):
	face = "whoa"
	warp = 1.0
	whoa_until = clock + (1.3 if big else 0.9)
	var k := 1.0 if big else 0.7
	play([[0, 0, 0, 0, 1, 1], [0.2, 0, 0, 20 * k, 0.9, 1.12], [0.45, 0, 0, -16 * k, 1, 1], [0.65, 0, 0, 10 * k, 1, 1], [0.85, 0, 0, -5 * k, 1, 1], [1, 0, 0, 0, 1, 1]], 1000 if big else 800, 0, who.hang[1])


func smile():
	face = "joy"
	warp = 1.0


## Where its hand holds the hook, from its middle, in metres
func grip() -> Vector3:
	return Vector3(who.hang[0], -who.hang[1], 0) * S * size


func step(dt: float):
	clock += dt
	if face == "whoa" and clock > whoa_until:
		smile()
	warp = maxf(0.0, warp - dt * 4.0)
	# the pose
	var p := [0.0, 0.0, 0.0, 1.0, 1.0]
	if frames:
		frames_t += dt
		var t := clampf(frames_t / frames_len, 0.0, float(frames_n))
		if t >= frames_n:
			frames = []
		else:
			p = Pose.at(frames, fmod(t, 1.0))
	if rig:
		_pose(p, dt)
		return
	var breath := 1.0 + 0.012 * sin(clock * 2.6)
	var bs := Basis(Vector3.BACK, deg_to_rad(-p[2])) * Basis.from_scale(Vector3(p[3], p[4] * breath, p[3]))
	var root := Actor.about(who.hang[0] if hanging > 0.5 else 0.0, frames_foot if frames else (who.hang[1] if hanging > 0.5 else 46.0), bs, Vector3(p[0], p[1], 0))
	# head and eyes
	var hx := look.x * (1.0 - hanging * 0.4)
	var head := root * Actor.about(who.neck[0], who.neck[1], Basis.from_euler(Vector3(-look.y * 0.10, hx * 0.16, 0.05 * sin(clock * 1.7) - hx * 0.05)))
	blink -= dt
	if blink < -0.13:
		blink = randf_range(1.6, 4.5)
	var shut := 0.12 if blink < 0.0 else 1.0
	var ey: float = who.eye[1]
	var joy := face == "joy"
	var big := (1.18 if face == "whoa" else 1.0) * (1.0 + 0.25 * sin(warp * PI))
	var eyes := head * Actor.about(0, ey, Basis.from_scale(Vector3(big, big * shut, 1)))
	a.bone(Animals.BODY, root)
	a.bone(Animals.HEAD, head)
	a.bone(Animals.EYES, Actor.NONE if joy else eyes)
	var pup := Vector3(look.x * who.eye[2] * 0.34, look.y * who.eye[3] * 0.24, 0)
	a.bone(Animals.PUPILS, Actor.NONE if joy else (eyes * Actor.about(0, ey, Basis.IDENTITY if face != "whoa" else Basis.from_scale(Vector3(0.96, 0.9, 1)), pup)))
	a.bone(Animals.WORRY, Actor.NONE if joy else head * Actor.about(0, who.my if face == "whoa" else ey, Basis.from_scale(Vector3.ONE * (1.45 if face == "whoa" else 1.0))))
	a.bone(Animals.JOY, head * Actor.about(0, who.my, Basis.from_scale(Vector3(1, 1, 1) * (1.0 + 0.2 * sin(warp * PI)))) if joy else Actor.NONE)
	# the paw: waving, at rest, or up on the hook
	var sh := Vector2(who.paw[0], who.paw[1])
	var tip := Vector2(who.paw[2], who.paw[3]) - sh
	var swing := deg_to_rad(-2.5 - 22.5 * cos(clock * PI / wave_ms * 1000.0)) if wave else 0.35 + 0.04 * sin(clock * 2.0)
	var paw := Basis(Vector3.BACK, -swing)
	if hanging > 0.0:
		var to := Vector2(who.hang[0], who.hang[1]) - sh
		var turn := tip.angle_to(to)
		var along := Vector3(tip.x, -tip.y, 0).normalized()
		var side := Vector3(-along.y, along.x, 0)
		var frame := Basis(along, side, Vector3.BACK)
		var k := to.length() / tip.length() * stretch
		var held := Basis(Vector3.BACK, -turn) * frame * Basis.from_scale(Vector3(k, lerpf(1.0, 0.82, clampf(k - 1.0, 0.0, 1.0)), 1)) * frame.transposed()
		paw = held if hanging >= 1.0 else Basis(paw.x.lerp(held.x, hanging), paw.y.lerp(held.y, hanging), paw.z)
	a.bone(Animals.PAW, root * Actor.about(sh.x, sh.y, paw))
	a.push()
	a.fall(fall)


## The redrawn animals: a neck that bends, ears, a tail, legs that dangle, and two arms, wings or front legs. Every part
## that moves is a bone, so all of this costs the TV no more than standing still.
func _pose(p: Array, dt: float):
	var joy := face == "joy"
	var scared := face == "whoa"
	up = move_toward(up, 1.0 if wave and hanging <= 0.0 else 0.0, dt * 5.0)
	lift = move_toward(lift, hanging, dt * (4.0 if hanging > 0.0 else 3.0))
	var ready := joy and not wave and look.y > 0.9        # the hook is just above its head
	reach = move_toward(reach, 1.0 if ready else 0.0, dt * (9.0 if ready else 2.0))
	var hold := maxf(hanging, reach)
	var h := smoothstep(0.0, 1.0, lift)
	var hook := Vector3(who.hang[0], -who.hang[1], 0)
	# the whole of it. On the line it moves across to hang right under the hook
	var breath := sin(clock * 2.6)
	var bs := Basis(Vector3.BACK, deg_to_rad(-p[2])) * Basis.from_scale(Vector3(p[3] * (1.0 - 0.006 * breath), p[4] * (1.0 + 0.014 * breath), p[3]))
	var root := Actor.about(who.hang[0] if hanging > 0.5 else 0.0, frames_foot if frames else (who.hang[1] if hanging > 0.5 else 46.0), bs, Vector3(p[0], p[1], 0))
	var body := root * Transform3D(Basis(), Vector3((who.hang[0] - rig.head[0]) * 0.85, 0, 0) * h)
	if rig.lean:
		body = body * Actor.about(rig.neck[0], rig.neck[1], Basis(Vector3.BACK, deg_to_rad(rig.lean) * h))
	a.bone(Animals.BODY, body)
	# the head looks where the eyes do. Half of the turn is in the neck.
	var nod: float = deg_to_rad(rig.turn[0]) - look.y * 0.20 + (0.05 * sin(clock * 5.0) if joy and hanging <= 0.0 else 0.0)
	var yaw: float = deg_to_rad(rig.turn[1]) + look.x * 0.32 * (1.0 - h)
	var tilt: float = deg_to_rad(rig.turn[2]) + 0.07 * sin(clock * 1.3) - look.x * 0.06 - deg_to_rad(rig.lean) * h * 0.95
	var half := Basis.from_euler(Vector3(nod, yaw, tilt) * 0.5)
	var neck := body * Actor.about(rig.neck[0], rig.neck[1], half)
	var head := neck * Actor.about(rig.head[0], rig.head[1], half)
	a.bone(Animals.NECK, neck)
	a.bone(Animals.HEAD, head)
	# ears: down and out while it's worried, up when it's glad, back when it's frightened, and a flick now and then
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		twitch[i] -= dt
		var flick := 0.0
		if twitch[i] < 0.0:
			flick = sin(clampf(-twitch[i] / 0.22, 0.0, 1.0) * TAU) * 0.22
			if twitch[i] < -0.22:
				twitch[i] = randf_range(1.8, 5.0)
		var down := (0.55 if scared else (0.0 if joy else 0.16)) + flick
		a.bone(Animals.EAR_L + i, head * Actor.about(rig.ears[i][0], rig.ears[i][1], Basis(Vector3.BACK, -side * down)))
	# the tail sweeps slowly, or wags
	var wag := sin(clock * (9.0 if joy else 2.1)) * (0.13 if joy else 0.07)
	a.bone(Animals.TAIL, body * Actor.about(rig.tail[0], rig.tail[1], Basis(Vector3.BACK, wag + 0.25 * h)))
	# legs hang down and pedal a little
	for i in 2:
		var b := Basis(Vector3.BACK, (0.13 * sin(clock * 3.6 + i * 2.4) - deg_to_rad(rig.lean) * 0.8) * h) * Basis.from_scale(Vector3(1, lerpf(1.0, rig.drop, h), 1))
		a.bone(Animals.LEG_L + i, body * Actor.about(rig.legs[i][0], rig.legs[i][1], b))
	# the face
	blink -= dt
	if blink < -0.13:
		blink = randf_range(1.6, 4.5)
	var ex: float = rig.get("mid", 0.0)
	var ey: float = rig.eye[0]
	var big := (1.14 if scared else 1.0) * (1.0 + 0.15 * sin(warp * PI))
	var eyes := head * Actor.about(ex, ey, Basis.from_scale(Vector3(big, big * (0.1 if blink < 0.0 else 1.0), 1)))
	a.bone(Animals.EYES, Actor.NONE if joy else eyes)
	a.bone(Animals.PUPILS, Actor.NONE if joy else eyes * Transform3D(Basis(), Vector3(look.x * rig.eye[1], look.y * rig.eye[1], 0)))
	a.bone(Animals.WORRY, Actor.NONE if joy else head * Actor.about(ex, ey, Basis.from_scale(Vector3.ONE * (1.1 if scared else 1.0))))
	a.bone(Animals.JOY, head * Actor.about(ex, rig.eye[2], Basis.from_scale(Vector3.ONE * (1.0 + 0.12 * sin(warp * PI)))) if joy else Actor.NONE)
	# the arms: down, waving, or both up on the hook, as long as that takes
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var s: Vector3 = rig.arms[i][0] * Vector3(1, -1, 1)
		var t: Vector3 = rig.arms[i][1] * Vector3(1, -1, 1)
		var move: Array = rig.wave if i == 0 else rig.still
		var beat := sin(clock * PI / wave_ms * 1000.0) if i == 0 else sin(clock * (9.0 if joy else 2.6))
		var arm := body * Actor.about(s.x, -s.y, Basis(Vector3.BACK, side * deg_to_rad(move[0] + move[1] * beat) * (up if i == 0 else 1.0)), Vector3(0, 0, 3.0 * up), s.z)
		var hand := arm
		if hold > 0.0:
			var from := body * s
			from.z = -3.0
			var to := root * (hook + Vector3(side * rig.across * 0.5 - hook.x * (1.0 - hanging), 0, 0))
			var was := (t - s).normalized()
			var now := (to - from).normalized()
			var turn := Basis(Quaternion(was, now)) if was.dot(now) > -0.999 else Basis(Vector3.BACK, PI)
			var x := was.cross(Vector3.BACK).normalized()
			var frame := Basis(x, was, x.cross(was))
			var k := from.distance_to(to) / s.distance_to(t)
			var b := turn * frame * Basis.from_scale(Vector3(1, k, 1)) * frame.transposed()
			arm = Pose.mix(arm, Transform3D(b, from - b * s), hold)
			hand = Pose.mix(hand, Transform3D(turn, to - turn * t), hold)
		a.bone(Animals.PAW if i == 0 else Animals.PAW_L, arm)
		a.bone(Animals.HAND if i == 0 else Animals.HAND_L, hand)
	a.push()
	a.fall(fall)
