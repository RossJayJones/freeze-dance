extends "res://scripts/actor.gd"
## The bulldozer and its driver. game.gd says where it is (`at`), which way it faces and what happens to it; everything that
## bounces, turns and blinks is done here. Its place is followed closely but softly, so that squares run together.

const M := preload("res://scripts/models.gd")
const Looks := preload("res://scripts/looks.gd")
const Me := preload("res://scripts/actor.gd")

var hats := []
var hat: Me
var hat_i := 0
var at := Vector3.ZERO                   # where it should be
var going := false                       # driving just now
var way := Vector2i(1, 0)                # which way it faces: east, south...
var look_at_us := 1.0                    # does the driver look at us when there's nothing to do? 0..1
var show_off = null                      # a yaw to stand at, for the title and the garage

var t := 0.0
var yaw := 0.0
var roll := 0.0                          # how far the tracks have run, in plates
var run := 0.0                           # 0 standing, 1 driving, softened
var push := 0.0                          # how much earth is in front of the blade
var head := 0.0
var blink := 2.0
var arms := 0.0                          # 1: both hands in the air
var arms_to := 0.0
var wave := 0.0                          # seconds left to wave one hand
var spring := Vector3.ZERO               # knocked away from its place
var spring_v := Vector3.ZERO
var squash := 0.0                        # honking, landing
var squash_v := 0.0
var size := 1.0
var act := ""                            # sink, hole, pop, blown, in, out
var act_t := 0.0
var hat_free = null                      # the hat's own place in the world while it's off his head
var hat_v := Vector3.ZERO
var hat_floor := 0.0
var puff_at := 0.0
var posing := false                      # for a close-up: no smoke in front of the driver's face
var fx: Node3D


func _init():
	super("dozer")
	for i in 5:
		var h := Me.new("hat:%d" % i)
		h.visible = i == 0
		h.top_level = true
		add_child(h)
		hats.append(h)
	hat = hats[0]


func dress(look: Dictionary):
	mat.set_shader_parameter("paint", Looks.paint(look.paint))
	mat.set_shader_parameter("rainbow", 1.0 if look.paint == Looks.RAINBOW else 0.0)
	hat_i = look.hat
	for i in 5:
		hats[i].visible = i == hat_i
	hat = hats[hat_i]


static func yaw_of(d: Vector2i) -> float:
	return atan2(-d.y, d.x)


## Put it somewhere at once
func place(p: Vector3, d := way):
	at = p
	position = p
	way = d
	yaw = yaw_of(d)
	act = ""
	size = 1.0
	spring = Vector3.ZERO
	spring_v = Vector3.ZERO
	hat_free = null


func knock(d: Vector2i, k := 1.0):
	spring_v += Vector3(d.x, 0, d.y) * 2.6 * k


func honk():
	squash_v += 7.0


func play(what: String):
	act = what
	act_t = 0.0


## The hat comes off: v is how it flies, down is where it comes to rest
func lose_hat(v: Vector3, down: float):
	hat_free = hat.global_transform
	hat_v = v
	hat_floor = down


func _process(dt: float):
	dt = minf(dt, 0.05)
	t += dt
	act_t += dt
	run = lerpf(run, 1.0 if going else 0.0, 1.0 - exp(-dt * 14.0))
	push = lerpf(push, 1.0 if going else 0.42, 1.0 - exp(-dt * (7.0 if going else 2.4)))
	# where it is
	var before := position
	position = position.lerp(at, 1.0 - exp(-dt * 26.0))
	spring_v += (-spring * 420.0 - spring_v * 19.0) * dt
	spring += spring_v * dt
	var moved := (position - before).length()
	var to: float = show_off if show_off != null else yaw_of(way)
	var turn := wrapf(to - yaw, -PI, PI)
	var was := yaw
	yaw += turn * (1.0 - exp(-dt * 17.0))
	roll = fposmod(roll + moved * 100.0 / M.PITCH + absf(yaw - was) * 1.1, 1000.0)
	# what's happening to it
	var spin := 0.0
	var lift := 0.0
	var flat := 1.0
	var tip := 0.0
	match act:
		"hole":                          # round and round and down
			var k := clampf(act_t / 0.85, 0.0, 1.0)
			spin = k * k * 6.0
			size = maxf(0.001, 1.0 - k * k)
			lift = -0.55 * k * k
			tip = -0.7 * sin(minf(k * 2.0, 1.0) * PI / 2)
		"sink":
			var k := clampf(act_t / 0.8, 0.0, 1.0)
			lift = -0.78 * k * k + 0.05 * sin(k * PI)
			tip = -0.30 * k
			size = 1.0 if k < 1.0 else 0.001
		"down":                          # into a rabbit hole
			var k := clampf(act_t / 0.33, 0.0, 1.0)
			size = maxf(0.001, 1.0 - k * k)
			lift = 0.22 * sin(k * PI) - 0.12 * k
		"up":
			var k := clampf(act_t / 0.42, 0.0, 1.0)
			size = maxf(0.001, _back(k))
			lift = 0.34 * sin(k * PI)
			if k >= 1.0:
				act = ""
		"pop":
			var k := clampf(act_t / 0.45, 0.0, 1.0)
			size = maxf(0.001, _back(k))
			if k >= 1.0:
				act = ""
		"blown":
			var k := clampf(act_t / 0.6, 0.0, 1.0)
			spin = -TAU * (1.0 - (1.0 - k) * (1.0 - k))
			lift = 0.30 * sin(k * PI)
			if k >= 1.0:
				act = ""
				squash_v -= 4.0
		"gift":
			var k := clampf(act_t / 0.7, 0.0, 1.0)
			size = 1.0 + 0.34 * sin(k * PI)
			spin = TAU * k * k * (3.0 - 2.0 * k)
			if k >= 1.0:
				act = ""
		"gone": size = 0.001
		"": size = 1.0
	squash_v += (-squash * 260.0 - squash_v * 14.0) * dt
	squash += squash_v * dt
	flat = 1.0 - clampf(squash, -0.2, 0.2)
	rotation = Vector3(0, yaw + spin, 0)
	var k3 := size
	transform.basis = Basis(Vector3.UP, yaw + spin) * Basis(Vector3.BACK, tip) * Basis.from_scale(Vector3(k3 * (2.0 - flat), k3 * flat, k3 * (2.0 - flat)))
	var shift := spring + Vector3(0, lift, 0)
	body.position = transform.basis.inverse() * shift if size > 0.01 else Vector3.ZERO
	if dark:
		dark.visible = shadows and lift > -0.05 and size > 0.05
		dark.position = body.position * Vector3(1, 0, 1)
	visible = size > 0.005
	_pose(dt)
	_smoke(dt)


static func _back(k: float) -> float:
	var q := k - 1.0
	return 1.0 + 2.7 * q * q * q + 1.7 * q * q


func _pose(dt: float):
	var shake := sin(t * 34.0) * (0.35 + run * 0.55)
	var sway := sin(t * 11.0) * run
	var hull := about(Vector3(0, 14, 0), Basis(Vector3.BACK, run * 0.022 + sway * 0.010 + squash * 0.2), Vector3(0, shake, 0))
	bone(M.BODY, hull)
	var p := fposmod(roll, 1.0)
	bone(M.TOP, hull * Transform3D(Basis.IDENTITY, Vector3(p * M.PITCH, 0, 0)))
	bone(M.BOTTOM, Transform3D(Basis.IDENTITY, Vector3(-p * M.PITCH, 0, 0)))
	bone(M.FRONT, about(Vector3(25.5, 14, 0), Basis(Vector3.BACK, -p * PI / 4)))
	bone(M.REAR, about(Vector3(-25.5, 14, 0), Basis(Vector3.BACK, -p * PI / 4)))
	var up := 0.085 * (1.0 - run) + 0.012 * sin(t * 23.0) * run
	bone(M.BLADE, hull * about(M.BLADE_AT, Basis(Vector3.BACK, up)))
	var h := maxf(0.02, push) * (1.0 + 0.05 * sin(t * 19.0) * run)
	bone(M.HEAP, about(M.HEAP_AT, Basis.from_scale(Vector3(0.65 + 0.35 * h, h, 0.55 + 0.45 * h)) * Basis(Vector3.RIGHT, sin(t * 9.0) * 0.05 * run)))
	bone(M.FLAP, hull * about(M.FLAP_AT, Basis(Vector3.BACK, 0.25 + absf(sin(t * (26.0 if going else 13.0))) * (0.6 if going else 0.35))))
	# the driver leans into it, and looks at us when there's nothing to do
	var bob := sin(t * 11.0 + 0.8) * run
	arms = lerpf(arms, arms_to, 1.0 - exp(-dt * 11.0))
	wave = maxf(0.0, wave - dt)
	var cheer := arms * absf(sin(t * 9.0))
	var body_ := hull * about(M.DRIVER_AT, Basis(Vector3.BACK, -0.06 * run + 0.03 * sin(t * 2.1)), Vector3(0, bob * 0.8 + cheer * 4.0, 0))
	bone(M.DRIVER, body_)
	var us := clampf(wrapf(-PI / 2 - yaw, -PI, PI), -1.9, 1.9)
	var want := us * (1.0 - run) * look_at_us if not going else 0.0
	head = lerpf(head, want, 1.0 - exp(-dt * (16.0 if going else 5.0)))
	var tilt := 0.16 * absf(head) * 0.5 + 0.05 * sin(t * 2.6)
	var neck := body_ * about(M.HEAD_AT, Basis(Vector3.UP, head) * Basis(Vector3.BACK, tilt + 0.14 * arms) * Basis(Vector3.RIGHT, 0.05 * sin(t * 1.7)))
	bone(M.HEAD, neck)
	blink -= dt
	if blink < -0.13:
		blink = randf_range(1.6, 4.5)
	var shut := 0.12 if blink < 0.0 or act == "blown" else 1.0
	bone(M.EYES, neck * about(M.EYES_AT, Basis.from_scale(Vector3(1, shut, 1))))
	var pull := sin(t * 11.0) * 0.12 * run
	var hail := (1.0 if wave > 0.0 else 0.0)
	bone(M.ARM_R, body_ * about(M.ARM_R_AT, Basis(Vector3.RIGHT, (-0.5 + 0.25 * sin(t * 16.0)) * maxf(arms, hail)) * Basis(Vector3.BACK, pull + 1.75 * maxf(arms, hail))))
	bone(M.ARM_L, body_ * about(M.ARM_L_AT, Basis(Vector3.RIGHT, (0.5 - 0.25 * sin(t * 16.0 + 0.6)) * arms) * Basis(Vector3.BACK, -pull + 1.75 * arms)))
	send()
	# his hat
	if hat_free != null:
		hat_v.y -= 6.0 * dt
		hat_free.origin += hat_v * dt
		if hat_free.origin.y < hat_floor:
			hat_free.origin.y = hat_floor + 0.02 * sin(t * 4.0)
			hat_v = Vector3.ZERO
		hat.global_transform = hat_free * Transform3D(Basis(Vector3.UP, t * 1.5), Vector3.ZERO)
		hat.visible = true
	else:
		var b := body.global_transform
		hat.global_transform = Transform3D(global_transform.basis, b.origin)
		hat.bone(0, neck)
		hat.send()
	if hat.dark:
		hat.dark.visible = shadows and dark.visible and hat_free == null


## Smoke from the chimney, earth from the blade and dust from the tracks
func _smoke(dt: float):
	if fx == null or posing or size < 0.5 or not is_visible_in_tree():
		return
	puff_at -= dt
	if puff_at > 0.0:
		return
	puff_at = 0.10 if going else 0.55
	var b := global_transform.basis.orthonormalized()
	fx.smoke(global_position + b * Vector3(0.20, 0.86, -0.09), 1.0 if going else 0.7)
	if going:
		fx.clods(global_position + b * Vector3(0.62, 0.10, randf_range(-0.35, 0.35)), b * Vector3(1, 0, 0), 1)
