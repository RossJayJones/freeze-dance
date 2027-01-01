extends Control
## The grown-ups' screen: settings on the left; on the right every voyage, to start any of them, and anything that's wrong
## with levels.md. There's a lot to read here and it's not for the child, so it's plain.

const UI := preload("res://scripts/ui.gd")
const Map := preload("res://scripts/chart_map.gd")
const Sound := preload("res://scripts/sound.gd")
const S := UI.S
const Levels := preload("res://scripts/levels.gd")
const GAP := 12.0

var game: Node
var back: Panel
var small := false                       # a phone: bigger words, and 9 mm for every button
var tiny := 26.0                         # the size of the small print
var head: Label
var info: Label
var left: Control
var frame: Panel
var inner := Control.new()
var items := [[], []]                    # [{panel, words, small, act, kind}]
var col := 1
var at := [0, 0]
var armed := -99.0                       # when Start again was pressed the first time
var says := ""
var tall := 0.0                          # how long the list on the right is
var grabbed := -1.0
var moved := false


func _init(g: Node):
	game = g
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2(1920, 1080)
	back = UI.box(self, UI.rect(-10, -10, 1620, 920), UI.plate(Color("24504f"), Color.TRANSPARENT, 0, 0))
	left = Control.new()
	left.position = Vector2(50, 36) * S
	left.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(left)
	head = UI.text(left, "Grown-ups", 64, UI.rect(0, 0, 450, 70), UI.CREAM, true, null, HORIZONTAL_ALIGNMENT_LEFT)
	info = _small("", 26, Color("e6f3f0"))
	left.add_child(info)
	frame = UI.box(self, UI.rect(650, 36, 900, 828), UI.plate(Color("1d4342"), Color.TRANSPARENT, 0, 24))
	frame.clip_contents = true
	inner.mouse_filter = MOUSE_FILTER_IGNORE
	frame.add_child(inner)


func spread(all: Rect2):
	back.position = all.position - Vector2(12, 12)
	back.size = all.size + Vector2(24, 24)
	if small != game.screen.small:
		small = game.screen.small
		tiny = 34.0 if small else 26.0
		info.add_theme_font_size_override("font_size", roundi((30.0 if small else 26.0) * S))
		if items[1]:
			fill()


func _small(words: String, size_: float, colour: Color) -> Label:
	var l := UI.text(self, words, size_, Rect2(), colour, false, UI.reading(false), HORIZONTAL_ALIGNMENT_LEFT)
	remove_child(l)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", -int(size_ * S * 0.28))
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	return l


func open():
	armed = -99.0
	says = ""
	col = 1
	var o := []
	for s in game.LV.seas:
		o += s.ks
	at = [0, maxi(0, o.find(game.cur))]
	inner.position.y = 0
	fill()


## A thing to press, or a note. Returns how tall it is.
func _item(into: Control, y: float, wide: float, words: String, more: String, kind: String, act = null, tag := "", x := 0.0) -> float:
	var p := UI.box(into, UI.rect(x, y, wide, 60), StyleBoxFlat.new())
	var h := 12.0
	var pad := 12.0 if wide < 200 else 24.0
	var out := {panel = p, act = act, kind = kind, words = null, small = null, tag = null}
	if words:
		out.words = UI.text(p, words, 42 if small else 36, UI.rect(pad, h, wide - 2 * pad, 50 if small else 44), UI.CREAM, false, null, HORIZONTAL_ALIGNMENT_LEFT)
		if tag:
			var w := UI.bold().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi((42 if small else 36) * S)).x / S
			out.tag = UI.text(p, tag, 27, UI.rect(24 + w + 16, h + 3, 260, 44), Color("f6d36b"), false, null, HORIZONTAL_ALIGNMENT_LEFT)
		h += 52 if small else 46
	if more:
		var l := _small(more, tiny, UI.CREAM)
		l.position = Vector2(pad, h) * S
		l.size.x = (wide - 2 * pad) * S
		p.add_child(l)
		l.set_deferred("size", Vector2((wide - 2 * pad) * S, 0))      # it knows only now that it may wrap
		var lines := UI.reading(false).get_multiline_string_size(more, HORIZONTAL_ALIGNMENT_LEFT, (wide - 2 * pad) * S, roundi(tiny * S), -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE)
		h += lines.y / S * 0.84 + 4
		out.small = l
	h += 12
	if game.screen.hand and act != null:  # enough for a finger
		h = maxf(h, 9.4 * game.screen.mm / S / game.hud.pages.parent.scale.x)
	p.size.y = h * S
	items[0 if into == left else 1].append(out)
	return h


func fill():
	var LV: Dictionary = game.LV
	var s = game.save
	for side in items:
		for i in side:
			i.panel.queue_free()
	items = [[], []]
	for c in inner.get_children():
		c.queue_free()
	var src: String = {github = "GitHub", saved = "the saved copy of the GitHub file", emergency = "the one voyage built into the game"}.get(LV.src, "the file built into the app")
	var fin: int = LV.voyages.filter(func(v): return s.done.has(v.title)).size()
	var when := ""
	if LV.at > 0:
		var d := Time.get_datetime_dict_from_unix_time(int(LV.at) + Time.get_time_zone_from_system().bias * 60)
		when = ", fetched %d %s, %02d:%02d" % [d.day, ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][d.month - 1], d.hour, d.minute]
	info.text = "Levels from %s%s.%s\n%d of %d voyages can be played.\nFinished %d of %d voyages. Coins: %d." % [src, when, "\n" + game.note if game.note else "", LV.voyages.size(), LV.total, fin, LV.voyages.size(), s.coins]
	if small:                            # the voyages are all listed beside it
		info.text = "Levels from %s%s.%s\nFinished %d of %d voyages. Coins: %d." % [src, when, "\n" + game.note if game.note else "", fin, LV.total, s.coins]
	var top := 78.0
	if game.screen.hand:                 # clear of the way back
		top = maxf(top, game.hud.on_page(game.hud.back.position + game.hud.back.size).y - left.position.y / S + 4)
	info.position = Vector2(0, top) * S
	info.size.x = 560 * S
	var lines := UI.reading(false).get_multiline_string_size(info.text, HORIZONTAL_ALIGNMENT_LEFT, 560 * S, roundi((30.0 if small else 26.0) * S), -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE)
	var y := top + lines.y / S * 0.84 + 16
	var arm: bool = game.clock - armed < 8.0
	y += _item(left, y, 560, "Check for new levels", game.check_says, "", "check") + GAP
	if small:                            # three beside each other
		var three := [["Music", s.music.capitalize(), "music"], ["Sharks", "Top-down" if s.shark == "a" else "Fin", "shark"]]
		if game.sound.all.has("band_jolly_parrot"):
			three.insert(1, ["Tunes", "Band" if s.tunes == "band" else "First", "tunes"])
		var w := (560.0 - GAP * (three.size() - 1)) / three.size()
		var h := 0.0
		for i in three.size():
			h = _item(left, y, w, three[i][0], three[i][1], "", three[i][2], "", i * (w + GAP))
		y += h + GAP
	else:
		y += _item(left, y, 560, "Music: " + s.music.capitalize(), "", "", "music") + GAP
		if game.sound.all.has("band_jolly_parrot"):
			y += _item(left, y, 560, "Tunes: " + ("Band" if s.tunes == "band" else "First version"), "", "", "tunes") + GAP
		y += _item(left, y, 560, "Sharks: " + ("Top-down" if s.shark == "a" else "Fin"), "", "", "shark") + GAP
	y += _item(left, y, 560, game.ok_or("Sure? Press OK again", "Sure? Tap again") if arm else "Start again",
		"Clears %d finished voyage%s, %d coin%s and the ship. Move away to keep them." % [fin, "" if fin == 1 else "s", s.coins, "" if s.coins == 1 else "s"] if arm else (says if says else "Clears progress, coins and the ship."), "arm" if arm else "", "reset") + GAP
	if not small:                        # the button in the corner does that
		y += _item(left, y, 560, "Back to the title", "", "", "done")
	left.scale = Vector2.ONE * minf(1.0, 836.0 / y)      # a long message makes it all a little smaller
	# the right: the voyages, sea by sea, and then the problems
	var next := Map.next_up(LV, game.cur, s.done)
	inner.scale = Vector2.ONE
	y = 14.0
	UI.text(inner, "Voyages", 44, UI.rect(20, y, 600, 54), UI.CREAM, true, null, HORIZONTAL_ALIGNMENT_LEFT)
	y += 66
	var many: bool = LV.seas.size() > 1 or LV.seas[0].name != Levels.SEA0
	var list := Control.new()
	list.position.x = 20 * S
	list.mouse_filter = MOUSE_FILTER_IGNORE
	inner.add_child(list)
	for sea in LV.seas:
		if many:
			UI.text(list, sea.name, 30, UI.rect(6, y, 700, 40), Color("f6d36b"), false, null, HORIZONTAL_ALIGNMENT_LEFT)
			y += 46
		for k in sea.ks:
			var v: Dictionary = LV.voyages[k]
			var done: bool = s.done.has(v.title)
			var h := _item(list, y, 860, "%d. %s" % [k + 1, v.title], v.clues[0].text, "", k, "next up" if k == next else "")
			if done:
				UI.image(items[1][-1].panel, game.hud.Pictures.icon("tick") if game.hud else null, UI.rect(800, 14, 40, 40))
			y += h + GAP
	y += 6
	UI.text(list, "Problems in levels.md", 44, UI.rect(0, y, 800, 54), UI.CREAM, true, null, HORIZONTAL_ALIGNMENT_LEFT)
	y += 66
	var bad: Array = game.problems()
	for p in bad:
		y += _item(list, y, 860, "", p, "bad") + GAP
	if bad.is_empty():
		y += _item(list, y, 860, "", "None. Every voyage is fine.", "good") + GAP
	tall = y + 10
	for c in 2:
		at[c] = clampi(at[c], 0, items[c].size() - 1)
	mark()


func mark():
	for c in 2:
		for i in items[c].size():
			var it: Dictionary = items[c][i]
			var f: bool = c == col and i == at[c]
			var fill_ := UI.CREAM if f else Color({"bad": "6b3f2a", "good": "3e6b4a", "arm": "8a2f22"}.get(it.kind, "2f6f70"))
			if f and it.kind == "arm":
				fill_ = UI.RED
			it.panel.add_theme_stylebox_override("panel", UI.plate(fill_, UI.MUST if f else Color.TRANSPARENT, 5 if f else 0, 18, 0, 7 if f else 0, Color(UI.MUST, 0.55)))
			for l in [it.words, it.small]:
				if l:
					l.add_theme_color_override("font_color", UI.INK if f and it.kind != "arm" else UI.CREAM)
			if it.tag:
				it.tag.add_theme_color_override("font_color", UI.RED if f else Color("f6d36b"))
	if col == 1:
		var p: Panel = items[1][at[1]].panel
		var top: float = p.position.y / S
		var end := top + p.size.y / S
		var y: float = -inner.position.y / S
		if at[1] == 0:
			y = 0
		elif top - 70 < y:
			y = top - 70
		elif end + 30 > y + 828:
			y = end + 30 - 828
		_scroll(y)


func _scroll(y: float):
	inner.position.y = -clampf(y, 0, maxf(0, tall - 828)) * S


func scroll_by(d: float):
	_scroll(-inner.position.y / S + d)


func _disarm():
	if armed > 0.0:
		armed = -99.0
		fill()
	else:
		mark()


func arrow(w: String):
	if w in ["U", "D"]:
		var n := clampi(at[col] + (-1 if w == "U" else 1), 0, items[col].size() - 1)
		if n != at[col]:
			at[col] = n
			game.sound.play("tick")
			says = ""
			_disarm()
	else:
		var c := 0 if w == "L" else 1
		if c != col:
			col = c
			game.sound.play("tick")
			_disarm()


func ok():
	var it: Dictionary = items[col][at[col]]
	var s = game.save
	if it.act == null:
		return
	if it.act is int:
		game.sound.play("pop")
		game.start_voyage(it.act)
		return
	if it.act != "reset":
		armed = -99.0
	match it.act:
		"check":
			game.sound.play("tick")
			game.check_levels()
		"music":
			var v: Array = s.VOLUMES
			s.music = v[(v.find(s.music) + 1) % v.size()]
			game.sound.volume = s.music
			game.sound.play("tick")
			s.write()
		"tunes":
			s.tunes = "first" if s.tunes == "band" else "band"
			game.sound.tunes = s.tunes
			game.sound.play("tick")
			s.write()
		"shark":
			s.shark = "b" if s.shark == "a" else "a"
			game.sound.play("tick")
			s.write()
		"reset":
			# the second press must be meant: not a bounce straight after the first, and within 8 seconds
			if game.clock - armed < 8.0:
				if game.clock - armed > 0.7:
					armed = -99.0
					s.wipe()
					game.V = {}
					game.set_up(0)
					says = "Done. Everything starts again."
					game.sound.play("bump")
			else:
				armed = game.clock
				says = ""
				game.sound.play("tick")
		"done":
			game.to_title()
			return
	fill()


func _process(_dt: float):
	if armed > 0.0 and is_visible_in_tree() and game.clock - armed >= 8.0:
		armed = -99.0
		fill()


# ---------------------------------------------------------------- a mouse or a finger: drag the list, or tap something

func grab(p: Vector2):
	grabbed = p.y if frame.get_rect().has_point(p * S) else -1.0
	moved = false


func drag(p: Vector2, down: bool):
	if down and grabbed >= 0.0:
		if absf(p.y - grabbed) > maxf(10, 2.5 * game.screen.mm / S if game.screen.hand else 0.0) or moved:
			moved = true
			scroll_by(grabbed - p.y)
			grabbed = p.y


func tap(p: Vector2):
	grabbed = -1.0
	if moved:
		moved = false
		return
	for c in 2:
		for i in items[c].size():
			var it: Dictionary = items[c][i]
			if it.act != null and it.panel.get_global_rect().has_point(game.hud.pages.parent.get_global_transform() * (p * S)) and (c == 0 or frame.get_rect().has_point(p * S)):
				col = c
				at[c] = i
				mark()
				ok()
				return
