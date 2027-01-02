extends Control
## The garage's shelf: a row for each part of the truck, three in view at a time, and the name and price of the thing in focus.

const Looks := preload("res://scripts/looks.gd")
const Pictures := preload("res://scripts/pictures.gd")
const INK := Color("2b1d16")
const CREAM := Color("fbf0d6")
const MUST := Color("f0b32e")

var hud: CanvasLayer
var save: RefCounted
var items := []                  # a row for each part: [panel, tag, tag's text, tick]
var title: Label
var cost: Label
var cost_icon: TextureRect
var note: Label
var board := Panel.new()
var bar := Panel.new()            # how near the coins are to the price
var fill := Panel.new()
var more := []                    # the arrows that say there are rows above and below
var full: StyleBoxFlat
var filling: StyleBoxFlat
var bench := Panel.new()
var seen := 3                     # how many rows show
var first := 0                    # and the top one
var top := 692.0                  # where that is, and how far apart they are
var pitch := 128.0
var slip := 0.0                   # a row on its way up or down
var buy := Panel.new()            # a button for a finger, so that nothing is bought by tapping a thing twice
var buy_text: Label
var buy_cost: Label
var buy_coin: TextureRect
var key_first := true             # the row in focus decides which ones show


func _ready():
	bench.add_theme_stylebox_override("panel", hud.plate(Color("33231eee"), MUST, 8, 0, 0))
	add_child(bench)
	for r in Looks.SHOP.size():
		var row := []
		var n: int = Looks.SHOP[r][1].size()
		for c in n:
			var item: Array = Looks.SHOP[r][1][c]
			var p := Panel.new()
			add_child(p)
			var pic: TextureRect = hud.image(p, Pictures.icon("%s_%s" % [Looks.SHOP[r][0], item[0]]), Rect2(10, 7, 144, 94))
			var tag := Panel.new()
			var wide: float = 50.0 + hud.loud.get_string_size(str(item[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
			tag.size = Vector2(maxf(86, wide), 44)
			tag.add_theme_stylebox_override("panel", hud.plate(INK, INK, 0, 22, 0))
			p.add_child(tag)
			hud.image(tag, Pictures.icon("coin"), Rect2(3, 3, 38, 38))
			hud.text(tag, str(item[2]), hud.loud, 34, Rect2(40, -2, tag.size.x - 44, 44))
			var tick: TextureRect = hud.image(p, Pictures.icon("tick"), Rect2(122, 66, 48, 48))
			hud.spots.append(["item %d %d" % [r, c], p])
			row.append([p, tag, tick, pic])
		items.append(row)
	for i in 2:
		var a := Panel.new()
		a.size = Vector2(76, 76)
		a.add_theme_stylebox_override("panel", hud.plate(CREAM, INK, 6, 38, 4))
		add_child(a)
		var way := Line2D.new()
		way.points = PackedVector2Array([Vector2(20, 47), Vector2(38, 28), Vector2(56, 47)] if i == 0 else [Vector2(20, 29), Vector2(38, 48), Vector2(56, 29)])
		way.width = 11
		way.default_color = INK
		way.joint_mode = Line2D.LINE_JOINT_ROUND
		way.begin_cap_mode = Line2D.LINE_CAP_ROUND
		way.end_cap_mode = Line2D.LINE_CAP_ROUND
		a.add_child(way)
		hud.spots.append(["more %d 0" % (i * 2 - 1), a])
		more.append(a)
	board.size = Vector2(540, 306)
	board.add_theme_stylebox_override("panel", hud.plate(Color("33231ee0"), MUST, 8, 34, 6))
	add_child(board)
	title = hud.text(board, "", hud.loud, 76, Rect2(0, 10, 540, 110), CREAM)
	cost_icon = hud.image(board, null, Rect2(148, 124, 84, 84))
	cost = hud.text(board, "", hud.loud, 76, Rect2(248, 114, 150, 100), CREAM)
	full = hud.plate(Color("6cc04a"), INK, 0, 15, 0)
	filling = hud.plate(MUST, INK, 0, 15, 0)
	bar.position = Vector2(50, 216)
	bar.size = Vector2(440, 42)
	bar.add_theme_stylebox_override("panel", hud.plate(INK, CREAM, 5, 21, 0))
	board.add_child(bar)
	fill.position = Vector2(6, 6)
	fill.size = Vector2(30, 30)
	bar.add_child(fill)
	note = hud.text(board, "", hud.loud, 54, Rect2(0, 258, 540, 80), Color("ffdc7c"))
	buy.position = Vector2(40, 122)
	buy.size = Vector2(460, 170)
	buy.pivot_offset = buy.size / 2
	board.add_child(buy)
	buy_coin = hud.image(buy, Pictures.icon("coin"), Rect2(0, 43, 84, 84))
	buy_text = hud.text(buy, "", hud.loud, 76, Rect2(0, 0, 10, 166), INK)
	buy_cost = hud.text(buy, "", hud.loud, 76, Rect2(0, 0, 10, 166), INK)
	hud.spots.append(["buy", buy])


## Put everything where it belongs on this shape of screen. In the hand, there are fewer rows on a phone, and bigger things.
func arrange():
	var scr: Node = hud.screen
	size = scr.size
	var item := Vector2(164, 108)
	var step := 190.0
	var arrows := 76.0
	seen = 3
	pitch = 128.0
	top = scr.size.y - 388.0
	var right: float = scr.size.x - 38.0
	var middle: float = scr.size.x / 2
	if scr.hand:
		var least: float = (9.2 if scr.small else 9.0) * scr.mm
		var left: float = scr.edge(0, 24)
		right = scr.size.x - scr.edge(2, 24)
		arrows = maxf(least, 110.0)
		var room: float = right - arrows - 3.2 * scr.mm - left
		var gap: float = clampf((room - 8 * least) / 7.0, 1.0 * scr.mm, 3.2 * scr.mm)
		item = Vector2(clampf((room - 7 * gap) / 8.0, 90.0, 210.0), maxf(108.0, least))
		step = item.x + gap
		pitch = item.y + 3.1 * scr.mm
		seen = 2 if scr.small else 3
		top = scr.size.y - maxf(scr.edge(3, 30), 30.0) - item.y - (seen - 1) * pitch
		middle = left + room / 2
		if room < scr.size.x - 2.0 * (arrows + 80.0) - 100.0:
			middle = scr.size.x / 2
	bench.position = Vector2(-20, top - 28)
	bench.size = Vector2(scr.size.x + 40, scr.size.y - top + 80)
	for i in items.size():
		var n: int = items[i].size()
		for j in n:
			var p: Panel = items[i][j][0]
			p.size = item
			p.pivot_offset = item / 2
			p.position.x = middle - n * step / 2 + j * step + (step - item.x) / 2
			items[i][j][3].position = Vector2(10, 7)
			items[i][j][3].size = item - Vector2(20, 14)
			items[i][j][3].pivot_offset = items[i][j][3].size / 2
			items[i][j][1].position = item + Vector2(12 - items[i][j][1].size.x, -34)
			items[i][j][2].position = item + Vector2(-42, -42)
	for i in 2:
		more[i].scale = Vector2.ONE * arrows / 76.0
		more[i].position = Vector2(right - arrows, top + 16 + i * pitch * 2 if not scr.hand else top if i == 0 else top + (seen - 1) * pitch + item.y - arrows)
	board.position = Vector2(scr.size.x - maxf(scr.edge(2, 28), 28.0) - 540.0, 34.0 if not scr.hand else maxf(scr.edge(1, 34), 34.0))
	board.scale = Vector2.ONE * (minf(1.0, (bench.position.y - board.position.y - 24.0) / 470.0) if scr.hand else 1.0)
	if scr.hand:
		bar.position.y = 312.0
		note.position.y = 352.0
	first = clampi(first, 0, items.size() - seen)
	if save:
		draw(row, col)


var row := 0
var col := 0


## More rows, without choosing anything: an arrow, or a finger that slides the shelf
func scroll(by: int) -> bool:
	var to := clampi(first + by, 0, items.size() - seen)
	if to == first:
		return false
	slip = (to - first) * pitch
	first = to
	draw(row, col)
	return true


func _process(dt: float):
	if slip != 0.0 and visible:
		slip = move_toward(lerpf(slip, 0.0, 1.0 - exp(-dt * 18.0)), 0.0, dt * 60.0)
		_rows()


func _rows():
	for i in items.size():
		for one in items[i]:
			var p: Panel = one[0]
			p.visible = i >= first and i < first + seen      # a hidden one can't be clicked
			p.position.y = top + (i - first) * pitch + slip
			p.modulate.a = clampf(1.0 - (top - p.position.y) / 40.0, 0.0, 1.0)


## "No, not yet", or "press me"
func nudge():
	var tw := buy.create_tween()
	tw.tween_property(buy, "scale", Vector2.ONE * 1.09, 0.12)
	tw.tween_property(buy, "scale", Vector2.ONE, 0.25)


## The bench is for things to choose, so a finger there never means anything else
func under(at: Vector2) -> bool:
	return is_visible_in_tree() and at.y > bench.position.y


func draw(r: int, c: int):
	# the row in focus is in the middle of the three, unless it's the first or the last
	key_first = not hud.tapping
	row = r
	col = c
	if key_first:
		first = clampi(r - 1, 0, items.size() - seen)
		slip = 0.0
	more[0].visible = first > 0
	more[1].visible = first + seen < items.size()
	for i in items.size():
		for j in items[i].size():
			var item: Array = Looks.SHOP[i][1][j]
			var part: String = Looks.SHOP[i][0]
			var own: bool = save.own[part].has(item[0])
			var on: bool = save.look[part] == item[0]
			var here: bool = i == r and j == c
			var p: Panel = items[i][j][0]
			p.add_theme_stylebox_override("panel", hud.plate(CREAM if here else (Color("c9a961") if on else Color("9a826c")), MUST if here or on else INK, 11 if here else 6, 22, 5))
			p.scale = Vector2.ONE * ((1.06 if hud.screen.hand else 1.13) if here else 1.0)
			p.z_index = int(here)
			items[i][j][1].visible = not own
			items[i][j][1].modulate = Color.WHITE if save.coins >= item[2] else Color(1, 1, 1, 0.72)
			items[i][j][2].visible = own
	_rows()
	var it: Array = Looks.SHOP[r][1][c]
	var mine: bool = save.own[Looks.SHOP[r][0]].has(it[0])
	title.text = it[1]
	var size_ := 76
	while hud.loud.get_string_size(it[1], HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x > 490:
		size_ -= 2
	title.add_theme_font_size_override("font_size", size_)
	cost.text = "" if mine else str(it[2])
	cost_icon.texture = Pictures.icon("tick" if mine else "coin")
	cost_icon.position.x = 228 if mine else 166
	buy.visible = hud.screen.hand and not mine
	cost.visible = not buy.visible
	cost_icon.visible = not buy.visible
	if buy.visible:
		var can: bool = save.coins >= it[2]
		buy.add_theme_stylebox_override("panel", hud.plate(Color("6cc04a") if can else Color("9a826c"), INK, 8, 60, 8))
		var wide: float = hud.loud.get_string_size("Buy  ", HORIZONTAL_ALIGNMENT_LEFT, -1, 76).x
		var all: float = wide + 92.0 + hud.loud.get_string_size(str(it[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 76).x
		var x := (buy.size.x - all) / 2
		buy_text.text = "Buy"
		buy_text.position.x = x
		buy_text.size.x = wide - 16.0
		buy_coin.position.x = x + wide - 8.0
		buy_cost.text = str(it[2])
		buy_cost.position.x = x + wide + 82.0
		buy_cost.size.x = all - wide - 76.0
	# the bar fills up with coins: full and green means it can be bought
	bar.visible = not mine
	if not mine:
		var k := clampf(float(save.coins) / it[2], 0.0, 1.0)
		fill.size.x = lerpf(30.0, 428.0, k)
		fill.visible = save.coins > 0
		fill.add_theme_stylebox_override("panel", full if k >= 1.0 else filling)
	tell("")


## A line under the price, with room made for it only when there is one
func tell(words: String):
	note.text = words
	if hud.screen.hand:
		board.size.y = 220 if not bar.visible else 440 if words else 376
	else:
		board.size.y = 220 if not bar.visible else 376 if words else 312
