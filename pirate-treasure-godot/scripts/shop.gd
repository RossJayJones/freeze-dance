extends Control
## My ship: the ship up close on the left, trying on whatever is picked, and the sails, flags and paint on the right.

const Store := preload("res://scripts/store.gd")
const UI := preload("res://scripts/ui.gd")
const Items := preload("res://scripts/shop_list.gd")
const Lines := preload("res://scripts/lines.gd")
const Pictures := preload("res://scripts/pictures.gd")
const Purse := preload("res://scripts/purse.gd")
const Thing := preload("res://scripts/thing.gd")
const S := UI.S

var game: Node
var side: Panel
var all := Rect2(0, 0, 1920, 1080)      # as much of the page as the screen shows
var head: Label
var info: Label
var small: Label
var purse: Purse
var tiles := []                          # by row: [{panel, tag, tick, coin, id}]
var row := 0
var at := [0, 0, 0]
var set_: Node3D
var ship: Node3D
var cam: Camera3D
var clock := 0.0
var spin := 0.0                          # a turn for joy


func _init(g: Node):
	game = g
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2(1920, 1080)
	side = UI.box(self, UI.rect(584, -20, 1060, 960), UI.plate(Color("ecd9ab"), Color("8b6a44"), 6, 30, 0, 12, Color("1f4a50", 0.35)))
	side.name = "Page"
	head = UI.text(self, "My ship", 88, UI.rect(60, 22, 420, 110), UI.CREAM, true, null, HORIZONTAL_ALIGNMENT_LEFT)
	info = UI.text(self, "", 52, UI.rect(20, 742, 550, 66), UI.CREAM, true)
	small = UI.text(self, "", 40, UI.rect(20, 808, 550, 52), UI.CREAM, true)
	purse = Purse.new(Vector2(1566, 26), true, 0.92)
	for r in 3:
		var k: String = Items.ROWS[r]
		var y := 128 + r * 252
		UI.text(self, Items.NAMES[k], 48, UI.rect(616, y - 62, 400, 60), Color("5a3a22"), false, null, HORIZONTAL_ALIGNMENT_LEFT)
		var list := []
		for id in Items.ITEMS[k]:
			var p := UI.box(self, UI.rect(612 + list.size() * 158, y, 146, 166), StyleBoxFlat.new())
			UI.image(p, Pictures.pic(k + "_" + id), UI.rect(12, 8, 122, 104))
			var price: int = Items.ITEMS[k][id][1]
			var tag := UI.text(p, str(price), 38, UI.rect(66, 112, 60, 50), UI.INK, false, null, HORIZONTAL_ALIGNMENT_LEFT)
			var coin := UI.image(p, Pictures.pic("coin"), UI.rect(22, 118, 38, 38))
			var tick := UI.image(p, Pictures.icon("tick"), UI.rect(50, 114, 46, 46))
			list.append({panel = p, tag = tag, tick = tick, coin = coin, id = id})
		tiles.append(list)
	add_child(purse)


## The page with the gifts goes on to the edges of the screen, and the ship's picture shows more, not bigger
func spread(to: Rect2):
	all = to
	side.position.y = minf(-20 * S, all.position.y - 30)
	side.size = Vector2(maxf(1060 * S, all.end.x + 50 - side.position.x), maxf(960 * S, all.size.y + 60))
	_lens()


func _lens():
	if cam == null:
		return
	cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(18.0)) * all.size.y / 1080.0))
	var more := maxf(1.0, maxf(all.size.x / 1920.0, all.size.y / 1080.0))
	set_.get_child(0).scale = Vector3.ONE * more
	for i in [1, 2, 3]:
		set_.get_child(i).scale = Vector3(more, 1.0, 1.0)


## The 3D part, with a camera of its own: made the first time it's wanted, and only there while it shows
func stage(on: bool):
	if on and set_ == null:
		set_ = Node3D.new()
		game.add_child(set_)
		var put := func(id: String, make: Callable, pos: Vector3, k := 1.0):
			var t := Thing.new(id, make, [], Basis.IDENTITY, k, false)
			t.position = pos
			set_.add_child(t)
		put.call("sunburst", Store.maker("sea_art", "sunburst"), Vector3(-1.55, 1.7, -5), 1.7)
		put.call("wave_a", Store.maker("sea_art", "wave", [1500, 40, 250, "4a9096", "bfe6de", 0.55]), Vector3(0, 0.05, -0.5))
		put.call("wave_b", Store.maker("sea_art", "wave", [1500, 40, 330, "357f88", "e6f3f0", 0.05]), Vector3(0, 0.0, 1.75))
		put.call("wave_c", Store.maker("sea_art", "wave", [1500, 36, 290, "266a75", "e6f3f0", 0.7]), Vector3(0, -0.2, 2.5))
		ship = game.Ship.new(true)
		set_.add_child(ship)
		cam = Camera3D.new()
		cam.fov = 36.0
		set_.add_child(cam)
		cam.look_at_from_position(Vector3(0, 0.75, 6.0), Vector3(0, 1.28, 0))
		_lens()
	if set_:
		set_.visible = on
		set_.process_mode = PROCESS_MODE_INHERIT if on else PROCESS_MODE_DISABLED
	if on:
		cam.current = true


func open():
	row = 0
	at = Items.ROWS.map(func(k): return maxi(0, Items.ITEMS[k].keys().find(game.save.look[k])))
	spin = 0.0
	purse.count(game.save.coins)
	mark(false)


func _now() -> Array:                    # [row, id, name, price]
	var k: String = Items.ROWS[row]
	var id: String = Items.ITEMS[k].keys()[at[row]]
	return [k, id] + Items.ITEMS[k][id]


func mark(speak: bool):
	var s = game.save
	for r in 3:
		for i in tiles[r].size():
			var t: Dictionary = tiles[r][i]
			var k: String = Items.ROWS[r]
			var own: bool = s.has(k, t.id)
			var on: bool = s.look[k] == t.id
			var f: bool = r == row and at[r] == i
			t.panel.add_theme_stylebox_override("panel", UI.plate(Color("d8efc9") if on else UI.CREAM, UI.MUST if f else UI.INK, 9 if f else 5, 24, 7, 9 if f else 0, Color("cf4a2f", 0.75)))
			t.panel.scale = Vector2.ONE * (1.08 if f else 1.0)
			t.panel.z_index = 1 if f else 0
			t.tick.visible = on
			t.tag.visible = not own
			t.coin.visible = not own
	var n := _now()
	var look: Dictionary = s.look.duplicate()
	look[n[0]] = n[1]                     # try it on
	if ship:
		ship.wear(look)
	info.text = n[2]
	if s.look[n[0]] == n[1]:
		small.text = "On your ship"
	elif s.has(n[0], n[1]):
		small.text = game.ok_or("Press OK to use it", "Tap to use it")
	elif s.coins >= n[3]:
		small.text = "%d coins: %s to buy" % [n[3], game.ok_or("press OK", "tap again")]
	else:
		small.text = "%d coins" % n[3]
	if speak:
		game.say(n[2] + "!" if s.has(n[0], n[1]) else Lines.PRICE % [n[2], n[3]])


func arrow(w: String):
	if w in ["U", "D"]:
		var n := clampi(row + (-1 if w == "U" else 1), 0, 2)
		if n != row:
			row = n
			game.sound.play("tick")
			mark(false)
			game.say(Lines.ROWS[Items.ROWS[row]])
	else:
		var n := clampi(at[row] + (-1 if w == "L" else 1), 0, tiles[row].size() - 1)
		if n != at[row]:
			at[row] = n
			game.sound.play("tick")
			mark(true)


func ok():
	var s = game.save
	var n := _now()
	if s.look[n[0]] == n[1]:
		game.say(Lines.HAS)
	elif s.has(n[0], n[1]):
		s.look[n[0]] = n[1]
		s.write()
		game.sound.play("pop")
		game.say(Lines.NICE)
	elif s.coins >= n[3]:
		s.coins -= n[3]
		s.owned[n[0] + ":" + n[1]] = 1
		s.look[n[0]] = n[1]
		s.write()
		game.sound.play("praise")
		game.say([Lines.GOT % n[2].to_lower(), Lines.NICE])
		spin = 1.0
		for x in [140, 300, 470]:
			game.hud.sparkle(Vector2(x, 420), 6, 70)
	else:
		game.sound.play("tick")
		game.say([Lines.NEEDS % n[3], Lines.HAVE % s.coins, Lines.MORE])
	purse.count(s.coins)
	mark(false)


## The first tap tries a thing on and says its price, and the next one buys it. What's owned already goes straight on.
func tap(p: Vector2):
	for r in 3:
		for i in tiles[r].size():
			if Rect2(tiles[r][i].panel.position, tiles[r][i].panel.size).grow(6).has_point(p * S):
				var same: bool = r == row and i == at[r]
				row = r
				at[r] = i
				if same or game.save.has(Items.ROWS[r], tiles[r][i].id):
					ok()
				else:
					game.sound.play("tick")
					mark(true)
				return


func _process(dt: float):
	if ship == null or not set_.visible:
		return
	clock += dt
	spin = maxf(0.0, spin - dt / 1.1)
	var e := 1.0 - spin
	e = e * e * (3 - 2 * e)
	ship.position = Vector3(-1.92, 0.34 + 0.03 * sin(clock * 1.5) + 0.35 * sin(PI * e) * float(spin > 0), 0.2)
	ship.scale = Vector3.ONE * 1.08
	ship.rotation.y = 2.62 + 0.16 * sin(clock * 0.55) + (TAU * e if spin > 0.0 else 0.0)
	set_.get_child(1).position.x = 0.10 * sin(clock * 0.8)
	set_.get_child(2).position.x = 0.14 * sin(clock * 0.8 + 1.6)
	set_.get_child(3).position.x = 0.18 * sin(clock * 0.8 + 3.0)
