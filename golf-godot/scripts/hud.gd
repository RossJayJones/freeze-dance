extends CanvasLayer
## Everything flat: the score, the mole's speech bubble, the club cards, the menus and the score sheet.
## Laid out on a 1600 x 900 stage, and always drawn at the screen's own size, so words stay sharp. On any other shape the menus
## and the sheets stay in the middle, and the score and the buttons go to the corners (screen.gd).
##
## In the hand, everything to press during a hole is in a column down the right side, and the squares being counted are kept
## clear of it: see window(). A phone has bigger buttons too: a finger needs 9 mm, which is 140 units there.

const Pictures := preload("res://scripts/pictures.gd")
const Levels := preload("res://scripts/levels.gd")
const Animals := preload("res://scripts/animals.gd")
const INK := Color("2b1d16")
const CREAM := Color("fbf0d6")
const MUST := Color("e8b33a")
const RED := Color("cf4a2f")
const TEAL := Color("2f7470")

const GREEN := Color("4b8f3f")
const COLUMN := 176.0                   # how wide the column of buttons is

var screen: Node
var small := false                      # a phone
var tapping := false                    # playing with a finger
var loud: Font
var root := Control.new()
var play := Control.new()               # what shows during a hole
var back_btn := Panel.new()
var back_pad: Label
var pills := []                         # one for each player
var holes := Panel.new()
var bub := Panel.new()
var bub_icon: TextureRect
var bub_text: Label
var bub_tail: Polygon2D
var bub_until := 0.0
var bub_from := 0.0
var tab := false
var look := Panel.new()
var look_fill := ColorRect.new()
var look_eye: TextureRect
var look_ok: Label
var go: Panel                           # for a finger: on to the clubs, one more square, one less, and hit
var hit_it: Panel
var hit_pic: TextureRect
var plus: Panel
var minus: Panel
var tools_for := "-"
var tip: Label
var look_t := -1.0
var picker := Control.new()
var talk := Control.new()               # the bubble, in front of the club cards
var cards := []
var chev := []
var dots := []
var sheet := Control.new()
var title := Control.new()
var buttons := []
var frames := Control.new()             # the golfers' and the courses' frames
var frame := []
var heading: Control
var caption := Label.new()
var fade := ColorRect.new()
var spots := []                         # what can be tapped: [name, control]
var clock := 0.0
var sel := 0


static func plate(fill: Color, edge := INK, w := 7, r := 24, thick := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(w)
	s.border_width_bottom = w + thick          # a thicker lower edge, like the front of a block
	s.set_corner_radius_all(r)
	s.corner_detail = 8
	return s


func box(into: Control, at: Rect2, style: StyleBox) -> Panel:
	var p := Panel.new()
	p.position = at.position
	p.size = at.size
	p.pivot_offset = at.size / 2
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", style)
	into.add_child(p)
	return p


func text(into: Control, words: String, size: int, at: Rect2, colour := CREAM, line := 0) -> Label:
	var l := Label.new()
	dress(l, size, colour, line)
	l.text = words
	l.position = at.position
	l.size = at.size
	l.pivot_offset = at.size / 2
	into.add_child(l)
	return l


func dress(l: Label, size: int, colour: Color, line: int):
	l.add_theme_font_override("font", loud)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if line:
		l.add_theme_color_override("font_outline_color", INK)
		l.add_theme_constant_override("outline_size", line)
		l.add_theme_color_override("font_shadow_color", INK)
		l.add_theme_constant_override("shadow_offset_x", 3)
		l.add_theme_constant_override("shadow_offset_y", 8)
		l.add_theme_constant_override("shadow_outline_size", line)


func image(into: Control, pic: String, at: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Pictures.pic(pic) if pic else null
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.position = at.position
	t.size = at.size
	t.pivot_offset = at.size / 2
	into.add_child(t)
	return t


func _chevron(into: Control, mid: Vector2, r: float, way: int, colour: Color, w: float, ink := 0.0):
	for pass_ in [[ink, INK], [0.0, colour]]:
		if pass_[1] == INK and ink == 0.0:
			continue
		var l := Line2D.new()
		l.points = PackedVector2Array([mid + Vector2(-way * r * 0.5, -r), mid + Vector2(way * r * 0.5, 0), mid + Vector2(-way * r * 0.5, r)])
		l.width = w + pass_[0] * 2.0
		l.default_color = pass_[1]
		l.joint_mode = Line2D.LINE_JOINT_ROUND
		l.begin_cap_mode = Line2D.LINE_CAP_ROUND
		l.end_cap_mode = Line2D.LINE_CAP_ROUND
		into.add_child(l)


## Every size of writing, its outline, and the letters it's used for. The TV draws these behind the intro, because a new
## letter stops the picture for a moment. Each one costs start-up time, so only what's really shown is here: the
## tests complain if something is missing.
const LETTERS := [[168, 38, "Counting golf"], [124, 32, "Well played!"], [120, 30, "Splash! Sand! In the hole! Hole in one!"], [84, 24, "Pick a golfer course"],
	[62, 10, "Next Finish Done"], [32, 12, "OK to play"], [30, 0, "OK"], [52, 0, "Carry on 1 player 2 players"], [62, 0, "Putter Iron Driver Sand wedge"],
	[90, 0, "Hole 1 2 3"], [112, 0, "0123456789–"], [50, 0, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz!,'"],
	[60, 0, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz'0123456789"],
	[48, 0, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz'0123456789"], [38, 0, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz'0123456789"]]

const TAP_LETTERS := [[50, 13, "Tap to play"]]       # only got ready on a phone or a tablet


func _holder(into: Control) -> Control:
	var c := Control.new()
	c.size = Vector2(1600, 900)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	into.add_child(c)
	return c


func _init():
	var f := FontFile.new()
	f.data = FileAccess.get_file_as_bytes("res://fonts/LilitaOne-Regular.woff2")
	loud = f


func _ready():
	root.size = Vector2(1600, 900)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	for c in [play, picker, talk, sheet, title, frames]:
		c.size = root.size
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.pivot_offset = root.size / 2
		root.add_child(c)
	# the holes of the round, as flags
	holes.add_theme_stylebox_override("panel", plate(Color(INK, 0.55), Color(INK, 0.0), 0, 18, 0))
	play.add_child(holes)
	# the speech bubble
	bub.add_theme_stylebox_override("panel", plate(CREAM, INK, 6, 30, 7))
	talk.add_child(bub)
	bub_tail = Polygon2D.new()
	bub_tail.polygon = PackedVector2Array([Vector2(8, -20), Vector2(8, 18), Vector2(-26, 8)])
	bub_tail.color = CREAM
	var edge := Line2D.new()
	edge.points = PackedVector2Array([Vector2(4, -20), Vector2(-27, 8), Vector2(4, 18)])
	edge.width = 6
	edge.default_color = INK
	edge.joint_mode = Line2D.LINE_JOINT_ROUND
	bub_tail.add_child(edge)
	bub.add_child(bub_tail)
	bub_icon = image(bub, "pad", Rect2(16, 12, 78, 78))
	bub_text = text(bub, "", 50, Rect2(108, 0, 300, 100), INK)
	bub_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	bub.visible = false
	spots.append(["say", bub])
	# Look: hold OK while aiming, and this fills up
	look.size = Vector2(116, 116)
	look.add_theme_stylebox_override("panel", plate(Color(INK, 0.72), Color(INK, 0.0), 0, 26, 0))
	look.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	play.add_child(look)
	look_fill.color = Color(MUST, 0.75)
	look_fill.size = Vector2(0, 116)
	look.add_child(look_fill)
	look_eye = image(look, "eye", Rect2(20, 8, 76, 66))
	look_ok = text(look, "OK", 30, Rect2(0, 72, 116, 36))
	spots.append(["look", look])
	for p in 2:
		var pill := box(play, Rect2(88, 12 + p * 70, 200, 60), plate(CREAM, INK, 0, 18, 6))
		pills.append(pill)
	_make_tools()
	_make_picker()
	_make_title()
	sheet.visible = false
	picker.visible = false
	frames.visible = false
	# a way back for a mouse or a finger
	back_btn.size = Vector2(60, 60)
	back_btn.add_theme_stylebox_override("panel", plate(Color(INK, 0.62), Color(INK, 0), 0, 16, 0))
	root.add_child(back_btn)
	_chevron(back_btn, Vector2(29, 30), 12, -1, CREAM, 8)
	back_pad = text(back_btn, "", 26, Rect2(4, 44, 52, 40), CREAM, 10)
	var sq := box(back_pad, Rect2(15, 8, 24, 24), plate(Color(0, 0, 0, 0), CREAM, 5, 3, 0))      # the controller's square button
	sq.name = "Square"
	back_pad.visible = false
	spots.append(["back", back_btn])
	dress(caption, 120, CREAM, 30)
	caption.modulate.a = 0.0
	root.add_child(caption)
	fade.color = Color("1f4a50")
	fade.modulate.a = 0.0
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)
	arrange()
	using(false, screen.hand)


## Put everything where it belongs on this shape of screen
func arrange():
	small = screen.small
	root.size = screen.size
	play.size = root.size
	for c in [sheet, title, frames]:
		c.pivot_offset = Vector2.ZERO
		screen.centre(c)
	_dim()
	back_btn.scale = Vector2.ONE * (2.35 if small else (1.5 if screen.hand else 1.0))
	back_btn.position = Vector2(screen.edge(0, 16), screen.edge(1, 14))
	var k := _pill_scale()
	for p in 2:
		pills[p].pivot_offset = Vector2.ZERO
		pills[p].scale = Vector2.ONE * k
		pills[p].position = Vector2(back_btn.position.x + 60 * back_btn.scale.x + 12, screen.edge(1, 12) + p * 70 * k)
	holes.position = Vector2(root.size.x - screen.edge(2, 16) - holes.size.x, screen.edge(1, 12))
	# the bubble grows up and to the right from the mole's corner
	k = 1.2 if small else 1.0
	talk.scale = Vector2.ONE * k
	talk.size = Vector2.ZERO
	talk.pivot_offset = Vector2.ZERO
	talk.position = Vector2(screen.edge(0, 16) + 130 - 146 * k, root.size.y - screen.edge(3, 24) - 876 * k)
	if bub.visible:
		_seat_bub()
	caption.size = Vector2(root.size.x, 160)
	caption.position = Vector2(0, (root.size.y - 900) / 2 + 130)
	caption.pivot_offset = caption.size / 2
	fade.position = Vector2(-20, -20)
	fade.size = root.size + Vector2(40, 40)
	# the column on the right
	var x: float = root.size.x - screen.edge(2, 16)
	var low: float = root.size.y - screen.edge(3, 16)
	if screen.hand:
		look.size = Vector2(COLUMN, 146)
		look.position = Vector2(x - COLUMN, holes.position.y + 84)
	else:
		look.size = Vector2(116, 116)
		look.position = Vector2(x - 116, low - 116)
		low -= 132
	look.pivot_offset = look.size / 2
	look_fill.size.y = look.size.y
	go.position = Vector2(x - COLUMN, low - go.size.y)
	hit_it.position = Vector2(x - COLUMN, low - hit_it.size.y)
	plus.position = Vector2(x - COLUMN, holes.position.y + 84)
	minus.position = plus.position + Vector2(0, plus.size.y + screen.gap(16))
	# the clubs: one big card in the middle, or all three down the side
	for c in chev + dots + [shelf]:
		c.visible = not screen.hand
	picker.scale = Vector2.ONE
	picker.position = Vector2.ZERO if screen.hand else (root.size - Vector2(1600, 900)) / 2
	pick_club(club_sel, false)


func _pill_scale() -> float:
	return 1.3 if small else (1.15 if screen.hand else 1.0)


## Where the squares to count may be, clear of every button and counter: below the score, or to the right of it. Only in the hand.
## hit: the red button is there too, so keep further from it, either above it or to the left
func window(clubs := false, hit := false) -> Array:
	var left: float = back_btn.position.x + 60 * back_btn.scale.x + 12
	var top: float = screen.edge(1, 12)
	var right: float = root.size.x - screen.edge(2, 16) - (_card_size() * 460 if clubs else COLUMN) - 12
	var low: float = root.size.y - screen.edge(3, 16)
	var k := _pill_scale()
	var many := 0
	var wide := 0.0
	for p in pills:
		if p.visible:
			many += 1
			wide = maxf(wide, p.size.x)
	var under: float = top + (many * 70 - 10) * k + 10
	var past: float = left + wide * k + 12
	var all := [Rect2(left, under, right - left, low - under), Rect2(past, top, right - past, low - top)]
	if not hit:
		return all
	var off: float = screen.gap(0, 4.5)
	var out := []
	for w: Rect2 in all:
		out.append(Rect2(w.position, Vector2(w.size.x, hit_it.position.y - off - w.position.y)))
		out.append(Rect2(w.position, Vector2(hit_it.position.x - off - w.position.x, w.size.y)))
	return out


## Just beside the red button, or anywhere else in its column: a finger that misses a button there shouldn't change the count
func beside(at: Vector2) -> bool:
	return screen.hand and hit_it.visible and (at.x > hit_it.position.x - 12 or Rect2(hit_it.position, hit_it.size).grow(screen.gap(0, 4.5)).has_point(at))


## What a finger is in use for changes the way back, the eye, and the words under the title
func using(pad: bool, finger: bool):
	back_pad.visible = pad
	tapping = finger
	look_ok.visible = not finger
	var e := Rect2(20, 8, 76, 66) if not finger else Rect2(look.size.x / 2 - 56, look.size.y / 2 - 49, 112, 97)
	if not finger and screen.hand:
		e.position += (look.size - Vector2(116, 116)) / 2
	look_eye.position = e.position
	look_eye.size = e.size
	look_ok.position = Vector2(0, 72) + (look.size - Vector2(116, 116)) / 2
	tip.text = "Tap to play" if finger else "OK to play"
	dress(tip, 50 if finger else 32, CREAM, 13 if finger else 12)
	tip.position.y = 832 if finger else 840
	if screen.hand:
		pick_club(club_sel, false)


# ---------------------------------------------------------------- the buttons for a finger

func _make_tools():
	go = box(play, Rect2(0, 0, COLUMN, 200), plate(GREEN, INK, 8, 34, 12))
	_chevron(go, Vector2(88, 92), 42, 1, CREAM, 24)
	hit_it = box(play, Rect2(0, 0, COLUMN, 200), plate(RED, INK, 8, 34, 12))
	hit_pic = image(hit_it, "iron", Rect2(38, 14, 100, 104))
	text(hit_it, "Hit!", 50, Rect2(0, 116, COLUMN, 62), CREAM)
	plus = box(play, Rect2(0, 0, COLUMN, 140), plate(CREAM, INK, 7, 30, 9))
	minus = box(play, Rect2(0, 0, COLUMN, 140), plate(CREAM, INK, 7, 30, 9))
	for b in [plus, minus]:
		box(b, Rect2(56, 57, 64, 18), plate(INK, INK, 0, 6, 0))
	box(plus, Rect2(79, 34, 18, 64), plate(INK, INK, 0, 6, 0))
	for b in [["go", go], ["hit", hit_it], ["plus", plus], ["minus", minus]]:
		b[1].visible = false
		spots.append(b)


## Which of them belong to this step of a turn
func tools(step: String, club: String):
	var s := step if tapping else ""
	if s + club == tools_for:
		return
	tools_for = s + club
	go.visible = s == "aim"
	for b in [hit_it, plus, minus]:
		b.visible = s == "num"
	# the flags give up their corner to the cards
	holes.visible = not (screen.hand and step == "club")
	if s == "num" and club:
		hit_pic.texture = Pictures.pic(club)
	for b in [go, hit_it]:
		b.pivot_offset = b.size / 2
		if b.visible:
			pulse(b)


## How many squares away the count may still go, so that a button that does nothing looks it
func ends(least: bool, most: bool):
	minus.modulate.a = 0.45 if least else 1.0
	plus.modulate.a = 0.45 if most else 1.0


## A button goes dark under a finger
func down(what: String, on: bool):
	for s in spots:
		if s[0] == what and is_instance_valid(s[1]):
			s[1].self_modulate = Color(0.78, 0.74, 0.7) if on else Color.WHITE


# ---------------------------------------------------------------- which screen

func show_screen(s: String):
	title.visible = s == "title"
	frames.visible = s in ["golfers", "courses"]
	play.visible = s == "play"
	back_btn.visible = s != "title"
	if s != "play":
		picker.visible = false
		sheet.visible = false
		bub_hide()
	unsay()


## What's under a mouse or a finger: a name, or ""
func hit(at: Vector2) -> String:
	at = root.get_global_transform().affine_inverse() * at
	for i in range(spots.size() - 1, -1, -1):
		var c: Control = spots[i][1]
		if is_instance_valid(c) and c.is_visible_in_tree() and Rect2(Vector2.ZERO, c.size).has_point(c.get_global_transform().affine_inverse() * at):
			return spots[i][0]
	return ""


## Is a finger still on a button, or as good as?
func still_on(what: String, at: Vector2, slack: float) -> bool:
	for s in spots:
		if s[0] == what and is_instance_valid(s[1]) and s[1].is_visible_in_tree():
			var c: Control = s[1]
			var t := c.get_global_transform()
			if Rect2(Vector2.ZERO, c.size).grow(slack / t.get_scale().x).has_point(t.affine_inverse() * at):
				return true
	return false


func _forget(names: String):
	spots = spots.filter(func(s): return is_instance_valid(s[1]) and not s[0].begins_with(names))


func pulse(c: Control, from := 0.3, over := 1.08, secs := 0.32, wait := 0.0):
	if c.has_meta("tw") and c.get_meta("tw").is_valid():
		c.get_meta("tw").kill()
	c.scale = Vector2.ONE * from
	var tw := c.create_tween()
	c.set_meta("tw", tw)
	if wait > 0.0:
		c.visible = false
		tw.tween_interval(wait)
		tw.tween_callback(func(): c.visible = true)
	tw.tween_property(c, "scale", Vector2.ONE * over, secs * 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(c, "scale", Vector2.ONE, secs * 0.4)


# ---------------------------------------------------------------- the title

func _make_title():
	var name_ := text(title, "Counting golf", 168, Rect2(0, 24, 1600, 190), CREAM, 38)
	name_.rotation_degrees = -2.0
	tip = text(title, "OK to play", 32, Rect2(0, 840, 1600, 44), CREAM, 12)


func menu(items: Array):
	for b in buttons:
		b.queue_free()
	buttons.clear()
	_forget("menu")
	var wide := items.size() * 300 + (items.size() - 1) * 44
	for i in items.size():
		var b := box(title, Rect2((1600 - wide) / 2.0 + i * 344, 588, 300, 240), plate(CREAM))
		var pics: Array = {resume = ["play"], one = ["ball0"], two = ["ball0", "ball1"]}[items[i]]
		for j in pics.size():
			image(b, pics[j], Rect2(150 - pics.size() * 53 + j * 106, 34, 106, 106))
		text(b, {resume = "Carry on", one = "1 player", two = "2 players"}[items[i]], 52, Rect2(0, 142, 300, 64), INK)
		buttons.append(b)
		spots.append(["menu%d" % i, b])
	choose(0)


## The one in focus is bright, bigger and ringed in yellow
func choose(i: int):
	sel = i
	for j in buttons.size():
		var b: Panel = buttons[j]
		var on := i == j
		b.add_theme_stylebox_override("panel", plate(CREAM if on else Color("d8cdb4"), MUST if on else INK, 14 if on else 7, 30, 8))
		b.scale = Vector2.ONE * (1.0 if on else 0.88)


# ---------------------------------------------------------------- picking a golfer or a course: frames round the 3D

## The golfers and courses start at r, or lower if that's too near the back button, which hangs over the first one on a squarer phone
func below_back(r: Rect2) -> Rect2:
	if not screen.hand:
		return r
	var b: Rect2 = frames.get_transform().affine_inverse() * Rect2(back_btn.position, Vector2(60, 60) * back_btn.scale)
	var off: float = screen.gap(0, 3.0, frames.scale.x)
	var down := maxf(0.0, b.end.y + off - r.position.y) if b.end.x + off > r.position.x else 0.0
	return r.grow_side(SIDE_TOP, -down)


## names: what's written under each. taken: which one the other player has, or -1. flags: how tricky each is
func deal(words: String, ball: int, names: Array, at: Rect2, gap: float, taken := -1, flags := []):
	for c in frames.get_children():
		c.queue_free()
	_forget("frame")
	frame.clear()
	heading = _holder(frames)
	var w := loud.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 84).x
	text(heading, words, 84, Rect2((80 if ball >= 0 else 0), 28, 1600, 100), CREAM, 24)
	if ball >= 0:
		image(heading, "ball%d" % ball, Rect2(800 - w / 2 - 50, 36, 84, 84))
	for i in names.size():
		var r := Rect2(at.position + Vector2(i * (at.size.x + gap), 0), at.size)
		var f := box(frames, r, plate(Color(0, 0, 0, 0)))
		var size := 60
		for s in [48, 38, 24]:               # the biggest that fits: 48 and 38 are for more courses, or longer names
			if loud.get_string_size(names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > r.size.x - 40:
				size = s
		var tag := box(f, Rect2(14, r.size.y - (150 if flags else 100), r.size.x - 28, 136 if flags else 86), plate(CREAM, INK, 0, 16, 0))
		text(tag, names[i], size, Rect2(0, 0, tag.size.x, 82), INK)
		if flags:
			for j in 3:
				image(tag, "flag" if j <= flags[i] else "flag_off", Rect2(tag.size.x / 2 - 78 + j * 52, 78, 50, 50))
		if i == taken:
			image(f, "ball0", Rect2(r.size.x - 84, 16, 66, 66))
		frame.append([f, tag])
		spots.append(["frame%d" % i, f])


func focus(i: int, taken := -1):
	for j in frame.size():
		var f: Panel = frame[j][0]
		var on := i == j
		var s := plate(Color(CREAM, 0.0) if on else Color(INK, 0.16), MUST if on else Color(INK, 0.55), 14 if on else 6, 34, 0)
		f.add_theme_stylebox_override("panel", s)
		frame[j][1].modulate = Color.WHITE if on else Color(0.72, 0.70, 0.66, 0.5 if j == taken else 1.0)
	if i >= 0:
		pulse(frame[i][0], 1.0, 1.025, 0.2)


# ---------------------------------------------------------------- the score

## Shots as little balls, the par as dashed places, and a star after it when there's one player
func score(who: Array, shots: Array, par: int, turn: int, holed: Array):
	for p in 2:
		var pill: Panel = pills[p]
		pill.visible = p < who.size()
		for c in pill.get_children():
			c.queue_free()
		if not pill.visible:
			continue
		image(pill, who[p] + str(p), Rect2(8, -3, 62, 62))
		var x := 78.0
		for i in maxi(shots[p], par):
			if i == par and who.size() == 1:
				image(pill, "star_off", Rect2(x, 11, 38, 38))
				x += 40
			image(pill, "ball%d" % p if i < shots[p] else "slot", Rect2(x, 13, 34, 34))
			x += 36
		if who.size() == 1 and shots[p] <= par:
			image(pill, "star_off", Rect2(x, 11, 38, 38))
			x += 40
		pill.size.x = x + 14
		var on: bool = who.size() > 1 and p == turn and not holed[p]
		pill.add_theme_stylebox_override("panel", plate(CREAM, MUST if on else INK, 6 if on else 0, 18, 5))
		pill.modulate.a = 0.78 if who.size() > 1 and not on else 1.0


func flags(n: int, hi: int):
	for c in holes.get_children():
		c.queue_free()
	var x := 14.0
	for i in n:
		var big := i == hi
		var s := 54.0 if big else 42.0
		image(holes, "flag_done" if i < hi else ("flag" if big else "flag_off"), Rect2(x, 34 - s / 2, s, s))
		x += s + 4
	holes.size = Vector2(x + 10, 68)
	holes.position = Vector2(root.size.x - screen.edge(2, 16) - holes.size.x, screen.edge(1, 12))


# ---------------------------------------------------------------- the mole's speech bubble

## A few big words and a picture. After `secs` it shrinks to a tab with just the picture.
func bubble(words: String, pic: String, secs: float):
	bub.visible = true
	tab = false
	bub_icon.texture = Pictures.pic(pic)
	bub_icon.position = Vector2(18, 12)
	bub_icon.size = Vector2(78, 78)
	bub_text.visible = true
	bub_text.text = words
	var w := loud.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 50).x
	bub_text.size = Vector2(w + 10, 100)
	bub.size = Vector2(108 + w + 36, 108)
	_seat_bub()
	pulse(bub)
	bub_until = clock + maxf(3.2, secs)
	bub_from = clock


func _seat_bub():
	bub.position = Vector2(146, 876 - bub.size.y)
	bub_tail.visible = not (tab and screen.hand)
	if tab and screen.hand:                 # above the mole, where it's in nobody's way
		bub.position = Vector2(146 - 130 / talk.scale.x + 20, 876 - 156 / talk.scale.y - bub.size.y)
	bub.pivot_offset = Vector2(0, bub.size.y * 0.75)
	bub_tail.position = Vector2(0, bub.size.y - 40)


func bub_tab():
	if not bub.visible or tab:
		return
	tab = true
	bub_text.visible = false
	bub_icon.position = Vector2(13, 10)
	bub_icon.size = Vector2(58, 58)
	bub.size = Vector2(84, 84)
	_seat_bub()
	pulse(bub, 1.4, 0.92, 0.26)


func bub_hide():
	bub.visible = false


## Where it is on the screen
func bub_at() -> Rect2:
	return Rect2(talk.position + bub.position * talk.scale, bub.size * talk.scale)


# ---------------------------------------------------------------- Look

func filling(on: bool):
	look_t = 0.0 if on else -1.0
	look_fill.size.x = 0


# ---------------------------------------------------------------- the clubs: one big card, its neighbours peeking out

var club_sel := 1
var shelf: Panel

func _make_picker():
	shelf = box(picker, Rect2(180, 278, 1240, 484), plate(Color(INK, 0.36), INK, 0, 44, 0))
	for i in 3:
		var c: Dictionary = Levels.CLUBS[Levels.BAG[i]]
		var b := box(picker, Rect2(570, 296, 460, 392), plate(CREAM))
		image(b, "card_" + c.k, Rect2(0, 0, 460, 392))
		var veil := box(b, Rect2(0, 0, 460, 392), plate(Color(INK, 0.34), INK, 0, 24, 0))
		cards.append([b, veil])
		spots.append(["card%d" % i, b])
	for s in [-1, 1]:
		var b := box(picker, Rect2(210 if s < 0 else 1290, 446, 100, 100), plate(CREAM, INK, 6, 24, 8))
		_chevron(b, Vector2(50, 46), 20, s, MUST, 10, 4)
		chev.append(b)
		spots.append(["chev%d" % s, b])
	for i in 3:
		dots.append(box(picker, Rect2(748 + i * 44, 714, 26, 26), plate(Color(CREAM, 0.6), INK, 4, 7, 0)))


## What's on a card. bake/pics.gd photographs it, so that the TV draws each card in one go
func card(b: Control, c: Dictionary):
	text(b, c.n, 62, Rect2(0, 12, 460, 76), INK)
	image(b, c.k, Rect2(22, 88, 158, 194))
	text(b, "%d–%d" % [c.lo, c.hi], 112, Rect2(172, 88, 276, 132), INK)
	image(b, "roll" if c.roll else "fly", Rect2(196, 222, 230, 72))
	for j in 10:
		var on: bool = j + 1 >= c.lo and j + 1 <= c.hi
		box(b, Rect2(28 + j * 41.2, 318, 33, 33), plate(TEAL if on else Color(INK, 0.13), INK if on else Color(INK, 0.2), 3, 7, 0))


static func _card_at(o: int) -> Array:       # [shift, scale, alpha]
	if o == 0:
		return [0.0, 1.0, 1.0]
	return [o * 300.0, 0.72, 1.0] if absi(o) == 1 else [o * 260.0, 0.5, 0.0]


## In the hand: how big the cards are down the side
func _card_size() -> float:
	return minf(0.72, (screen.safe.size.y - 2 * screen.gap(16)) / 3 / 392)


func pick_club(sel_: int, slide: bool):
	club_sel = sel_
	if screen.hand:
		var k := _card_size()
		var x: float = root.size.x - screen.edge(2, 16) - 230 * k
		for i in 3:
			var c: Panel = cards[i][0]
			if c.has_meta("tw") and c.get_meta("tw").is_valid():
				c.get_meta("tw").kill()
			c.visible = true
			c.z_index = 0
			c.scale = Vector2.ONE * k
			c.modulate.a = 1.0
			c.position = Vector2(x, screen.safe.get_center().y + (i - 1) * (392 * k + screen.gap(16))) - c.size / 2
			var on := i == sel_ and not tapping      # a finger just takes one
			c.add_theme_stylebox_override("panel", plate(CREAM, MUST if on else INK, 14 if on else 7, 30, 8))
			cards[i][1].visible = false
		return
	for i in 3:
		var c: Panel = cards[i][0]
		var o := i - sel_
		var to := _card_at(o)
		var home := Vector2(570 + to[0], 296)
		c.z_index = 3 - mini(2, absi(o))
		c.visible = true
		c.add_theme_stylebox_override("panel", plate(CREAM, MUST if o == 0 else INK, 14 if o == 0 else 7, 30, 8))
		cards[i][1].visible = o != 0
		if c.has_meta("tw") and c.get_meta("tw").is_valid():
			c.get_meta("tw").kill()
		if slide:
			var tw := c.create_tween().set_parallel()
			c.set_meta("tw", tw)
			tw.tween_property(c, "position", home, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(c, "scale", Vector2.ONE * to[1], 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(c, "modulate:a", to[2], 0.2)
			if to[2] == 0.0:
				tw.chain().tween_property(c, "visible", false, 0.0)
		else:
			c.position = home
			c.scale = Vector2.ONE * to[1]
			c.modulate.a = to[2]
			c.visible = to[2] > 0.0
		dots[i].add_theme_stylebox_override("panel", plate(MUST if o == 0 else Color(CREAM, 0.6), INK, 4, 7, 0))
		dots[i].scale = Vector2.ONE * (1.35 if o == 0 else 1.0)
	for i in 2:
		chev[i].z_index = 5
		var end: bool = sel_ == (0 if i == 0 else 2)
		chev[i].modulate.a = 0.3 if end else 1.0
		chev[i].scale = Vector2.ONE * (0.85 if end else 1.0)


func club_end(sel_: int, way: int):          # no more clubs that way
	if screen.hand:
		return
	var c: Panel = cards[sel_][0]
	if c.has_meta("tw") and c.get_meta("tw").is_valid():
		c.get_meta("tw").kill()
	c.position = Vector2(570, 296)
	c.scale = Vector2.ONE
	var tw := c.create_tween()
	c.set_meta("tw", tw)
	tw.tween_property(c, "position:x", 570.0 + way * 28, 0.12).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "position:x", 570.0, 0.12)


func open_picker(shift: float):
	picker.visible = true
	picker.modulate.a = 0.0
	var home := 0.0 if screen.hand else (root.size.y - 900) / 2 + shift
	picker.position.y = home + 60
	var tw := picker.create_tween().set_parallel()
	tw.tween_property(picker, "position:y", home, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(picker, "modulate:a", 1.0, 0.2)


# ---------------------------------------------------------------- the end of a hole

var dark: ColorRect

## It covers the whole screen, though the sheet is in the middle
func _dim():
	if is_instance_valid(dark):
		dark.position = -sheet.position / sheet.scale
		dark.size = root.size / sheet.scale


## rows: {who, p, shots, places, star}
func hole_sheet(n: int, rows: Array, button: String):
	_clear_sheet()
	var dim := ColorRect.new()
	dim.color = Color(INK, 0.5)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(dim)
	dark = dim
	_dim()
	var wide := 1000.0
	for r in rows:
		wide = maxf(wide, 340.0 + r.places * 70 + (160 if r.star else 0))
	var high := 270.0 + rows.size() * 170
	var s := box(sheet, Rect2(800 - wide / 2, 440 - high / 2 - 20, wide, high), plate(CREAM, INK, 9, 40, 10))
	var words := "Hole %d" % n
	var w := loud.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 90).x
	image(s, "flag", Rect2(wide / 2 - w / 2 - 56, 30, 84, 84))
	text(s, words, 90, Rect2(40, 20, wide, 110), INK)
	for i in rows.size():
		var r: Dictionary = rows[i]
		var step := minf(70.0, (wide - 340.0) / r.places) if r.places else 70.0
		var span: float = 150 + r.places * step + (150 if r.star else 0)
		var line := Control.new()
		line.position = Vector2(wide / 2 - span / 2, 135 + i * 170)
		line.size = Vector2(span, 170)
		line.pivot_offset = line.size / 2
		s.add_child(line)
		image(line, r.who + str(r.p), Rect2(-10, 12, 142, 142))
		for j in r.places:
			image(line, "ball%d" % r.p if j < r.shots else "slot", Rect2(146 + j * step, 50, 70, 70))
		if r.star:
			image(line, "star", Rect2(150 + r.places * step, 8, 150, 150))
		pulse(line, 0.3, 1.08, 0.5, 0.5 + i * 0.35)
	_next(s, button, Rect2(wide / 2 - 160, high - 62, 320, 118) if not small else Rect2(wide / 2 - 180, high - 74, 360, 150))
	_rise(s)


func _next(s: Control, words: String, at: Rect2):
	var b := box(s, at, plate(RED, MUST, 12, 30, 10))
	text(b, words, 62, Rect2(0, -4, at.size.x, at.size.y - 6), CREAM, 10)
	spots.append(["next", b])
	var tw := b.create_tween().set_loops()
	tw.tween_property(b, "scale", Vector2.ONE * 1.05, 0.55).set_trans(Tween.TRANS_SINE)
	tw.tween_property(b, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_SINE)


func _rise(s: Control):
	sheet.visible = true
	var home := s.position.y
	s.position.y = home + 700
	s.create_tween().tween_property(s, "position:y", home, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _clear_sheet():
	for c in sheet.get_children():
		c.queue_free()
	_forget("next")


## The end of the round: each player's holes on a card, at the sides, clear of the winners' stand.
## cols: {who, p, holes: [shots], stars: [0 or 1] or []}
func round_sheet(cols: Array):
	_clear_sheet()
	text(sheet, "Well played!", 124, Rect2(0, 16, 1600, 140), CREAM, 32)
	for i in cols.size():
		var c: Dictionary = cols[i]
		var most := 1
		for v in c.holes:
			most = maxi(most, v)
		var step := minf(38.0, 250.0 / most)
		var s := box(sheet, Rect2(40 if i == 0 else 1160, 250, 400, 96 + c.holes.size() * 84), plate(CREAM, INK, 8, 34, 9))
		image(s, c.who + str(c.p), Rect2(-22, -34, 118, 118))
		text(s, Animals.NAMES[c.who], 60, Rect2(80, 8, 280, 76), INK)
		for j in c.holes.size():
			image(s, "flag_done", Rect2(26, 92 + j * 82, 50, 56))
			for k in c.holes[j]:
				image(s, "ball%d" % c.p, Rect2(86 + k * step, 100 + j * 82, 38, 38))
			if c.stars:
				image(s, "star" if c.stars[j] else "star_off", Rect2(332, 90 + j * 82, 54, 54))
		pulse(s, 0.3, 1.06, 0.5, 0.4 + i * 0.3)
	_next(sheet, "Done", Rect2(640, 756, 320, 118) if not small else Rect2(620, 726, 360, 150))
	sheet.visible = true


# ---------------------------------------------------------------- big words

func say(words: String):
	caption.text = words
	unsay()
	caption.modulate.a = 1.0
	caption.scale = Vector2(0.4, 1.6)
	var tw := caption.create_tween()
	caption.set_meta("tw", tw)
	tw.tween_property(caption, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.55)
	tw.tween_property(caption, "modulate:a", 0.0, 0.5)


func unsay():
	if caption.has_meta("tw") and caption.get_meta("tw").is_valid():
		caption.get_meta("tw").kill()
	caption.modulate.a = 0.0


## Draw every picture and every size of letter once, out of sight behind the intro
var warmers := []
func warm(on: bool):
	for w in warmers:
		w.queue_free()
	warmers.clear()
	if not on:
		return
	var i := 0
	for k in Pictures.FLAT + Pictures.PICS:
		warmers.append(image(root, k, Rect2(i * 40, 0, 40, 40)))
		i += 1
	for s in LETTERS + (TAP_LETTERS if screen.hand else []):
		warmers.append(text(root, s[2], s[0], Rect2(0, 100, 1600, 200), CREAM, s[1]))


func _process(dt: float):
	clock += dt
	if look_t >= 0.0:
		look_t += dt
		look_fill.size.x = look.size.x * minf(1.0, look_t / 0.6)
	if bub.visible and not tab and clock > bub_until:
		bub_tab()
