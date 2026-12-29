extends CanvasLayer
## Everything flat: the clue, the parrot, the treasure tray, the title and its buttons, and the other screens' pages. Always
## drawn at the screen's own size, so it stays sharp however small the 3D is.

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
	back.position = Vector2(10, 10) * S
	back.size = Vector2(70 if not pad_pic.visible else 122, 70) * S
	back.add_theme_stylebox_override("panel", UI.plate(UI.PAPER, UI.INK, 4, 35, 4))
	var room: bool = back.visible
	heading.position.x = (150 if room else 86) * S
	purse.edge.x = 150 if room else 16
	purse.count(shown)
	shop.head.position.x = (150 if room else 60) * S
	parents.head.position.x = (100 if room else 0) * S


# ---------------------------------------------------------------- a voyage

func _play(p: Control):
	heading = UI.text(p, "Follow the clues!", 54, UI.rect(86, 6, 700, 70), UI.CREAM, true, null, HORIZONTAL_ALIGNMENT_LEFT)
	heading.modulate.a = 0.0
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
	tray_x = tray_for(v)
	tray.size = Vector2(n * 80 + (n - 1) * 10 + 24, 104) * S
	tray.position = Vector2(tray_x, 8) * S
	for i in n:
		var slot := UI.box(tray, UI.rect(12 + i * 90, 12, 80, 80), UI.plate(Color("dcc28a"), Color("b0905c"), 3, 16))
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


func show_tray():
	if tray.visible:
		return
	tray.visible = true
	var y := 8.0 * S
	var tw := UI.tween(tray)
	tw.tween_property(tray, "position:y", y + 8, 0.42).from(y - 150 * S).set_ease(Tween.EASE_OUT)
	tw.tween_property(tray, "position:y", y, 0.18)


## It turns see-through while the ship is under it
func dim_tray(on: bool):
	if on != dim:
		dim = on
		UI.tween(tray, "dim").tween_property(tray, "modulate:a", 0.35 if on else 1.0, 0.3)


func slot_at(i: int) -> Vector2:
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


func show_heading(on: bool):
	UI.tween(heading).tween_property(heading, "modulate:a", float(on), 0.01 if on else 0.5)


## at: how far down it goes, clear of the chest
func show_banner(at: float):
	var tw := UI.tween(banner)
	banner.position.y = at * S
	banner.scale = Vector2.ONE * 0.2
	banner.modulate.a = 1.0
	tw.tween_property(banner, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(3.6)
	tw.tween_property(banner, "modulate:a", 0.0, 0.5)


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
	var play := UI.box(p, UI.rect(580, 470, 440, 170), UI.plate(UI.MUST, UI.INK, 7, 44, 12))
	UI.image(play, Pictures.icon("play"), UI.rect(58, 42, 86, 86))
	UI.text(play, "Play", 112, UI.rect(150, 14, 240, 140), UI.INK)
	var ship := UI.box(p, UI.rect(620, 690, 360, 120), UI.plate(UI.PAPER, UI.INK, 6, 36, 9))
	UI.text(ship, "My ship", 60, UI.rect(118, 14, 230, 90), UI.INK)
	var little := SubViewport.new()       # the player's own ship, drawn once each time it changes
	little.name = "Little"
	little.size = Vector2i(230, 230)
	little.transparent_bg = true
	little.own_world_3d = true
	little.msaa_3d = Viewport.MSAA_4X
	little.render_target_update_mode = SubViewport.UPDATE_DISABLED
	ship.add_child(little)
	UI.image(ship, little.get_texture(), UI.rect(6, 4, 112, 112))
	var gear := UI.box(p, UI.rect(1452, 740, 118, 118), UI.plate(UI.PAPER, UI.INK, 6, 59, 8))
	UI.image(gear, Pictures.icon("gear"), UI.rect(20, 20, 78, 78))
	warn = UI.box(gear, UI.rect(92, -6, 32, 32), UI.plate(UI.RED, UI.INK, 4, 16))
	warn.visible = false
	buttons = [play, ship, gear]


func choose(i: int):
	for n in 3:
		var b: Panel = buttons[n]
		var on := n == i
		var ring := b.get_node_or_null("Ring") as Panel
		if ring == null:
			ring = UI.box(b, Rect2(Vector2.ONE * -16 * S, b.size + Vector2(32, 32 + [12, 9, 8][n]) * S), UI.plate(UI.CREAM, Color.TRANSPARENT, 0, [58, 50, 80][n], 0, 9, Color(UI.CREAM, 0.45)))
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
