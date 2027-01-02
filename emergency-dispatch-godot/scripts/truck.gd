extends Node2D
## A fire engine, an ambulance or a police car, facing right. Its place is the middle of the ground under it.

const Pictures := preload("res://scripts/pictures.gd")
## wide, high: the body. wheels: [x, y] from its top left, and how wide they are. lamps: the same, and their two colours.
## siren: a file in sirens/. spout: where the water comes from
const KINDS := {
	fire = {wide = 440.0, high = 230.0, wheels = [[95, 190], [345, 190]], wheel = 78.0, lamps = [[325, 30], [365, 30]],
		colours = [Color("ff5a4a"), Color("ffb52e")], siren = "wail", spout = Vector2(286, 22)},
	ambulance = {wide = 400.0, high = 230.0, wheels = [[88, 192], [318, 192]], wheel = 74.0, lamps = [[206, 23], [244, 23]],
		colours = [Color("58a6ff"), Color("58a6ff")], siren = "hilo", spout = Vector2.ZERO},
	police = {wide = 380.0, high = 190.0, wheels = [[80, 154], [304, 154]], wheel = 70.0, lamps = [[162, 20], [202, 20]],
		colours = [Color("ff5a4a"), Color("58a6ff")], siren = "yelp", spout = Vector2.ZERO}}
## Seconds for the left lamp to glow, then the right one, and back. That's two changes, and it must stay under 2 a second
const LIGHTS := 1.3

var kind := ""
var body := Node2D.new()                 # everything but the wheels: it bounces a little
var wheels := []
var lamps := []
var glows := []
var lit := false
var arcs: Sprite2D                       # shown while the siren sounds
var loud := false
var t := 0.0
var rolled := 0.0                        # how far it has gone, which turns the wheels
var bounce := 0.0


func _init(k: String):
	kind = k
	var d: Dictionary = KINDS[k]
	var corner := Vector2(-d.wide / 2, -d.high)
	add_child(body)
	for i in 2:
		var at := corner + Vector2(d.lamps[i][0], d.lamps[i][1])
		var g := Pictures.sprite("glow", 120)
		g.position = at
		body.add_child(g)
		glows.append(g)
		var l := Pictures.sprite("lamp", 36)
		l.position = at
		body.add_child(l)
		lamps.append(l)
	var b := Pictures.sprite(k, d.wide, true)
	body.add_child(b)
	for w in d.wheels:
		var s := Pictures.sprite("wheel", d.wheel)
		s.position = corner + Vector2(w[0], w[1])
		add_child(s)
		wheels.append(s)
	arcs = Pictures.sprite("arcs", 76)
	arcs.position = corner + Vector2(d.lamps[1][0] + 78, d.lamps[1][1] - 34)
	arcs.rotation = -0.5
	arcs.visible = false
	body.add_child(arcs)
	_shine()


func wide() -> float:
	return KINDS[kind].wide


func spout() -> Vector2:
	return Vector2(-KINDS[kind].wide / 2, -KINDS[kind].high) + KINDS[kind].spout


## How brightly each lamp glows, 0 to 1. They swell and fade in turn, and never blink
static func glow(time: float) -> Array:
	var u := 0.5 + 0.5 * sin(time / LIGHTS * TAU)
	u = smoothstep(0.15, 0.85, u)
	return [u, 1.0 - u]


func _shine():
	var g := glow(t) if lit else [0.0, 0.0]
	for i in 2:
		var c: Color = KINDS[kind].colours[i]
		lamps[i].modulate = c.darkened(0.45).lerp(c.lightened(0.15), g[i])
		glows[i].modulate = Color(c, g[i] * 0.9)
		glows[i].visible = lit


func _process(dt: float):
	t += dt
	_shine()
	arcs.visible = loud
	if loud:
		arcs.scale = Vector2.ONE * (0.9 + 0.12 * sin(t * 7.0)) * 76.0 / arcs.texture.get_width()
	body.position.y = -absf(sin(rolled / 46.0)) * bounce - (1.2 + 1.2 * sin(t * 14.0) if lit else 0.0)


func roll(by: float):
	rolled += by
	for w in wheels:
		w.rotation += by / (KINDS[kind].wheel / 2)
