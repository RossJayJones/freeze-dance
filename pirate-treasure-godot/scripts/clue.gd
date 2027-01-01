extends Control
## The clue: an old map along the bottom of the screen that unrolls with the words on it. The words are flat, still and at the
## screen's own sharpness, with nothing drawn behind the letters but plain paper, because reading them is the game.

const UI := preload("res://scripts/ui.gd")
const Fit := preload("res://scripts/clue_fit.gd")
const Levels := preload("res://scripts/levels.gd")
const S := UI.S

var paper := TextureRect.new()
var paint := Control.new()               # painted into a picture once for each clue: it's a hundred separate strokes
var paint_vp := SubViewport.new()
var roll := Control.new()
var page := Control.new()                # the words
var font: Font
var rows := []
var words := []                          # {word, punct, low, kind, gs}, in a line
var plan := {}
var grow := 0.0
var on := -1                             # the word that's picked
var lift := []                           # how far each word's card is up, 0..1
var lit := []                            # and each group of its letters
var lit_to := []
var tilt := 0.0                          # the yellow bar's wiggle
# its shape: how wide and high the map is, where its top is, and where the words go. These are a TV's; see place().
var wide := 1600.0
var high := 210.0
var top := 690.0
var left := 210.0
var room := Fit.WIDE
var big := 0.0                           # the biggest the words may be, or 0 for a TV's sizes
var compass := 1500.0                    # where that is, or 0 for none
var said := ["", {}]


func _init():
	mouse_filter = MOUSE_FILTER_IGNORE
	font = UI.reading()
	for c in [paper, page, roll]:
		c.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(c)
	paint.draw.connect(_paper)
	paint_vp.transparent_bg = true
	paint_vp.disable_3d = true
	paint_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	paint_vp.add_child(paint)
	add_child(paint_vp)
	paper.texture = paint_vp.get_texture()
	var over := CanvasItemMaterial.new()
	over.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	paper.material = over
	roll.draw.connect(_roll)
	page.draw.connect(_page)
	roll.visible = false
	visible = false
	_place(0.0)


## Another shape of screen. What it says is set again to fit.
func place(wide_: float, high_: float, top_: float, left_: float, room_: float, big_: float, compass_: float):
	wide = wide_
	high = high_
	top = top_
	left = left_
	room = room_
	big = big_
	compass = compass_
	position = Vector2.ZERO
	_place(0.0)
	if said[0]:
		var was := on
		set_words(said[0], said[1])
		if was >= 0:
			pick(was)


func _place(g: float):
	if g != grow or position == Vector2.ZERO:
		grow = g
		page.pivot_offset = Vector2(left + room / 2, high / 2) * S
		paper.pivot_offset = Vector2(24, high / 2) * S
		position = Vector2(0, (top - g) * S)
		size = Vector2(wide, high + g) * S
		paint_vp.size = Vector2i(int(wide * S), int((high + g) * S) + 12)
		paper.size = paint_vp.size
		paint.queue_redraw()
		paint_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		roll.queue_redraw()


func set_words(text: String, special: Dictionary):
	said = [text, special]
	rows = Levels.words_of(text, special)
	words = []
	for r in rows:
		words += r
	plan = Fit.fit(rows, font, Vector2(room, high - 6), big)
	on = -1
	lift = words.map(func(_w): return 0.0)
	lit = words.map(func(w): return w.gs.map(func(_g): return 0.0))
	lit_to = lit.duplicate(true)
	_place(plan.grow)
	page.queue_redraw()


# ---------------------------------------------------------------- the paper

func _paper():
	var k := (high + grow) / 210.0
	var far := wide - 1600.0             # how much further off the right edge is than on a TV
	var x := RandomNumberGenerator.new()
	x.seed = 11
	var pts := PackedVector2Array()
	var put := func(px: float, py: float): pts.append(Vector2(px, py * k) * S)
	for i in range(24, int(1576 + far), 34):
		put.call(i, 14 + x.randf() * 10)
	for i in range(24, 196, 30):
		put.call(1572 + far + x.randf() * 8, i)
	for i in range(int(1576 + far), 24, -34):
		put.call(i, 192 + x.randf() * 10)
	for i in range(196, 24, -30):
		put.call(20 + x.randf() * 8, i)
	var ring := pts.duplicate()
	ring.append(pts[0])
	ring.append(pts[1])
	var soft := PackedVector2Array(Array(pts).map(func(p): return p + Vector2(6, 9) * S))
	paint.draw_colored_polygon(soft, Color("1f4a50", 0.35))
	paint.draw_polyline(ring, Color("6b4a2e"), 14 * S, true)
	paint.draw_colored_polygon(pts, UI.PAPER)
	paint.draw_polyline(ring, Color("c49a5e"), 7 * S, true)
	# stains and folds, well away from the words
	for e in [[90, 60, 62, 24], [1470 + far, 178, 84, 14]]:
		paint.draw_colored_polygon(UI.ellipse(Vector2(e[0], e[1] * k) * S, e[2] * S, e[3] * S), Color("e0c58b"))
	var ink := UI.PAPER.lerp(Color("8b6a44"), 0.6)
	# little waves under the parrot's perch
	for d in ["M48 176q12-10 24 0q12-10 24 0q12-10 24 0q12-10 24 0", "M70 190q12-10 24 0q12-10 24 0"]:
		for l in UI.path(d, Vector2(0, 210 * k - 210) * S, S):
			paint.draw_polyline(l, ink, 3 * S, true)
	# a compass, and a trail to a little X
	if compass <= 0.0:
		return
	far = compass - 1500.0
	var c := Vector2(compass, 105 * k) * S
	paint.draw_arc(c, 40 * S, 0, TAU, 48, ink, 3 * S, true)
	UI.dashes(paint, UI.ellipse(c, 30 * S, 30 * S), [4 * S, 5 * S], ink, 1.6 * S, true)
	for p in [["M0-52L9 0L0 52L-9 0Z", "d3b070"], ["M-52 0L0 9L52 0L0-9Z", "dcc084"]]:
		for l in UI.path(p[0], c, S):
			UI.shape(paint, l.slice(0, l.size() - 1), Color(p[1]), ink, 2.5 * S)
	paint.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -52) * S, c + Vector2(9, 0) * S, c + Vector2(-9, 0) * S]), Color("c4785a"))
	for l in UI.path("M1412 178Q1436 146 1424 118", Vector2(far, high - 210) * S, S):
		UI.dashes(paint, l, [4 * S, 9 * S], ink, 4 * S)
	for d in [[Vector2(1404, 178), Vector2(1416, 190)], [Vector2(1416, 178), Vector2(1404, 190)]]:
		paint.draw_line((d[0] + Vector2(far, high - 210)) * S, (d[1] + Vector2(far, high - 210)) * S, Color("c4785a"), 4 * S, true)


func _roll():
	var h := (high - 20 + grow) * S
	var b := UI.plate(Color("e3c98f"), UI.INK, 3, 14)
	roll.draw_style_box(b, Rect2(17 * S, 10 * S, 40 * S, h))
	roll.draw_line(Vector2(28, 26) * S, Vector2(28 * S, h - 4 * S), Color("f3e3b8"), 6 * S)
	roll.draw_line(Vector2(46, 26) * S, Vector2(46 * S, h - 4 * S), Color("c49a5e"), 4 * S)
	UI.shape(roll, UI.ellipse(Vector2(37, 13) * S, 19 * S, 7 * S), Color("c49a5e"), UI.INK, 2.6 * S)


## Out along the bottom it goes, over 0.8 s
func unroll():
	visible = true
	page.modulate.a = 0.0
	roll.visible = true
	roll.modulate.a = 1.0
	paper.scale.x = 0.03
	var tw := UI.tween(self, "roll")
	tw.tween_property(paper, "scale:x", 1.0, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(roll, "position:x", (wide - 80.0) * S, 0.8).from(-10.0 * S).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(roll, "modulate:a", 0.0, 0.08)
	tw.tween_callback(func(): roll.visible = false)


func roll_up():
	page.modulate.a = 0.0
	var tw := UI.tween(self, "roll")
	tw.tween_property(paper, "scale:x", 0.03, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(hide)


func show_words():
	UI.tween(page).tween_property(page, "modulate:a", 1.0, 0.3)


func put_away():
	UI.still(self, "roll")
	UI.still(page)
	UI.still(page, "pulse")
	page.scale = Vector2.ONE
	roll.visible = false
	visible = false
	on = -1


## Look again: the words swell a little, twice, all together
func pulse():
	var tw := UI.tween(page, "pulse")
	for s in [1.05, 1.0, 1.05, 1.0]:
		tw.tween_property(page, "scale", Vector2.ONE * s, 0.27).set_trans(Tween.TRANS_SINE)


# ---------------------------------------------------------------- the words

func pick(i: int):
	on = i
	set_process(true)


func light(i: int, groups: Array):
	for g in lit_to[i].size():
		lit_to[i][g] = 1.0 if g in groups else 0.0
	set_process(true)


func dim():
	for w in lit_to:
		w.fill(0.0)
	set_process(true)


## The yellow bar under a special word dances when it's said
func wiggle():
	var tw := UI.tween(self, "wiggle")
	for t in [-2.0, 2.0, -1.0, 0.0]:
		tw.tween_method(func(v):
			tilt = v
			page.queue_redraw(), tilt, t, 0.17)


func _process(dt: float):
	var moving := false
	for i in words.size():
		var to := 1.0 if i == on else 0.0
		if lift[i] != to:
			lift[i] = move_toward(lift[i], to, dt / 0.18)
			moving = true
		for g in lit[i].size():
			if lit[i][g] != lit_to[i][g]:
				lit[i][g] = move_toward(lit[i][g], lit_to[i][g], dt / 0.15)
				moving = true
	if moving:
		page.queue_redraw()
	else:
		set_process(false)


func _page():
	if plan.is_empty():
		return
	for i in words.size():
		if i != on:
			_word(i)
	if on >= 0:
		_word(on)


func _word(i: int):
	var w: Dictionary = words[i]
	var p: Dictionary = plan.words[i]
	var up: float = lift[i]
	var s: float = plan.size
	var px := roundi(s * S)
	var o := Vector2(left, 6)
	var card := Rect2((p.at.position + o) * S, p.at.size * S)
	var mid := card.get_center()
	page.draw_set_transform(mid - mid * (1.0 + 0.08 * up) - Vector2(0, 10 * S * up), 0, Vector2.ONE * (1.0 + 0.08 * up))
	if up > 0.0:
		var ring := UI.plate(Color("fffaf0"), UI.MUST, 5, 18, 0, 9, Color(UI.MUST, 0.45))
		ring.bg_color.a = up
		ring.border_color.a = up
		page.draw_style_box(ring, card)
	if w.kind == "special":
		var bar := Rect2(card.position + Vector2(5 * S + 0.15 * px, card.size.y - 5 * S - 0.23 * px), Vector2(card.size.x - 10 * S - 0.3 * px, 0.18 * px))
		if tilt != 0.0 and i == on:
			bar = bar.grow_individual(absf(tilt) * 4, 0, absf(tilt) * 4, 0)
			bar.position.y += tilt * 2.0
		page.draw_style_box(UI.plate(Color("f2cd4f"), Color.TRANSPARENT, 0, 8), bar)
	var base: float = (p.mid + o.y) * S + (font.get_ascent(px) - font.get_descent(px)) / 2
	for g in w.gs.size():
		var at := Vector2((p.gs[g] + o.x) * S, base)
		var l: float = lit[i][g]
		if l > 0.0:
			var half := font.get_string_size(w.gs[g], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x / 2
			var big := roundi(px * (1.0 + 0.18 * l))
			var half2 := font.get_string_size(w.gs[g], HORIZONTAL_ALIGNMENT_LEFT, -1, big).x / 2
			page.draw_string(font, at + Vector2(half - half2, -4 * S * l), w.gs[g], HORIZONTAL_ALIGNMENT_LEFT, -1, big, UI.INK.lerp(UI.RED, l))
		else:
			page.draw_string(font, at, w.gs[g], HORIZONTAL_ALIGNMENT_LEFT, -1, px, UI.INK)
	page.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if w.punct:
		page.draw_string(font, Vector2((p.punct + o.x) * S, base), w.punct, HORIZONTAL_ALIGNMENT_LEFT, -1, px, UI.INK)


## Which word is under a place on the stage, or -1
func word_at(at: Vector2) -> int:
	if not visible or plan.is_empty():
		return -1
	for i in words.size():
		var r: Rect2 = plan.words[i].at
		if Rect2(r.position + Vector2(left, top + 6 - grow), r.size).grow(4).has_point(at):
			return i
	return -1


## The word nearest to a finger that missed by a little
func word_near(at: Vector2, by: float) -> int:
	var best := -1
	if visible and not plan.is_empty():
		for i in words.size():
			var r := Rect2(plan.words[i].at.position + Vector2(left, top + 6 - grow), plan.words[i].at.size)
			var d := at.distance_to(at.clamp(r.position, r.end))
			if d < by:
				by = d
				best = i
	return best


func over(at: Vector2) -> bool:
	return visible and at.y > top + 10 - grow


## The top of a word, on the stage
func top_of(i: int) -> Vector2:
	var r: Rect2 = plan.words[i].at
	return Vector2(left + r.get_center().x, top + 6 - grow + r.position.y)
