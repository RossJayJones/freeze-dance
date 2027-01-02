extends CanvasLayer
## Everything flat: the scoreboard, coins, buttons, the words that pop up, and the trophy's cards.
## Laid out on a 1920 x 1080 stage. On a screen of another shape the menus stay in the middle and the rest goes to the edges
## (screen.gd), and a phone has bigger buttons. The garage's shelf of things to choose is in shelf.gd.

const Kit := preload("res://scripts/kit.gd")
const Pictures := preload("res://scripts/pictures.gd")
const Shelf := preload("res://scripts/shelf.gd")
const Sentence := preload("res://scripts/sentence.gd")
const Jobs := preload("res://scripts/jobs.gd")
const INK := Color("2b1d16")
const CREAM := Color("fbf0d6")
const MUST := Color("f0b32e")
const DARK := Color("35231f")

var loud: Font       # Lilita One
var abc: Font        # Andika
var screen: Node
var tapping := false                     # a finger is in use
var end := Control.new()                 # the last screen's buttons
var trick := Panel.new()                 # does a trick, for a finger
var top := 18.0                          # the boards' top edge
var root := Control.new()
var board := Panel.new()
var picture: TextureRect
var flash := Control.new()     # the word itself, for one with no picture
var slots := []
var prog := Panel.new()
var lamps := []
var title := Control.new()
var menus := {}      # "title" and "done": their buttons
var focus := []
var coins := Panel.new()
var coin_text: Label
var shown := 0       # the number on the counter, which runs behind the real one while coins fly in
var pads := Control.new()
var back_btn := Panel.new()
var shelf: Control
var sentence: Control                    # the stunt jobs' board
var cards := Control.new()
var caption := Label.new()
var fade := ColorRect.new()
var spots := []      # what can be tapped: [name, control]
signal landed(i: int)        # a coin has reached the counter


static func plate(fill: Color, edge: Color, w: int, r: int, drop := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(w)
	s.set_corner_radius_all(r)
	s.corner_detail = 10
	s.shadow_color = Color(INK, 0.9)
	s.shadow_size = 3
	s.shadow_offset = Vector2(0, drop)
	return s


func text(into: Control, words: String, font: Font, size: int, at: Rect2, colour := CREAM, line := 0) -> Label:
	var l := Label.new()
	_dress(l, font, size, colour, line)
	l.text = words
	l.position = at.position
	l.size = at.size
	into.add_child(l)
	return l


func _dress(l: Label, font: Font, size: int, colour: Color, line: int):
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if line:
		l.add_theme_color_override("font_outline_color", INK)
		l.add_theme_constant_override("outline_size", line)
		l.add_theme_color_override("font_shadow_color", INK)
		l.add_theme_constant_override("shadow_offset_x", 3)
		l.add_theme_constant_override("shadow_offset_y", 9)
		l.add_theme_constant_override("shadow_outline_size", line)


func _init():
	loud = Kit.face("res://fonts/LilitaOne-Regular.woff2")
	abc = Kit.face("res://fonts/Andika-Bold.woff2")


func image(into: Control, tex: Texture2D, at: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.position = at.position
	t.size = at.size
	t.pivot_offset = at.size / 2
	into.add_child(t)
	return t


func _button(into: Control, id: String, words: String, icon: String, at: Rect2, size: int) -> Panel:
	var b := Panel.new()
	b.position = at.position
	b.size = at.size
	b.pivot_offset = at.size / 2
	into.add_child(b)
	var h := at.size.y
	var w := loud.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x := (at.size.x - w - h * 0.62 - 24) / 2
	image(b, Pictures.icon(icon), Rect2(x, h * 0.18, h * 0.62, h * 0.62))
	text(b, words, loud, size, Rect2(x + h * 0.62 + 24, -4, w + 8, h), INK)
	spots.append([id, b])
	return b


func _ready():
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	# scoreboard
	board.position = Vector2(630, 18)
	board.size = Vector2(660, 172)
	board.add_theme_stylebox_override("panel", plate(DARK, MUST, 9, 34))
	root.add_child(board)
	# how far through the show: a star for each word done
	prog.position = Vector2(230, 166)
	prog.size = Vector2(200, 58)
	prog.add_theme_stylebox_override("panel", plate(DARK, MUST, 6, 20, 5))
	board.add_child(prog)
	for i in 3:
		var off := image(prog, Pictures.icon("lamp_off"), Rect2(18 + i * 58, 4, 48, 48))
		lamps.append(image(off, Pictures.icon("lamp"), Rect2(0, 0, 48, 48)))
	var card := Panel.new()
	card.position = Vector2(22, 20)
	card.size = Vector2(170, 132)
	card.add_theme_stylebox_override("panel", plate(CREAM, INK, 0, 18, 0))
	board.add_child(card)
	picture = image(card, null, Rect2(6, 4, 158, 124))
	card.add_child(flash)
	for i in 4:
		var s := Panel.new()
		s.position = Vector2(214 + i * 142, 20)
		s.size = Vector2(130, 132)
		s.pivot_offset = s.size / 2
		board.add_child(s)
		var l := text(s, "", abc, 104, Rect2(0, -28, 130, 140), INK)
		slots.append([s, l])
	# title
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(title)
	var name_ := text(title, "Monster truck", loud, 210, Rect2(0, 60, 1920, 260), CREAM, 44)
	name_.pivot_offset = Vector2(960, 130)
	name_.rotation_degrees = -2.0
	if screen.hand:      # taller, and further apart
		menus.title = [_button(title, "play", "Play", "play", Rect2(150, 872, 400, 176), 92), _button(title, "garage", "Garage", "garage", Rect2(620, 872, 470, 176), 84),
			_button(title, "jobs", "Stunt jobs", "jobs", Rect2(1160, 872, 610, 176), 84)]
	else:
		menus.title = [_button(title, "play", "Play", "play", Rect2(170, 880, 400, 150), 92), _button(title, "garage", "Garage", "garage", Rect2(620, 880, 470, 150), 84),
			_button(title, "jobs", "Stunt jobs", "jobs", Rect2(1140, 880, 610, 150), 84)]
	end.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(end)
	if screen.hand:
		menus.done = [_button(end, "again", "Play again", "again", Rect2(330, 880, 660, 176), 84), _button(end, "garage", "Garage", "garage", Rect2(1090, 880, 500, 176), 80)]
	else:
		menus.done = [_button(end, "again", "Play again", "again", Rect2(330, 912, 660, 132), 84), _button(end, "garage", "Garage", "garage", Rect2(1090, 912, 500, 132), 80)]
	root.add_child(cards)
	# which button does which trick, for a controller
	root.add_child(pads)
	for i in 3:
		image(pads, Pictures.icon(["badge_spin", "badge_wheelie", "badge_flip"][i]), Rect2(i * 145, 0, 140, 106))
	shelf = Shelf.new()
	shelf.hud = self
	shelf.visible = false
	root.add_child(shelf)
	sentence = Sentence.new()
	sentence.hud = self
	sentence.visible = false
	root.add_child(sentence)
	# coins
	coins.size = Vector2(170, 76)
	coins.pivot_offset = coins.size / 2
	coins.add_theme_stylebox_override("panel", plate(DARK, MUST, 6, 38, 6))
	root.add_child(coins)
	image(coins, Pictures.icon("coin"), Rect2(6, 6, 64, 64))
	coin_text = text(coins, "0", loud, 54, Rect2(68, -3, 90, 78))
	# a way back for a mouse or a finger
	back_btn.size = Vector2(100, 100)
	back_btn.add_theme_stylebox_override("panel", plate(Color(INK, 0.8), Color(INK, 0.8), 0, 50, 0))
	root.add_child(back_btn)
	var chev := Line2D.new()
	chev.points = PackedVector2Array([Vector2(59, 29), Vector2(38, 50), Vector2(59, 71)])
	chev.width = 13
	chev.default_color = CREAM
	chev.joint_mode = Line2D.LINE_JOINT_ROUND
	chev.begin_cap_mode = Line2D.LINE_CAP_ROUND
	chev.end_cap_mode = Line2D.LINE_CAP_ROUND
	back_btn.add_child(chev)
	spots.append(["back", back_btn])
	# and a trick, for a finger
	trick.size = Vector2(100, 100)
	trick.add_theme_stylebox_override("panel", plate(CREAM, INK, 5, 50, 4))
	image(trick, Pictures.icon("trick"), Rect2(12, 12, 76, 76))
	trick.visible = false
	root.add_child(trick)
	spots.append(["trick", trick])
	back_btn.visibility_changed.connect(_purse)
	# words that pop up
	_dress(caption, loud, 150, CREAM, 34)
	caption.modulate.a = 0.0
	root.add_child(caption)
	fade.color = Color("1c1210")
	fade.modulate.a = 0.0
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)
	menu("")
	pads.visible = false
	wipe()
	arrange()


## Put everything where it belongs on this shape of screen
func arrange():
	root.size = screen.size
	for c in [title, end, cards]:
		screen.centre(c)
	# the last screen's cards make room for taller buttons
	if screen.hand:
		cards.position.y -= 28.0 * cards.scale.y
	top = maxf(18.0, screen.cut[1])      # nobody presses the boards, so they may be nearer the edge than a button
	var k := 1.0 if not screen.hand else 1.66 if screen.small else 1.2
	for b in [back_btn, trick]:
		b.scale = Vector2.ONE * k
	back_btn.position = Vector2(screen.edge(0, 24), screen.edge(1, 22))
	trick.position = Vector2(screen.size.x - screen.edge(2, 24), screen.size.y - screen.edge(3, 24)) - trick.size * k
	coins.scale = Vector2.ONE * coin_k()
	_purse()
	pads.position = Vector2(screen.size.x - 446, 24)
	board.position = Vector2((screen.size.x - board.size.x) / 2, top if board.position.y > -100 else board.position.y)
	caption.size = Vector2(screen.size.x, 200)
	caption.position = Vector2(0, screen.size.y - 230)
	caption.pivot_offset = caption.size / 2
	fade.position = Vector2(-20, -20)
	fade.size = screen.size + Vector2(40, 40)
	shelf.arrange()
	sentence.arrange()


## The coins are beside the way back, or in its place on the title
func _purse():
	if screen.hand:
		var k := back_btn.scale.x
		coins.position = back_btn.position + Vector2(100.0 * k + 24.0 if back_btn.visible else (coins.scale.x - 1.0) * coins.pivot_offset.x, (100.0 * k - 76.0) / 2.0)
	else:
		coins.position = Vector2(148, 26)


func coin_k() -> float:
	return 1.25 if screen.small else 1.0


## Where the coins end, for the boards to keep clear of
func corner() -> float:
	return coins.position.x + coins.size.x * (1.0 + coins.scale.x) / 2.0 + 16.0


func using(finger: bool):
	tapping = finger
	sentence.using()


# ---------------------------------------------------------------- buttons

## Show the title's or the last screen's buttons, or none
func menu(which: String):
	title.visible = which == "title"
	menus.done[0].get_parent().visible = which == "done"
	focus = []
	if which:
		focus = menus[which]
		choose(0)


func choose(i: int):
	for j in focus.size():
		var b: Panel = focus[j]
		b.add_theme_stylebox_override("panel", plate(CREAM, MUST if i == j else INK, 14 if i == j else 7, 75, 10))
		if b.has_meta("tw"):
			b.get_meta("tw").kill()
		b.scale = Vector2.ONE
		if i == j:
			var tw := b.create_tween().set_loops()
			b.set_meta("tw", tw)
			tw.tween_property(b, "scale", Vector2.ONE * 1.05, 0.55).set_trans(Tween.TRANS_SINE)
			tw.tween_property(b, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_SINE)


## What's under a mouse or a finger: a name, or ""
func hit(at: Vector2) -> String:
	for s in spots:
		if s[1].is_visible_in_tree() and s[1].get_global_rect().has_point(at):
			return s[0]
	return ""


# ---------------------------------------------------------------- coins

func count(n: int):
	shown = n
	coin_text.text = str(n)
	var w := maxf(170, 92 + loud.get_string_size(str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 54).x + 22)
	coins.size.x = w
	coin_text.size.x = w - 80


func pulse(by := 1.2):
	var tw := coins.create_tween()
	tw.tween_property(coins, "scale", Vector2.ONE * by * coin_k(), 0.08)
	tw.tween_property(coins, "scale", Vector2.ONE * coin_k(), 0.25)


## Five coins fly to the counter, which counts up as each lands. They're already saved by then.
func fly_coins(from: Vector2, n: int):
	for i in n:
		var c := image(root, Pictures.icon("coin"), Rect2(from - Vector2(38, 38), Vector2(76, 76)))
		c.add_to_group("flying")
		c.scale = Vector2.ONE * 0.3
		var a := TAU * i / n
		var tw := c.create_tween()
		tw.tween_interval(i * 0.13)
		tw.tween_property(c, "position", c.position + Vector2(cos(a) * 100, sin(a) * 70), 0.32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tw.parallel().tween_property(c, "scale", Vector2.ONE * 1.4, 0.32)
		tw.tween_property(c, "position", coins.position, 0.58).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(c, "scale", Vector2.ONE * 0.85, 0.58)
		tw.tween_callback(func():
			c.queue_free()
			count(shown + 1)
			pulse(1.14)
			landed.emit(i))


## Take away anything still in the air, as when Back is pressed
func stop_flying():
	for c in root.get_children():
		if c.is_in_group("flying"):
			c.queue_free()


# ---------------------------------------------------------------- the show

func lit(n: int):
	for i in 3:
		lamps[i].visible = i < n
		lamps[i].scale = Vector2.ONE


func light(i: int):
	var l: TextureRect = lamps[i]
	l.visible = true
	l.scale = Vector2.ONE * 0.01
	l.rotation = -PI / 2
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE * 2.3, 0.42).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "rotation", 0.2, 0.42)
	tw.tween_property(l, "scale", Vector2.ONE, 0.28)
	tw.parallel().tween_property(l, "rotation", 0.0, 0.28)


## The three words of the show, each on a card, hidden until show_card
func deal_cards(words: Array):
	for c in cards.get_children():
		c.queue_free()
	for i in words.size():
		var c := Panel.new()
		c.position = Vector2(376 + i * 403, 552)
		c.size = Vector2(362, 330)
		c.pivot_offset = c.size / 2
		c.add_theme_stylebox_override("panel", plate(CREAM, INK, 7, 34, 9))
		c.visible = false
		cards.add_child(c)
		if words[i] in Pictures.PLAIN:
			_written(c, words[i], Rect2(22, 40, 318, 236), 150)
			continue
		image(c, Pictures.word(words[i]), Rect2(72, 10, 218, 170))
		text(c, words[i], abc, 108, Rect2(0, 146, 362, 150), INK)


## A word with no picture, written big between two lines, as on writing paper
func _written(into: Control, w: String, at: Rect2, most: int):
	var size := most
	while abc.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > at.size.x - 16:
		size -= 2
	var base := at.position.y + at.size.y * 0.5 + most * 0.27
	for l in [[base, 4.0, Color("6fa3b5")], [base - size * 0.53, 3.0, Color("6fa3b5", 0.5)]]:
		var r := ColorRect.new()
		r.color = l[2]
		r.position = Vector2(at.position.x, l[0])
		r.size = Vector2(at.size.x, l[1])
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		into.add_child(r)
	var t := text(into, w, abc, size, Rect2(at.position.x, base - abc.get_ascent(size), at.size.x, abc.get_height(size)), INK)
	t.vertical_alignment = VERTICAL_ALIGNMENT_TOP


func show_card(i: int):
	var c: Control = cards.get_child(i)
	c.visible = true
	c.scale = Vector2.ONE * 0.3
	c.create_tween().tween_property(c, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Draw everything once, out of sight behind the intro, so nothing has to be got ready in the middle of play
func warm(on: bool):
	if not on:
		for n in root.get_children():
			if n.has_meta("warm"):
				n.queue_free()
		return
	var i := 0
	for w in Pictures.WORDS:
		if w in Pictures.PLAIN:
			for big in [[Rect2(10, 8, 150, 116), 84], [Rect2(22, 40, 318, 236), 150]]:
				var c := Control.new()
				c.set_meta("warm", 1)
				root.add_child(c)
				_written(c, w, big[0], big[1])
			continue
		image(root, Pictures.word(w), Rect2(i * 40, 0, 40, 40)).set_meta("warm", 1)
		i += 1
	for j in Jobs.JOBS:
		text(root, j[0], abc, Sentence.fit(abc, j[0]), Rect2(0, 300, 1920, 200), INK).set_meta("warm", 1)
	for l in [["Let's spell! Jump! Press OK to jump! Tap to You spelled %s" % "abcdefghijklmnopqrstuvwxyz", 150, loud, 34], ["Press OK to jump! Tap", 120, loud, 34], ["You spelled %s!" % "abcdefghijklmnopqrstuvwxyz", 130, loud, 34],
			["Buy 0123456789", 76, loud, 0], ["abcdefghijklmnopqrstuvwxyz", 104, abc, 0], ["abcdefghijklmnopqrstuvwxyz", 112, abc, 0], ["0123456789", 54, loud, 0]]:
		text(root, l[0], l[2], l[1], Rect2(0, 100, 1920, 200), CREAM, l[3]).set_meta("warm", 1)


func wipe():
	for i in slots.size():
		fill(i, "")
	mark(0)


func set_word(w: String):
	picture.texture = Pictures.word(w)
	for c in flash.get_children():
		c.free()
	if w in Pictures.PLAIN:
		_written(flash, w, Rect2(10, 8, 150, 116), 84)
	# as many slots as letters, with the board in the middle of the screen
	for i in slots.size():
		slots[i][0].visible = i < w.length()
	board.size.x = 234 + w.length() * 142
	board.position.x = (screen.size.x - board.size.x) / 2
	prog.position.x = (board.size.x - prog.size.x) / 2
	wipe()


func fill(i: int, ch: String):
	var s: Panel = slots[i][0]
	slots[i][1].text = ch
	if ch.is_empty():
		s.add_theme_stylebox_override("panel", plate(Color("1d1410"), Color("77604f"), 6, 24, 0))
	else:
		s.add_theme_stylebox_override("panel", plate(CREAM, Color("e2cd9c"), 6, 24, 0))
		s.scale = Vector2(1.35, 0.7)
		create_tween().tween_property(s, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Which empty slot is next
func mark(i: int):
	if i < slots.size():
		slots[i][0].add_theme_stylebox_override("panel", plate(Color("1d1410"), MUST, 8, 24, 0))


## A caught letter flies from where it was up to its slot
func fly(ch: String, from: Vector2, i: int, done: Callable):
	var t := Panel.new()
	t.add_to_group("flying")
	t.size = Vector2(130, 132)
	t.pivot_offset = t.size / 2
	t.add_theme_stylebox_override("panel", plate(CREAM, Color("e2cd9c"), 6, 24, 6))
	text(t, ch, abc, 104, Rect2(0, -28, 130, 140), INK)
	root.add_child(t)
	from -= t.size / 2
	t.position = from
	t.scale = Vector2.ONE * 0.75
	var to: Vector2 = board.position + slots[i][0].position
	var tw := t.create_tween()
	tw.tween_property(t, "position", from + Vector2(0, -70), 0.33).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_property(t, "scale", Vector2.ONE * 1.5, 0.33).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(t, "position", to, 0.62).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(t, "scale", Vector2.ONE, 0.62)
	tw.parallel().tween_property(t, "rotation", TAU, 0.62).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_callback(func():
		t.queue_free()
		fill(i, ch)
		done.call())


## Bring a board down from above
func slide(what: Control):
	what.position.y = -280.0
	what.create_tween().tween_property(what, "position:y", 0.0, 0.7).set_delay(0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func pop(words: String, hold := 1.8, size := 150):
	caption.text = words
	caption.add_theme_font_size_override("font_size", size)
	caption.scale = Vector2(0.4, 1.5)
	caption.modulate.a = 1.0
	if caption.has_meta("tw") and caption.get_meta("tw").is_valid():
		caption.get_meta("tw").kill()
	var tw := caption.create_tween()
	caption.set_meta("tw", tw)
	tw.tween_property(caption, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if hold > 0.0:
		tw.tween_interval(hold)
		tw.tween_property(caption, "modulate:a", 0.0, 0.3)


func unpop():
	if caption.has_meta("tw") and caption.get_meta("tw").is_valid():
		caption.get_meta("tw").kill()
	caption.modulate.a = 0.0


func nudge_slot(i: int):
	var s: Panel = slots[i][0]
	var tw := s.create_tween()
	tw.tween_property(s, "scale", Vector2.ONE * 1.14, 0.2)
	tw.tween_property(s, "scale", Vector2.ONE, 0.25)
