extends CanvasLayer
## Everything flat: the clue, the parrot, the treasure tray, the title and its buttons, and the other screens' pages. Always
## drawn at the screen's own size, so it stays sharp however small the 3D is.
##
## Places on it are in the stage's units, 1600 x 900 on a TV. A voyage is laid out for the screen it's on (arrange()): in the hand
## the sea is between the way back and the treasure tray, so that nothing covers an island, and the map with the clue is taller.
## The other screens stay in the middle, and what's behind them goes on to the edges.

const UI := preload("res://scripts/ui.gd")
const Pictures := preload("res://scripts/pictures.gd")
const Clue := preload("res://scripts/clue.gd")
const Parrot := preload("res://scripts/parrot.gd")
const Purse := preload("res://scripts/purse.gd")
const Levels := preload("res://scripts/levels.gd")
const Chart := preload("res://scripts/chart.gd")
const Shop := preload("res://scripts/shop.gd")
const Parents := preload("res://scripts/parents.gd")
const S := UI.S
const SPARKS := [Color("e8b33a"), Color("fbf0d6"), Color("e0603e"), Color("e6f3f0")]

var game: Node
var pages := {}                          # play, title, chart, ship, parent
var clue: Clue
var parrot: Parrot
var heading: Label
var banner: Label
var tray := Panel.new()
var tray_x := 1212.0
var tray_y := 8.0
var column := false                      # the tray stands upright, beside the sea
var tray_most := 9999.0                  # and has this much room
var screen: Node
var hand := false
var small := false                       # a phone: everything that's pressed is 9 mm at least
var size := Vector2(1600, 900)           # the whole screen
var zoom := 1.0                          # how big the sea's squares are, next to a TV's
var mid := Vector2(800, 450)             # the spot on the sea that's in the middle of the screen
var aim := Control.new()                 # a ring where a finger has sent the ship
var aim_wide := 1
var slots := []
var dim := false
var purse: Purse
var purse_t := 0.0                       # how much longer it shows
var shown := 0                           # what it says
var flying := Control.new()
var title_purse: Purse
var buttons := []
var warn := Panel.new()
var chart: Chart
var shop: Shop
var parents: Parents
var back := Panel.new()
var back_pic: TextureRect
var pad_pic: TextureRect
var curtain := ColorRect.new()


func _init(g: Node):
	game = g
	screen = g.screen
	hand = screen.hand
	small = screen.small
	for k in ["play", "title", "chart", "ship", "parent"]:
		var p := Control.new()
		p.size = Vector2(1920, 1080)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(p)
		pages[k] = p
	_play(pages.play)
	_title(pages.title)
	chart = Chart.new(game)
	pages.chart.add_child(chart)
	shop = Shop.new(game)
	pages.ship.add_child(shop)
	parents = Parents.new(game)
	pages.parent.add_child(parents)
	back_pic = UI.image(back, Pictures.icon("back"), UI.rect(13, 13, 44, 44))
	pad_pic = UI.image(back, Pictures.icon("pad_square"), UI.rect(62, 11, 48, 48))
	add_child(back)
	curtain.color = Color("5a9da0")
	curtain.position = Vector2(-600, -600)
	curtain.size = Vector2(3200, 2400)
	curtain.visible = false
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(curtain)
	arrange()


# ---------------------------------------------------------------- the shape of the screen

## Put everything where it belongs on this screen. On a TV all of it comes out as it was drawn.
func arrange():
	hand = screen.hand
	if small != screen.small:
		small = screen.small
		for c in pages.title.get_children():
			c.queue_free()
		_title(pages.title)
		if game.scene != "boot":
			title_purse.count(game.save.coins)
			draw_little(game.save.look)
			choose(game.title_sel)
	size = screen.size / S
	var side := (size - Vector2(1600, 900)) / 2
	for k in ["title", "chart", "ship", "parent"]:
		screen.centre(pages[k])
	for p in [chart, shop, parents]:
		p.spread(spill())
	curtain.size = screen.size + Vector2(1280, 1320)
	var l: float = screen.edge(0, 0.0) / S
	var t: float = screen.edge(1, 0.0) / S
	var r: float = size.x - screen.edge(2, 0.0) / S
	var key := back_size()
	back.position = Vector2(screen.edge(0, 10 * S), screen.edge(1, 10 * S))
	if not hand:
		pages.play.position = side * S
		zoom = 1.0
		mid = Vector2(800, 450)
		column = false
		clue.place(1600, 210, 690, 210, Clue.Fit.WIDE, 0.0, 1500.0)
		parrot.perch = Vector2(30, 716)
	else:
		pages.play.position = Vector2.ZERO
		var high := 284.0 if small else 270.0
		var left := l + key + 12.0
		var slot := 104.0
		# the tray goes on the right if there's room for it there, and otherwise under the way back
		var square := minf(95.0, (size.y - high - 22.0) / Levels.ROWS)
		var right := r - slot - 12.0
		var two := right - left >= square * Levels.COLS
		if not two:
			left = l + maxf(key, slot) + 12.0
			right = minf(size.x - 34.0, r + square * 0.35)
			square = minf(square, (right - left) / Levels.COLS)
		zoom = square / Levels.T
		var sea := Vector2(square * Levels.COLS, square * Levels.ROWS)
		high += clampf(size.y - high - sea.y - 60.0, 0.0, 50.0)
		var from := Vector2(left + (right - left - sea.x) / 2, 12.0 + (size.y - high - sea.y - 20.0) / 2)
		mid = Vector2(Levels.OX, Levels.OY) + (size / 2 - from) / zoom
		column = true
		tray_x = r - slot if two else l + (maxf(key, slot) - slot) / 2
		tray_y = maxf(from.y + 8.0, t) if two else t + key + 16.0
		tray_most = size.y - high - tray_y - 8.0
		var compass: float = size.x - 100.0 - maxf(0.0, size.x - r - 40.0)
		var words := l + 190.0
		var end := minf(r - 12.0, size.x - 30.0)
		if end - words > 1500.0:         # room for the compass too, as on a TV
			end = compass - 80.0
		else:
			compass = 0.0
		clue.place(size.x, high, size.y - high, words, end - words, 120.0 if small else 104.0, compass)
		parrot.perch = Vector2(l + 8.0, size.y - high + 26.0 + (high - 210.0) * 0.5)
		heading.position = Vector2(from.x + 10.0, 6.0) * S
		purse.move(Vector2(l, t + key + 16.0) if two else Vector2(from.x + 8.0, 12.0))
	banner.size.x = (size.x if hand else 1600.0) * S
	banner.pivot_offset = banner.size / 2
	if not game.V.is_empty() and tray.has_meta("n"):
		_place_tray(tray.get_meta("n"))
	if game.scene == "play" and parrot.visible and parrot.path.is_empty():
		parrot.at(parrot.perch)
	using(game.tapping, game.with_pad)


## Where a spot on the sea is on the screen, and the other way round
func px(s: Vector2) -> Vector2:
	return (s - mid) * zoom + size / 2 if hand else s


func sea_at(p: Vector2) -> Vector2:
	return (p - size / 2) / zoom + mid if hand else p - (size - Vector2(1600, 900)) / 2


## Somewhere on a TV's screen, at the same share of this one
func share(x: float, y: float) -> Vector2:
	return Vector2(x, y) * size / Vector2(1600, 900) if hand else Vector2(x, y)


## All that can be seen of the screen, measured on a page that's kept in the middle
func spill() -> Rect2:
	var p: Control = pages.title
	return Rect2(-p.position / p.scale.x, screen.size / p.scale.x)


## The same point on one of those pages
func on_page(at: Vector2) -> Vector2:
	var p: Control = pages.title
	return (at - p.position) / p.scale.x / S


## How big the way back is
func back_size() -> float:
	return maxf(84.0, 9.3 * screen.mm / S) if hand else 70.0


func show_page(k: String):
	for p in pages:
		pages[p].visible = p == k


## Dark to the sea's colour, do something, and back again
func fade(go: Callable):
	curtain.visible = true
	curtain.modulate.a = 0.0
	var tw := UI.tween(curtain)
	tw.tween_property(curtain, "modulate:a", 1.0, 0.45)
	tw.tween_callback(go)
	tw.tween_interval(0.03)
	tw.tween_property(curtain, "modulate:a", 0.0, 0.45)
	tw.tween_callback(func():
		curtain.visible = false
		game.busy = false)


## A way back for a mouse or a finger, and for a controller a picture of its button. The remote has its own.
func using(finger: bool, pad: bool):
	var here: bool = game.scene != "title" and game.scene != "boot"
	back.visible = here and (finger or (pad and game.scene != "play"))
	pad_pic.visible = pad and not finger
	var room: bool = back.visible
	if hand:
		pad_pic.visible = false
		var key := back_size()
		back.size = Vector2(key, key) * S
		back_pic.size = back.size * 0.62
		back_pic.position = back.size * 0.19
		back.add_theme_stylebox_override("panel", UI.plate(UI.PAPER, UI.INK, 5, key / 2, 5))
		var end := on_page(back.position + back.size)
		var x := end.x + 16.0
		if end.y < 44.0:                 # it's above the heading on a squarer screen
			x = 50.0
		shop.head.position.x = (x if room else 60.0) * S
		parents.head.position.x = (x - 50.0 if room else 0.0) * S
		return
	back.size = Vector2(70 if not pad_pic.visible else 122, 70) * S
	back.add_theme_stylebox_override("panel", UI.plate(UI.PAPER, UI.INK, 4, 35, 4))
	heading.position.x = (150 if room else 86) * S
	purse.edge.x = 150 if room else 16
	purse.count(shown)
	shop.head.position.x = (150 if room else 60) * S
	parents.head.position.x = (100 if room else 0) * S


# ---------------------------------------------------------------- a voyage

func _play(p: Control):
	heading = UI.text(p, "Follow the clues!", 54, UI.rect(86, 6, 700, 70), UI.CREAM, true, null, HORIZONTAL_ALIGNMENT_LEFT)
	heading.modulate.a = 0.0
	aim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aim.visible = false
	aim.draw.connect(_aim)
	p.add_child(aim)
	clue = Clue.new()
	p.add_child(clue)
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray.add_theme_stylebox_override("panel", UI.plate(UI.PAPER, UI.BROWN, 4, 22, 0, 9, Color("1f4a50", 0.30)))
	p.add_child(tray)
	parrot = Parrot.new()
	p.add_child(parrot)
	purse = Purse.new(Vector2(16, 12), false, 0.84)
	purse.modulate.a = 0.0
	p.add_child(purse)
	flying.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(flying)
	banner = UI.text(p, "You found the treasure!", 104, UI.rect(0, 290, 1600, 130), UI.CREAM, true)
	banner.modulate.a = 0.0


## Where the treasure tray goes along the top: at the right, or the nearest place to it that covers no island.
## What's in the second row counts too, since anything that stands up there reaches into the first.
static func tray_for(v: Dictionary) -> float:
	var n: int = v.clues.size()
	var cost := {}
	var put := func(q, much): if q != null: cost[q.x] = cost.get(q.x, 0) + much
	for o in v.L.isl:
		for q in o.t:
			if q.y <= (2 if o.cloud else 1):
				put.call(q, 8)
	var rest: Array = v.L.shoal + [v.L.croc]
	for lane in v.L.sharks:
		rest.append_array(lane)
	if v.L.kraken != null:
		for d in [Vector2i.ZERO, Vector2i(1, 0)]:
			rest.append(v.L.kraken + d)
	for q in rest:
		if q != null and q.y <= 1:
			put.call(q, 4 if q.y == 0 else 1)
	var best := float(Levels.tray_left(n))
	var least := 1e9
	var x := best
	while x > 190.0:                     # the coins show at the left
		var sum := (Levels.tray_left(n) - x) / Levels.T * 0.7      # and it isn't worth going far for a shark's lane
		for i in cost:
			var at: float = Levels.OX + i * Levels.T
			if at + Levels.T > x + 4 and at < x + n * 90 + 10:
				sum += cost[i]
		if sum < least:
			least = sum
			best = x
		x -= Levels.T / 2.0
	return best


## The start of a voyage: everything put away
func reset(v: Dictionary, coins: int):
	var n: int = v.clues.size()
	for c in tray.get_children():
		c.queue_free()
	slots = []
	if not hand:
		tray_x = tray_for(v)
		tray_y = 8.0
	tray.set_meta("n", n)
	_place_tray(n)
	for i in n:
		var slot := UI.box(tray, UI.rect(12 if column else 12 + i * 90, 12 + i * 90 if column else 12, 80, 80), UI.plate(Color("dcc28a"), Color("b0905c"), 3, 16))
		var it := UI.image(slot, null, UI.rect(1, 1, 78, 78))
		slots.append(it)
	UI.still(tray)
	tray.visible = false
	dim = false
	tray.modulate.a = 1.0
	for c in flying.get_children():
		c.queue_free()
	UI.still(banner)
	banner.modulate.a = 0.0
	UI.still(heading)
	heading.modulate.a = 0.0
	clue.put_away()
	parrot.visible = false
	parrot.at(Vector2(1800, -200))
	parrot.flap(false)
	parrot.side = 1.0
	shown = coins
	purse.count(coins)
	purse_t = 0.0
	UI.still(purse)
	purse.modulate.a = 0.0


func _place_tray(n: int):
	var long := n * 80 + (n - 1) * 10 + 24
	tray.size = (Vector2(104, long) if column else Vector2(long, 104)) * S
	tray.scale = Vector2.ONE * (minf(1.0, tray_most / long) if column else 1.0)
	UI.still(tray)
	tray.position = Vector2(tray_x, tray_y) * S


func show_tray():
	if tray.visible:
		return
	tray.visible = true
	var y := tray_y * S
	var tw := UI.tween(tray)
	tw.tween_property(tray, "position:y", y + 8, 0.42).from(y - 150 * S).set_ease(Tween.EASE_OUT)
	tw.tween_property(tray, "position:y", y, 0.18)


## It turns see-through while the ship is under it
func dim_tray(on: bool):
	if on != dim:
		dim = on
		UI.tween(tray, "dim").tween_property(tray, "modulate:a", 0.35 if on else 1.0, 0.3)


func slot_at(i: int) -> Vector2:
	if column:
		return Vector2(tray_x + 52 * tray.scale.x, tray_y + (52 + i * 90) * tray.scale.x)
	return Vector2(tray_x + 12 + i * 90 + 40, 60)


## Treasure flies from where it was found to its place in the tray
func send(item: String, from: Vector2, i: int, done: Callable):
	var wide := 85.0
	var o := UI.image(flying, Pictures.pic(item), UI.rect(from.x - wide / 2, from.y - wide / 2, wide, wide))
	var to := slot_at(i)
	var top := Vector2((from.x + to.x) / 2, minf(from.y, to.y) - 60)
	var tw := o.create_tween()
	tw.tween_method(func(u: float):
		var e := u * u * (3 - 2 * u)
		var p := from.lerp(top, e).lerp(top.lerp(to, e), e)
		o.position = p * S - o.pivot_offset
		o.scale = Vector2.ONE * (1.0 + 0.5 * sin(PI * e) - 0.08 * e)
		o.rotation = TAU * e, 0.0, 1.0, 0.85)
	tw.tween_callback(func():
		o.queue_free()
		slots[i].texture = Pictures.pic(item)
		UI.tween(slots[i]).tween_property(slots[i], "scale", Vector2.ONE, 0.4).from(Vector2.ONE * 1.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		sparkle(to, 6, 30)
		done.call())


func sparkle(at: Vector2, n: int, r0: float):
	for i in n:
		var d := Vector2.from_angle(TAU * i / n + randf() * 0.3) * (r0 + randf() * 30)
		var o := UI.image(flying, Pictures.icon("sparkle"), UI.rect(at.x - 15, at.y - 15, 30, 30))
		o.modulate = SPARKS[i % 4]
		o.scale = Vector2.ONE * 0.3
		var secs := randf_range(0.8, 1.1)
		var tw := o.create_tween()
		tw.tween_property(o, "position", o.position + d * S, secs * 0.65).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(o, "scale", Vector2.ONE * 1.1, secs * 0.65)
		tw.parallel().tween_property(o, "rotation", 1.6, secs * 0.65)
		tw.tween_property(o, "scale", Vector2.ONE * 0.1, secs * 0.35)
		tw.tween_callback(o.queue_free)


## The "!" over something that's had a fright
func bang(at: Vector2):
	var o := UI.image(flying, Pictures.icon("bang"), UI.rect(at.x - 34, at.y - 46, 68, 92))
	o.scale = Vector2.ONE * 0.3
	var tw := o.create_tween()
	tw.tween_property(o, "scale", Vector2.ONE * 1.1, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(o, "position:y", o.position.y - 30 * S, 0.25)
	tw.tween_property(o, "position:y", o.position.y - 42 * S, 0.55)
	tw.tween_property(o, "modulate:a", 0.0, 0.3)
	tw.tween_callback(o.queue_free)


func show_purse():
	purse_t = 3.2
	if purse.modulate.a < 1.0:
		UI.tween(purse).tween_property(purse, "modulate:a", 1.0, 0.3)


## Coins pop up and fly to the purse, one after another
func coins(n: int, from: Vector2, total: int):
	show_purse()
	for i in n:
		var o := UI.image(flying, Pictures.pic("coin"), UI.rect(from.x - 24, from.y - 24, 48, 48))
		o.visible = false
		var to := purse.edge + Vector2(38, 36)
		var tw := o.create_tween()
		tw.tween_interval(0.16 * i + 0.001)
		tw.tween_callback(o.show)
		tw.tween_method(func(u: float):
			var e := u * u * (3 - 2 * u)
			var rise := from - Vector2(0, 60)
			var p := from.lerp(rise, e / 0.3) if e < 0.3 else rise.lerp(Vector2((from.x + to.x) / 2, minf(from.y, to.y) - 40), (e - 0.3) / 0.7).lerp(to, pow((e - 0.3) / 0.7, 2))
			o.position = p * S - o.pivot_offset
			o.scale = Vector2(cos(u * 12.0), 1) * (1.05 - 0.25 * e), 0.0, 1.0, 0.9)
		tw.tween_callback(func():
			o.queue_free()
			shown = mini(total, shown + 1)
			purse.count(shown)
			purse.jump()
			game.sound.play("coin")
			show_purse())


func show_heading(on: bool, words := "Follow the clues!"):
	if on:
		heading.text = words
	UI.tween(heading).tween_property(heading, "modulate:a", float(on), 0.01 if on else 0.5)


## at: how far down it goes, clear of the chest
func show_banner(at: float):
	var tw := UI.tween(banner)
	banner.position.y = (at * zoom if hand else at) * S
	banner.scale = Vector2.ONE * 0.2
	banner.modulate.a = 1.0
	tw.tween_property(banner, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(3.6)
	tw.tween_property(banner, "modulate:a", 0.0, 0.5)


# ---------------------------------------------------------------- where a finger has sent the ship

## A golden ring round an island, which is some squares wide, or on the sea. wide 0 puts it away.
func show_aim(at := Vector2.ZERO, wide := 0):
	if wide == 0:
		if aim.visible:
			UI.still(aim)
			aim.visible = false
		return
	aim.position = px(at) * S
	if wide != aim_wide:
		aim_wide = wide
		aim.queue_redraw()
	if not aim.visible:
		aim.visible = true
		var tw := UI.tween(aim).set_loops()
		tw.tween_property(aim, "scale", Vector2.ONE * zoom * 1.09, 0.5).from(Vector2.ONE * zoom).set_trans(Tween.TRANS_SINE)
		tw.tween_property(aim, "scale", Vector2.ONE * zoom, 0.5).set_trans(Tween.TRANS_SINE)


func _aim():
	var ring := UI.ellipse(Vector2.ZERO, (aim_wide * 41.5 + 18) * S, 54 * S, 48) if aim_wide > 0 else UI.ellipse(Vector2.ZERO, 30 * S, 26 * S, 36)
	ring.append(ring[0])
	aim.draw_polyline(ring, UI.INK, 11 * S, true)
	aim.draw_polyline(ring, UI.MUST, 6 * S, true)


func _process(dt: float):
	if purse_t > 0.0:
		purse_t -= dt
		if purse_t <= 0.0:
			UI.tween(purse).tween_property(purse, "modulate:a", 0.0, 0.5)


# ---------------------------------------------------------------- the title

func _title(p: Control):
	var name_ := UI.text(p, "Pirate Treasure", 150, UI.rect(0, 40, 1600, 180), UI.CREAM, true)
	name_.rotation_degrees = -1.5
	title_purse = Purse.new(Vector2(1560, 36), true)
	p.add_child(title_purse)
	var play := UI.box(p, UI.rect(560, 420, 480, 186) if small else UI.rect(580, 470, 440, 170), UI.plate(UI.MUST, UI.INK, 7, 44, 12))
	UI.image(play, Pictures.icon("play"), UI.rect(70, 50, 86, 86) if small else UI.rect(58, 42, 86, 86))
	UI.text(play, "Play", 112, UI.rect(168, 22, 250, 140) if small else UI.rect(150, 14, 240, 140), UI.INK)
	var ship := UI.box(p, UI.rect(580, 668, 440, 158) if small else UI.rect(620, 690, 360, 120), UI.plate(UI.PAPER, UI.INK, 6, 36, 9))
	UI.text(ship, "My ship", 70 if small else 60, UI.rect(150, 24, 280, 106) if small else UI.rect(118, 14, 230, 90), UI.INK)
	var little := SubViewport.new()       # the player's own ship, drawn once each time it changes
	little.name = "Little"
	little.size = Vector2i(230, 230)
	little.transparent_bg = true
	little.own_world_3d = true
	little.msaa_3d = Viewport.MSAA_4X
	little.render_target_update_mode = SubViewport.UPDATE_DISABLED
	ship.add_child(little)
	UI.image(ship, little.get_texture(), UI.rect(6, 6, 146, 146) if small else UI.rect(6, 4, 112, 112))
	var gear := UI.box(p, UI.rect(1414, 688, 156, 156) if small else UI.rect(1452, 740, 118, 118), UI.plate(UI.PAPER, UI.INK, 6, 78 if small else 59, 8))
	UI.image(gear, Pictures.icon("gear"), UI.rect(26, 26, 104, 104) if small else UI.rect(20, 20, 78, 78))
	warn = UI.box(gear, UI.rect(118, -2, 40, 40) if small else UI.rect(92, -6, 32, 32), UI.plate(UI.RED, UI.INK, 4, 20 if small else 16))
	warn.visible = false
	buttons = [play, ship, gear]


func choose(i: int):
	for n in 3:
		var b: Panel = buttons[n]
		var on := n == i
		var ring := b.get_node_or_null("Ring") as Panel
		if ring == null:
			ring = UI.box(b, Rect2(Vector2.ONE * -16 * S, b.size + Vector2(32, 32 + [12, 9, 8][n]) * S), UI.plate(UI.CREAM, Color.TRANSPARENT, 0, ([66, 52, 94] if small else [58, 50, 80])[n], 0, 9, Color(UI.CREAM, 0.45)))
			ring.name = "Ring"
			ring.show_behind_parent = true
		ring.visible = on
		UI.still(b)
		b.scale = Vector2.ONE * (1.06 if on else 1.0)
		if on:
			var tw := UI.tween(b).set_loops()
			tw.tween_property(b, "scale", Vector2.ONE * 1.12, 0.75).set_trans(Tween.TRANS_SINE)
			tw.tween_property(b, "scale", Vector2.ONE * 1.05, 0.75).set_trans(Tween.TRANS_SINE)


## The little ship on the My ship button
func draw_little(look: Dictionary):
	var vp: SubViewport = buttons[1].get_node("Little")
	for c in vp.get_children():
		c.queue_free()
	var ship := game.Ship.new() as Node3D
	ship.wear(look)
	ship.set_process(false)
	ship.wake.visible = false
	ship.face(90)
	vp.add_child(ship)
	var cam := Camera3D.new()
	cam.fov = 4.0
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 32, 13), Vector3(0, 0.15, 0), Vector3(0, 0, -1))
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE


## Every letter and picture drawn once, out of sight behind the intro
func warm(on: bool):
	var was := get_node_or_null("Warm")
	if was:
		was.queue_free()
	if not on:
		return
	var w := Control.new()
	w.name = "Warm"
	add_child(w)
	move_child(w, 0)
	var i := 0
	for k in Pictures.ICONS:
		UI.image(w, Pictures.icon(k), UI.rect(i * 50, 0, 50, 50))
		i += 1
	for k in Pictures.PICS:
		UI.image(w, Pictures.pic(k), UI.rect(i * 50, 0, 50, 50))
		i += 1
	var y := 60
	for s in [82, 68]:
		UI.text(w, "The Xx pot cup bag box is on in was has pig dog cat hen", s, UI.rect(0, y, 1600, 100), UI.INK, false, UI.reading())
		UI.text(w, "abcdefghijklmnopqrstuvwxyz.!TAI", s, UI.rect(0, y + 100, 1600, 100), UI.INK, false, UI.reading())
		y += 200
