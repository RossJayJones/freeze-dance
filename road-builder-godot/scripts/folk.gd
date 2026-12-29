extends RefCounted
## Whoever and whatever moves about on the board, apart from the bulldozer: sheep, boulders, rabbits, gems and medals are only a few
## numbers each, drawn together by stage.gd. The two sleepers and the car have parts that move, so they're models of their own.

const Actor := preload("res://scripts/actor.gd")
const M := preload("res://scripts/models.gd")


class Thing:
	var kind := ""                       # which model
	var i := -1                          # its square
	var p := Vector3.ZERO
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var t := 9.0                         # since it set off, and how long it takes
	var dur := 0.3
	var high := 0.0
	var basis := Basis.IDENTITY
	var yaw := 0.0
	var phase := 0.0
	var colour := 0
	var born := 0.0
	var gone := false
	var nod := 9.0                       # since it was startled
	var up := -1.0                       # a rabbit: since it popped up, or less than 0
	var next := 0.0
	var fall := -1.0                     # a boulder: since it dropped in


	func go(where: Vector3, secs: float, high_ := 0.0):
		from = p
		to = where
		t = 0.0
		dur = secs
		high = high_


	func step(dt: float):
		t += dt
		if t < dur + dt:
			var k := clampf(t / dur, 0.0, 1.0)
			var e := k * k * (3.0 - 2.0 * k)
			p = from.lerp(to, e) + Vector3(0, sin(k * PI) * high, 0)


## A dragon or a lion, asleep
class Sleeper extends Actor:
	var t := randf() * 5.0
	var wake := 0.0
	var wake_to := 0.0
	var since := 9.0                     # since it woke
	var lion := false
	var z_at := randf() * 2.0
	var happy := false
	var fx: Node3D

	func _init(lion_: bool):
		lion = lion_
		super("lion" if lion else "dragon", false)
		_process(0.0)

	func rouse(glad := false):
		wake_to = 1.0
		since = 0.0
		happy = glad

	func doze():
		wake_to = 0.0

	func _process(dt: float):
		dt = minf(dt, 0.05)
		t += dt
		since += dt
		wake = lerpf(wake, wake_to, 1.0 - exp(-dt * 12.0))
		var br := sin(t * 2.2)
		var burst := 0.0                 # the sneeze, or the roar
		if wake_to > 0.0 and not happy:
			burst = smoothstep(0.0, 0.18, since) * (1.0 - smoothstep(0.75, 1.2, since))
		var hop := absf(sin(t * 6.5)) * 5.0 if happy else 0.0
		bone(M.S_BODY, about(Vector3(0, 2, -8), Basis.from_scale(Vector3(1.0 + 0.02 * br + burst * 0.10, 1.0 + 0.05 * br + burst * 0.14, 1.0)), Vector3(0, hop, 0)))
		var fore := Vector3(0, 5.0 * wake + hop + burst * 7.0, burst * 6.0 + 1.0 * br * (1.0 - wake))
		var tip := Basis(Vector3.RIGHT, 0.10 * (1.0 - wake) - 0.24 * burst + 0.03 * br) * Basis(Vector3.BACK, sin(t * 26.0) * 0.08 * burst + (sin(t * 6.5) * 0.10 if happy else 0.0))
		var h := about(M.HEAD_S, tip * Basis.from_scale(Vector3.ONE * (1.0 + 0.20 * burst)), fore)
		bone(M.S_HEAD, h)
		bone(M.S_JAW, h * about(M.HEAD_S + Vector3(0, -6, 4), Basis(Vector3.RIGHT, 0.10 * br * (1.0 - wake) + 0.75 * burst + (0.35 if happy else 0.0)), Vector3(0, -2.5 * burst, 0)))
		bone(M.S_SHUT, h if wake < 0.5 else NONE)
		bone(M.S_OPEN, h if wake >= 0.5 else NONE)
		bone(M.S_TAIL, about(Vector3(20, 8, -20), Basis(Vector3.UP, 0.05 * sin(t * 1.3) + wake * 0.25 * sin(t * 12.0))))
		send()
		z_at -= dt
		if z_at < 0.0 and wake_to == 0.0 and fx and is_visible_in_tree():
			z_at = 1.5
			fx.zed(global_position + Vector3(0.18, 0.55, -0.02))


## The family's car, at the end
class Car extends Actor:
	var t := 0.0
	var rolled := 0.0
	var last := Vector3.ZERO

	func _init():
		super("car")
		visible = false

	func _process(dt: float):
		if not visible:
			return
		t += minf(dt, 0.05)
		var d := (global_position - last).length()
		last = global_position
		if d < 0.6:
			rolled += d
		var a := -rolled * 100.0 / 11.0 / scale.x
		bone(M.C_BODY, Transform3D(Basis(Vector3.BACK, 0.02 * sin(t * 13.0)), Vector3(0, 0.9 * sin(t * 21.0), 0)))
		bone(M.C_WHEEL_F, about(Vector3(26, 11, 0), Basis(Vector3.BACK, a)))
		bone(M.C_WHEEL_B, about(Vector3(-25, 11, 0), Basis(Vector3.BACK, a)))
		bone(M.C_HAND, about(Vector3(4, 46, -13), Basis(Vector3.RIGHT, 0.35 * sin(t * 10.0))))
		send()
