extends CanvasLayer
## Everything flat: the title, its two buttons, the hearts, the words that pop up and the "Help!" bubbles. Always drawn at
## the screen's own size, so it stays sharp however small the 3D is. Laid out on 1920 x 1080, 1.2 times the stage the game is counted on.
## The title is kept in the middle of any other shape, and the counters go to the corner (screen.gd). A phone has bigger buttons:
## a finger needs 9 mm, which is 160 units there.

const Pictures := preload("res://scripts/pictures.gd")
const INK := Color("2b1d16")
const CREAM := Color("fbf0d6")
const MUST := Color("e8b33a")
const RED := Color("cf4a2f")
const ROUND := 5

var font: Font
var screen: Node
var small := false                       # a phone
var lower := 0.0                         # how far below the middle the stage is, on a squarer screen: game.gd's `up`
var root := Control.new()
var title := Control.new()
var play := Panel.new()
var music := Panel.new()
var strike := ColorRect.new()
var tip: Label
var bar := Control.new()
var back := Panel.new()
var pad_key: TextureRect
var pill := Panel.new()
var full := []
var bubbles := []
var caption := Label.new()
var fade := ColorRect.new()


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


func _init():
	font = Pictures.face("res://fonts/LilitaOne-Regular.woff2")


func _ready():
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	for i in 2:
		var b := Control.new()
		b.size = Vector2(125, 94)
		b.pivot_offset = Vector2(35, 88)
		root.add_child(b)
		image(b, Pictures.icon("bubble"), Rect2(-6, -5, 137, 104))
		text(b, "Help!", 36, Rect2(0, 5, 125, 56), RED)
		b.visible = false
		bubbles.append(b)
	# the title
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(title)
	var name_ := text(title, "Helicopter rescue", 150, Rect2(0, 34, 1920, 180), CREAM, 40)
	name_.pivot_offset = Vector2(960, 90)
	name_.rotation_degrees = -2.0
	title.add_child(play)
	title.add_child(music)
	_fill_title()
	# hearts, and a way back for a mouse or a finger
	root.add_child(bar)
	bar.add_child(back)
	var chev := Line2D.new()
	chev.name = "Chevron"
	chev.points = PackedVector2Array([Vector2(39, 20), Vector2(25, 33.5), Vector2(39, 47)])
	chev.width = 7.5
	chev.default_color = CREAM
	chev.joint_mode = Line2D.LINE_JOINT_ROUND
	chev.begin_cap_mode = Line2D.LINE_CAP_ROUND
	chev.end_cap_mode = Line2D.LINE_CAP_ROUND
	chev.antialiased = true
	back.add_child(chev)
	pad_key = image(back, Pictures.icon("pad_square"), Rect2(58, 9, 56, 56))
	pill.size = Vector2(346, 74)
	pill.add_theme_stylebox_override("panel", plate(Color(INK, 0.42), INK, 0, 37))
	bar.add_child(pill)
	for i in ROUND:
		var at := Rect2(17 + i * 62, 9, 62, 56)
		image(pill, Pictures.icon("heart_off"), at)
		full.append(image(pill, Pictures.icon("heart"), at))
	_dress(caption, 134, CREAM, 36)
	caption.modulate.a = 0.0
	root.add_child(caption)
	fade.color = INK
	fade.visible = false
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)
	arrange()
	using(false, screen.hand)
	hearts(0)


## The buttons and the words under them, which are bigger on a phone
func _fill_title():
	for b in [play, music]:
		for c in b.get_children():
			b.remove_child(c)
			if c != strike:
				c.queue_free()
	if small:
		_button(play, "Play", "play", Rect2(390, 752, 600, 200), 122, 102)
		_button(music, "Music", "music", Rect2(1080, 766, 450, 172), 78, 72)
		strike.position = Vector2(152, 86)
		strike.size = Vector2(246, 9)
	else:
		_button(play, "Play", "play", Rect2(478, 768, 564, 192), 115, 96)
		_button(music, "Music", "music", Rect2(1118, 817, 348, 132), 60, 55)
		strike.position = Vector2(118, 66)
		strike.size = Vector2(190, 7)
	music.add_child(strike)
	if tip:
		title.remove_child(tip)
		tip.queue_free()
	tip = text(title, "OK to play", 60, Rect2(0, 970, 1920, 76), CREAM, 16) if small else text(title, "OK to play", 38, Rect2(0, 1002, 1920, 50), CREAM, 11)


## Put everything where it belongs on this shape of screen
func arrange():
	root.size = screen.size
	if small != screen.small:
		small = screen.small
		_fill_title()
	screen.centre(title)
	lower = 216.0 * (screen.spread - 1.0)
	title.position.y += lower
	bar.position = Vector2(screen.edge(0, 19), screen.edge(1, 14))
	pill.scale = Vector2.ONE * (1.35 if small else 1.0)
	for b in bubbles:
		b.scale = Vector2.ONE * (1.6 if small else 1.0)
	caption.size = Vector2(screen.size.x, 160)
	caption.position.x = 0.0
	caption.pivot_offset = caption.size / 2
	fade.position = Vector2(-20, -20)
	fade.size = screen.size + Vector2(40, 40)


func _button(b: Panel, words: String, icon: String, at: Rect2, size: int, pic: float):
	b.position = at.position
	b.size = at.size
	b.pivot_offset = at.size / 2
	var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x := (at.size.x - w - pic - 16) / 2
	image(b, Pictures.icon(icon), Rect2(x, (at.size.y - pic) / 2, pic, pic))
	text(b, words, size, Rect2(x + pic + 16, -3, w + 8, at.size.y), INK).name = "Words"


# ---------------------------------------------------------------- the title

func choose(i: int):
	for b: Panel in [play, music]:
		var on: bool = b == [play, music][i]
		var r := int(b.size.y / 2)
		b.add_theme_stylebox_override("panel", plate(CREAM, INK, 11, r, Vector2(3, 5), 13, MUST) if on else plate(Color(INK, 0.36), INK, 0, r))
		b.get_node("Words").add_theme_color_override("font_color", INK if on else Color(CREAM, 0.9))
		if b.has_meta("tw"):
			b.get_meta("tw").kill()
		b.scale = Vector2.ONE
		if on:
			var tw := b.create_tween().set_loops()
			b.set_meta("tw", tw)
			tw.tween_property(b, "scale", Vector2.ONE * 1.04, 0.55).set_trans(Tween.TRANS_SINE)
			tw.tween_property(b, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_SINE)
	strike.color = Color(INK if i == 1 else CREAM, 0.85)


func show_title(on: bool):
	title.visible = on
	bar.visible = not on
	if on:
		unsay()


## The way back shows the controller's button when one is in use, and is bigger for fingers
func using(pad: bool, finger: bool):
	var k := (2.45 if small else 1.7) if finger else 1.0
	back.scale = Vector2.ONE * k
	back.size = Vector2(124 if pad else 67, 74 if pad else 67)
	back.position = Vector2(0, 0 if pad or finger else 3.5)
	back.add_theme_stylebox_override("panel", plate(Color(INK, 0.45), INK, 0, 37))
	back.get_node("Chevron").position = Vector2(0, 3.5 if pad else 0.0)
	pad_key.visible = pad
	pill.position = Vector2(back.size.x * k + 17, (back.size.y * k - 74 * pill.scale.y) / 2 if finger else 0.0)
	tip.text = "Tap to play" if finger else "OK to play"


## What's under a mouse or a finger
func hit(at: Vector2) -> String:
	for s in [["play", play], ["music", music], ["back", back]]:
		if s[1].is_visible_in_tree() and s[1].get_global_rect().grow(10).has_point(at):
			return s[0]
	return ""


# ---------------------------------------------------------------- playing

func hearts(n: int, pop := false):
	for i in ROUND:
		full[i].visible = i < n
		full[i].scale = Vector2.ONE
	if pop and n > 0:
		var h: TextureRect = full[n - 1]
		h.scale = Vector2.ONE * 0.2
		var tw := h.create_tween()
		tw.tween_property(h, "scale", Vector2.ONE * 1.6, 0.2)
		tw.tween_property(h, "scale", Vector2.ONE, 0.3)


## A heart flies up from the animal that's been saved to its place at the top
func send_heart(from: Vector2, n: int):
	hearts(n - 1)
	var h := image(root, Pictures.icon("heart"), Rect2(from - Vector2(46, 42), Vector2(92, 84)))
	h.add_to_group("flying")
	h.scale = Vector2.ONE * 0.2
	var to: Vector2 = bar.position + pill.position + (full[n - 1].position + full[n - 1].size / 2) * pill.scale - Vector2(46, 42)
	var tw := h.create_tween()
	tw.tween_property(h, "scale", Vector2.ONE * 1.25, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(h, "position", h.position + Vector2(-30, -110), 0.25).set_ease(Tween.EASE_OUT)
	tw.tween_property(h, "position", to, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(h, "scale", Vector2.ONE * 0.65 * pill.scale.x, 0.6)
	tw.tween_callback(func():
		h.queue_free()
		hearts(n, true))


## Take away anything still in the air, as when Back is pressed
func stop_flying():
	for c in root.get_children():
		if c.is_in_group("flying"):
			c.queue_free()


## `y` is its middle, on the 1600 by 900 stage
func say(words: String, y := 433.0):
	unsay()
	caption.position.y = (screen.size.y - 1080.0) / 2 + lower + y * 1.2 - 80
	caption.text = words
	caption.scale = Vector2(0.4, 1.5)
	caption.modulate.a = 1.0
	var tw := caption.create_tween()
	caption.set_meta("tw", tw)
	tw.tween_property(caption, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.7)
	tw.tween_property(caption, "modulate:a", 0.0, 0.4)


func unsay():
	if caption.has_meta("tw") and caption.get_meta("tw").is_valid():
		caption.get_meta("tw").kill()
	caption.modulate.a = 0.0


## Draw every letter and picture once, out of sight behind the intro
func warm(on: bool):
	if not on:
		for n in root.get_children():
			if n.has_meta("warm"):
				n.queue_free()
		return
	var i := 0
	for k in Pictures.ICONS:
		image(root, Pictures.icon(k), Rect2(i * 60, 0, 60, 60)).set_meta("warm", 1)
		i += 1
	for l in ["Fly! More animals! Press OK! Closer! Got it! Hooray! Tap the animal!", "Look out! Whoa! Whoops! Good dodging! to the shelter"]:
		text(root, l, 134, Rect2(0, 100, 1920, 200), CREAM, 36).set_meta("warm", 1)
