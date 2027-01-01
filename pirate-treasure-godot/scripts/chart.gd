extends Control
## The sea chart: an old map with every voyage as an island on it. The islands are cards that stand up off the page as in a
## pop-up book, each a photograph of the voyage's own 3D island. The page is painted once and kept, and the rest are pictures,
## so that this whole screen costs the TV next to nothing.

const UI := preload("res://scripts/ui.gd")
const Map := preload("res://scripts/chart_map.gd")
const Levels := preload("res://scripts/levels.gd")
const Lines := preload("res://scripts/lines.gd")
const Isles := preload("res://scripts/isles.gd")
const World := preload("res://scripts/world.gd")
const Pictures := preload("res://scripts/pictures.gd")
const Purse := preload("res://scripts/purse.gd")
const S := UI.S
const INK := Color("5a3a22")
const INK2 := Color("8b6a44")
const PAPER := Color("ecd9ab")
const CELL := 256

var game: Node
var map: Map
var page_vp := SubViewport.new()
var page := Control.new()
var cards_vp := SubViewport.new()
var stand := {}                          # voyage: its card's node
var flags := {}
var cards := Control.new()
var glow := Control.new()
var next_ring := Control.new()
var ship := TextureRect.new()
var ship_vp := SubViewport.new()
var arrow_pic: TextureRect
var card: Panel
var card_words: Label
var card_pic: TextureRect
var purse: Purse
var sel := 0
var next := 0
var sailing := false
var trip := []                           # [points, lengths, seconds, t, what then]
var clock := 0.0
var stale := true
var ship_ang := 90.0
var wearing := {}
var all := Rect2(0, 0, 1920, 1080)      # as much of the page as the screen shows
var bg := TextureRect.new()


func _init(g: Node):
	game = g
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2(1920, 1080)
	page_vp.size = Vector2i(1920, 1080)
	page_vp.disable_3d = true
	page_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	page.size = Vector2(1920, 1080)
	page.draw.connect(_paint)
	page_vp.add_child(page)
	add_child(page_vp)
	bg.texture = page_vp.get_texture()
	bg.size = Vector2(1920, 1080)
	add_child(bg)
	for c in [next_ring, glow, cards]:
		c.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(c)
	glow.draw.connect(_glow)
	next_ring.draw.connect(_next_ring)
	cards_vp.transparent_bg = true
	cards_vp.own_world_3d = true
	cards_vp.msaa_3d = Viewport.MSAA_4X
	cards_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(cards_vp)
	ship_vp.size = Vector2i(240, 240)
	ship_vp.transparent_bg = true
	ship_vp.own_world_3d = true
	ship_vp.msaa_3d = Viewport.MSAA_4X
	ship_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(ship_vp)
	ship.texture = ship_vp.get_texture()
	ship.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ship.size = Vector2.ONE * 150 * S
	ship.pivot_offset = ship.size / 2
	add_child(ship)
	arrow_pic = UI.image(self, Pictures.icon("arrow"), UI.rect(0, 0, 72, 72))
	card = UI.box(self, UI.rect(330, 784, 940, 96), UI.plate(UI.CREAM, UI.INK, 6, 30, 8))
	card_words = UI.text(card, "", 58, UI.rect(0, -2, 940, 96), UI.INK)
	card_pic = UI.image(card, null, UI.rect(20, 16, 62, 62))
	purse = Purse.new(Vector2(36, 792))
	add_child(purse)


## The old map goes on to the edges of the screen, whatever its shape
func spread(to: Rect2):
	if to == all:
		return
	all = to
	page_vp.size = Vector2i(all.size.ceil())
	page.position = -all.position
	bg.position = all.position
	bg.size = Vector2(page_vp.size)
	if map:
		page.queue_redraw()
		page_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func levels_changed():
	stale = true


## Everything on the chart that depends on the voyages: worked out behind the curtain, and only when they've changed
func _make():
	stale = false
	map = Map.new(game.LV)
	page.queue_redraw()
	page_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	for c in cards.get_children() + cards_vp.get_children():
		c.queue_free()
	stand = {}
	flags = {}
	# the voyages' islands, side by side in one photograph
	var n: int = map.order.size()
	var cols := mini(n, 6)
	var rows := ceili(n / float(cols))
	cards_vp.size = Vector2i(cols, rows) * CELL
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_FRUSTUM
	cards_vp.add_child(cam)
	var tall := rows * 2.6
	cam.rotation.x = -PI / 2
	cam.position = Vector3(0, 40, 21)
	cam.set_frustum(tall * 20 / 40.0, Vector2(0, 21 * 20 / 40.0), 20, 60)
	var i := 0
	for k in map.order:
		var v: Dictionary = game.LV.voyages[k]
		var o: Dictionary = v.islands[v.clues[0].to]
		if o.x:                           # the X stays a secret: only a palm tree shows
			o = {x = false, place = "palm", animal = "", big = false}
		var isle := Isles.whole(o, true)
		var fit := 2.3 / maxf(2.0, Levels.width(o) + 0.15)
		isle.scale = Vector3.ONE * fit
		isle.position = Vector3((i % cols - (cols - 1) / 2.0) * 2.6, 0, (i / cols - (rows - 1) / 2.0) * 2.6 + 0.55)
		cards_vp.add_child(isle)
		var c: Dictionary = map.isl[k]
		var tex := AtlasTexture.new()
		tex.atlas = cards_vp.get_texture()
		tex.region = Rect2((i % cols) * CELL, (i / cols) * CELL, CELL, CELL)
		var wide: float = c.r * 2.75
		var t := UI.image(cards, tex, UI.rect(c.x - wide / 2, c.y - wide * 0.72, wide, wide))
		t.pivot_offset = t.size * Vector2(0.5, 0.86)      # it folds up from its near edge
		stand[k] = t
		var fs := maxf(0.6, c.r / 80.0)
		var f := UI.image(cards, Pictures.icon("flag"), UI.rect(c.x + c.r * 0.72 - 10 * fs, c.y + c.r * 0.16 - 74 * fs, 70 * fs, 80 * fs))
		f.pivot_offset = f.size * Vector2(0.15, 0.93)
		flags[k] = f
		i += 1
	cards_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func _dress_ship():
	if wearing == game.save.look:
		return
	wearing = game.save.look.duplicate()
	for c in ship_vp.get_children():
		c.queue_free()
	var o: Node3D = game.Ship.new()
	o.wear(wearing)
	o.set_process(false)
	o.wake.visible = false
	ship_vp.add_child(o)
	var cam := Camera3D.new()
	cam.fov = 4.0
	ship_vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 34, 0.01), Vector3(0, 0, 0), Vector3(0, 0, -1))
	ship_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func warm():
	_make()
	_dress_ship()


# ---------------------------------------------------------------- the page

func _paint():
	if map == null:
		return
	var c := page
	var a := all.position
	var z := all.end
	c.draw_rect(all, PAPER)
	# folds
	for x in [533, 800, 1066]:
		c.draw_line(Vector2(x * S, a.y), Vector2(x * S, z.y), Color("d5ba84", 0.7), 3 * S)
	c.draw_line(Vector2(a.x, 450 * S), Vector2(z.x, 450 * S), Color("d5ba84", 0.7), 3 * S)
	for rc in map.regions:
		var dice := RandomNumberGenerator.new()
		dice.seed = Levels.hash_of(rc.name)
		var b := _border(rc.x + 6, rc.y + 6, rc.w - 12, rc.h - 12, dice)
		c.draw_colored_polygon(b, Color("c4c39a", 0.30))
		UI.dashes(c, b, [18 * S, 9 * S], Color(INK2, 0.85), 3 * S, true)
		for n in roundi(rc.w * rc.h / 26000):
			var at := Vector2(rc.x + 40 + dice.randf() * (rc.w - 110), rc.y + 100 + dice.randf() * (rc.h - 130))
			var d := "M0 0"
			for i in dice.randi_range(1, 3):
				d += "q9-7 18 0t18 0"
			for l in UI.path(d, at * S, S, 4.0):
				c.draw_polyline(l, Color(INK2, 0.6), 2.4 * S, true)
		# the sea's name in ink, with a little flourish at each end
		var fs := Map.name_size(rc)
		var px := roundi(fs * S)
		var font := UI.bold()
		var w := font.get_string_size(rc.name, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var base := Vector2((rc.x + rc.w / 2) * S - w / 2, (rc.y + 58) * S)
		c.draw_string_outline(font, base, rc.name, HORIZONTAL_ALIGNMENT_LEFT, -1, px, int(10 * S), PAPER)
		c.draw_string(font, base, rc.name, HORIZONTAL_ALIGNMENT_LEFT, -1, px, INK)
		for s in [-1, 1]:
			for l in UI.path("M0 0q%d-8 %d 0t%d-2" % [-15 * s, -30 * s, -30 * s], Vector2(rc.x + rc.w / 2 + s * (w / S / 2 + 62), rc.y + 74) * S, S):
				c.draw_polyline(l, INK2, 2.4 * S, true)
	# the trail
	for r in map.route:
		var line := PackedVector2Array()
		for sg in r.draw:
			for t in 12:
				line.append(Map.cub(sg, t / 12.0) * S)
		line.append(r.draw[-1][3] * S)
		UI.dashes(c, line, [12, 11, 8, 12, 14, 10, 9, 13, 11, 9].map(func(d): return d * S), Color("a8432a"), 5 * S)
	_doodles(c)
	# ripples round the islands
	for k in map.order:
		var o: Dictionary = map.isl[k]
		for q in [[1.16, 0.68, 2.6, 0.7], [1.34, 0.82, 1.9, 0.45]]:
			UI.dashes(c, UI.ellipse(Vector2(o.x, o.y + o.r * 0.1) * S, o.r * q[0] * S, o.r * q[1] * S, 48), [o.r * 0.5 * S, o.r * 0.14 * S], Color(INK2, q[3]), q[2] * S, true)
		c.draw_colored_polygon(UI.ellipse(Vector2(o.x + 4, o.y + o.r * 0.20) * S, o.r * 1.02 * S, o.r * 0.52 * S), Color(INK, 0.28))
	_compass(c, Vector2(1488, 806), 58)
	# aged edges
	var rim := PackedVector2Array([a, Vector2(z.x, a.y), z, Vector2(a.x, z.y)])
	var inner := PackedVector2Array([a + Vector2(210, 170), Vector2(z.x - 210, a.y + 170), z - Vector2(210, 170), Vector2(a.x + 210, z.y - 170)])
	for i in 4:
		var j := (i + 1) % 4
		c.draw_polygon(PackedVector2Array([rim[i], rim[j], inner[j], inner[i]]), PackedColorArray([Color("6a3a14", 0.42), Color("6a3a14", 0.42), Color("7a4a1e", 0.0), Color("7a4a1e", 0.0)]))
	c.draw_style_box(_frame(INK, 5, 22), all.grow(-8 * S))
	UI.dashes(c, PackedVector2Array([a + Vector2(22, 22) * S, Vector2(z.x - 22 * S, a.y + 22 * S), z - Vector2(22, 22) * S, Vector2(a.x + 22 * S, z.y - 22 * S)]), [14 * S, 8 * S], Color(INK2, 0.7), 2 * S, true)


static func _frame(colour: Color, w: float, r: float) -> StyleBoxFlat:
	var s := UI.plate(Color.TRANSPARENT, colour, w, r)
	s.draw_center = false
	return s


## A wobbly line round a sea, as if drawn by hand
static func _border(x: float, y: float, w: float, h: float, dice: RandomNumberGenerator) -> PackedVector2Array:
	var p := []
	var c := 46.0
	for e in [[x + c, y, x + w - c, y], [x + w, y + c, x + w, y + h - c], [x + w - c, y + h, x + c, y + h], [x, y + h - c, x, y + c]]:
		var n := maxi(2, roundi(Vector2(e[2] - e[0], e[3] - e[1]).length() / 60))
		for i in n:
			var t := i / float(n)
			p.append(Vector2(e[0] + (e[2] - e[0]) * t + dice.randf_range(-3.5, 3.5), e[1] + (e[3] - e[1]) * t + dice.randf_range(-3.5, 3.5)))
	var out := PackedVector2Array()
	for i in p.size():
		var a: Vector2 = (p[i - 1] + p[i]) / 2
		var b: Vector2 = (p[i] + p[(i + 1) % p.size()]) / 2
		for t in 5:
			var u := t / 5.0
			out.append(a.lerp(p[i], u).lerp(p[i].lerp(b, u), u) * S)
	return out


func _compass(c: Control, at: Vector2, r: float):
	c.draw_circle(at * S, r * S, Color("f1e2ba"))
	c.draw_arc(at * S, r * S, 0, TAU, 64, INK, 3 * S, true)
	UI.dashes(c, UI.ellipse(at * S, r * 0.82 * S, r * 0.82 * S), [3 * S, 5 * S], INK2, 1.6 * S, true)
	for i in [1, 3, 5, 7, 0, 2, 4, 6]:
		var l := r * (0.7 if i % 2 else 1.12)
		var w := r * (0.1 if i % 2 else 0.16)
		for s in [1, -1]:
			var pts := PackedVector2Array(Array([Vector2(0, -l), Vector2(w * s, 0), Vector2(0, w * 0.6)]).map(func(p): return (at + p.rotated(i * PI / 4)) * S))
			var col := (Color("cf4a2f") if i == 0 else (Color("c9a874") if i % 2 else Color("e8d6a8"))) if s > 0 else (Color("a83c26") if i == 0 else (Color("a8875a") if i % 2 else Color("c9a874")))
			UI.shape(c, pts, col, INK, 2 * S)
	c.draw_circle(at * S, r * 0.1 * S, UI.MUST)
	c.draw_arc(at * S, r * 0.1 * S, 0, TAU, 20, INK, 2 * S, true)
	c.draw_string(UI.bold(), (at + Vector2(-r * 0.13, -r * 1.18)) * S, "N", HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(r * 0.42 * S), INK)


## A smiling whale and a little fish, where the sea is emptiest
func _doodles(c: Control):
	var trail := []
	for r in map.route:
		for sg in r.draw.slice(1, -1):
			for n in [1, 3, 5, 7, 9]:
				trail.append(Map.cub(sg, n / 10.0))
	var spots := []
	for gx in range(150, 1460, 60):
		for gy in range(140, 740, 50):
			var g := Vector2(gx, gy)
			if map.regions.any(func(rc): return absf(gx - rc.x - rc.w / 2) < rc.name.length() * 14 + 170 and absf(gy - rc.y - 58) < 80):
				continue
			var d := Vector2((1480 - gx) / 1.2, 800 - gy).length() - 100
			for k in map.order:
				var o: Dictionary = map.isl[k]
				d = minf(d, minf(Vector2((o.x - gx) / 1.5, o.y - gy).length() - o.r, o.dock.distance_to(g) - 40))
			for p in trail:
				d = minf(d, p.distance_to(g) - 45)
			spots.append([d, g])
	spots.sort_custom(func(a, b): return a[0] > b[0])
	var used := []
	for s in spots:
		if used.size() >= 2 or s[0] < 55:
			break
		if used.all(func(u): return u.distance_to(s[1]) > 400):
			var k := clampf(s[0] / 90.0, 0.6, 1.1)
			if used.is_empty():
				_drawing(c, s[1], k, [["M-44 6C-44-20-10-30 14-24C34-20 44-6 46 6C30 14 10 16-6 14C-24 12-36 14-44 6Z", "d9c79a"], ["M46 6C52-2 60-6 66-14", ""], ["M46 6C54 8 62 6 70 0", ""], ["M-26 4Q-18 10-10 5", ""], ["M-6-28Q-12-44-20-46", ""], ["M-6-28Q-4-46 2-50", ""], ["M-6-28Q2-40 12-40", ""], ["M-60 22q8-6 16 0t16 0t16 0t16 0t16 0t16 0", ""]], Vector2(-28, -6))
			else:
				_drawing(c, s[1], k, [["M18 0L30-10L30 10Z", "e2b98a"], ["M-22 0C-14-14 10-14 18 0C10 14-14 14-22 0Z", "e2b98a"], ["M-2-8Q2 0-2 8", ""]], Vector2(-12, -2))
			used.append(s[1])


func _drawing(c: Control, at: Vector2, k: float, shapes: Array, eye: Vector2):
	for s in shapes:
		for l in UI.path(s[0], at * S, k * S, 4.0):
			if s[1]:
				UI.shape(c, l.slice(0, l.size() - 1) if l[0].is_equal_approx(l[-1]) else l, Color(s[1]), INK, 2.6 * S)
			else:
				c.draw_polyline(l, INK, 2.6 * S, true)
	c.draw_circle((at + eye * k) * S, 2.6 * k * S, INK)


# ---------------------------------------------------------------- what's picked

func _glow():
	if map == null:
		return
	var o: Dictionary = map.isl[sel]
	var mid := Vector2(0, 0)
	for q in [[1.62, 0.30], [1.50, 0.45], [1.38, 0.8]]:
		glow.draw_colored_polygon(UI.ellipse(mid, o.r * q[0] * S, o.r * q[0] * 0.64 * S), Color("f9dd84", q[1]))
	var ring := UI.ellipse(mid, o.r * 1.42 * S, o.r * 0.90 * S, 56)
	ring.append(ring[0])
	glow.draw_polyline(ring, INK, 11 * S, true)
	glow.draw_polyline(ring, UI.MUST, 7 * S, true)
	glow.draw_polyline(ring, Color("fffaf0"), 2 * S, true)


func _next_ring():
	if map == null:
		return
	var o: Dictionary = map.isl[next]
	UI.dashes(next_ring, UI.ellipse(Vector2(o.x, o.y + o.r * 0.1) * S, o.r * 1.6 * S, o.r * 1.04 * S, 56), [7 * S, 9 * S], UI.MUST, 6 * S, true)


func focus(k: int, speak: bool):
	var was: int = map.isl[sel].sea if sel < map.isl.size() else -1
	sel = k
	var o: Dictionary = map.isl[k]
	glow.queue_redraw()
	UI.tween(glow).tween_property(glow, "position", Vector2(o.x, o.y + o.r * 0.1) * S, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	var v: Dictionary = game.LV.voyages[k]
	card_words.text = "%d. %s" % [k + 1, v.title]
	card_pic.texture = Pictures.icon("flag") if game.save.done.has(v.title) else (Pictures.icon("star") if k == next else null)
	var w := UI.bold().get_string_size(card_words.text, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(58 * S)).x / S
	var room := 790.0 if card_pic.texture else 900.0
	card_words.scale = Vector2.ONE * minf(1.0, room / w)
	card_words.position.x = (40.0 if card_pic.texture else 0.0) * S
	card_pic.position.x = maxf(12, 470 + 40 - minf(w, room) / 2 - 80) * S
	# it stands up a little straighter
	var t: TextureRect = stand[k]
	var tw := UI.tween(t)
	tw.tween_property(t, "scale", Vector2(1.10, 1.16), 0.16).set_ease(Tween.EASE_OUT)
	tw.tween_property(t, "scale", Vector2(1.06, 1.06), 0.14)
	for other in stand:
		if other != k and stand[other].scale != Vector2.ONE:
			UI.tween(stand[other]).tween_property(stand[other], "scale", Vector2.ONE, 0.2)
	if speak and o.sea != was:
		game.say(game.LV.seas[o.sea].name + "!")


## from is the voyage that has just been finished, or -1
func open(from: int):
	if stale or map == null:
		_make()
	_dress_ship()
	next = Map.next_up(game.LV, game.cur, game.save.done)
	sel = next
	next_ring.queue_redraw()
	purse.count(game.save.coins)
	sailing = false
	trip = []
	for k in flags:
		UI.still(flags[k])
		flags[k].visible = game.save.done.has(game.LV.voyages[k].title) and k != from
		flags[k].scale = Vector2.ONE
	focus(next, false)
	UI.still(glow)
	glow.position = Vector2(map.isl[next].x, map.isl[next].y + map.isl[next].r * 0.1) * S
	# the islands pop up off the page, one after another
	var i := 0
	for k in map.order:
		var t: TextureRect = stand[k]
		t.scale = Vector2(1, 0.03)
		var to := Vector2(1.06, 1.06) if k == next else Vector2.ONE
		var tw := UI.tween(t)
		tw.tween_interval(0.35 + i * 0.05)
		tw.tween_property(t, "scale", to, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		i += 1
	if from >= 0 and from < map.isl.size():
		_park(from)
		sailing = true
		game.later(0.9, func():
			var f: TextureRect = flags[from]
			f.visible = true
			UI.tween(f).tween_property(f, "scale", Vector2.ONE, 0.6).from(Vector2(0.6, 0.02)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			game.sound.play("pop")
			game.sound.play("bell")
			game.say(Lines.FLAG))
		game.after_talk(2.6, func(): go(from, next, func():
			sailing = false
			game._take_new()
			game.say(game.ok_or(Lines.NEXT, Lines.NEXT_TAP))))
	else:
		_park(next)
		game.later(0.25, func(): game.say(game.ok_or(Lines.PICK, Lines.PICK_TAP)))


func _park(k: int):
	ship.position = map.isl[k].dock * S - ship.pivot_offset
	ship_ang = 90.0


## The ship sails along the trail
func go(a: int, b: int, done: Callable):
	if a == b:
		done.call()
		return
	var pts := map.way(a, b)
	var sum := [0.0]
	for i in range(1, pts.size()):
		sum.append(sum[-1] + pts[i].distance_to(pts[i - 1]))
	trip = [pts, sum, clampf(0.5 + sum[-1] / 300.0, 1.2, 4.5), 0.0, done]


func _process(dt: float):
	if not is_visible_in_tree():
		return
	clock += dt
	if map == null:
		return
	var o: Dictionary = map.isl[sel]
	var at := Vector2(o.x - 36, o.y - o.r * 1.62 - 62 + 9 * sin(clock * 5.2)) * S
	arrow_pic.position = arrow_pic.position.lerp(at, 1.0 - exp(-dt * 14.0)) if absf(arrow_pic.position.x - at.x) > 1 else at
	arrow_pic.position.y = maxf(arrow_pic.position.y, 2)
	arrow_pic.visible = not sailing
	ship.rotation = deg_to_rad(ship_ang + 4 * sin(clock * 2.2))
	if trip.is_empty():
		return
	trip[3] += dt
	var u := clampf(trip[3] / trip[2], 0, 1)
	u = u * u * (3 - 2 * u)
	var pts: Array = trip[0]
	var far: float = trip[1][-1] * clampf((u - 0.06) / 0.88, 0, 1)
	var i: int = clampi(trip[1].bsearch(far) - 1, 0, pts.size() - 2)
	var p: Vector2 = pts[i].lerp(pts[i + 1], clampf((far - trip[1][i]) / maxf(0.01, trip[1][i + 1] - trip[1][i]), 0, 1))
	ship.position = p * S - ship.pivot_offset
	var ahead: Vector2 = pts[mini(i + 2, pts.size() - 1)] - pts[maxi(i - 1, 0)]
	var want := rad_to_deg(ahead.angle()) + 90.0 if u < 0.94 else 90.0       # and it turns to wait side on
	ship_ang += Map.half(want - ship_ang) * (1.0 - exp(-dt * 9.0))
	if trip[3] >= trip[2] + 0.15:
		var done: Callable = trip[4]
		trip = []
		ship_ang = 90.0
		done.call()


# ---------------------------------------------------------------- controls

func arrow(w: String):
	if sailing:
		return
	var k := map.beside(sel, game.Sailing.DIRS[w])
	if k >= 0:
		game.sound.play("tick")
		focus(k, true)


func ok():
	if sailing:
		return
	game.sound.play("pop")
	game.start_voyage(sel)


func tap(at: Vector2):
	if sailing:
		return
	if not Rect2(330, 784, 940, 100).has_point(at):
		var best := -1
		var near := 1.7
		for k in map.order:
			var o: Dictionary = map.isl[k]
			var d: float = at.distance_to(Vector2(o.x, o.y)) / o.r
			if d < near:
				near = d
				best = k
		if best < 0:
			return
		if best != sel:
			focus(best, false)
	ok()
