extends Node3D
## Something flying across. Nothing is lost when one bumps the helicopter. How each looks and moves is here; when they
## come, and what happens then, is in game.gd.

const Actor := preload("res://scripts/actor.gd")
const Machines := preload("res://scripts/machine_facts.gd")
const Pose := preload("res://scripts/pose.gd")
const U := 0.02

## size: across and down, in the stage's pixels.  box: the drawing's.  v: pixels a second.  hw, hh: half of what can
## be bumped, which is smaller than what you see, round (ox, oy).  wave: how far up and down, and how often on the way.
const ALL := {
	cloud = {name = "A thunder cloud", sn = "cloud", size = [290, 198], box = [220, 150], v = 190, hw = 80, hh = 40, ox = 0, oy = -12, wave = [7, 6], tilt = false},
	eagle = {name = "An eagle", sn = "eagle", size = [270, 172], box = [220, 140], v = 280, hw = 68, hh = 32, ox = 22, oy = -4, wave = [34, 3], tilt = true},
	geese = {name = "Some geese", sn = "geese", size = [340, 227], box = [240, 160], v = 230, hw = 90, hh = 44, ox = 37, oy = 0, wave = [9, 4], tilt = false},
	snowcloud = {name = "A snow cloud", sn = "snow cloud", size = [290, 198], box = [220, 150], v = 190, hw = 80, hh = 40, ox = 0, oy = -12, wave = [7, 6], tilt = false},
	flurry = {name = "A snowflake flurry", sn = "snowflakes", size = [200, 200], box = [160, 160], v = 220, hw = 62, hh = 50, ox = 0, oy = 0, wave = [18, 4], tilt = false},
	dustdevil = {name = "A dust devil", sn = "dust devil", size = [170, 191], box = [160, 180], v = 200, hw = 50, hh = 50, ox = 0, oy = -28, wave = [14, 5], tilt = false},
	buzzard = {name = "A buzzard", sn = "buzzard", size = [270, 172], box = [220, 140], v = 250, hw = 68, hh = 32, ox = 22, oy = -10, wave = [30, 3], tilt = true},
	tumbleweed = {name = "A tumbleweed", sn = "tumbleweed", size = [150, 150], box = [160, 160], v = 240, hw = 52, hh = 48, ox = 0, oy = 0, wave = [10, 4], tilt = false},
	balloons = {name = "Some runaway presents", sn = "presents", size = [200, 210], box = [200, 210], v = 170, hw = 58, hh = 58, ox = 0, oy = 0, wave = [16, 3], tilt = false},
	santa = {name = "Santa", sn = "Santa", size = [360, 180], box = [300, 150], v = 250, hw = 118, hh = 38, ox = -6, oy = 0, wave = [24, 2], tilt = true, rare = true}}
const MAKE := {dustdevil = "devil", tumbleweed = "weed"}

static var side := 0.0                   # how much further out a wide screen shows, on each side

var kind := ""
var h: Dictionary
var a: Actor
var dir := 1.0
var y := 0.0
var t := 0.0                             # seconds on its way, and how many it takes
var secs := 1.0
var clock := 0.0
var hit := false
var brushed := false
var passed := false
var sound_at := 0.0
var jolt := 9.0                          # seconds since it bumped into something
var going := -1.0                        # shrinking away, for the party


static func maker(k: String) -> Callable:
	return Actor.Store.maker("machines", "cloud", [k == "snowcloud"]) if k.ends_with("cloud") else Actor.Store.maker("machines", MAKE.get(k, k))


func _init(k := "", dir_ := 1.0, y_ := 0.0):
	if k.is_empty():
		return
	kind = k
	h = ALL[k]
	dir = dir_
	y = y_
	secs = (1600.0 + h.size[0]) / h.v    # across a 16:9 screen
	t = -side / h.v
	var unit: float = float(h.size[0]) / h.box[0] * U
	a = Actor.new(k, maker(k), unit)
	a.wide = h.size[0] * U * 0.55
	a.position = Vector3(-h.box[0] / 2.0, h.box[1] / 2.0, 0) * unit
	add_child(a)
	clock = randf() * 2.0
	step(0.0)


func gone() -> bool:
	return t >= secs + side / h.v


func wave(p: float) -> float:
	return h.wave[0] * sin(p * PI * h.wave[1])


## Where it is, in pixels
func here() -> Vector2:
	var p: float = minf(1.0 + side / (1600.0 + h.size[0]), t / secs)
	var x0: float = -h.size[0] / 2.0 if dir > 0 else 1600.0 + h.size[0] / 2.0
	return Vector2(lerpf(x0, 1600.0 - x0, p), y + wave(p))


func step(dt: float):
	clock += dt
	t += dt
	jolt += dt
	var at := here()
	position = Vector3((at.x - 800) * U, (830 - at.y) * U, 0)
	var turn := 0.0
	if h.tilt:
		var p := t / secs
		turn = -dir * atan2(wave(p + 0.002) - wave(p), (1600.0 + h.size[0]) * 0.002) * 0.8
	var sq := Vector3(1, 1, 1)
	if jolt < 0.42:
		var f := Pose.at([[0, 0, 0, 0, 1, 1], [0.4, 0, 22, -10, 1.1, 0.9], [1, 0, 0, 0, 1, 1]], jolt / 0.42)
		position.y += f[1] * U
		turn -= deg_to_rad(f[2]) * dir
		sq = Vector3(f[3], f[4], 1)
	if going >= 0.0:
		going += dt
		sq *= maxf(0.01, 1.0 - going / 0.35)
	basis = Basis(Vector3.BACK, turn) * Basis.from_scale(sq * Vector3(dir, 1, 1))
	call("_" + MAKE.get(kind, {eagle = "bird", buzzard = "bird"}.get(kind, kind)))
	a.push()
	a.fall(Vector3(0, 0, -0.1))


static func _size(x: float, y_: float) -> Basis:
	return Basis.from_scale(Vector3(x, y_, 1))


static func _turn(deg: float) -> Basis:
	return Basis(Vector3.BACK, deg_to_rad(-deg))


func _cloud():
	var s := Pose.swing(clock, 700)
	a.bone(0, Actor.about(110, 112, _size(1.005 - 0.045 * s, 0.995 + 0.045 * s)))
	var u := fmod(clock / 1.1, 1.0)
	var on := u < 0.29 or (u > 0.45 and u < 0.63) or u > 0.69
	a.bone(1, Transform3D(Basis.IDENTITY, Vector3(-3.0 if u > 0.4 and u < 0.65 else 0.0, 0, 0)) if on else Actor.NONE)


func _snowcloud():
	var s := Pose.swing(clock, 700)
	a.bone(0, Actor.about(110, 112, _size(1.005 - 0.045 * s, 0.995 + 0.045 * s)))
	for i in 2:
		var u := fmod(clock + i * 0.5, 1.0)
		a.bone(1 + i, Transform3D(Basis.IDENTITY, Vector3(0, 14 - 32 * u, 0)) if u > 0.12 and u < 0.9 else Actor.NONE)


## Wings beat about the shoulder, towards us and away, rather than in the flat
func _bird():
	var ms := 240.0 if kind == "eagle" else 300.0
	var lift := Vector3(0, 3.0 * Pose.swing(clock, ms), 0)
	a.bone(0, Transform3D(Basis.IDENTITY, lift))
	for i in 2:
		var f := 1.05 + 1.05 * Pose.swing(clock, ms, i * 60)
		a.bone(2 - i, Actor.about(90, 78, Basis(Vector3.RIGHT, f if i == 0 else -f), lift, 10 if i == 0 else -8))


func _geese():
	for i in 5:
		var o: Array = Machines.GEESE[i]
		var z: float = [0, -16, 14, -30, 26][i]
		var lift := Vector3(0, 3.0 * Pose.swing(clock, 600, i * 150), 0)
		a.bone(i, Transform3D(Basis.IDENTITY, lift))
		var f := 1.1 + 1.1 * Pose.swing(clock, 300, i * 90)
		a.bone(5 + i, Actor.about(o[0] + 32, o[1] + 30, Basis(Vector3.RIGHT, f), lift, z + 6))
		a.bone(10 + i, Actor.about(o[0] + 32, o[1] + 30, Basis(Vector3.RIGHT, -f), lift, z - 6))


func _flurry():
	var s := Pose.swing(clock, 420)
	a.bone(0, Actor.about(80, 80, _turn(6 * s) * _size(1.015 - 0.065 * s, 1.0 + 0.06 * s)))
	a.bone(1, Actor.about(80, 80, _turn(-360 * clock / 1.3)))
	a.bone(2, Actor.about(80, 80, _turn(360 * clock / 2.4)))


func _devil():
	var s := Pose.swing(clock, 520)
	var b := Actor.about(80, 171, _turn(7 * s))
	a.bone(0, b)
	a.bone(1, b * Actor.about(80, 90, Basis(Vector3.UP, clock * 11.0)))
	var d := Pose.swing(clock, 260)
	a.bone(2, Actor.about(80, 171, _size(1.025 + 0.125 * d, 1.05 + 0.05 * d)))


func _weed():
	var u := fmod(clock / 0.64, 1.0)
	var up := 1.0 - pow(2.0 * u - 1.0, 2)         # 0 at the bottom of the bounce, 1 at the top
	var b := Actor.about(80, 160, _size(lerpf(1.12, 0.95, up), lerpf(0.88, 1.05, up)), Vector3(0, -18 + 40 * up, 0))
	a.bone(0, b)
	a.bone(1, b * Actor.about(80, 80, _turn(360 * clock / 0.9)))


func _balloons():
	a.bone(0, Actor.about(100, 126, _turn(5 * Pose.swing(clock, 800))))
	for i in 3:
		var s := Pose.swing(clock, 700 + i * 130, i * 200)
		a.bone(1 + i, Actor.about(100, 128, _turn(3 * s), Vector3(0, -4 * s, 0)))


func _santa():
	var s := Pose.swing(clock, 600)
	a.bone(0, Transform3D(Basis.IDENTITY, Vector3(0, 3 * s, 0)))
	for i in 2:
		var d := Pose.swing(clock, 300, i * 150)
		a.bone(1 + i, Actor.about([256, 190][i], [50, 62][i], _turn(3 * d), Vector3(0, 5 * d, 0)))
	a.bone(3, Actor.about(101, 60, _turn(-4 + 18 * Pose.swing(clock, 320)), Vector3(0, 3 * s, 0)))
