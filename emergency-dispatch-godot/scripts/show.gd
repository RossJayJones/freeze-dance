extends Node2D
## Everything in front of the street: the title, the phone, the big picture of a call, the three vehicles to pick from, and
## the buttons. Laid out for 1600 x 900, in the middle of a screen of any shape. Nothing that matters is within 80 units of a
## side or 45 of the top and bottom: that's a margin of 5%.

const Calls := preload("res://scripts/calls.gd")
const Pictures := preload("res://scripts/pictures.gd")
const Truck := preload("res://scripts/truck.gd")
const INK := Color("2b1d16")
const CREAM := Color("fff6e0")
const WALL := Color("5d86b8")
const DESK := Color("c98d5f")
const SUN := Color("ffd23f")
const CARD := Vector2(440, 356)
const CARD_Y := 640.0

var screens := {}                        # by the name of the scene
var title := Node2D.new()
var play: Sprite2D
var ring := Node2D.new()
var phone: Sprite2D
var handset: Sprite2D
var waves := []
var call_ := Node2D.new()
var big: Sprite2D
var choose := Node2D.new()
var small: Sprite2D
var cards := []                          # {box, truck, back, banana}
var arrows := []
var hint := Node2D.new()
var hint_ok: Sprite2D
var again := Node2D.new()
var again_star: Sprite2D
var again_pic: Sprite2D
var lag := Node2D.new()
var lag_dot := Node2D.new()
var lag_text := Label.new()
var clock := 0.0
var since := 0.0                         # when this screen came up
var sel := 1
var fool := -1                           # the card that's being funny, and since when
var fool_t := 0.0
var font := FontFile.new()


static func plate(fill: Color, edge: Color, w: int, r: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(w)
	s.set_corner_radius_all(r)
	s.corner_detail = 8
	return s


func write(into: Node, l: Label, words: String, letters: int, at: Rect2, line: int) -> Label:
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", letters)
	l.add_theme_color_override("font_color", CREAM)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", line)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.text = words
	l.position = at.position
	l.size = at.size
	into.add_child(l)
	return l


func put(into: Node, pic: String, wide: float, at: Vector2) -> Sprite2D:
	var s := Pictures.sprite(pic, wide)
	s.position = at
	into.add_child(s)
	return s


## A plain wall and a desk. The street behind is hidden while it shows, so that nothing is painted twice
func _room(into: Node2D, desk: float):
	var n := Node2D.new()
	n.draw.connect(func():
		n.draw_rect(Rect2(-1200, -600, 4000, 600 + desk), WALL)
		n.draw_rect(Rect2(-1200, desk, 4000, 10), INK)
		n.draw_rect(Rect2(-1200, desk + 10, 4000, 1200), DESK))
	into.add_child(n)


func _panel(into: Node, at: Rect2, style: StyleBox) -> Panel:
	var p := Panel.new()
	p.position = at.position
	p.size = at.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", style)
	into.add_child(p)
	return p


func _ready():
	font.data = FileAccess.get_file_as_bytes("res://fonts/LilitaOne-Regular.woff2")
	screens = {title = title, ring = ring, call = call_, choose = choose, end = again, lag = lag}
	write(title, Label.new(), "Emergency Dispatch", 156, Rect2(80, 46, 1440, 150), 34)
	play = put(title, "play", 260, Vector2(1130, 480))

	_room(ring, 640)
	phone = put(ring, "phone", 560, Vector2(800, 560))
	handset = put(ring, "handset", 590, Vector2(800, 400))
	for side in [-1, 1]:
		var w := put(ring, "arcs", 130, Vector2(800 + side * 440, 380))
		w.flip_h = side < 0
		waves.append(w)

	_room(call_, 1000)
	_panel(call_, Rect2(190, 84, 1220, 732), plate(CREAM, INK, 9, 40))
	big = put(call_, "call_house_fire", 1180, Vector2(800, 450))

	_room(choose, 560)
	_panel(choose, Rect2(491, 45, 618, 378), plate(CREAM, INK, 7, 26))
	small = put(choose, "call_house_fire", 594, Vector2(800, 234))
	for i in Calls.VEHICLES.size():
		var box := Node2D.new()
		box.position = Vector2(320 + i * 480, CARD_Y)
		choose.add_child(box)
		var back := _panel(box, Rect2(-CARD / 2, CARD), plate(Color("b9cfe0"), INK, 7, 34))
		var t := Truck.new(Calls.VEHICLES[i])
		t.scale = Vector2.ONE * 0.86
		t.position = Vector2(0, 118)
		box.add_child(t)
		var b := put(box, "banana", 84, Vector2(150, 112))
		b.visible = false
		cards.append({box = box, truck = t, back = back, banana = b, on = plate(CREAM, SUN, 20, 34), off = back.get_theme_stylebox("panel")})

	add_child(hint)
	put(hint, "remote", 250, Vector2.ZERO)
	hint_ok = put(hint, "ok", 78, Vector2(0, -27))
	hint.position = Vector2(500, 262)

	again_star = put(again, "star", 190, Vector2(1010, 712))
	again_pic = put(again, "again", 200, Vector2(1290, 712))

	_room(lag, 2000)
	lag_dot.draw.connect(func(): lag_dot.draw_circle(Vector2.ZERO, 70, CREAM))
	lag_dot.position = Vector2(800, 400)
	var ringed := Node2D.new()
	ringed.position = lag_dot.position
	ringed.draw.connect(func(): ringed.draw_circle(Vector2.ZERO, 82, INK))
	lag.add_child(ringed)
	lag.add_child(lag_dot)
	write(lag, lag_text, "", 44, Rect2(100, 560, 1400, 220), 12)

	for s in screens.values():
		if not s.get_parent():
			add_child(s)
	move_child(hint, -1)
	to("")


func fit(size: Vector2):
	position = (size - Vector2(1600, 900)) / 2


## Only this one is to be seen
func to(scene: String):
	for k in screens:
		screens[k].visible = k == scene
		screens[k].process_mode = Node.PROCESS_MODE_INHERIT if k == scene else Node.PROCESS_MODE_DISABLED
	hint.visible = false
	since = clock
	fool = -1


## Does it hide the street altogether?
static func covers(scene: String) -> bool:
	return scene in ["ring", "call", "choose", "lag"]


func picture(name_: String):
	for s in [[big, 1180.0], [small, 594.0]]:
		s[0].texture = Pictures.pic("call_" + name_)
		s[0].scale = Vector2.ONE * s[1] / s[0].texture.get_width()


func focus(i: int):
	sel = i
	for j in cards.size():
		var c: Dictionary = cards[j]
		c.back.add_theme_stylebox_override("panel", c.on if j == i else c.off)
		c.truck.lit = j == i
		c.truck.loud = false
		c.box.z_index = int(j == i)


## The wrong one drives onto a banana, spins round in the air and lands with a bump
func be_silly(i: int):
	fool = i
	fool_t = clock


static func pop(t: float) -> float:
	return 1.0 if t > 0.4 else 1.0 - pow(1.0 - t / 0.4, 2.0) * 0.35 + sin(t / 0.4 * PI) * 0.06


func _process(dt: float):
	clock += dt
	var t := clock - since
	if title.visible:
		_size(play, 260 * (1.0 + 0.06 * sin(clock * 3.6)))
	elif ring.visible:
		var shake := 1.0 if fmod(t, 1.9) < 1.0 else 0.0
		handset.rotation = sin(clock * 38.0) * 0.035 * shake
		handset.position.y = 400 - absf(sin(clock * 19.0)) * 16 * shake
		phone.rotation = sin(clock * 38.0) * 0.008 * shake
		for w in waves:
			w.visible = shake > 0.0
			_size(w, 130 * (1.0 + 0.1 * sin(clock * 9.0)))
	elif call_.visible:
		call_.scale = Vector2.ONE * pop(t)
		call_.position = Vector2(800, 450) * (1.0 - pop(t))
	elif choose.visible:
		_cards(dt)
	elif again.visible:
		_size(again_star, 190 * pop(t) * (1.0 + 0.03 * sin(clock * 2.6)))
		again_star.rotation = sin(clock * 2.0) * 0.12
		_size(again_pic, 200 * (1.0 + 0.06 * sin(clock * 3.6)))
	if hint.visible:
		var beat := absf(sin(clock * 2.8))
		hint.scale = Vector2.ONE * (0.96 + 0.07 * beat)
		_size(hint_ok, 78 * (1.28 - 0.3 * beat))


func _size(s: Sprite2D, wide: float):
	s.scale = Vector2.ONE * wide / s.texture.get_width()


func _cards(dt: float):
	for i in cards.size():
		var c: Dictionary = cards[i]
		c.box.scale = Vector2.ONE * move_toward(c.box.scale.x, 1.06 if i == sel else 0.94, dt * 1.6)
		var tr: Node2D = c.truck
		tr.position = Vector2(0, 118)
		tr.rotation = 0.0
		tr.scale = Vector2.ONE * 0.86
		c.banana.visible = i == fool
		if i != fool:
			continue
		var t := clock - fool_t
		c.banana.position = Vector2(140, 108)
		c.banana.rotation = 0.0
		if t < 0.3:                      # off it goes,
			tr.position.x = 26 * smoothstep(0.0, 0.3, t)
			tr.roll(dt * 300)
		elif t < 1.05:                   # up and right round
			var u := (t - 0.3) / 0.75
			var mid := Vector2(26, 118 - 90 - sin(u * PI) * 105)
			tr.rotation = -TAU * smoothstep(0.0, 1.0, u)
			tr.position = mid + Vector2(0, 90).rotated(tr.rotation)
			tr.roll(dt * 900)
			c.banana.position += Vector2(60 * u, -150 * sin(u * PI))
			c.banana.rotation = u * 9.0
		else:                            # and down, flat and wobbling
			var u := t - 1.05
			var squash := 0.3 * exp(-u * 5.0) * cos(u * 22.0)
			tr.position.x = 26 * (1.0 - smoothstep(0.1, 0.6, u))
			tr.scale = Vector2(0.86 * (1.0 + squash * 0.5), 0.86 * (1.0 - squash))
			c.banana.visible = u < 0.5
