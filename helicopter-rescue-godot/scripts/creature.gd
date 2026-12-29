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
var warp := 0.0                         # the face pops a little when it changes


func _init(id_ := "", size_ := 1.0):
	if id_.is_empty():
		return
	id = id_
	size = size_
	who = Animals.WHO[id]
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
