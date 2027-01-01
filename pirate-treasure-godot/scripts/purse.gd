extends Panel
## A little box with the coins so far. It's as wide as its number needs.

const UI := preload("res://scripts/ui.gd")
const Pictures := preload("res://scripts/pictures.gd")

var pic: TextureRect
var words: Label
var k := 1.0
var right := false                       # it's placed by its right edge
var edge := Vector2.ZERO


func _init(at: Vector2, by_right := false, big := 1.0):
	mouse_filter = MOUSE_FILTER_IGNORE
	k = big
	right = by_right
	edge = at
	add_theme_stylebox_override("panel", UI.plate(UI.PAPER, UI.INK, 5, 38 * k, 6))
	pic = UI.image(self, Pictures.pic("purse"), UI.rect(10 * k, 6 * k, 64 * k, 64 * k))
	words = UI.text(self, "0", 52 * k, UI.rect(80 * k, 4 * k, 60 * k, 64 * k), UI.INK, false, null, HORIZONTAL_ALIGNMENT_LEFT)
	count(0)


func count(n: int):
	words.text = str(n)
	var w := UI.bold().get_string_size(words.text, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(52 * k * UI.S)).x / UI.S
	size = Vector2(80 * k + w + 24 * k, 76 * k) * UI.S
	position = (edge - Vector2(size.x / UI.S if right else 0.0, 0)) * UI.S


## Somewhere else, another size
func move(at: Vector2):
	edge = at
	count(int(words.text))


func jump():
	UI.tween(pic).tween_property(pic, "scale", Vector2.ONE, 0.26).from(Vector2.ONE * 1.3)
