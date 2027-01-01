extends CanvasLayer
## Everything flat: the title's buttons, the garage's gifts, the hats, gems and power-ups, the words that pop up, and the heading and the
## button at the end of a turn. Always drawn at the screen's own size, so it stays sharp however small the 3D is.
## Laid out on 1920 x 1080. The title and the end are kept in the middle of any other shape, and the counters go to the corners
## (screen.gd). A phone has bigger buttons, further apart: a finger needs 9 mm, which is 160 units there.

const Pictures := preload("res://scripts/pictures.gd")
const Looks := preload("res://scripts/looks.gd")
const Board := preload("res://scripts/board.gd")
const INK := Color("2b1d16")
const CREAM := Color("fbf0d6")
const MUST := Color("e8b33a")
const RED := Color("cf4a2f")
const GEMS := [Color("cf4a2f"), Color("3f7fa6"), Color("3f9a86"), Color("86689f"), Color("e0782a")]
const VOICES := [Color("e8b33a"), Color("5f9a86"), Color("a58bbd"), Color("e08a6a"), Color("7fb0c9"), Color("d9839a"), Color("9bb56f"), Color("e8b33a")]
const KINDS := ["bridge", "dirt", "hammer", "key"]

var font: Font
var screen: Node
var small := false                       # a phone
var root := Control.new()
# the title
var title := Control.new()
var sizes := []
var modes := []
var tip: Label
var strike := ColorRect.new()
# the garage
var garage := Control.new()
var rows := []                           # [[a tile, ...], ...]
var kinds := []                          # what each row chooses
var shelf := Control.new()
var done := Panel.new()
var gtip: Label
# playing
var bar := Control.new()
var back := Panel.new()
var pad_key: TextureRect
var pill := Panel.new()
var hats := []
var bag := Panel.new()                   # power-ups
var bag_items := {}
var purse := Panel.new()                 # gems
var purse_n: Label
var purse_gem: TextureRect
var caption := Label.new()
# the end of a turn
var end := Control.new()
var end_words: Label
var end_ok := Panel.new()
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


func _panel(into: Control, at: Rect2) -> Panel:
	var b := Panel.new()
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.position = at.position
	b.size = at.size
	b.pivot_offset = at.size / 2
	into.add_child(b)
	return b


func _init():
	font = Pictures.face("res://fonts/LilitaOne-Regular.woff2")


func _ready():
	root.size = Vector2(1920, 1080)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_make_title()
	_make_garage()
	_make_bar()
	_make_end()
	_dress(caption, 134, CREAM, 36)
	caption.modulate.a = 0.0
	caption.z_index = 2
	root.add_child(caption)
	fade.color = Color("1f4a50")
	fade.visible = false
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)
	arrange()
	using(false, screen.hand, screen.tv)
	show_only("title")


## Put everything where it belongs on this shape of screen
func arrange():
	root.size = screen.size
	if small != screen.small:
		small = screen.small
		modes[2].remove_child(strike)
		for c in title.get_children() + garage.get_children() + end.get_children():
			if c != shelf and c != done:
				c.get_parent().remove_child(c)
				c.queue_free()
		for c in done.get_children():
			c.queue_free()
		_fill_title()
		_fill_garage()
		_fill_end()
	screen.centre(title)
	screen.centre(end)
	if small:
		garage.size = screen.size
		garage.scale = Vector2.ONE
		garage.position = Vector2.ZERO
	else:
		screen.centre(garage)
	caption.size = Vector2(screen.size.x, 160)
	caption.position = Vector2(0, (screen.size.y - 1080) / 2 + 320)
	caption.pivot_offset = caption.size / 2
	fade.position = Vector2(-20, -20)
	fade.size = screen.size + Vector2(40, 40)
	var k := 1.2 if small else 1.0
	pill.scale = Vector2.ONE * k
	bag.scale = Vector2.ONE * k
	purse.scale = Vector2.ONE * k
	bar.position = Vector2(screen.edge(0, 24), screen.edge(1, 18))
	_corners()


var on_top := true                       # the gems are at the top on the title and in the garage

func _corners():
	bag.position = screen.size - Vector2(screen.edge(2, 30), screen.edge(3, 20)) - bag.size * bag.scale
	if small:                            # the hats go beside the gems, where there are no squares under them
		pill.position = Vector2(purse.size.x * purse.scale.x + 24, screen.size.y - screen.edge(3, 24) - 76 * pill.scale.y) - Vector2(0, bar.position.y)
	purse.position = Vector2(screen.edge(0, 30), screen.edge(1, 26) if on_top else screen.size.y - screen.edge(3, 24) - purse.size.y * purse.scale.y)


func show_only(what: String):
	title.visible = what == "title"
	garage.visible = what == "garage"
	bar.visible = what in ["play", "end"]
	bag.visible = what == "play" and not bag_items.is_empty()
	end.visible = what == "end"
	pill.visible = what != "end" or not small      # it would be under the button
	on_top = what in ["title", "garage"]
	_corners()
	if what != "play":
		unsay()


# ---------------------------------------------------------------- the title

func _make_title():
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(title)
	_fill_title()


func _fill_title():
	sizes.clear()
	modes.clear()
	var name_ := text(title, "Road builder", 164, Rect2(0, 26, 1920, 190), CREAM, 42)
	name_.pivot_offset = Vector2(960, 95)
	name_.rotation_degrees = -2.0
	var gap := 28.6 if small else 7.5
	var left := 810.0 if small else 880.0
	for i in 2:
		var w := 488.0 if small else 456.0
		var c := _panel(title, Rect2(left + i * (w + 34), 262, w, 380))
		image(c, Pictures.pic("size_%d" % i), Rect2(w / 2 - 204, 20, 408, 262))
		text(c, Board.SIZES[i].name, 62, Rect2(0, 286, w, 84), INK).name = "Words"
		sizes.append(c)
	var at := left
	for b in [["Easy", "star", 1, 196], ["Hard", "star", 3, 268], ["Music", "music", 1, 222], ["Garage", "garage", 1, 238]]:
		var c := _panel(title, Rect2(at, 720, b[3], 176))
		at += b[3] + gap
		for i in b[2]:
			var w: float = 84 if b[2] == 1 else 70
			image(c, Pictures.icon(b[1]), Rect2(b[3] / 2.0 - w * b[2] / 2.0 + i * w, 18, w, 84))
		text(c, b[0], 50, Rect2(0, 100, b[3], 66), INK).name = "Words"
		modes.append(c)
	strike.position = Vector2(56, 58)
	strike.size = Vector2(112, 9)
	strike.pivot_offset = Vector2(56, 4)
	strike.rotation_degrees = -32
	strike.color = RED
	modes[2].add_child(strike)
	tip = text(title, "", 60 if small else 40, Rect2(left, 950 if small else 960, 1010 if small else 946, 76 if small else 56), CREAM, 16 if small else 12)


## What's chosen and where the highlight is. row 0: the sizes, 1: the buttons underneath
func choose(row: int, size_: int, mode: int, at: int, music: bool):
	for i in 2:
		_state(sizes[i], i == size_, row == 0 and i == size_, 34)
	for i in 4:
		var on: bool = i == mode if i < 2 else (music if i == 2 else false)
		_state(modes[i], on, row == 1 and i == at, 30)
	strike.visible = not music


## A button: cream if it's chosen, and with a wide yellow rim, a little bigger and swelling gently, if it's the one the remote is on
func _state(b: Panel, on: bool, here: bool, r: int):
	var key := [on, here]
	if b.has_meta("state") and b.get_meta("state") == key:
		return
	b.set_meta("state", key)
	var fill := CREAM if on or here else Color("cdbf9f")
	b.add_theme_stylebox_override("panel", plate(fill, INK, 9 if here else 6, r, Vector2(0, 0), 15, MUST) if here else plate(fill, INK, 6, r, Vector2(3, 6), 1, INK))
	if b.has_meta("tw"):
		b.get_meta("tw").kill()
		b.remove_meta("tw")
	b.scale = Vector2.ONE
	b.z_index = 1 if here else 0
	if here:
		var tw := b.create_tween().set_loops()
		b.set_meta("tw", tw)
		tw.tween_property(b, "scale", Vector2.ONE * 1.05, 0.5).set_trans(Tween.TRANS_SINE)
		tw.tween_property(b, "scale", Vector2.ONE * 1.01, 0.5).set_trans(Tween.TRANS_SINE)


# ---------------------------------------------------------------- the garage

func _make_garage():
	garage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(garage)
	garage.add_child(shelf)
	garage.add_child(done)
	_fill_garage()


var head: Label

func _fill_garage():
	head = text(garage, "Garage", 120, Rect2(0, 14, 1920, 140), CREAM, 34)
	done.size = Vector2(340, 170) if small else Vector2(230, 92)
	done.position = Vector2(1650, 36)
	done.mouse_filter = Control.MOUSE_FILTER_IGNORE
	done.add_theme_stylebox_override("panel", plate(CREAM, INK, 6, 85 if small else 46, Vector2(3, 6), 1, INK))
	image(done, Pictures.icon("tick"), Rect2(44, 47, 76, 76) if small else Rect2(22, 18, 56, 56))
	text(done, "Done", 76 if small else 54, Rect2(124, -2, 196, 168) if small else Rect2(74, 0, 140, 88), INK)
	gtip = text(garage, "", 38, Rect2(60, 996, 700, 54), CREAM, 12)


var stand := 0.0                         # on a phone, where the bulldozer should be seen
var stand_wide := 0.0                    # and how much room it has


## The rows of gifts. Those not won yet are dark, with a lock and how many gems they need.
func fill_garage(gems: int, voices: int):
	for c in shelf.get_children():
		c.queue_free()
	rows.clear()
	kinds = Looks.ROWS.map(func(r): return r[0])
	if voices > 1:
		kinds.append("voice")
	var step := 212.0 if kinds.size() < 5 else 170.0
	var side := 142.0 if kinds.size() < 5 else 126.0
	var top := 176.0
	var label := 716.0
	var apart := 14.0
	var room := 994.0
	if small:                            # as big as five rows can be, on the right, with the heading and Done on the left
		voices = mini(voices, 6)
		apart = 16.0
		var most: float = screen.safe.size.y
		step = minf(214.0, (most + apart) / kinds.size())
		side = step - apart
		top = screen.safe.position.y + (most - step * kinds.size() + apart) / 2
		var wide := clampf((screen.safe.size.x - 212.0 - 490.0) / Looks.ALL.paint.size(), 174.0, 200.0)
		room = wide * Looks.ALL.paint.size()
		label = screen.safe.end.x + apart - room - 212.0
		stand_wide = label - screen.safe.position.x
		stand = screen.safe.position.x + (label - screen.safe.position.x) / 2
		head.position = Vector2(stand - 960, 122)
		done.position = Vector2(stand - done.size.x / 2, screen.safe.end.y - done.size.y)
	for r in kinds.size():
		var k: String = kinds[r]
		var y := top + r * step
		var head := text(shelf, "Voice" if k == "voice" else Looks.ROWS[r][1], 50, Rect2(label, y, 170, side), CREAM, 13)
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var tiles := []
		var many: int = voices if k == "voice" else Looks.ALL[k].size()
		var gap := minf(maxf(side + apart, room / 7) if small else side + apart, room / many)
		for i in many:
			var b := _panel(shelf, Rect2(label + (212 if small else 196) + i * gap, y, gap - apart, side))
			if k == "voice":
				image(b, Pictures.icon("voice"), Rect2(8, 8, b.size.x - 16, side - 16)).modulate = VOICES[i % 8]
				text(b, str(i + 1), 56, Rect2(0, -6, b.size.x, side - 10), CREAM, 13)
			else:
				var open := gems >= Looks.need(k, i)
				var pic := image(b, Pictures.pic("%s_%d" % [k, i]), Rect2(9, 9, b.size.x - 18, side - 18))
				if not open:
					pic.modulate = Color(0.42, 0.40, 0.42, 0.75)
					image(b, Pictures.icon("lock"), Rect2(b.size.x / 2 - 28, side * 0.08, 56, 56))
					text(b, str(Looks.need(k, i)), 48, Rect2(0, side * 0.46, b.size.x, side * 0.5), CREAM, 14)
			tiles.append(b)
		rows.append(tiles)


func garage_at(row: int, col: int, look: Dictionary):
	for r in rows.size():
		for i in rows[r].size():
			_state(rows[r][i], look[kinds[r]] == i, r == row and i == col, 26)


# ---------------------------------------------------------------- playing

func _make_bar():
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bar)
	bar.add_child(back)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel", plate(Color(INK, 0.5), INK, 0, 38))
	bar.add_child(pill)
	bag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bag.add_theme_stylebox_override("panel", plate(Color(INK, 0.5), INK, 0, 52))
	root.add_child(bag)
	purse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	purse.add_theme_stylebox_override("panel", plate(Color(INK, 0.5), INK, 0, 38))
	purse.size = Vector2(160, 76)
	root.add_child(purse)
	purse_gem = image(purse, Pictures.pic("gem"), Rect2(12, 6, 64, 64))
	purse_gem.modulate = GEMS[1]
	purse_n = text(purse, "0", 56, Rect2(82, -2, 70, 76), CREAM, 14)


## n hats, and places for the ones lost
func show_hats(n: int, room: int, pop := false):
	for h in hats:
		h.queue_free()
	hats.clear()
	var many := mini(8, maxi(room, n))
	pill.size = Vector2(26 + many * 70, 76)
	for i in many:
		var h := image(pill, Pictures.pic("hat"), Rect2(13 + i * 70, 7, 70, 62))
		h.modulate = Color.WHITE if i < n else Color(0.1, 0.06, 0.05, 0.42)
		hats.append(h)
	if pop and n > 0 and n <= many:
		_bounce(hats[n - 1], 1.6)


## One flies off, and leaves its place empty
func lose_hat(n: int):
	if n < 0 or n >= hats.size():
		return
	var h: TextureRect = hats[n]
	var ghost := image(pill, h.texture, Rect2(h.position, h.size))
	h.modulate = Color(0.1, 0.06, 0.05, 0.42)
	var tw := ghost.create_tween().set_parallel()
	tw.tween_property(ghost, "position", ghost.position + Vector2(40, -170 if small else 150), 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(ghost, "rotation", 1.4, 0.7)
	tw.tween_property(ghost, "scale", Vector2.ONE * 1.5, 0.35)
	tw.tween_property(ghost, "modulate:a", 0.0, 0.25).set_delay(0.45)
	tw.chain().tween_callback(ghost.queue_free)


func _bounce(c: Control, k := 1.35):
	if c.has_meta("tw"):
		c.get_meta("tw").kill()
	var tw := c.create_tween()
	c.set_meta("tw", tw)
	c.scale = Vector2.ONE * 0.9
	tw.tween_property(c, "scale", Vector2.ONE * k, 0.14).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The power-ups on this map or in hand, and how many there are of each
func show_bag(have: Array, here: Array):
	for c in bag.get_children():
		c.queue_free()
	bag_items.clear()
	var x := 14.0
	for k in KINDS:
		if not have.has(k) and not here.has(k):
			continue
		var n := have.count(k)
		var it := Control.new()
		it.position = Vector2(x, 6)
		it.size = Vector2(142, 92)
		it.pivot_offset = it.size / 2
		it.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bag.add_child(it)
		image(it, Pictures.pic("medal_" + k), Rect2(0, 0, 92, 92)).modulate = Color.WHITE if n else Color(0.62, 0.58, 0.56, 0.75)
		text(it, str(n), 60, Rect2(90, 0, 48, 88), CREAM if n else Color("b5a88e"), 15)
		bag_items[k] = it
		x += 150
	bag.size = Vector2(x + 2, 104)
	_corners()
	bag.visible = not bag_items.is_empty()


func bag_bounce(k: String):
	if bag_items.has(k):
		_bounce(bag_items[k], 1.4)


func show_gems(n: int, pop := false):
	purse_n.text = str(n)
	var w := font.get_string_size(str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 56).x
	purse_n.size.x = w + 16
	purse.size.x = 106 + w
	_corners()
	if pop:
		_bounce(purse_gem, 1.5)


## A picture flies from a place on the screen to a counter, and then something happens
func send(pic: String, colour: Color, at: Vector2, to: String, secs: float, landed: Callable):
	var s := 120.0
	var h := image(root, Pictures.pic(pic), Rect2(at - Vector2.ONE * s / 2, Vector2.ONE * s))
	h.modulate = colour
	h.add_to_group("flying")
	h.set_meta("landed", landed)
	var goal := purse.position + (purse_gem.position + purse_gem.size / 2) * purse.scale
	if bag_items.has(to):
		goal = bag.position + (bag_items[to].position + Vector2(46, 46)) * bag.scale
	var tw := h.create_tween()
	tw.tween_property(h, "scale", Vector2.ONE * 1.4, secs * 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(h, "position:y", h.position.y - 60, secs * 0.25).set_ease(Tween.EASE_OUT)
	tw.tween_property(h, "position", goal - Vector2.ONE * s / 2, secs * 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(h, "scale", Vector2.ONE * 0.55, secs * 0.75)
	tw.tween_callback(func():
		h.remove_from_group("flying")
		h.queue_free()
		landed.call())


## Take away anything still in the air, as when Back is pressed. Gems still count.
func stop_flying(count := true):
	for c in root.get_children():
		if c.is_in_group("flying"):
			c.remove_from_group("flying")
			c.queue_free()
			if count and c.has_meta("landed"):
				c.get_meta("landed").call()


func say(words: String):
	unsay()
	caption.text = words
	caption.scale = Vector2(0.4, 1.5)
	caption.modulate.a = 1.0
	var tw := caption.create_tween()
	caption.set_meta("tw", tw)
	tw.tween_property(caption, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.1)
	tw.tween_property(caption, "modulate:a", 0.0, 0.35)


func unsay():
	if caption.has_meta("tw") and caption.get_meta("tw").is_valid():
		caption.get_meta("tw").kill()
	caption.modulate.a = 0.0


# ---------------------------------------------------------------- the end of a turn

func _make_end():
	end.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(end)
	_fill_end()


func _fill_end():
	end_words = text(end, "Hooray!", 200, Rect2(0, 24, 1920, 230), CREAM, 52)
	end_words.pivot_offset = Vector2(960, 115)
	end_ok = _panel(end, Rect2(620, 850, 680, 156))
	image(end_ok, Pictures.icon("play"), Rect2(46, 36, 84, 84))
	text(end_ok, "New road", 88, Rect2(130, -4, 520, 156), INK).name = "Words"


func show_end(words: String, button: String):
	show_only("end")
	end_words.text = words
	var l: Label = end_ok.get_node("Words")
	l.text = button
	var w := font.get_string_size(button, HORIZONTAL_ALIGNMENT_LEFT, -1, 88).x
	var high := 180.0 if small else 156.0
	end_ok.size = Vector2(w + 230, high)
	end_ok.position = Vector2(960 - end_ok.size.x / 2, 1018 - high)
	end_ok.get_child(0).position.y = high / 2 - 42
	l.size.y = high
	end_ok.pivot_offset = end_ok.size / 2
	l.size.x = w + 20
	l.position.x = 144
	end_ok.remove_meta("state") if end_ok.has_meta("state") else null
	_state(end_ok, true, true, 90 if small else 78)
	end_words.scale = Vector2(0.3, 1.6)
	end_words.create_tween().tween_property(end_words, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- mouse, finger and controller

## The way back shows the controller's button when one is in use, and is bigger for fingers
func using(pad: bool, finger: bool, tv := false):
	var k := (2.45 if small else 1.6) if finger else 1.0
	back.scale = Vector2.ONE * k
	back.size = Vector2(124 if pad else 68, 76 if pad else 68)
	back.position = Vector2(0, 0 if pad or finger else 4)
	back.add_theme_stylebox_override("panel", plate(Color(INK, 0.55), INK, 0, 38))
	back.get_node("Chevron").position = Vector2(0, 4 if pad else 0)
	pad_key.visible = pad
	if not small:
		pill.position = Vector2(back.size.x * k + 17, (back.size.y * k - 76 * pill.scale.y) / 2 if finger else 0.0)
	tip.text = "Tap a road to play" if finger else "Arrows choose, OK to play"
	gtip.visible = not small
	gtip.text = "Tap to choose" if finger else "Arrows choose, OK when done"
	done.visible = not tv


## What's under a mouse or a finger: ["size", 1], ["gift", row, column] and so on, or nothing
func hit(at: Vector2) -> Array:
	var on := func(c: Control, room := 6.0) -> bool: return c.is_visible_in_tree() and c.get_global_rect().grow(room).has_point(at)
	for i in 2:
		if on.call(sizes[i]):
			return ["size", i]
	for i in 4:
		if on.call(modes[i], 3.0):
			return ["mode", i]
	if on.call(back, 14.0):
		return ["back"]
	if on.call(done):
		return ["done"]
	if garage.visible:
		for r in rows.size():
			for i in rows[r].size():
				if on.call(rows[r][i]):
					return ["gift", r, i]
	return []


## Draw every letter and picture once, out of sight behind the intro
func warm(on: bool):
	if not on:
		for n in root.get_children():
			if n.has_meta("warm"):
				n.queue_free()
		return
	for part in [title, garage, bar, bag, end, strike]:      # the next show_only() puts them away again
		part.visible = true
	var i := 0
	for k in Pictures.ICONS:
		image(root, Pictures.icon(k), Rect2(i * 60, 0, 60, 60)).set_meta("warm", 1)
		i += 1
	for k in Pictures.PICS:
		image(root, Pictures.pic(k), Rect2((i % 30) * 60, i / 30 * 60, 60, 60)).set_meta("warm", 1)
		i += 1
	for l in ["Drive to the house! Bridge! Dirt! Hammer! Hard hat! Key!", "Filled! Smash! Open! Plop! Bonk! Baa! Splash! Whoops!", "Achoo! Roar! 0123456789 gems! Crown Quack Moo", "Trumpet Yellow Purple Rainbow road Brick Candy Siren"]:
		text(root, l, 134, Rect2(0, 100, 1920, 200), CREAM, 36).set_meta("warm", 1)
	text(root, "Hooray! Great try!", 200, Rect2(0, 400, 1920, 260), CREAM, 52).set_meta("warm", 1)
	text(root, "0123456789", 60, Rect2(0, 700, 800, 90), CREAM, 15).set_meta("warm", 1)
	text(root, "0123456789", 56, Rect2(900, 700, 800, 90), CREAM, 14).set_meta("warm", 1)
	text(root, "0123456789", 48, Rect2(0, 800, 800, 90), CREAM, 14).set_meta("warm", 1)
	text(root, "New road Next builder", 88, Rect2(0, 900, 1500, 110), INK).set_meta("warm", 1)
	text(root, "Tap a road to choose Arrows OK when done", 40, Rect2(0, 1000, 1500, 60), CREAM, 12).set_meta("warm", 1)
