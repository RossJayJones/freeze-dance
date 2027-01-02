extends Node2D
## Little things that fly: water, steam and confetti. One node draws them all, a kind at a time, so it's a few draw calls.

const Pictures := preload("res://scripts/pictures.gd")
const MOST := 90
const PARTY := [Color("e8475a"), Color("f6c445"), Color("35a98c"), Color("fff6e0"), Color("4a86d6"), Color("b79ae0")]

var live := {drop = [], puff = [], bit = []}


func _add(kind: String, at: Vector2, vel: Vector2, life: float, size: float, fall := 0.0, colour := Color.WHITE):
	if live[kind].size() < MOST:
		live[kind].append({p = at, v = vel, life = life, t = 0.0, size = size, fall = fall, colour = colour, turn = randf() * TAU, spin = randf_range(-5, 5)})


## A drop that flies from one place to another in so many seconds
func drop(from: Vector2, to: Vector2, secs: float):
	var fall := 900.0
	_add("drop", from, Vector2((to.x - from.x) / secs, (to.y - from.y) / secs - fall * secs / 2), secs, randf_range(20, 34), fall)


func splash(at: Vector2):
	_add("drop", at, Vector2(randf_range(-130, 130), randf_range(-220, -60)), 0.35, 16, 900)


func puff(at: Vector2):
	for i in 4:
		_add("puff", at + Vector2(randf_range(-24, 24), randf_range(-16, 16)), Vector2(randf_range(-26, 26), randf_range(-95, -45)), 1.3, randf_range(80, 130))


func party(wide: float):
	for i in 60:
		_add("bit", Vector2(randf() * wide, randf_range(-300, -20)), Vector2(randf_range(-40, 40), randf_range(190, 320)), 4.5, randf_range(16, 26), 0.0, PARTY[i % PARTY.size()])


func clear():
	for k in live:
		live[k].clear()
	queue_redraw()


func _process(dt: float):
	var any := false
	for k in live:
		for b in live[k]:
			b.t += dt
			b.v.y += b.fall * dt
			b.p += b.v * dt
			b.turn += b.spin * dt
			any = true
		live[k] = live[k].filter(func(b): return b.t < b.life)
	if any:
		queue_redraw()


func _draw():
	for k in ["drop", "puff"]:
		var pic := Pictures.pic(k)
		for b in live[k]:
			var s: float = b.size * (1.0 if k == "drop" else 0.6 + 0.6 * b.t / b.life)
			draw_texture_rect(pic, Rect2(b.p - Vector2(s, s) / 2, Vector2(s, s)), false, Color(1, 1, 1, 1.0 if k == "drop" else 1.0 - b.t / b.life))
	for b in live.bit:
		draw_set_transform(b.p, b.turn, Vector2(1.0, 0.35 + 0.65 * absf(sin(b.turn))))
		draw_rect(Rect2(-b.size / 2, -b.size / 2, b.size, b.size * 0.7), b.colour)
