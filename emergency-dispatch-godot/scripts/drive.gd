extends Node
## The rules of the drive, and nothing that's seen: where the vehicle is on the street, the traffic in its way, who has pulled
## aside, and how the rescue at the end goes. stage.gd holds one of these, moves it on with step(), and draws what it says.
## `at` is how far along the street the vehicle's nose is, in units.

const TOP := 350.0                       # units a second
const QUICKEN := 420.0
const BRAKE := 420.0
const GAP := 64.0                        # kept behind the traffic
const ASIDE := 0.75                      # seconds for a car to pull aside
const OPEN := 0.85                       # and how much of that must be over before the vehicle goes by
const SIGHT := 830.0                     # a car this far ahead is on every screen
const REACH := 500.0                     # a siren that goes on sounding moves the next ones from here
const LAST := 720.0                      # from the last car to the end of the road

## The traffic, one lot after another: how far from the lot before, and the cars in it from back to front: each one's name and
## length, and the side it pulls over to: -1 is the vehicle's left, 1 its right. The bus is tall, so it goes to the far side.
const LOTS := [
	[560.0, [["car_yellow", 220.0, 1]]],
	[790.0, [["van_purple", 250.0, -1], ["car_green", 220.0, 1]]],
	[900.0, [["bus_orange", 380.0, -1]]]]
## What a vehicle can do at the end. Each is a function here: _rescue_hose
const RESCUES := ["hose"]

var lots := []                           # {rear, cars: [{id, kind, x, wide, side, t}], gone}
var end := 0.0
var at := 0.0
var speed := 0.0
var moved := 0.0                         # how far it went in this frame
var going := false
var waiting := false                     # stopped behind the traffic
var owed := false                        # a burst that came while no car was in sight: it counts for the next one
var clock := 0.0
var glad := false
var rescue := ""
var work := 0.0                          # seconds since the rescue began
var fires := []                          # {size}: 1 is burning, 0 is out
signal moved_over
signal arrived
signal out(which: int)                   # one fire is out
signal rescued
signal water


func _init():
	var x := 0.0
	var n := 0
	for l in LOTS:
		x += l[0]
		var lot := {rear = x, cars = [], gone = false}
		var from := x
		for c in l[1]:
			lot.cars.append({id = n, kind = c[0], x = from + c[1] / 2, wide = c[1], side = c[2], t = -1.0})
			from += c[1] + 34
			n += 1
		lots.append(lot)
		end = from + LAST


## How long the road is
static func length() -> float:
	var x := 0.0
	var from := 0.0
	for l in LOTS:
		x += l[0]
		from = x
		for c in l[1]:
			from += c[1] + 34
	return from + LAST


## Back at the start, with all the traffic in the way again, and this many fires at the end
func begin_again(burning := 0):
	at = 0.0
	speed = 0.0
	moved = 0.0
	going = false
	waiting = false
	owed = false
	glad = false
	rescue = ""
	fires.clear()
	for i in burning:
		fires.append({size = 1.0})
	for l in lots:
		l.gone = false
		for c in l.cars:
			c.t = -1.0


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


## How far a car is out of the way, from 0 to 1
static func aside(c: Dictionary) -> float:
	return smoothstep(0.0, 1.0, clampf(c.t / ASIDE, 0.0, 1.0))


func step(dt: float):
	dt = minf(dt, 0.1)
	clock += dt
	moved = 0.0
	for l in lots:
		for c in l.cars:
			if l.gone and c.t < ASIDE:
				c.t += dt
	if going:
		if owed and not next_lot().is_empty() and next_lot().rear - at < SIGHT:
			_move_over(next_lot())
		var room := maxf(0.0, _room())
		speed = minf(move_toward(speed, TOP, QUICKEN * dt), sqrt(2.0 * BRAKE * room))
		moved = minf(speed * dt, room)
		at += moved
		if at >= end - 0.5:
			going = false
			waiting = false
			arrived.emit()
		else:
			waiting = room < 1.0 and end - at > 1.0
	if rescue:
		work += dt
		call("_rescue_" + rescue, dt)


func start_rescue(what: String):
	rescue = what
	work = 0.0


## The fire the water is on, or -1
func target() -> int:
	for i in fires.size():
		if fires[i].size > 0.0:
			return i
	return -1


## Water on one fire after another, until they're out. It takes a moment to get there
func _rescue_hose(dt: float):
	var i := target()
	if i < 0:
		rescue = ""
		glad = true
		rescued.emit()
		return
	if int(work / 0.9) > int((work - dt) / 0.9) or work <= dt * 1.5:
		water.emit()
	if work > 0.8:
		fires[i].size = maxf(0.0, fires[i].size - dt / 1.5)
		if fires[i].size < 0.12:
			fires[i].size = 0.0
			work = 0.15
			out.emit(i)
