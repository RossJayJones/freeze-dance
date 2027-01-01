extends Node3D
## The crane truck that pulls the truck out of the quicksand, and the gate it lives behind. sand.gd says when; this knows its
## shapes, and how to set its boom so that the hook hangs over a given point. x is forward, and it turns about its own middle.

const Kit := preload("res://scripts/kit.gd")
const Store := preload("res://scripts/store.gd")
const PARTS := ["base", "boom", "inner", "hook", "cable", "gate"]
const BODY := "1fb8c4"                  # none of the player's paints
const YELLOW := "ffc629"
const INK := "2b1d16"
const PIVOT := 2.72                     # how high the boom is hinged
const INNER := 7.0                      # the inner boom's length, and how far out it is when it's put away
const SHORT := 7.1
const HIGH := 8.6                       # how high the boom's tip is at work
const SLING := 1.7                      # from the truck's roll bar up to the hook
const FRONT := 3.5                      # from its middle to its two ends, and half its width
const REAR := 3.15
const HALF := 1.5
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK

var base: MeshInstance3D
var boom: MeshInstance3D
var inner: MeshInstance3D
var hook: MeshInstance3D
var cable: MeshInstance3D
var gate: MeshInstance3D                # stands still: it's added beside the crane, not to it


static func make(id: String) -> Kit:
	var k := Kit.new()
	match id:
		"base": _base(k)
		"boom":
			k.paint(YELLOW, 0.6)
			k.box(Vector3(-0.95, -0.36, -0.36), Vector3(6.4, 0.36, 0.36), 0.06)
			k.paint("3a3034", 0.3)
			for i in 7:
				var x := 0.1 + i * 0.9
				for s in [-1.0, 1.0]:
					k.decal([Vector2(x, -0.28), Vector2(x + 0.3, -0.28), Vector2(x + 0.66, 0.28), Vector2(x + 0.36, 0.28)], Vector3(0, 0, s * 0.365), X, Y, Vector3(0, 0, s))
				k.decal([Vector2(x, -0.28), Vector2(x + 0.3, -0.28), Vector2(x + 0.66, 0.28), Vector2(x + 0.36, 0.28)], Vector3(0, 0.365, 0), X, Z, Y)
			k.box(Vector3(-1.25, -0.5, -0.52), Vector3(-0.55, 0.5, 0.52), 0.08)
		"inner":
			k.paint("fff3d2", 0.5)
			k.box(Vector3(0, -0.24, -0.24), Vector3(INNER - 0.1, 0.24, 0.24), 0.04)
			k.paint("e2402e", 0.6)
			k.box(Vector3(INNER - 0.55, -0.34, -0.34), Vector3(INNER + 0.1, 0.30, 0.34), 0.07)
			k.paint("3a3034", 0.3)
			k.lathe([Vector2(0, -0.42), Vector2(0.34, -0.42), Vector2(0.34, 0.42), Vector2(0, 0.42)], 14, Transform3D(Basis(X, PI / 2), Vector3(INNER, -0.1, 0)))
		"hook":
			k.paint("e2402e", 0.7)
			k.ball(Vector3(0, 0.28, 0), Vector3(0.36, 0.34, 0.30), 12, 7)
			k.paint("dfe3e6", 1.0, 0.6)
			var c := []
			for i in 9:
				var a := deg_to_rad(95.0 - i * 34.0)
				c.append(Vector3(cos(a) * 0.24, -0.25 + sin(a) * 0.26, 0))
			k.pipe(c, 0.085, 7)
			k.paint("54464a", 0.3)
			for s in [-1.0, 1.0]:
				k.tube(Vector3(0, -0.42, 0), Vector3(0, -SLING, s * 0.72), 0.06, 6)
				k.paint("ffc629", 0.5)
				k.ball(Vector3(0, -SLING + 0.02, s * 0.72), Vector3(0.17, 0.15, 0.17), 8, 5)
				k.paint("54464a", 0.3)
		"cable":
			k.outlined = false
			k.paint("3a3034", 0.3)
			k.tube(Vector3.ZERO, Vector3(0, 1, 0), 0.065, 6)
		"gate": _gate(k)
	return k


static func _base(k):
	k.paint("3a3034", 0.3)
	k.box(Vector3(-3.0, 0.62, -0.8), Vector3(3.1, 1.1, 0.8), 0.05)
	for x in [2.05, -0.75, -2.2]:
		for s in [-1.0, 1.0]:
			var f := Transform3D(Basis(X, s * PI / 2), Vector3(x, 0.70, s * 1.05))
			k.paint("332c2e", 0.12)
			k.lathe([Vector2(0, -0.25), Vector2(0.60, -0.25), Vector2(0.70, -0.14), Vector2(0.70, 0.26), Vector2(0.60, 0.36), Vector2(0.40, 0.36), Vector2(0.38, 0.28)], 18, f)
			# plain round hubs: nobody can see that they don't turn
			k.paint("fff3d2", 0.7)
			k.lathe([Vector2(0.38, 0.28), Vector2(0.30, 0.36), Vector2(0.14, 0.38), Vector2(0.12, 0.44), Vector2(0, 0.45)], 14, f)
	# the deck, with striped ends, and the drum the boom turns on
	k.paint(BODY, 0.75)
	k.box(Vector3(-3.05, 1.08, -1.36), Vector3(0.98, 1.72, 1.36), 0.10)
	k.paint("fff3d2", 0.5)
	for s in [-1.0, 1.0]:
		k.decal([Vector2(-2.95, 1.30), Vector2(0.92, 1.30), Vector2(0.92, 1.50), Vector2(-2.95, 1.50)], Vector3(0, 0, s * 1.366), X, Y, Vector3(0, 0, s))
	for i in 5:
		k.paint(YELLOW if i % 2 == 0 else "3a3034", 0.4)
		k.box(Vector3(-3.20, 0.86, -1.36 + i * 0.545), Vector3(-3.0, 1.22, -0.83 + i * 0.545), 0.03)
	k.paint("54464a", 0.4)
	k.lathe([Vector2(0, 1.70), Vector2(1.02, 1.70), Vector2(1.02, 1.95), Vector2(0.70, 2.05), Vector2(0, 2.05)], 20)
	k.paint(YELLOW, 0.6)
	for s in [-1.0, 1.0]:
		k.taper(Vector3(-0.55, 2.0, s * 0.55 - 0.1), Vector3(0.55, 2.0, s * 0.55 + 0.1), Vector3(-0.28, 2.0, s * 0.55 - 0.1), Vector3(0.28, 3.05, s * 0.55 + 0.1), 0.04)
	# the cab, with a big friendly face
	k.paint(BODY, 0.8)
	k.box(Vector3(1.08, 0.90, -1.40), Vector3(3.34, 1.78, 1.40), 0.14)
	k.paint("193239", 1.0)
	k.taper(Vector3(1.18, 1.72, -1.26), Vector3(3.22, 1.72, 1.26), Vector3(1.24, 1.72, -1.14), Vector3(2.62, 2.34, 1.14), 0.05)
	k.paint("fff3d2", 0.7)
	k.taper(Vector3(1.12, 2.30, -1.22), Vector3(2.78, 2.30, 1.22), Vector3(1.20, 2.30, -1.12), Vector3(2.64, 2.48, 1.12), 0.06)
	for s in [-1.0, 1.0]:
		k.paint("ffffff", 0.9, 0.0, 0.25)
		k.ball(Vector3(2.92, 2.10, s * 0.55), Vector3(0.38, 0.42, 0.40), 14, 8)
		k.paint("1a1414", 0.9)
		k.ball(Vector3(3.14, 2.22, s * 0.50), Vector3(0.19, 0.24, 0.20), 10, 6)
		k.paint("ffffff", 0.9, 0.0, 0.6)
		k.ball(Vector3(3.25, 2.38, s * 0.50 + 0.07), Vector3(0.06, 0.06, 0.06), 6, 4)
		k.paint("fff3c4", 0.9, 0.0, 0.8)
		k.lathe([Vector2(0.20, 0), Vector2(0.17, 0.08), Vector2(0, 0.10)], 12, Transform3D(Basis(Z, -PI / 2), Vector3(3.33, 1.42, s * 1.08)))
	k.paint("ff9d8a", 0.4)
	for s in [-1.0, 1.0]:
		k.decal(range(10).map(func(i): return Vector2(cos(TAU * i / 10) * 0.15, sin(TAU * i / 10) * 0.11)), Vector3(3.352, 1.62, s * 0.74), Z, Y, X)
	var smile := []
	for i in 9:
		var a := lerpf(-1.0, 1.0, i / 8.0)
		smile.append(Vector2(a * 0.62, 1.34 + 0.24 * a * a))
	for i in 9:
		var a := lerpf(1.0, -1.0, i / 8.0)
		smile.append(Vector2(a * 0.52, 1.50 + 0.10 * a * a))
	k.paint("fff3d2", 0.5)
	k.decal(smile, Vector3(3.356, 0, 0), Z, Y, X)
	k.paint(YELLOW, 0.6)
	k.box(Vector3(3.22, 0.68, -1.42), Vector3(3.56, 0.98, 1.42), 0.08)
	# a lamp on the roof. It glows, and never flashes.
	k.paint("ff9d1f", 0.9, 0.0, 0.7)
	k.lathe([Vector2(0.20, 2.46), Vector2(0.20, 2.58), Vector2(0.12, 2.68), Vector2(0, 2.70)], 10, Transform3D(Basis.IDENTITY, Vector3(1.55, 0, 0.84)))


## A garage in the foot of the stand, with its dark mouth at z = 0, facing +z. Nothing behind the mouth can be seen.
static func _gate(k):
	k.paint("54686c", 0.1)
	k.box(Vector3(-2.75, 0, -6.2), Vector3(2.75, 4.55, 0.0), 0.06)
	k.paint("15100f")
	k.decal([Vector2(-2.0, 0), Vector2(2.0, 0), Vector2(2.0, 3.55), Vector2(-2.0, 3.55)], Vector3(0, 0, 0.02), X, Y, Z)
	for s in [-1.0, 1.0]:
		for i in 4:
			k.paint(YELLOW if i % 2 else "3a3034", 0.4)
			k.box(Vector3(s * 2.36 - 0.36, i * 0.89, -0.1), Vector3(s * 2.36 + 0.36, (i + 1) * 0.89, 0.34), 0.05)
	k.paint("1f8f9a", 0.5)
	k.box(Vector3(-2.85, 3.56, -0.1), Vector3(2.85, 4.62, 0.42), 0.08)
	# a hook on the sign
	k.paint("fff3d2", 0.3, 0.0, 0.1)
	var c := []
	for i in 9:
		var a := deg_to_rad(95.0 - i * 34.0)
		c.append(Vector3(cos(a) * 0.24, 3.98 + sin(a) * 0.24, 0.47))
	k.pipe(c, 0.065, 6)
	k.ball(Vector3(0, 4.38, 0.46), Vector3(0.15, 0.13, 0.08), 8, 5)


func _ready():
	base = _part("base")
	boom = _part("boom")
	inner = _part("inner", boom)
	hook = _part("hook")
	cable = _part("cable")
	cable.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gate = Store.model("crane_gate", make.bind("gate"))
	get_parent().add_child.call_deferred(gate)
	stow()


func _part(id: String, into: Node3D = self) -> MeshInstance3D:
	var o := Store.model("crane_" + id, make.bind(id))
	into.add_child(o)
	return o


## Put the boom's tip at a place, in the crane's own terms: how far round (0 is straight ahead), how far out and how high
func reach(round_: float, out: float, high: float):
	var up := high - PIVOT
	boom.transform = Transform3D(Basis(Y, -round_) * Basis(Z, atan2(up, out)), Vector3(0, PIVOT, 0))
	inner.position.x = maxf(Vector2(out, up).length(), SHORT) - INNER


func tip() -> Vector3:
	return inner.global_transform * Vector3(INNER, -0.35, 0)


## Hang the hook at a place in the world, turned the way the truck is, with the cable up to the tip
func hang(at: Vector3, yaw: float, spread := 1.0):
	hook.global_transform = Transform3D(Basis(Y, -yaw) * Basis.from_scale(Vector3(1, 1, spread)), at)
	var from := at + Vector3(0, 0.55, 0)
	var to := tip()
	var t := Kit.along(from, to)
	t.basis.y *= maxf(0.05, from.distance_to(to))
	cable.global_transform = t


## Folded for the road, with the hook pulled up
func stow():
	reach(0.0, SHORT, PIVOT + 0.55)


func stowed_out() -> Vector2:
	return Vector2(SHORT, PIVOT + 0.55)
