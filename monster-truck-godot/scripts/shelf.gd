extends Control
## The garage's shelf: three rows of things for the truck, and the name and price of the one in focus.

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
			p.position = Vector2(960 - n * 95 + c * 190 + 13, 692 + r * 128)
			add_child(p)
			hud.image(p, Pictures.icon("%s_%s" % [Looks.SHOP[r][0], item[0]]), Rect2(10, 7, 144, 94))
			var tag := Panel.new()
			tag.size = Vector2(86, 44)
			tag.position = Vector2(90, 74)
			tag.add_theme_stylebox_override("panel", hud.plate(INK, INK, 0, 22, 0))
			p.add_child(tag)
			hud.image(tag, Pictures.icon("coin"), Rect2(3, 3, 38, 38))
			hud.text(tag, str(item[2]), hud.loud, 34, Rect2(40, -2, 42, 44))
			var tick: TextureRect = hud.image(p, Pictures.icon("tick"), Rect2(122, 66, 48, 48))
			hud.spots.append(["item %d %d" % [r, c], p])
			row.append([p, tag, tick])
		items.append(row)
	board.position = Vector2(1352, 34)
	board.size = Vector2(540, 306)
	board.add_theme_stylebox_override("panel", hud.plate(Color("33231ee0"), MUST, 8, 34, 6))
	add_child(board)
	title = hud.text(self, "", hud.loud, 76, Rect2(1352, 44, 540, 110), CREAM)
	cost_icon = hud.image(self, null, Rect2(1500, 158, 84, 84))
	cost = hud.text(self, "", hud.loud, 76, Rect2(1600, 148, 130, 100), CREAM)
	note = hud.text(self, "", hud.loud, 54, Rect2(1352, 246, 540, 80), Color("ffdc7c"))


func draw(r: int, c: int):
	for i in items.size():
		for j in items[i].size():
			var item: Array = Looks.SHOP[i][1][j]
			var part: String = Looks.SHOP[i][0]
			var own: bool = save.own[part].has(item[0])
			var on: bool = save.look[part] == item[0]
			var here: bool = i == r and j == c
			var p: Panel = items[i][j][0]
			p.add_theme_stylebox_override("panel", hud.plate(CREAM if here else (Color("c9a961") if on else Color("9a826c")), MUST if here or on else INK, 11 if here else 6, 22, 5))
			p.scale = Vector2.ONE * (1.13 if here else 1.0)
			p.z_index = int(here)
			items[i][j][1].visible = not own
			items[i][j][2].visible = own
	var it: Array = Looks.SHOP[r][1][c]
	var mine: bool = save.own[Looks.SHOP[r][0]].has(it[0])
	title.text = it[1]
	cost.text = "" if mine else str(it[2])
	cost_icon.texture = Pictures.icon("tick" if mine else "coin")
	cost_icon.position.x = 1580 if mine else 1518
	tell("")


## A line under the price, with room made for it only when there is one
func tell(words: String):
	note.text = words
	board.size.y = 310 if words else 220
