extends Node2D
## The drive: the street, the traffic on it, the vehicle that was picked, and what it finds at the end. It's laid out on a
## stage 900 high, and slides to the left as the vehicle drives. `at` is how far along the street the vehicle's nose is.

const Fx := preload("res://scripts/fx.gd")
const Pictures := preload("res://scripts/pictures.gd")
const Truck := preload("res://scripts/truck.gd")

# where things stand, from the top: the houses, the far side of the road, its middle, and the near side
const HOUSES := 490.0
const FAR := 585.0
const MIDDLE := 710.0
const NEAR := 838.0
const NOSE := 720.0                      # where the vehicle's nose is on the screen, and at the end of the road
const NOSE_END := 540.0

const TOP := 350.0                       # units a second
const QUICKEN := 420.0
const BRAKE := 420.0
const GAP := 64.0                        # kept behind the traffic
const ASIDE := 0.75                      # seconds for a car to pull aside
const OPEN := 0.85                       # and how much of that must be over before the vehicle goes by
const SIGHT := 830.0                     # a car this far ahead is on every screen
const REACH := 500.0                     # a siren that goes on sounding moves the next ones from here

## The traffic, one lot after another: how far from the lot before, and the cars in it from back to front, with the side each
## one pulls over to. The bus is tall, so it goes to the far side, where it hides nothing.
const LOTS := [
	[560.0, [["car_yellow", NEAR]]],
	[790.0, [["van_purple", FAR], ["car_green", NEAR]]],
	[900.0, [["bus_orange", FAR]]]]
## What can be at the end of the road. fires: where each one's foot is, from the middle of the house's own foot
const PLACES := {
	burning_house = {pic = "house", wide = 500.0, fires = [Vector2(-125, -165), Vector2(-52, -312)], people = ["mum", "kid", "dad"]}}
## What a vehicle can do there. Each is a function here: _rescue_hose
const RESCUES := ["hose"]
const STREET := [["home", -560], ["tree", -320], ["school", -20], ["tree", 275], ["shop1", 525], ["tower", 805], ["tree", 1015], ["home", 1255],
	["tree", 1495], ["school", 1790], ["tree", 2085], ["shop1", 2335], ["tower", 2615], ["home", 2885], ["tree", 3130]]

var size := Vector2(1600, 900)
var hills := Node2D.new()
var clouds := []
var road := Node2D.new()                 # everything on the road, whoever is nearer in front
var place := Node2D.new()
var fires := []
var people := []
var fx := Fx.new()
var truck: Truck
var trucks := {}
var lots := []                           # {rear, cars: [{node, x, wide, side, t}], gone}
var end := 0.0
var at := 0.0
var speed := 0.0
var going := false
var waiting := false                     # stopped behind the traffic
var owed := false                        # a burst that came while no car was in sight: it counts for the next one
var clock := 0.0
var glad := false
var rescue := ""
var work := 0.0                          # seconds since the rescue began
var wet := 0.0
signal moved_over
signal arrived
signal out                               # one fire is out
signal rescued
signal water


func _ready():
	add_child(hills)
	for i in 4:
		var h := Pictures.sprite("hills", 904, true)
		h.position = Vector2(450 + i * 900, HOUSES + 2)
		hills.add_child(h)
	for i in 3:
		var c := Pictures.sprite("cloud", [230, 170, 260][i])
		c.position = Vector2([250, 900, 1500][i], [120, 200, 90][i])
		hills.add_child(c)
		clouds.append(c)
	var x := 0.0
	for l in LOTS:
		x += l[0]
		var lot := {rear = x, cars = [], gone = false}
		var from := x
		for c in l[1]:
			var wide: float = Pictures.PICS[c[0]][0]
			var s := Pictures.sprite(c[0], wide, true)
			road.add_child(s)
			lot.cars.append({node = s, x = from + wide / 2, wide = wide, side = c[1], t = -1.0})
			from += wide + 34
		lots.append(lot)
		end = from + 720
	var ground := Node2D.new()
	ground.draw.connect(_draw_ground.bind(ground))
	add_child(ground)
	for b in STREET:
		var s := Pictures.sprite(b[0], Pictures.PICS[b[0]][0], true)
		s.position = Vector2(b[1], HOUSES)
		add_child(s)
	for b in [["tree", 1700], ["shop1", 1930], ["tower", 2200], ["home", 2460]]:       # past the end, for wide screens
		var s := Pictures.sprite(b[0], Pictures.PICS[b[0]][0], true)
		s.position = Vector2(end - NOSE_END + b[1], HOUSES)
		add_child(s)
	place.position = Vector2(end + 400, HOUSES)
	add_child(place)
	road.y_sort_enabled = true
	add_child(road)
	for k in Truck.KINDS:
		trucks[k] = Truck.new(k)
		trucks[k].visible = false
		road.add_child(trucks[k])
	add_child(fx)
	set_up("fire", "burning_house")


func _draw_ground(g: Node2D):
	var from := -2000.0
	var long := end + 4600.0
	g.draw_rect(Rect2(from, HOUSES - 26, long, 30), Color("8fcb6a"))
	g.draw_rect(Rect2(from, HOUSES, long, 32), Color("e6d9bd"))
	g.draw_rect(Rect2(from, HOUSES + 30, long, 8), Color("2b1d16"))
	g.draw_rect(Rect2(from, HOUSES + 38, long, 332), Color("6f7480"))
	for y in [648, 766]:
		for i in int(long / 150):
			g.draw_rect(Rect2(from + i * 150, y, 78, 9), Color("dfe2e6"))
	g.draw_rect(Rect2(from, 860, long, 8), Color("2b1d16"))
	g.draw_rect(Rect2(from, 868, long, 700), Color("8fcb6a"))


func fit(s: Vector2):
	size = s
	_look()


## Ready to set off: the vehicle at the start of the street, all the traffic back in its way
func set_up(kind: String, where: String):
	for k in trucks:
		trucks[k].visible = k == kind
	truck = trucks[kind]
	truck.loud = false
	truck.lit = true
	truck.rotation = 0.0
	at = 0.0
	speed = 0.0
	going = false
	waiting = false
	owed = false
	glad = false
	rescue = ""
	fx.clear()
	for l in lots:
		l.gone = false
		for c in l.cars:
			c.t = -1.0
			c.node.position = Vector2(c.x, MIDDLE)
			c.node.rotation = 0.0
	for c in place.get_children():
		c.free()
	fires.clear()
	people.clear()
	var p: Dictionary = PLACES[where]
	place.add_child(Pictures.sprite(p.pic, p.wide, true))
	for f in p.fires:
		var s := Pictures.sprite("flame", 104, true)
		s.position = f
		place.add_child(s)
		fires.append({node = s, size = 1.0})
	for i in p.people.size():
		var s := Pictures.sprite(p.people[i], 94.0 if p.people[i] == "kid" else 110.0, true)
		s.position = Vector2(348 + i * 88, 18)
		place.add_child(s)
		people.append(s)
	_look()


func set_off():
	going = true


## The next lot that hasn't heard a siren yet
func next_lot() -> Dictionary:
	for l in lots:
		if not l.gone:
			return l
	return {}


## Each burst moves the next lot over, however short it is
func burst():
	var l := next_lot()
	if l.is_empty() or not going:
		return
	if l.rear - at < SIGHT:
		_move_over(l)
	else:
		owed = true


## While the siren goes on, it moves the ones after that too, as they come near
func sounding():
	var l := next_lot()
	if going and not l.is_empty() and l.rear - at < REACH:
		_move_over(l)


func _move_over(l: Dictionary):
	l.gone = true
	owed = false
	for i in l.cars.size():
		l.cars[i].t = -0.14 * i          # the nearest one starts at once. Once it has started, it finishes
	moved_over.emit()


## How far the vehicle may go: as far as the first car that isn't out of the way
func _room() -> float:
	for l in lots:
		if not l.gone or l.cars.any(func(c): return c.t < ASIDE * OPEN):
			return l.rear - GAP - at
	return end - at


func _process(dt: float):
	dt = minf(dt, 0.1)
	clock += dt
	for i in clouds.size():
		clouds[i].position.x += dt * (6 + i * 3)
	for l in lots:
		for c in l.cars:
			if l.gone and c.t < ASIDE:
				c.t += dt
				var u := smoothstep(0.0, 1.0, clampf(c.t / ASIDE, 0.0, 1.0))
				c.node.position = Vector2(c.x + 60 * u, lerpf(MIDDLE, c.side, u))
				c.node.rotation = sin(u * PI) * 0.07 * signf(c.side - MIDDLE)
			else:
				c.node.scale.y = c.node.scale.x * (1.0 + 0.006 * sin(clock * 13.0 + c.x))      # the engine is running
	if going:
		if owed and not next_lot().is_empty() and next_lot().rear - at < SIGHT:
			_move_over(next_lot())
		var room := maxf(0.0, _room())
		speed = minf(move_toward(speed, TOP, QUICKEN * dt), sqrt(2.0 * BRAKE * room))
		var by := minf(speed * dt, room)
		at += by
		truck.roll(by)
		if at >= end - 0.5:
			going = false
			waiting = false
			arrived.emit()
		else:
			waiting = room < 1.0
	_people(dt)
	_fires()
	if rescue:
		work += dt
		call("_rescue_" + rescue, dt)
	_look()


func _look():
	var nose := lerpf(NOSE, NOSE_END, smoothstep(end - 700, end, at))
	position = Vector2(nose - at, (size.y - 900) / 2)
	hills.position.x = -position.x * 0.8 - 140
	if truck:
		truck.position = Vector2(at - truck.wide() / 2, MIDDLE)


func _people(_dt: float):
	for i in people.size():
		var s: Sprite2D = people[i]
		s.position.y = 18 - absf(sin(clock * (5.5 if glad else 2.6) + i * 1.1)) * (34.0 if glad else 7.0)
		s.rotation = sin(clock * 3.2 + i * 2.0) * 0.06


func _fires():
	for i in fires.size():
		var f: Dictionary = fires[i]
		f.node.visible = f.size > 0.0
		var k: float = f.size * 104.0 / f.node.texture.get_width()
		f.node.scale = Vector2(k * (1.0 + 0.05 * sin(clock * 5.0 + i * 2)), k * (1.0 + 0.08 * sin(clock * 6.3 + i)))
		f.node.rotation = 0.05 * sin(clock * 3.7 + i * 3)


func start_rescue(what: String):
	rescue = what
	work = 0.0
	wet = 0.0


## Water from the fire engine on one fire after another, until they're out
func _rescue_hose(dt: float):
	var left := fires.filter(func(f): return f.size > 0.0)
	if left.is_empty():
		rescue = ""
		glad = true
		rescued.emit()
		return
	var f: Dictionary = left[0]
	var from := truck.position + truck.spout()
	var to: Vector2 = place.position + f.node.position + Vector2(0, -40 * f.size)
	if int((work + dt) / 0.9) > int(work / 0.9) or work <= dt:
		water.emit()
	wet += dt
	while wet > 0.03:
		wet -= 0.03
		fx.drop(from + Vector2(randf_range(-4, 4), randf_range(-4, 4)), to + Vector2(randf_range(-16, 16), randf_range(-12, 12)), 0.75)
		if work > 0.8 and randf() < 0.35:
			fx.splash(to)
	if work > 0.8:
		f.size = maxf(0.0, f.size - dt / 1.5)
		if f.size < 0.12:
			f.size = 0.0
			fx.puff(to)
			work = 0.15                  # the water takes a moment to reach the next one
			out.emit()
