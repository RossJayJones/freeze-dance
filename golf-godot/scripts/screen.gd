extends Node
## What we're playing on: a TV, a computer, or a phone or tablet in the hand. How big the screen is, and which part of it is
## safe to put words and buttons on. Everything is laid out for 1600 x 900. A wider screen shows more to the sides and a
## squarer one more above and below, so sizes here are in the same units, whatever the real number of dots.
##
## To look at a phone or a tablet on a computer, run it in a window of that shape with, say
##   -- phone=450 cut=90,0,0,0          dots to an inch, and dots lost to the camera on the left, top, right and bottom

const WIDE := 1600.0
const HIGH := 900.0
const SMALL := 112.0                     # a screen less than this many mm high, a phone or a little tablet, gets bigger buttons
const SIDE := 4.0                        # in the hand, keep this many mm from the sides, where a swipe means Back,
const TOP := 2.5                         # and from the top and bottom. That clears rounded corners too.

var app: Object
var opt := {}
var tv := false
var hand := false                        # a phone or a tablet
var small := false                       # a phone or a little tablet
var size := Vector2(WIDE, HIGH)
var safe := Rect2(0, 0, WIDE, HIGH)      # away from the camera, the corners and the edges
var mm := 0.0                            # units to a mm, in the hand
var spread := 1.0                        # how much more to see upright than on a 16:9 screen
var was := []
var due := 0.0
signal changed


func _ready():
	get_viewport().size_changed.connect(look)
	if app:
		tv = app.isTv()
		hand = not tv
	else:
		hand = opt.has("phone")
	look()


## The phone may be turned the other way up, which moves the camera to the other side without changing the size
func _process(dt: float):
	due -= dt
	if hand and due <= 0.0:
		due = 0.5
		look()


func look():
	var win := Vector2(DisplayServer.window_get_size())
	size = get_viewport().get_visible_rect().size
	if win.x < 1.0 or win.y < 1.0 or size.y < 1.0:
		return
	var dot := size.y / win.y            # units to a dot
	safe = Rect2(Vector2.ZERO, size)
	small = false
	mm = 0.0
	if hand:
		var dpi := float(DisplayServer.screen_get_dpi()) if app else float(opt.phone)
		mm = clampf(dpi, 80.0, 1000.0) / 25.4 * dot
		small = minf(size.y, size.x * 0.6) / mm < SMALL      # by its width, when it shares the screen with another app
		var cut := _cut(win)
		for i in 4:                      # left, top, right, bottom
			cut[i] = maxf(cut[i] * dot + (10.0 if cut[i] > 0.0 else 0.0), mm * (TOP if i % 2 else SIDE))
		safe = Rect2(cut[0], cut[1], size.x - cut[0] - cut[2], size.y - cut[1] - cut[3])
	var a := size.x / size.y
	spread = 1.0 if a > WIDE / HIGH - 0.01 else WIDE / HIGH / a
	var now := [size, safe, small]
	if now != was:
		was = now
		changed.emit()


func _cut(win: Vector2) -> Array:
	if app:
		var r := Rect2(DisplayServer.get_display_safe_area())
		if r.size.x < win.x * 0.5 or r.size.y < win.y * 0.5:
			return [0.0, 0.0, 0.0, 0.0]
		return [maxf(0.0, r.position.x), maxf(0.0, r.position.y), maxf(0.0, win.x - r.end.x), maxf(0.0, win.y - r.end.y)]
	var c := Array((opt.get("cut", "0,0,0,0") as String).split_floats(","))
	c.resize(4)
	return c.map(func(x): return float(x) if x != null else 0.0)


## How far to keep from an edge: 0 left, 1 top, 2 right, 3 bottom. `at_least` is enough on a TV.
func edge(i: int, at_least: float) -> float:
	return maxf(at_least, [safe.position.x, safe.position.y, size.x - safe.end.x, size.y - safe.end.y][i])


## Room between two buttons that do different things: 3 mm in the hand, or 4.5 mm for the one that hits the ball, which can't be
## undone. `at_least` is enough on a TV. scale: how much what they're in is shrunk.
func gap(at_least: float, far := 3.0, scale := 1.0) -> float:
	return maxf(at_least, ceilf((far + 0.1) * mm / scale))


## Put something that's laid out for 1600 x 900 in the middle, a little smaller if its edges would touch what isn't safe
func centre(c: Control):
	var k := minf(1.0, minf((safe.size.x + 50.0) / WIDE, (safe.size.y + 34.0) / HIGH))
	c.size = Vector2(WIDE, HIGH)
	c.scale = Vector2.ONE * k
	c.position = (size - c.size * k) / 2.0
