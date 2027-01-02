extends RefCounted
## Where everything stands, in metres, and where it's looked at from. The game, the drawing scripts and the tests share it.
## The bake also leaves out whatever none of these views ever shows, so after changing one, run tools/bake.sh.

const Drive := preload("res://scripts/drive.gd")
const UNIT := 40.0                       # drive.gd's units in a metre
const KERB := 6.5
const FRONT := 10.6                      # the fronts of the buildings, on both sides of the street
const X0 := -60.0                        # the street's two ends
const X1 := 170.0
const ROOM := 4.6                        # the traffic is drawn this much further on, so that the one behind doesn't hide it
const SIDE := 4.35                       # how far to the side a car pulls over
const STATION := Vector3(0, 0, 400)      # the station and the room with the phone stand where no street camera sees them
const OFFICE := Vector3(0, 0, -400)
const BAY := 6.7                         # from the middle of one of the station's doors to the next
const STAND := [Vector3(-7.2, 0, -1.9), Vector3(-1.1, 0, -1.1), Vector3(4.0, 0, -0.1)]
const TURN := deg_to_rad(-58.0)          # they stand at an angle, so that each one's front and side can both be seen
const OUT := 1.6                         # how far the one that's highlighted rolls forward
const LEAP := 2.6                        # how high the wrong one's middle gets as it turns over

## What can be at the end of the road. fires: each one's foot, from the middle of the front of the house
const PLACES := {
	burning_house = {fires = [Vector3(-3.0, 4.05, 0.25), Vector3(-3.0, 1.05, 0.25)]}}

## hub: how high the wheels' middles are. nose, tail: x of both ends. wide: half its width. lamps: where the emergency lights are,
## which of the two takes turns, and its colour. siren: a file in sirens/. spout: where the water comes from
const RED := Color("ff3a28")
const AMBER := Color("ff5a00")
const BLUE := Color("3d8cff")
const KINDS := {
	fire = {siren = "wail", hub = 0.56, nose = 4.25, tail = -4.35, wide = 1.3, lamps = [[Vector3(2.95, 3.20, -0.78), 1, RED], [Vector3(2.95, 3.20, 0.78), 2, AMBER],
		[Vector3(-4.05, 2.98, -1.02), 1, RED], [Vector3(-4.05, 2.98, 1.02), 2, AMBER]], heads = Vector3(4.28, 0.98, 0.92), spout = Vector3(0.95, 3.62, 0)},
	ambulance = {siren = "hilo", hub = 0.43, nose = 3.15, tail = -3.2, wide = 1.15, lamps = [[Vector3(0.5, 2.98, -0.66), 1, BLUE], [Vector3(0.5, 2.98, 0.66), 2, BLUE],
		[Vector3(-2.93, 2.86, -0.86), 1, BLUE], [Vector3(-2.93, 2.86, 0.86), 2, BLUE]], heads = Vector3(3.10, 0.92, 0.80), spout = Vector3.ZERO},
	police = {siren = "yelp", hub = 0.37, nose = 2.45, tail = -2.45, wide = 0.95, lamps = [[Vector3(-0.15, 1.66, -0.40), 1, RED], [Vector3(-0.15, 1.66, 0.40), 2, BLUE]],
		heads = Vector3(2.40, 0.74, 0.68), spout = Vector3.ZERO}}
## The traffic: how high its wheels' middles are, half its width, and its length
const TRAFFIC := {car_yellow = [0.34, 0.95, 4.2], car_green = [0.34, 0.95, 4.9], van_purple = [0.38, 1.02, 5.1], bus_orange = [0.50, 1.28, 9.6]}


static func hub(kind: String) -> float:
	return KINDS[kind].hub if KINDS.has(kind) else TRAFFIC[kind][0]


static func wide(kind: String) -> float:
	return KINDS[kind].wide if KINDS.has(kind) else TRAFFIC[kind][1]


static func long(kind: String) -> float:
	return KINDS[kind].nose - KINDS[kind].tail if KINDS.has(kind) else TRAFFIC[kind][2]


static func house_at() -> float:
	return Drive.length() / UNIT + 6.5


static func house() -> Vector3:
	return Vector3(house_at(), 0.14, -FRONT - 2.6)


## Which way a vehicle in the station yard faces
static func ahead() -> Vector3:
	return Vector3(cos(TURN), 0, -sin(TURN))


## The camera in each scene: [where it is, what it looks at, how many degrees it takes in from top to bottom on a 16:9 screen].
## x: how far along the street the vehicle is. u: from 0 to 1 as the scene goes on
static func view(scene: String, x := 0.0, u := 1.0) -> Array:
	var h := house_at()
	match scene:
		"ring":
			return [OFFICE + Vector3(0.25, 2.55, 5.2), OFFICE + Vector3(0, 1.62, 0), 34.0]
		"title":
			return [STATION + Vector3(7.0, 1.5, 12.8), STATION + Vector3(0.9, 3.15, 0), 38.0]
		"choose":
			return [STATION + Vector3(0.45, 4.6, 19.4), STATION + Vector3(0.1, 2.75, 0), 34.5]
		"call":                              # slowly nearer
			return [Vector3(h + 0.6, 4.0, 16.2), Vector3(h + 0.9, 4.15, -13.0), lerpf(27.5, 25.0, u)]
		"rescue":
			return [Vector3(h + 0.6, 4.0, 16.2), Vector3(h - 4.1, 3.5, -4.0), 42.5]
		"end":
			return [Vector3(h + 13.0, 3.1, 4.6), Vector3(h + 2.6, 2.6, -4.6), 44.0]
	# behind and above, a little to the right: the whole vehicle from its back corner, and the road ahead of it
	return [Vector3(x - 16.6, 9.4, 6.9), Vector3(x + 1.6, 0.3, 0.15), 42.0]


## The wrong vehicle's joke, t seconds in: [how far forward it has slid, how high its middle is above where it stands,
## how far it has turned over, in radians, how squashed it is]
static func silly(t: float) -> Array:
	if t < 0.3:                              # off it goes,
		return [0.9 * smoothstep(0.0, 0.3, t), 0.0, 0.0, 0.0]
	if t < 1.05:                             # up and right over,
		var u := (t - 0.3) / 0.75
		return [0.9, sin(u * PI) * LEAP, TAU * smoothstep(0.0, 1.0, u), 0.0]
	var v := t - 1.05                        # and down, flat and wobbling
	return [0.9 * (1.0 - smoothstep(0.1, 0.55, v)), 0.0, 0.0, 0.26 * exp(-v * 5.0) * cos(v * 22.0)]


# ---------------------------------------------------------------- for the bake: what can be seen from where

## A view as draw/kit.gd takes it, wide enough for every shape of screen
static func cone(v: Array) -> Array:
	var b := Basis.looking_at(v[1] - v[0])
	var t := tan(deg_to_rad(v[2]) / 2.0)
	return [v[0], b.x, b.y, -b.z, t * 2.5, t * 1.45]


static func between(a: Array, b: Array, u: float) -> Array:
	return [a[0].lerp(b[0], u), a[1].lerp(b[1], u), lerpf(a[2], b[2], u)]


static func views(scene: String) -> Array:
	var o := []
	match scene:
		"street":
			var x := -2.0
			while x < Drive.length() / UNIT + 2.0:
				o.append(cone(view("drive", x)))
				x += 2.5
			o.append_array(views("house"))
		"house":
			for u in [0.0, 1.0]:
				o.append(cone(view("call", 0.0, u)))
			for i in 7:
				o.append(cone(between(view("rescue"), view("end"), i / 6.0)))
		"station":
			o = [cone(view("title")), cone(view("choose"))]
		"ring":
			o = [cone(view("ring"))]
		"sky":                               # it stays round the camera, so only the direction counts
			for s in ["street", "station", "ring"]:
				for v in views(s):
					v[0] = Vector3(0, v[0].y, 0)
					o.append(v)
	return o


## The places a vehicle is seen from, as it sees them itself
static func eyes(kind: String) -> Array:
	var o := []
	var end := Drive.length() / UNIT
	if KINDS.has(kind):
		var d: Dictionary = KINDS[kind]
		o.append(view("drive")[0] + Vector3(d.nose, 0, 0))
		for i in 7:
			o.append(between(view("rescue"), view("end"), i / 6.0)[0] - Vector3(end - d.nose, 0, 0))
		var i: int = KINDS.keys().find(kind)
		var eye: Vector3 = view("choose")[0] - STATION
		for far in [0.0, 1.0, 2.0, 3.0, 4.5, 6.0]:
			o.append((eye - STAND[i] - ahead() * far) * Basis(Vector3.UP, TURN))
		for n in 32:
			var s := silly(n * 0.05)
			var b := Basis(Vector3.UP, TURN) * Basis(Vector3.BACK, s[2])
			o.append((eye - STAND[i] - ahead() * (OUT + s[0]) - Vector3(0, s[1] + 1.5, 0)) * b + Vector3(0, 1.5, 0))
		if kind == "fire":
			o.append((view("title")[0] - STATION - TITLE) * Basis(Vector3.UP, TITLE_TURN))
		return o
	for dx in [4.0, 7.0, 11.0, 17.0, 30.0, 70.0, 130.0]:
		for z in [-SIDE, 0.0, SIDE]:
			for yaw in [-0.25, 0.0, 0.25]:
				o.append((Vector3(-dx, 9.4, 6.9 - z)) * Basis(Vector3.UP, yaw))
	for dx in [18.0, 30.0]:                  # still by the kerb at the rescue
		for z in [-SIDE, SIDE]:
			o.append(Vector3(dx, 4.0, 16.2 - z))
	return o


const TITLE := Vector3(1.9, 0, -1.2)
const TITLE_TURN := deg_to_rad(-48.0)
