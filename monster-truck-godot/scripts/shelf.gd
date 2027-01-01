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
const SEEN := 3
const TOP := 692.0
const PITCH := 128.0


func _ready():
	size = Vector2(1920, 1080)
	var bench := Panel.new()
	bench.position = Vector2(-20, 664)
	bench.size = Vector2(1960, 460)
	bench.add_theme_stylebox_override("panel", hud.plate(Color("33231eee"), MUST, 8, 0, 0))
	add_child(bench)
	for r in Looks.SHOP.size():
		var row := []
		var n: int = Looks.SHOP[r][1].size()
		for c in n:
			var item: Array = Looks.SHOP[r][1][c]
			var p := Panel.new()
			p.size = Vector2(164, 108)
			p.pivot_offset = p.size / 2
			p.position = Vector2(960 - n * 95 + c * 190 + 13, TOP + r * PITCH)
			add_child(p)
			hud.image(p, Pictures.icon("%s_%s" % [Looks.SHOP[r][0], item[0]]), Rect2(10, 7, 144, 94))
			var tag := Panel.new()
			var wide: float = 50.0 + hud.loud.get_string_size(str(item[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
			tag.size = Vector2(maxf(86, wide), 44)
			tag.position = Vector2(176 - tag.size.x, 74)
			tag.add_theme_stylebox_override("panel", hud.plate(INK, INK, 0, 22, 0))
			p.add_child(tag)
			hud.image(tag, Pictures.icon("coin"), Rect2(3, 3, 38, 38))
			hud.text(tag, str(item[2]), hud.loud, 34, Rect2(40, -2, tag.size.x - 44, 44))
			var tick: TextureRect = hud.image(p, Pictures.icon("tick"), Rect2(122, 66, 48, 48))
			hud.spots.append(["item %d %d" % [r, c], p])
			row.append([p, tag, tick])
		items.append(row)
	for i in 2:
		var a := Panel.new()
		a.size = Vector2(76, 76)
		a.position = Vector2(1806, TOP + 16 + i * PITCH * 2)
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
	board.position = Vector2(1352, 34)
	board.size = Vector2(540, 306)
	board.add_theme_stylebox_override("panel", hud.plate(Color("33231ee0"), MUST, 8, 34, 6))
	add_child(board)
	title = hud.text(self, "", hud.loud, 76, Rect2(1352, 44, 540, 110), CREAM)
	cost_icon = hud.image(self, null, Rect2(1500, 158, 84, 84))
	cost = hud.text(self, "", hud.loud, 76, Rect2(1600, 148, 150, 100), CREAM)
	full = hud.plate(Color("6cc04a"), INK, 0, 15, 0)
	filling = hud.plate(MUST, INK, 0, 15, 0)
	bar.position = Vector2(1402, 250)
	bar.size = Vector2(440, 42)
	bar.add_theme_stylebox_override("panel", hud.plate(INK, CREAM, 5, 21, 0))
	add_child(bar)
	fill.position = Vector2(6, 6)
	fill.size = Vector2(30, 30)
	bar.add_child(fill)
	note = hud.text(self, "", hud.loud, 54, Rect2(1352, 292, 540, 80), Color("ffdc7c"))


func draw(r: int, c: int):
	# the row in focus is in the middle of the three, unless it's the first or the last
	var first := clampi(r - 1, 0, items.size() - SEEN)
	more[0].visible = first > 0
	more[1].visible = first + SEEN < items.size()
	for i in items.size():
		for j in items[i].size():
			var item: Array = Looks.SHOP[i][1][j]
			var part: String = Looks.SHOP[i][0]
			var own: bool = save.own[part].has(item[0])
			var on: bool = save.look[part] == item[0]
			var here: bool = i == r and j == c
			var p: Panel = items[i][j][0]
			p.visible = i >= first and i < first + SEEN      # a hidden one can't be clicked
			p.position.y = TOP + (i - first) * PITCH
			p.add_theme_stylebox_override("panel", hud.plate(CREAM if here else (Color("c9a961") if on else Color("9a826c")), MUST if here or on else INK, 11 if here else 6, 22, 5))
			p.scale = Vector2.ONE * (1.13 if here else 1.0)
			p.z_index = int(here)
			items[i][j][1].visible = not own
			items[i][j][1].modulate = Color.WHITE if save.coins >= item[2] else Color(1, 1, 1, 0.72)
			items[i][j][2].visible = own
	var it: Array = Looks.SHOP[r][1][c]
	var mine: bool = save.own[Looks.SHOP[r][0]].has(it[0])
	title.text = it[1]
	var size_ := 76
	while hud.loud.get_string_size(it[1], HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x > 490:
		size_ -= 2
	title.add_theme_font_size_override("font_size", size_)
	cost.text = "" if mine else str(it[2])
	cost_icon.texture = Pictures.icon("tick" if mine else "coin")
	cost_icon.position.x = 1580 if mine else 1518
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
	board.size.y = 220 if not bar.visible else 376 if words else 312
