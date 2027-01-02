extends Control
## The stunt jobs' sentence, on a board across the top of the screen. In help, one word at a time is picked out, and each
## letter lights up as it's sounded.

const Pictures := preload("res://scripts/pictures.gd")
const INK := Color("2b1d16")
const CREAM := Color("fbf0d6")
const MUST := Color("f0b32e")
const DARK := Color("35231f")
const RED := Color("cf4a2f")
const WIDE := 1040.0                    # as wide as the words may be: the coins are to the left

var hud: CanvasLayer
var board := Panel.new()
var card := Panel.new()
var pick := Panel.new()                 # behind the word that's picked
var words := []                         # each: {rect, letters: [Label]}
var badge := Panel.new()                # OK, and an ear: how to get help
var ok: Label
var ear: TextureRect
var tick: TextureRect
var ways := []                          # an arrow at each end, while help is open
var lamps := []
var strip := Panel.new()


func _ready():
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(board)
	board.add_child(strip)
	board.add_child(card)
	card.add_child(pick)
	board.add_child(badge)
	ok = hud.text(badge, "OK", hud.loud, 46, Rect2(0, 6, 116, 52), INK)
	ear = hud.image(badge, Pictures.icon("ear"), Rect2(24, 54, 68, 68))
	tick = hud.image(board, Pictures.icon("tick"), Rect2(0, 0, 104, 104))
	for s in 2:
		var a := Polygon2D.new()
		var d := -1.0 if s == 0 else 1.0
		a.polygon = PackedVector2Array([Vector2(0, -26), Vector2(26 * d, 0), Vector2(0, 26)])
		a.color = MUST
		board.add_child(a)
		ways.append(a)


## As big as there's room for
static func fit(f: Font, line: String) -> int:
	var s := 118
	while f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x > WIDE:
		s -= 2
	return s


## Put up a sentence, with so many of the show's jobs done
func write(line: String, done: int, of: int):
	for w in words:
		for l in w.letters:
			l.free()
	words.clear()
	var f: Font = hud.abc
	var s := fit(f, line)
	var long := f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	card.position = Vector2(20, 18)
	card.size = Vector2(long + 72, 140)
	board.size = Vector2(card.size.x + 176, 176)
	board.add_theme_stylebox_override("panel", hud.plate(DARK, MUST, 9, 34))
	badge.position = Vector2(card.size.x + 38, 20)
	badge.size = Vector2(116, 136)
	tick.position = badge.position + Vector2(6, 16)
	ways[0].position = Vector2(-14, 88)
	ways[1].position = Vector2(board.size.x + 14, 88)
	# every letter is a label of its own, so that it can light up
	var x := 36.0
	var y := 74.0 - f.get_height(s) / 2.0 - 4.0
	for part in line.split(" "):
		var w := {letters = [], rect = Rect2(x - 12, 10, f.get_string_size(part.rstrip(".!"), HORIZONTAL_ALIGNMENT_LEFT, -1, s).x + 24, 120)}
		for i in part.length():
			var at := f.get_string_size(part.left(i), HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
			var wide := f.get_string_size(part[i], HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
			var l: Label = hud.text(card, part[i], f, s, Rect2(x + at, y, wide, f.get_height(s)), INK)
			l.pivot_offset = l.size / 2
			w.letters.append(l)
		words.append(w)
		x += f.get_string_size(part + " ", HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	strip.size = Vector2(of * 44 + 24, 50)
	strip.position = Vector2((board.size.x - strip.size.x) / 2, 170)
	strip.add_theme_stylebox_override("panel", hud.plate(DARK, MUST, 6, 20, 5))
	for l in lamps:
		l.free()
	lamps.clear()
	for i in of:
		lamps.append(hud.image(strip, Pictures.icon("lamp" if i < done else "lamp_off"), Rect2(14 + i * 44, 5, 40, 40)))
	won(false)
	choose(-1)
	arrange()


## In the middle, as big as fits beside the coins. A phone has it larger, to be read at arm's length.
func arrange():
	size = hud.screen.size
	var k := 1.0
	var x := (size.x - board.size.x) / 2
	if hud.screen.hand:
		var from: float = hud.corner() + 24.0
		var to: float = size.x - maxf(hud.screen.cut[2], 24.0) - 14.0
		k = minf(1.12 if hud.screen.small else 1.0, (to - from) / board.size.x)
		x = clampf((size.x - board.size.x * k) / 2, from, to - board.size.x * k)
	board.scale = Vector2.ONE * k
	board.position = Vector2(x, hud.top)
	using()


## With a finger there's no OK to press, only the ear to tap
func using():
	ok.visible = not hud.tapping
	ear.position = Vector2(14, 24) if hud.tapping else Vector2(24, 54)
	ear.size = Vector2(88, 88) if hud.tapping else Vector2(68, 68)


## It's done: the board turns gold, with a tick
func won(yes := true):
	card.add_theme_stylebox_override("panel", hud.plate(Color("ffd668") if yes else CREAM, INK, 0, 18, 0))
	badge.visible = not yes
	tick.visible = yes


func light(i: int):
	if i < lamps.size():
		lamps[i].texture = Pictures.icon("lamp")
		lamps[i].scale = Vector2.ONE * 2.4
		lamps[i].create_tween().tween_property(lamps[i], "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Pick out a word for help, or none with -1
func choose(i: int):
	pick.visible = i >= 0
	for k in 2:
		ways[k].visible = i >= 0
	badge.add_theme_stylebox_override("panel", hud.plate(MUST if i >= 0 else CREAM, INK, 0, 18, 0))
	for w in words:
		for l in w.letters:
			l.add_theme_color_override("font_color", INK)
	if i < 0:
		return
	pick.position = words[i].rect.position
	pick.size = words[i].rect.size
	pick.add_theme_stylebox_override("panel", hud.plate(Color("ffe08a"), MUST, 8, 22, 0))


## A little jump, to say look here
func nudge():
	card.pivot_offset = card.size / 2
	var tw := card.create_tween()
	tw.tween_property(card, "scale", Vector2.ONE * 1.05, 0.2)
	tw.tween_property(card, "scale", Vector2.ONE, 0.25)


## Light one letter of a word, or all of it with -1
func sound(w: int, i: int):
	var ls: Array = words[w].letters
	for k in ls.size():
		var on: bool = (k == i or i < 0) and not ls[k].text in ".!"
		ls[k].add_theme_color_override("font_color", RED if on else INK)
		if on:
			var tw: Tween = ls[k].create_tween()
			ls[k].scale = Vector2.ONE * 1.18
			tw.tween_property(ls[k], "scale", Vector2.ONE, 0.4)


## Is a mouse or a finger on the board?
func on(at: Vector2) -> bool:
	return is_visible_in_tree() and Rect2(Vector2.ZERO, board.size + Vector2(0, 40)).has_point(_in(at))


func _in(at: Vector2) -> Vector2:
	return board.get_global_transform().affine_inverse() * at


## Which word that is, or -1 if it's the ear. Anywhere above or below a word will do, and a gap is the nearer word's.
func hit(at: Vector2) -> int:
	var p := _in(at) - card.position
	if p.x > card.size.x + 8:
		return -1
	var best := 0
	for i in words.size():
		var far := func(k: int) -> float: return maxf(0.0, maxf(words[k].rect.position.x - p.x, p.x - words[k].rect.end.x))
		if far.call(i) < far.call(best):
			best = i
	return best
