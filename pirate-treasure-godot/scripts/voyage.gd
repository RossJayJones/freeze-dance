extends Node3D
## One voyage's sea: the islands, their clouds, the ship, and the shark, crocodile and kraken. What happens on it is decided
## in game.gd and sailing.gd; this shows it, and keeps track of who is where.

const Facts := preload("res://scripts/facts.gd")
const Store := preload("res://scripts/store.gd")
const World := preload("res://scripts/world.gd")
const Levels := preload("res://scripts/levels.gd")
const Isles := preload("res://scripts/isles.gd")
const Sailing := preload("res://scripts/sailing.gd")
const Ship := preload("res://scripts/ship.gd")
const Thing := preload("res://scripts/thing.gd")
const UI := preload("res://scripts/ui.gd")
const STEP := 1.5                        # a shark swims on to the next square this often
const SWIM := 0.95                       # and takes this long over it
const NEAR := 0.03

var game: Node
var isl := []                            # as levels.gd lays them out, each with its node
var blocked := {}
var clouds := []                         # [the cloud, its island]
var shown := false                       # have the clouds parted?
var cross: Thing
var cross_at := 0.0
var beasts := []                         # {name, node, occ, gone, and a shark's lane, k, d, cur}
var ship: Ship
var stuff := Node3D.new()                # everything that belongs to this voyage only
var gull: Thing
var gull_t := -8.0
var gull_y := 200.0
var gull_dir := 1.0
var gull_span := Vector2(0, 1600)        # as wide as the sea that shows
var beat := 0.0
var clock := 0.0


func _init(g: Node):
	game = g
	add_child(stuff)
	ship = Ship.new()
	add_child(ship)
	gull = Thing.new("gull", Store.maker("sea_art", "gull"), Facts.gull_life(), World.flat(), 0.9)
	gull.visible = false
	add_child(gull)


func build(v: Dictionary, shark: String):
	for c in stuff.get_children():
		c.queue_free()
	isl = v.L.isl
	blocked = {}
	clouds = []
	beasts = []
	shown = false
	cross = null
	beat = 0.0
	for o in isl:
		for q in o.t:
			blocked[q] = true
		var n := Node3D.new()
		var w: int = o.t.size()
		n.position = World.sq(o.t[0].x + (w - 1) / 2.0, o.t[0].y)
		stuff.add_child(n)
		o.node = n
		var place := Isles.place_of(o)
		if o.t[0].y == 0 and place in ["rock", "hut"]:
			# tall things in the top row are a little smaller and lower, so that no head goes off the screen
			n.scale = Vector3.ONE * 0.9
			n.position.z += 0.13
		if o.cloud:
			# only sand: what's under the cloud isn't there until it parts
			n.add_child(Isles.land(w, ""))
			var c := Thing.new("cloud", Store.maker("sea_art", "cloud"), [], World.lean(), 1.0)
			c.position = World.under(Vector2(Levels.OX + (o.t[0].x + 1.0) * World.T, Levels.OY + (o.t[0].y + 0.32) * World.T), 1.0)
			c.ground(World.LAND)
			stuff.add_child(c)
			clouds.append([c, o, c.position, randf() * TAU])
			continue
		n.add_child(Isles.land(w, place, o.big))
		if o.animal:
			n.add_child(Isles.animal(o))
	for q in v.L.shoal:
		blocked[q] = true
		var s := Thing.new("shoal", Store.maker("sea_art", "shoal"), Facts.water_life(), World.flat())
		s.position = World.sq(q.x, q.y)
		stuff.add_child(s)
	var n := 0
	for lane in v.L.sharks:
		var z := {name = "shark", lane = lane, k = lane.size() - 1 if n % 2 else 0, d = -1 if n % 2 else 1, gone = false, kind = "shark" if shark == "a" else "fin"}
		z.cur = lane[z.k]
		z.occ = [z.cur]
		z.node = _beast(z.kind)
		z.node.position = World.sq(z.cur.x, z.cur.y)
		z.facing = 0
		beasts.append(z)
		_face(z, true)
		n += 1
	if v.L.croc != null:
		var z := {name = "crocodile", gone = false, at = v.L.croc, occ = [v.L.croc], node = _beast("croc"), yawn = randf_range(3, 6)}
		z.node.position = World.sq(z.at.x, z.at.y)
		beasts.append(z)
	if v.L.kraken != null:
		var a: Vector2i = v.L.kraken
		var z := {name = "kraken", gone = false, at = a, all = [a, a + Vector2i(1, 0), a + Vector2i(0, 1), a + Vector2i(1, 1)], node = _beast("kraken")}
		z.occ = z.all
		z.node.position = World.sq(a.x + 0.5, a.y + 0.5)
		beasts.append(z)


func _beast(id: String) -> Thing:
	var t := Thing.new(id, Store.maker("sea_art", id), Facts.beast_life(id), World.flat(), 1.3 if id == "croc" else 1.0)
	t.near(NEAR)
	stuff.add_child(t)
	return t


func free_at(q: Vector2i) -> bool:
	return q.x >= 0 and q.y >= 0 and q.x < Levels.COLS and q.y < Levels.ROWS and not blocked.has(q)


func beast_at(q: Vector2i) -> Dictionary:
	for z in beasts:
		if q in z.occ:
			return z
	return {}


func in_lane(q: Vector2i) -> bool:
	return beasts.any(func(z): return z.has("lane") and q in z.lane)


## The islands right beside a square
func near_to(q: Vector2i) -> Array:
	return range(isl.size()).filter(func(k): return isl[k].t.any(func(t): return absi(t.x - q.x) + absi(t.y - q.y) == 1))


## Over the middle of an island, on the stage
func top_of(k: int) -> Vector2:
	var t: Array = isl[k].t
	return Vector2(Levels.OX + (t[0].x + t.size() / 2.0) * World.T, Levels.OY + (t[0].y + 0.5) * World.T - 40.0 * World.T / 128)


func x_isle() -> int:
	for k in isl.size():
		if isl[k].x:
			return k
	return 0


# ---------------------------------------------------------------- clouds

## The ship has come up to one too early: a soft wobble, no words and no hint
func puff(o: Dictionary):
	for c in clouds:
		if c[1] == o and not shown:
			var tw := UI.tween(c[0])
			for s in [Vector3(1.06, 1, 0.95), Vector3(0.97, 1, 1.04), Vector3.ONE]:
				tw.tween_property(c[0], "scale", s, 0.23).set_trans(Tween.TRANS_SINE)


## All three part at once. Two have only trees or rocks under them, and the third has the X
func reveal():
	if shown or clouds.is_empty():
		return
	shown = true
	game.sound.play("unroll")
	for c in clouds:
		var t: Thing = c[0]
		var tw := UI.tween(t, "part")
		tw.tween_method(func(u: float):
			var e := u * u * (3 - 2 * u)
			t.move(3, Vector3(-190 * e, 14 * e, 40 * e), smoothstep(0.35, 1.0, u))
			t.move(5, Vector3(190 * e, 14 * e, 40 * e), smoothstep(0.35, 1.0, u))
			t.move(4, Vector3(0, 100 * e, 60 * e), smoothstep(0.25, 0.9, u)), 0.0, 1.0, 1.3)
	game.later(0.55, func():
		for c in clouds:
			_pop(c[1])
		game.fx.sparkles(top_of(x_isle()) - Vector2(0, 20), 14, 70)
		game.sound.play("bell"))
	game.later(1.4, func():
		for c in clouds:
			c[0].visible = false)


## What's on an island stands up out of the sand, as in a pop-up book
func _pop(o: Dictionary):
	var place := Isles.place_of(o)
	var fold := Node3D.new()
	fold.position = Vector3(0, 0, 0.27)
	o.node.add_child(fold)
	var p := Thing.new("prop_" + place, Store.maker("sea_art", "prop", [place]), Facts.life("palm") if place == "decoy_palm" else [], World.flat())
	p.position = -fold.position
	p.ground(World.LAND)
	fold.add_child(p)
	if o.x:
		cross = Isles.cross()
		cross.position -= fold.position
		cross.set_meta("size", cross.body.basis)
		fold.add_child(cross)
		cross_at = clock
	fold.scale = Vector3(1, 1, 0.02)
	fold.create_tween().tween_property(fold, "scale:z", 1.0, 0.75).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The X jumps for joy
func cheer():
	if cross:
		var tw := UI.tween(cross)
		for r in [-12.0, 10.0, 0.0]:
			tw.tween_property(cross, "rotation:y", deg_to_rad(r), 0.3).set_trans(Tween.TRANS_SINE)
	cross_at = clock - 100.0


# ---------------------------------------------------------------- the shark, the crocodile and the kraken

## A shark faces the way it swims. The mesh that swims left is the other one mirrored.
func _face(z: Dictionary, now := false):
	if z.facing == z.d:
		return
	z.facing = z.d
	var t: Thing = z.node
	var id: String = z.kind + ("" if z.d > 0 else "_left")
	var mesh: Array = Thing.Store.thing(id, func():
		return Store.maker("sea_art", "beast", [id]).call().meshes())
	var swap := func():
		t.body.mesh = mesh[0]
		if t.dark:
			t.dark.mesh = mesh[1]
		var life := Facts.beast_life(z.kind)
		if z.d < 0:
			life[0][3].x = -life[0][3].x
		t.both(&"at", life[0])
	if now:
		swap.call()
		return
	var tw := UI.tween(t, "face")
	tw.tween_property(t, "scale:x", 0.1, 0.14)
	tw.tween_callback(swap)
	tw.tween_property(t, "scale:x", 1.0, 0.16)


## Each shark swims up and down its lane, one square at a time
func _swim():
	var t: float = game.ms()
	var s: Sailing = game.sail
	for z in beasts:
		if z.gone or not z.has("lane"):
			continue
		var k: int = z.k + z.d
		if k < 0 or k >= z.lane.size():
			z.d = -z.d
			k = z.k + z.d
			_face(z)
		var to: Vector2i = z.lane[k]
		var from: Vector2i = z.cur
		if to == s.square(t) or to == Vector2i(s.pos(t).round()):
			if game.quiet() or t - s.hit_at < 1500.0:
				z.d = -z.d               # it waits politely, and turns round
				_face(z)
				continue
			game.struck("shark", to, (to - from).sign())
		z.k = k
		z.cur = to
		z.occ = [from, to]
		var tw := UI.tween(z.node, "swim")
		tw.tween_property(z.node, "position", World.sq(to.x, to.y), SWIM).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(func():
			if not z.gone:
				z.occ = [to])


## The cannon has given one a fright. Nothing is ever hurt: it goes away for a while.
func scare(z: Dictionary, at: Vector2):
	z.gone = true
	z.occ = []
	var t: Thing = z.node
	UI.still(t, "swim")
	game.hud.bang(game.hud.px(at - Vector2(0, 20)))
	var tw := UI.tween(t, "gone")
	match z.name:
		"shark":
			z.d = -1 if z.cur.x < Levels.COLS / 2.0 else 1
			_face(z)
			tw.tween_property(t, "position:y", 0.9, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			tw.tween_property(t, "position:y", 0.0, 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			tw.tween_property(t, "position:x", (minf(-3.0, game.seen().x / World.T - 1.5) if z.d < 0 else maxf(Levels.COLS + 3.0, game.seen().y / World.T + 1.0)), 1.05).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		"kraken":
			game.fx.ink(Vector2(Levels.OX + (z.at.x + 1) * World.T, Levels.OY + (z.at.y + 1) * World.T))
			tw.tween_property(t, "rotation:y", deg_to_rad(120), 1.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			tw.parallel().tween_property(t, "scale", Vector3.ONE * 0.02, 1.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		"crocodile":
			for i in 2:
				tw.tween_property(t, "scale", Vector3(1.08, 1, 0.9), 0.15)
				tw.tween_property(t, "scale", Vector3.ONE, 0.15)
			tw.tween_property(t, "scale", Vector3.ONE * 0.02, 1.0).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func(): t.visible = false)
	game.later(randf_range(20, 30), func(): come_back(z))


## Back again, but never right next to the ship
func come_back(z: Dictionary):
	var t: float = game.ms()
	var s: Sailing = game.sail
	var close := func(q: Vector2i) -> bool:
		var a := Vector2i(s.pos(t).round())
		var b := s.square(t)
		return absi(q.x - a.x) + absi(q.y - a.y) <= 1 or absi(q.x - b.x) + absi(q.y - b.y) <= 1
	var o: Thing = z.node
	if z.has("lane"):
		var ok := range(z.lane.size()).filter(func(k): return not close.call(z.lane[k]))
		if ok.is_empty():
			game.later(3.0, func(): come_back(z))
			return
		z.k = ok.pick_random()
		z.cur = z.lane[z.k]
		z.occ = [z.cur]
		UI.still(o, "gone")
		o.position = World.sq(z.cur.x, z.cur.y)
	else:
		var sq: Array = z.get("all", [z.at])
		if sq.any(close):
			game.later(3.0, func(): come_back(z))
			return
		z.occ = sq
		UI.still(o, "gone")
		o.rotation = Vector3.ZERO
	z.gone = false
	o.visible = true
	o.scale = Vector3.ONE * 0.05
	UI.tween(o, "back").tween_property(o, "scale", Vector3.ONE, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- every frame

func _process(dt: float):
	if not visible:
		return
	clock += dt
	if cross:
		var k := 1.0 + 0.15 * (0.5 - 0.5 * cos((clock - cross_at) * PI / 0.7))
		cross.body.basis = cross.get_meta("size") * k
		if cross.dark:
			cross.dark.basis = cross.body.basis
	if not shown:
		for c in clouds:
			c[0].position = c[2] + Vector3(sin(clock * 1.1 + c[3]) * 0.04, 0, cos(clock * 1.1 + c[3]) * 0.015)
	for z in beasts:
		if z.name == "crocodile" and not z.gone:
			z.yawn -= dt
			if z.yawn < 0.0:
				z.yawn = 9.0
				var t: Thing = z.node
				var tw := UI.tween(t, "yawn")
				var open := func(a: float):
					t.rest[4] = a
					t.both(&"rest", t.rest)
				tw.tween_method(open, 0.0, 0.42, 0.55).set_trans(Tween.TRANS_SINE)
				tw.tween_interval(0.5)
				tw.tween_method(open, 0.42, 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	if game.scene == "play":
		beat += dt
		if beat >= STEP:
			beat -= STEP
			_swim()
	# a gull goes over now and then
	gull_t += dt
	if gull_t > 26.0:
		gull_t = 0.0
		gull_span = game.seen()
		gull_dir = 1.0 if randf() < 0.5 else -1.0
		gull_y = randf_range(90, 330)
	gull.visible = gull_t >= 0.0 and gull_t < 15.0
	if gull.visible:
		var x := lerpf(gull_span.x - 100, gull_span.y + 100, gull_t / 15.0)
		gull.position = World.under(Vector2(x if gull_dir > 0 else gull_span.x + gull_span.y - x, gull_y + sin(gull_t * 0.7) * 30), 2.2)
		gull.rotation.y = -PI / 2 * gull_dir
