extends Node2D
## What lies flat over the 3D: the name, the buttons, the picture of the call, and the one that says to hold OK. It's drawn as if
## the screen were 1080 high. A picture that doesn't change is drawn once and then only grows and shrinks, which costs the TV
## nothing. Nothing that matters is within 5% of an edge.

const Pictures := preload("res://scripts/pictures.gd")
const K := 900.0 / 1080.0
const DARK := Color("1f2429")
const EDGE := Color("f3e3bf")
const GOLD := Color("f2ab27")
const CREAM := Color("fbf0d6")
const INK := Color("2b1d16")
const RED := Color("c93a24")
const MARGIN := Vector2(98, 56)
const AGAIN := 3.0                       # seconds of celebration before the button to play again


## Something drawn by a function
class Piece extends Node2D:
	var how: Callable

	func _init(h: Callable):
		how = h

	func _draw():
		how.call(self)


var screens := {}                        # by the name of the scene
var title := Node2D.new()
var name_: Piece
var play: Piece
var call_: Piece
var choose: Piece
var again := Node2D.new()
var round_: Piece
var hint := Node2D.new()                 # hold OK for the siren
var hint_ok: Piece
var hint_ring: Piece
var waves: Piece                         # of sound, on both sides of whatever makes it
var source := Vector2.ZERO
var clear_of := 0.0                      # how wide the thing itself is, to each side
var lag := Node2D.new()
var lag_dot: Piece
var lag_text := Label.new()
var photo: Texture2D
var font := FontFile.new()
var wide := 1920.0
var high := 1080.0
var edge := Vector2.ZERO                 # how far to keep from the edges
var child: Piece                        # a small picture of whose turn it is
var child_photo: Texture2D
var clock := 0.0
var since := 0.0                         # when this screen came up


func _piece(into: Node, how: Callable) -> Piece:
	var p := Piece.new(how)
	into.add_child(p)
	return p


static func plate(on: Node2D, r: Rect2, fill: Color, edge_: Color, w: int, round_by: int):
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge_
	s.set_border_width_all(w)
	s.set_corner_radius_all(round_by)
	s.corner_detail = 12
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 14
	s.shadow_offset = Vector2(0, 6)
	on.draw_style_box(s, r)


func _ready():
	scale = Vector2.ONE * K
	font.data = FileAccess.get_file_as_bytes("res://fonts/LilitaOne-Regular.woff2")
	screens = {title = title, call = null, choose = null, party = again, lag = lag}
	name_ = _piece(title, _draw_name)
	play = _piece(title, _draw_play)
	call_ = _piece(self, _draw_frame)
	choose = _piece(self, _draw_photo)
	screens.call = call_
	screens.choose = choose
	round_ = _piece(again, _draw_again)
	child = _piece(self, _draw_child)
	waves = _piece(self, _draw_waves)
	_piece(hint, _draw_remote)
	hint_ring = _piece(hint, func(n): n.draw_arc(Vector2.ZERO, 54, 0, TAU, 48, GOLD, 7, true))
	hint_ok = _piece(hint, func(n):
		n.draw_circle(Vector2.ZERO, 50, GOLD, true, -1, true)
		n.draw_arc(Vector2.ZERO, 50, 0, TAU, 48, Color("ffe2a0"), 5, true))
	_piece(lag, func(n): n.draw_rect(Rect2(-2000, -2000, 8000, 8000), Color("33506a")))
	var ringed := _piece(lag, func(n): n.draw_circle(Vector2.ZERO, 98, INK))
	lag_dot = _piece(lag, func(n): n.draw_circle(Vector2.ZERO, 84, CREAM))
	ringed.position = Vector2(960, 480)
	lag_dot.position = ringed.position
	lag_text.add_theme_font_override("font", font)
	lag_text.add_theme_font_size_override("font_size", 52)
	lag_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lag_text.position = Vector2(120, 680)
	lag_text.size = Vector2(1680, 260)
	lag.add_child(lag_text)
	for s in [title, again, hint, lag]:
		add_child(s)
	to("")


## size and edges come in the units of screen.gd
func fit(screen: Node):
	wide = screen.size.x / K
	high = screen.size.y / K
	edge = Vector2(maxf(screen.edge(0, MARGIN.x * K), screen.edge(2, MARGIN.x * K)), maxf(screen.edge(1, MARGIN.y * K), screen.edge(3, MARGIN.y * K))) / K
	play.position = Vector2(wide * 0.5 - 530, high * 0.5 + 260)
	round_.position = Vector2(wide / 2, high - edge.y - 96)
	hint.position = Vector2(wide - edge.x - 130, high * 0.5 + 260)
	lag.position = Vector2((wide - 1920) / 2, (high - 1080) / 2)
	child.position = Vector2(edge.x + 88, edge.y + 88)
	for p in [name_, call_, choose]:
		p.queue_redraw()


## Only this one is to be seen
func to(scene: String):
	for k in screens:
		screens[k].visible = k == scene
	child.visible = scene in ["ring", "choose", "drive", "rescue"]
	hint.visible = false
	waves.visible = false
	since = clock


func picture(which: String):
	photo = Pictures.photo(which)
	choose.queue_redraw()


func whose(name__: String):
	child_photo = Pictures.photo(name__)
	child.queue_redraw()


## The sound of something, at a place on the screen in the units of screen.gd
func sounds(at: Vector2, out := 0.0):
	waves.visible = true
	source = at / K
	clear_of = out


static func pop(t: float) -> float:
	return 1.0 if t > 0.4 else 1.0 - pow(1.0 - t / 0.4, 2.0) * 0.35 + sin(t / 0.4 * PI) * 0.06


func _process(dt: float):
	clock += dt
	var t := clock - since
	var beat := 0.5 + 0.5 * sin(clock * 3.6)
	if title.visible:
		play.scale = Vector2.ONE * (1.0 + 0.06 * beat)
	if again.visible:
		round_.visible = t > AGAIN
		round_.scale = Vector2.ONE * pop(maxf(0.0, t - AGAIN)) * (1.0 + 0.06 * beat)
	if hint.visible:
		hint_ok.scale = Vector2.ONE * (1.0 - 0.1 * beat)
		hint_ring.scale = Vector2.ONE * (1.0 + 0.44 * beat)
		hint_ring.modulate.a = 0.75 * (1.0 - beat)
	if waves.visible:
		waves.queue_redraw()


# ---------------------------------------------------------------- the pictures

func _draw_name(n: Node2D):
	var at := Vector2(0, 236 + maxf(0.0, edge.y - 60))
	n.draw_string_outline(font, at + Vector2(0, 8), "Emergency Dispatch", HORIZONTAL_ALIGNMENT_CENTER, wide, 176, 44, INK)
	n.draw_string(font, at, "Emergency Dispatch", HORIZONTAL_ALIGNMENT_CENTER, wide, 176, CREAM)


func _draw_play(n: Node2D):
	plate(n, Rect2(-170, -84, 340, 168), CREAM, GOLD, 11, 84)
	n.draw_colored_polygon([Vector2(-34, -50), Vector2(58, 0), Vector2(-34, 50)], RED)


## An arrow that goes round
func _draw_again(n: Node2D):
	plate(n, Rect2(-170, -84, 340, 168), CREAM, GOLD, 11, 84)
	n.draw_arc(Vector2.ZERO, 40, -0.9, 4.1, 40, RED, 17, true)
	var tip := Vector2.from_angle(-0.9) * 40
	n.draw_colored_polygon([tip + Vector2(-34, -6), tip + Vector2(14, -30), tip + Vector2(12, 24)], RED)


## The call is seen through a frame, as on a screen in the station
func _draw_frame(n: Node2D):
	var hole := Rect2(edge.x - 22, edge.y - 8, wide - 2 * edge.x + 44, high - 2 * edge.y + 16)
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.border_color = DARK
	s.set_border_width_all(200)
	s.set_corner_radius_all(240)
	s.corner_detail = 16
	n.draw_style_box(s, hole.grow(190))
	# the corners beyond its own round ones
	for c in [Vector2.ZERO, Vector2(wide, 0), Vector2(0, high), Vector2(wide, high)]:
		n.draw_rect(Rect2(c - Vector2(30, 30), Vector2(60, 60)), DARK)
	s = s.duplicate()
	s.border_color = GOLD
	s.set_border_width_all(10)
	s.set_corner_radius_all(50)
	n.draw_style_box(s, hole)


func _draw_photo(n: Node2D):
	if photo:
		var r := Rect2(wide / 2 - 262, maxf(56.0, edge.y) + 17, 524, 300)
		plate(n, r.grow(9), DARK, GOLD, 7, 26)
		n.draw_texture_rect(photo, r, false)


func _draw_child(n: Node2D):
	n.draw_circle(Vector2(0, 5), 88, Color(0, 0, 0, 0.3), true, -1, true)
	n.draw_circle(Vector2.ZERO, 86, DARK, true, -1, true)
	if child_photo:
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		for i in 48:
			var d := Vector2.from_angle(TAU * i / 48)
			pts.append(d * 79)
			uvs.append(d * 0.5 + Vector2(0.5, 0.5))
		n.draw_polygon(pts, [Color.WHITE], uvs, child_photo)
	n.draw_arc(Vector2.ZERO, 81, 0, TAU, 64, GOLD, 8, true)


## Waves that go out and fade
func _draw_waves(n: Node2D):
	for i in 3:
		var u := fmod(clock * 0.9 + i / 3.0, 1.0)
		for s in [-0.15, PI + 0.15]:
			n.draw_arc(source + Vector2(clear_of * cos(s), 0), 74 + 90 * u, s - 0.50, s + 0.50, 18, Color(1.0, 0.88, 0.63, sin(u * PI) * 0.9), 10, true)


## The top of a remote, and a lamp over it that says what its OK does
func _draw_remote(n: Node2D):
	plate(n, Rect2(-122, -128, 244, 340), DARK, EDGE, 6, 84)
	n.draw_circle(Vector2.ZERO, 92, Color("3a4249"), true, -1, true)
	n.draw_arc(Vector2.ZERO, 92, 0, TAU, 64, Color("59636b"), 4, true)
	for i in 4:
		var d := Vector2.RIGHT.rotated(i * PI / 2)
		var o := d * 74
		n.draw_colored_polygon([o + d * 9, o - d * 4 + d.orthogonal() * 10, o - d * 4 - d.orthogonal() * 10], Color("8b959c"))
	for i in 2:
		n.draw_circle(Vector2(-42 + i * 84, 142), 15, Color("3a4249"), true, -1, true)
	var l := Vector2(0, -218)
	plate(n, Rect2(l.x - 118, l.y - 74, 236, 132), DARK, EDGE, 6, 50)
	n.draw_rect(Rect2(l.x - 40, l.y + 20, 80, 16), Color("aeb6bb"))
	var dome := PackedVector2Array([l + Vector2(-31, 20)])
	for i in 17:
		dome.append(l + Vector2(-cos(PI * i / 16) * 31, -18 - sin(PI * i / 16) * 29))
	dome.append(l + Vector2(31, 20))
	n.draw_colored_polygon(dome, Color("e23a26"))
	n.draw_arc(l + Vector2(0, -16), 19, PI * 1.05, PI * 1.45, 10, Color("ffb9a4"), 6, true)
	for s in [0.0, PI]:
		for i in 2:
			n.draw_arc(l + Vector2(0, -6), 54 + i * 21, s - 0.42, s + 0.42, 12, Color(GOLD, 0.9), 8, true)
