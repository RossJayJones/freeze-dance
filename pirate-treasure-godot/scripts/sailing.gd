extends RefCounted
## Sailing, square by square: hold an arrow and the ship glides on without stopping. Every number is the first version's,
## tuned with the family. Times are in milliseconds, on whatever clock tick() is given, and places are in squares.
##
## A held arrow books the next glide just before this one ends, to start the moment it ends, so there's no gap between squares.

const DIRS := {L = Vector2i(-1, 0), R = Vector2i(1, 0), U = Vector2i(0, -1), D = Vector2i(0, 1)}
const ANG := {U = 0.0, R = 90.0, D = 180.0, L = -90.0}
## [how long, its curve] by how a glide starts (at rest, already moving, or turning a corner) and how it ends
const EASE := {
	rest = {go = [500.0, [0.45, 0.0, 0.75, 0.6]], stop = [560.0, [0.45, 0.0, 0.4, 1.0]]},
	cruise = {go = [333.0, []], stop = [520.0, [0.3, 0.48, 0.4, 1.0]]},
	turn = {go = [420.0, [0.3, 0.21, 0.7, 0.62]], stop = [560.0, [0.3, 0.28, 0.4, 1.0]]}}
const VMAX := 3.0                        # squares a second
const SPIN := 0.52                       # degrees a millisecond


class Glide:
	var from: Vector2
	var to: Vector2i
	var dir: String
	var kind: String
	var mode: String
	var t0: float
	var dur: float
	var curve: Array
	var prev: Glide
	var asked := false

	## A CSS cubic-bezier: how far along after x of the time
	static func curve_at(c: Array, x: float) -> float:
		if c.is_empty() or x <= 0.0 or x >= 1.0:
			return clampf(x, 0, 1)
		var lo := 0.0
		var hi := 1.0
		for i in 18:
			var m := (lo + hi) / 2
			if 3 * (1 - m) * (1 - m) * m * c[0] + 3 * (1 - m) * m * m * c[2] + m * m * m < x:
				lo = m
			else:
				hi = m
		var u := (lo + hi) / 2
		return 3 * (1 - u) * (1 - u) * u * c[1] + 3 * (1 - u) * u * u * c[3] + u * u * u

	func at(t: float) -> Vector2:
		return from.lerp(Vector2(to), curve_at(curve, clampf((t - t0) / dur, 0, 1)))


var free: Callable                       # (Vector2i) -> bool: is it open sea?
var hazard: Callable                     # (Vector2i) -> String: the name of what's there, or ""
var held: Callable                       # (ms) -> "L", "R", "U", "D" or "": which way is being asked for
var ahead: Callable                      # (Vector2i) -> the same, once it has reached that square, if anybody knows
signal bumped(dir: String)
signal struck(name: String, at: Vector2i)    # sailed into a hazard
signal stopped

var spot := Vector2.ZERO                 # where it is when it isn't gliding
var g: Glide
var dir := ""
var queued := ""
var push_t := 0.0                        # since when it's been pushed at land
var bump_at := -1e9
var hit_at := -1e9
var ang := 90.0
var want := 90.0                         # the way it's turning to
var turn := []                           # [from, to, t0]


func reset(at: Vector2i, t: float):
	spot = at
	g = null
	dir = ""
	queued = ""
	push_t = 0.0
	hit_at = -1e9
	bump_at = -1e9
	ang = 90.0
	want = 90.0
	turn = []
	tick(t, false)


func pos(t: float) -> Vector2:
	if g == null:
		return spot
	return (g.prev if g.prev and t < g.t0 else g).at(t)


func angle(t: float) -> float:
	if turn.is_empty():
		return ang
	var d: float = absf(turn[1] - turn[0]) / SPIN
	return lerpf(turn[0], turn[1], clampf((t - turn[2]) / d, 0, 1))


## The square it's in, or gliding into
func square(t: float) -> Vector2i:
	return g.to if g else Vector2i(pos(t).round())


func turn_to(a: float, t: float):
	want = a
	var now := angle(t)
	var d := fposmod(a - now + 180.0, 360.0) - 180.0
	if absf(d) < 0.5:
		return
	turn = [now, now + d, t]
	ang = now + d


## Set off from a square, now, or at t0, the moment the glide in progress ends
func start(d: String, t: float, kind := "rest", t0 := -1.0, at := Vector2i(-99, -99)) -> bool:
	var step: Vector2i = DIRS[d]
	if at.x == -99:
		at = Vector2i(spot.round())
	turn_to(ANG[d], maxf(t0, t))
	var to := at + step
	var z: String = hazard.call(to)
	if z:
		if t - hit_at >= 1500.0:
			struck.emit(z, to)
		else:
			_bump(d, t)
		return false
	if not free.call(to):
		if t0 < 0.0:
			if push_t > 0.0 and t - push_t > 450.0:
				var s := side_step(d, at)
				if s:
					push_t = 0.0
					queued = d
					return start(s, t)
			if push_t <= 0.0:
				push_t = t
		_bump(d, t)
		return false
	push_t = 0.0
	if kind == "cruise" and dir and dir != d:
		kind = "turn"
	dir = d
	var n := Glide.new()
	n.from = at
	n.to = to
	n.dir = d
	n.kind = kind
	n.mode = "go" if queued or (ahead.call(to) if ahead.is_valid() else held.call(t)) else "stop"
	n.dur = EASE[kind][n.mode][0]
	n.curve = EASE[kind][n.mode][1]
	n.prev = g if t0 >= 0.0 else null
	n.t0 = t0 if t0 >= 0.0 else t
	g = n
	return true


func _bump(d: String, t: float):
	if t - bump_at < 600.0:
		return
	bump_at = t
	bumped.emit(d)


## Pushing on at an island: if one step to one side gets round it, that's the way to go
func side_step(d: String, at: Vector2i) -> String:
	var step: Vector2i = DIRS[d]
	var out := []
	for s in (["U", "D"] if step.x else ["L", "R"]):
		if free.call(at + DIRS[s]) and free.call(at + DIRS[s] + step):
			out.append(s)
	return out[0] if out.size() == 1 else ""


## Let go part way: ease into the square from the speed it's going now
func _ease_out(t: float):
	if g.mode == "stop":
		return
	var e := clampf((t - g.t0) / g.dur, 0, 1)
	var v := maxf(0.6, 2.9 * e) if g.kind == "rest" else (1.65 + 1.35 * e if g.kind == "turn" else VMAX)
	var cur := g.at(t)
	var r := cur.distance_to(Vector2(g.to))
	g.mode = "stop"
	if r < 0.03:
		return
	var secs := clampf(1.3 * r / v, 0.15, 0.5)
	g.from = cur
	g.t0 = t
	g.dur = secs * 1000.0
	g.kind = "x"
	g.curve = [0.3, minf(0.9, 0.3 * v * secs / r), 0.4, 1.0]


func tick(t: float, steering := true):
	for i in 8:
		if g == null:
			break
		if g.prev and t >= g.t0:
			g.prev = null
		if g.prev:
			break
		var ends := g.t0 + g.dur
		if g.mode == "go" and not g.asked and t >= ends - 70.0:
			g.asked = true
			var n: String = queued if queued else held.call(t)
			if n.is_empty():
				_ease_out(t)
			else:
				queued = ""
				start(n, t, "cruise", ends, g.to)
		elif t >= ends:
			spot = g.to
			g = null
			var n: String = queued if queued else held.call(t)
			queued = ""
			if n.is_empty() or not start(n, t):
				if g == null:
					stopped.emit()
		else:
			break
	if steering:
		steer(t)


## What's held now, against what the ship is doing. Called whenever a key changes, and every frame.
func steer(t: float):
	var h: String = held.call(t)
	if g == null:
		var d := queued if queued else h
		queued = ""
		if d:
			start(d, t)
		else:
			push_t = 0.0
	elif g.mode == "go" and h.is_empty() and queued.is_empty():
		# let go just after the next square was booked: drop it, and stop in this one
		if g.prev and t < g.t0:
			g = g.prev
			dir = g.dir
			turn_to(ANG[dir], t)
		_ease_out(t)


## Stop dead where it is
func halt(t: float):
	spot = pos(t)
	g = null
	ang = angle(t)
	turn = []


## Where it's pushed back to when it meets a hazard at a square. push is the way a shark was swimming, if it swam into the ship.
func pushed(at: Vector2i, push: Vector2i, lanes: Callable, t: float) -> Vector2i:
	var from: Vector2i = g.to - DIRS[dir] if g and dir else Vector2i(pos(t).round())
	var c := []
	var back := g != null and g.to == at
	if back:
		c.append(from)                    # heading in: back where it came from
	if push != Vector2i.ZERO:              # a shark swam in: out of its lane first
		c += [from + Vector2i(push.y, push.x), from - Vector2i(push.y, push.x), from + push]
	else:
		c.append(from + Vector2i(signi(from.x - at.x), signi(from.y - at.y)))
	for d in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
		c.append(from + d)
	var ok := func(q: Vector2i) -> bool: return q != at and free.call(q) and hazard.call(q) == "" and (q != from or back)
	for q in c:
		if ok.call(q) and not lanes.call(q):
			return q
	for q in c:
		if ok.call(q):
			return q
	return from
