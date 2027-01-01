extends CanvasLayer
## Everything flat: titles, name plates, the music tiles, the row of stars, the words and the counting. Always drawn at the
## screen's own size, so it stays sharp however small the 3D is. Laid out on 1920 x 1080, which stays in the middle of a
## screen of another shape, where the dancers are too (screen.gd). A phone has bigger words, and bigger buttons further apart: a
## finger needs 9 mm, which is 160 units there. Children dance a metre or two away from it.

const Pictures := preload("res://scripts/pictures.gd")
const Dancers := preload("res://scripts/who.gd")
const INK := Color("2b1d16")
const CREAM := Color("fbf0d6")
const GOLD := Color("eeb73c")
const RED := Color("cf4a2f")

var font: Font
var screen: Node
var small := false                       # a phone, or a little tablet
var say_size := 150
var root := Control.new()
var pick := Control.new()
var names := []
var tiles := []
var pick_tip: Label
var msg: Label
var mode := Control.new()
var plates := []
var mode_tip: Label
var play := Control.new()
var say_ := Label.new()
var say_at := Control.new()              # how big they are. Always written the same size and then scaled, as every new size of
                                         # letter has to be drawn afresh, which a slow TV can't do in the middle of a dance
var hint: Label
var count_ := Label.new()
var stars := []
var star_row := Control.new()
var back := Panel.new()
var pad_key: TextureRect
var zs := []
var clock := 0.0
var finger := false
var cold := false


static func plate(fill: Color, edge: Color, w: int, r: int, drop := Vector2.ZERO, halo := 0, halo_c := INK) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(w)
	s.set_corner_radius_all(r)
	s.corner_detail = 12
	if halo or drop != Vector2.ZERO:
		s.shadow_color = halo_c
		s.shadow_size = maxi(halo, 1)
		s.shadow_offset = drop
	return s


func text(into: Control, words: String, size: int, at: Rect2, colour := CREAM, line := 0) -> Label:
	var l := Label.new()
	_dress(l, size, colour, line)
	l.text = words
	l.position = at.position
	l.size = at.size
	l.pivot_offset = at.size / 2
	into.add_child(l)
	return l


func _dress(l: Label, size: int, colour: Color, line: int):
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if line:
		l.add_theme_color_override("font_outline_color", INK)
		l.add_theme_constant_override("outline_size", line)
		l.add_theme_color_override("font_shadow_color", INK)
		l.add_theme_constant_override("shadow_offset_x", line / 9)
		l.add_theme_constant_override("shadow_offset_y", line / 5)
		l.add_theme_constant_override("shadow_outline_size", line)


func image(into: Control, tex: Texture2D, at: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.position = at.position
	t.size = at.size
	t.pivot_offset = at.size / 2
	into.add_child(t)
	return t


func _panel(into: Control, at: Rect2) -> Panel:
	var p := Panel.new()
	p.position = at.position
	p.size = at.size
	p.pivot_offset = at.size / 2
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	into.add_child(p)
	return p


func _init():
	font = Pictures.face("res://fonts/LilitaOne-Regular.woff2")


func _ready():
	for c in [root, pick, mode, play]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	for c in [pick, mode, play]:
		root.add_child(c)
	# choosing a dancer, and the music
	var t := text(pick, "Freeze dance", 138, Rect2(0, 18, 1920, 170), CREAM, 38)
	t.rotation_degrees = -1.5
	for i in 4:
		var w: String = Dancers.WHO[Dancers.ORDER[i]].name
		var wide := font.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, 58).x + 76
		var p := _panel(pick, Rect2(0, 764, wide, 82))
		text(p, w, 58, Rect2(0, -2, wide, 82)).name = "Words"
		names.append(p)
	pick_tip = text(pick, "", 34, Rect2(0, 848, 1920, 44), CREAM, 11)
	for i in 2:
		var p := _panel(pick, Rect2(0, 898, 262, 172))
		image(p, Pictures.icon(["party", "ours"][i]), Rect2(10, 8, 242, 118))
		text(p, "", 32, Rect2(0, 124, 262, 42)).name = "Words"
		tiles.append(p)
	msg = text(pick, "", 34, Rect2(1130, 940, 760, 60), CREAM, 11)
	# choosing what to play
	t = text(mode, "What shall we play?", 116, Rect2(0, 18, 1920, 150), CREAM, 34)
	t.rotation_degrees = -1.0
	for i in 3:
		var w: String = ["Freeze dance", "I am the DJ", "Exercise"][i]
		var wide := font.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, 66).x + 84
		var p := _panel(mode, Rect2(0, 836, wide, 98))
		text(p, w, 66, Rect2(0, -2, wide, 98)).name = "Words"
		plates.append(p)
	mode_tip = text(mode, "", 40, Rect2(0, 980, 1920, 56), CREAM, 12)
	# playing
	star_row.position = Vector2(0, 22)
	play.add_child(star_row)
	_dress(say_, say_size, CREAM, 40)
	say_.position = Vector2(-1200, -100)
	say_.size = Vector2(2400, 200)
	say_.pivot_offset = Vector2(1200, 100)
	say_at.position = Vector2(960, 172)
	say_at.add_child(say_)
	play.add_child(say_at)
	_dress(count_, 330, GOLD, 60)
	count_.position = Vector2(1330, 380)
	count_.size = Vector2(500, 380)
	count_.pivot_offset = Vector2(250, 190)
	play.add_child(count_)
	hint = text(play, "", 44, Rect2(0, 994, 1920, 60), CREAM, 13)
	for i in 3:
		var z := text(play, "Z", 80 + i * 26, Rect2(0, 0, 120, 140), CREAM, 24)
		z.visible = false
		zs.append(z)
	# a way back for a mouse or a finger
	back.position = Vector2(26, 20)
	root.add_child(back)
	var chev := Line2D.new()
	chev.name = "Chevron"
	chev.points = PackedVector2Array([Vector2(44, 22), Vector2(28, 38), Vector2(44, 54)])
	chev.width = 8.5
	chev.default_color = CREAM
	chev.joint_mode = Line2D.LINE_JOINT_ROUND
	chev.begin_cap_mode = Line2D.LINE_CAP_ROUND
	chev.end_cap_mode = Line2D.LINE_CAP_ROUND
	chev.antialiased = true
	back.add_child(chev)
	pad_key = image(back, Pictures.icon("pad_square"), Rect2(66, 10, 56, 56))
	pad_key.visible = false
	arrange()
	show_only("")


func _font(l: Label, size: int, line: int, at: Rect2, wrap := false):
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_constant_override("outline_size", line)
	l.add_theme_constant_override("shadow_offset_x", line / 9)
	l.add_theme_constant_override("shadow_offset_y", line / 5)
	l.add_theme_constant_override("shadow_outline_size", line)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	l.position = at.position
	l.size = at.size


func _name_plate(p: Panel, size: int, high: float, more: float, y: float):
	var l: Label = p.get_node("Words")
	l.add_theme_font_size_override("font_size", size)
	p.size = Vector2(font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + more, high)
	p.position.y = y
	p.pivot_offset = p.size / 2
	l.size = p.size


## Put everything where it belongs on this shape and size of screen
func arrange():
	small = screen.small
	root.size = screen.size
	for c in [pick, mode, play]:
		screen.centre(c)
	for p in names:
		if small:
			_name_plate(p, 70, 98, 90, 750)
		else:
			_name_plate(p, 58, 82, 76, 764)
	var tile := Rect2(0, 874, 320, 172) if small else Rect2(0, 898, 262, 172)
	for p in tiles:
		p.position.y = tile.position.y
		p.size = tile.size
		p.pivot_offset = tile.size / 2
		p.get_child(0).position = Vector2(10, 8)
		p.get_child(0).size = tile.size - Vector2(20, 64 if small else 54)
		_font(p.get_node("Words"), 42 if small else 32, 0, Rect2(0, tile.size.y - 59 if small else 124.0, tile.size.x, 42))
	_font(pick_tip, 54 if small else 34, 16 if small else 11, Rect2(30, 872, 560, 176) if small else Rect2(0, 848, 1920, 44), small)
	_font(msg, 44 if small else 34, 13 if small else 11, Rect2(1322, 872, 560, 176) if small else Rect2(1130, 940, 760, 60), small)
	for p in plates:
		if small:
			_name_plate(p, 78, 120, 84, 820)
		else:
			_name_plate(p, 66, 98, 84, 836)
	_font(mode_tip, 56 if small else 40, 16 if small else 12, Rect2(0, 966, 1920, 72) if small else Rect2(0, 980, 1920, 56))
	star_row.scale = Vector2.ONE * (1.3 if small else 1.0)
	star_row.position = Vector2(960 - 960 * star_row.scale.x, 22)
	say_size = 200 if small else 150
	_font(say_, say_size, 52 if small else 40, Rect2(-1200, -130, 2400, 260) if small else Rect2(-1200, -100, 2400, 200))
	say_.pivot_offset = say_.size / 2
	say_at.position = Vector2(960, 212 if small else 172)
	_font(hint, 62 if small else 44, 18 if small else 13, Rect2(0, 964, 1920, 76) if small else Rect2(0, 994, 1920, 60))
	using(pad_key.visible, finger)
	_fit()


## What a chosen thing looks like, and one that isn't
func _light(p: Panel, on: bool, strong := true):
	var r := int(minf(p.size.y / 2, 46.0))
	if p in tiles:
		r = 24
	p.add_theme_stylebox_override("panel", plate(CREAM, INK, 9, r, Vector2(3, 5), 12 if strong else 2, GOLD if strong else INK) if on else plate(Color(INK, 0.50), INK, 0, r))
	p.get_node("Words").add_theme_color_override("font_color", INK if on else CREAM)
	if p.has_meta("tw"):
		p.get_meta("tw").kill()
	p.scale = Vector2.ONE
	if on and strong:
		var tw := p.create_tween().set_loops()
		p.set_meta("tw", tw)
		tw.tween_property(p, "scale", Vector2.ONE * 1.05, 0.55).set_trans(Tween.TRANS_SINE)
		tw.tween_property(p, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_SINE)


func show_only(s: String):
	pick.visible = s == "pick"
	mode.visible = s == "mode"
	play.visible = s == "play"
	back.visible = s in ["mode", "play"]


## Where a place on the screen is in one of the three parts
func _in(c: Control, at: Vector2) -> Vector2:
	return (at - c.position) / c.scale


## row: 0, the dancers have the arrows; 1, the music does
func choose(who: int, row: int, tune: int, songs: int, can_add: bool):
	for i in 4:
		_light(names[i], i == who, row == 0)
	var both := can_add or songs > 0
	tiles[1].visible = both
	var gap := 24.0 if small else 10.0   # half of it
	tiles[0].position.x = 960 - (gap + tiles[0].size.x if both else tiles[0].size.x / 2)
	tiles[1].position.x = 960 + gap
	tiles[0].get_node("Words").text = "Party tunes"
	tiles[1].get_node("Words").text = "Our music (%d)" % songs if songs else "Our music"
	for i in 2:
		_light(tiles[i], i == tune, row == 1)
	if finger:
		pick_tip.text = "Tap a dancer to play"
	elif both:
		pick_tip.text = "Arrows choose, OK to play. Press down to pick the music."
	else:
		pick_tip.text = "Arrows choose, OK to play"


func choose_mode(i: int, tip: String):
	for k in 3:
		_light(plates[k], k == i)
	mode_tip.text = tip


## Stand the plates under what they name. xs: where that is on the screen
func stand(ps: Array, xs: Array):
	for i in ps.size():
		ps[i].position.x = _in(ps[i].get_parent(), Vector2(xs[i], 0)).x - ps[i].size.x / 2


## The way back shows the controller's button when one is in use, and is bigger for fingers
func using(pad: bool, touch: bool):
	finger = touch
	back.scale = Vector2.ONE * ((2.2 if small else 1.5) if touch else 1.0)
	back.position = Vector2(screen.edge(0, 26), screen.edge(1, 20))
	back.size = Vector2(134 if pad else 76, 76)
	back.add_theme_stylebox_override("panel", plate(Color(INK, 0.5), INK, 0, 38))
	pad_key.visible = pad


## What's under a mouse or a finger
func hit(at: Vector2) -> String:
	if back.visible and back.get_global_rect().grow(12).has_point(at):
		return "back"
	if pick.visible:
		for i in 2:
			if tiles[i].visible and tiles[i].get_global_rect().grow(8).has_point(at):
				return "tune%d" % i
		at = _in(pick, at)
		if at.y > 180 and at.y < (856 if small else 850):
			for i in 4:
				if absf(at.x - names[i].position.x - names[i].size.x / 2) < 220:
					return "who%d" % i
	if mode.visible:
		at = _in(mode, at)
		for i in (3 if at.y > 180 and at.y < 970 else 0):
			if absf(at.x - plates[i].position.x - plates[i].size.x / 2) < 300:
				return "mode%d" % i
	return ""


# ---------------------------------------------------------------- playing

func row_of_stars(n: int):
	for c in star_row.get_children():
		c.queue_free()
	stars.clear()
	var step := 66
	for i in n:
		var at := Rect2(960 - n * step / 2.0 + i * step, 0, step, 62)
		image(star_row, Pictures.icon("star_off"), at)
		stars.append(image(star_row, Pictures.icon("star"), at))
		stars[-1].visible = false


func light_stars(n: int):
	for i in stars.size():
		var fresh: bool = i < n and not stars[i].visible
		stars[i].visible = i < n
		if fresh and i == n - 1:
			stars[i].scale = Vector2.ONE * 0.2
			var tw: Tween = stars[i].create_tween()
			tw.tween_property(stars[i], "scale", Vector2.ONE * 1.7, 0.2)
			tw.tween_property(stars[i], "scale", Vector2.ONE, 0.3)


## Big words, on one line: the longest are made a little smaller
func say(words: String, ice := false):
	cold = ice
	say_.text = words
	_fit()
	say_.add_theme_color_override("font_color", Color("effaff") if ice else CREAM)
	if say_.has_meta("tw"):
		say_.get_meta("tw").kill()
	var tw := say_.create_tween()
	say_.set_meta("tw", tw)
	if ice:                              # it lands hard
		say_.scale = Vector2.ONE * 1.25
		tw.tween_property(say_, "scale", Vector2.ONE, 0.10).set_ease(Tween.EASE_IN)
	else:
		say_.scale = Vector2(0.6, 1.3)
		tw.tween_property(say_, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _fit():
	var room := 1720.0
	if screen.hand:                      # clear of the way back
		room = minf(screen.safe.size.x - 60.0, 2.0 * (screen.size.x / 2 - back.position.x - 76 * (2.2 if small else 1.5) - 30.0)) / play.scale.x
	var wide := maxf(1.0, font.get_string_size(say_.text, HORIZONTAL_ALIGNMENT_LEFT, -1, say_size).x)
	say_at.scale = Vector2.ONE * minf(1.0 if cold else 128.0 / 150.0, room / wide)


func count(words: String):
	count_.text = words
	if count_.has_meta("tw"):
		count_.get_meta("tw").kill()
	count_.scale = Vector2.ONE
	if words:
		count_.scale = Vector2.ONE * 1.4
		var tw := count_.create_tween()
		count_.set_meta("tw", tw)
		tw.tween_property(count_, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Zs rise from a sleeper's head
func snore(at: Vector2, on: bool):
	at = _in(play, at)
	for i in zs.size():
		var z: Label = zs[i]
		z.visible = on
		if on:
			var u := fposmod(clock * 0.32 + i / 3.0, 1.0)
			z.position = at + Vector2(40 + u * 130 + 18 * sin(u * 7.0), -120 - u * 250) - z.size / 2
			z.modulate.a = smoothstep(0.0, 0.2, u) * smoothstep(1.0, 0.7, u)
			z.scale = Vector2.ONE * lerpf(0.5, 1.0, u)
			z.rotation = 0.2 * sin(u * 6.0 + i)


func _process(dt):
	clock += dt


## Draw every picture, and every letter that will be wanted at its size, once, out of sight behind the intro. big: all that
## goes in the big words; hints: in the hints
func warm(on: bool, big := "", hints := ""):
	if not on:
		for n in root.get_children():
			if n.has_meta("warm"):
				n.queue_free()
		return
	var i := 0
	for k in Pictures.ICONS:
		image(root, Pictures.icon(k), Rect2(i * 60, 0, 60, 60)).set_meta("warm", 1)
		i += 1
	for s in [[big, say_size, 52 if small else 40], ["0123456789", 330, 60], [hints, 62 if small else 44, 18 if small else 13]]:
		var once := ""
		for c in s[0]:
			if not c in once:
				once += c
		text(root, once, s[1], Rect2(0, 100 + s[1], 1920, 200), CREAM, s[2]).set_meta("warm", 1)
	for z in zs:
		text(root, "Z", z.get_theme_font_size("font_size"), Rect2(0, 700, 200, 200), CREAM, 24).set_meta("warm", 1)
