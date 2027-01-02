extends Node3D
## Everything that's seen in 3D: one street in the evening sun, a fire station, the room with the phone, the vehicles, the light
## and the camera. It has no rules of its own. drive.gd says where things are; this draws them there, and looks at them from the
## right place (plan.gd). The shapes are made ahead of time, by the scripts in draw/.

const Drive := preload("res://scripts/drive.gd")
const Fx := preload("res://scripts/fx.gd")
const Plan := preload("res://scripts/plan.gd")
const Store := preload("res://scripts/store.gd")
const Vehicle := preload("res://scripts/vehicle.gd")

const SUN := Vector3(-0.420, 0.720, 0.552)          # the same as in shaders/sun.gdshaderinc
const SUNNY := 0.66
const LAMPLIGHT := Color("ffb45a")
const WHITE_LIGHT := Color("ffe6b0")
const WHO := ["fire", "ambulance", "police"]         # from left to right, in the station yard
const SCENES := ["title", "ring", "call", "choose", "drive", "rescue", "end"]
const SILLY := 1.6                       # how long the wrong vehicle takes to fall over its banana

var drive := Drive.new()
var cam := Camera3D.new()
var sun := DirectionalLight3D.new()
var fx := Fx.new()
var sky: MeshInstance3D
var street := Node3D.new()
var station := Node3D.new()
var office := Node3D.new()
var places := {}                         # what's at the end of the road, by its name in Plan.PLACES
var place := ""
var vehicles := {}
var cars := []                           # the vehicle for each car in drive.lots, by its id
var lamps := []                          # where the street lamps' heads are
var woods := []                          # the trees, a stretch at a time: [MultiMesh, x of its middle]
var tree: Mesh
var tree_far: Mesh
var flames := []
var jet: MeshInstance3D
var jet_mat: ShaderMaterial
var jet_out := 0.0
var family := []
var frames := []
var cone: MeshInstance3D
var handset: Node3D
var banana: Node3D
var fixed: ShaderMaterial
var solid: ShaderMaterial
var ink: ShaderMaterial
var grass: ShaderMaterial
var now := {trees = 45.0, glows = 50.0, ink = 200.0, shadow = 1, sun = 1.0}          # from quality.gd
var spread := 1.0                        # how much more to see upright than on a 16:9 screen
var scene := ""
var kind := "fire"
var picked := 1
var fool := -1                           # the one that's slipping on a banana
var fool_t := 0.0
var bumped := false
var leaving := -1.0                      # seconds since the right one was picked
var out_by := [0.0, 0.0, 0.0]            # how far each vehicle at the station has rolled forward
var warming := false                     # behind the intro, where what show_off() puts out must stay out
var lights := true                       # the vehicle's own, on the road and in the air
var clock := 0.0
var since := 0.0                         # when this scene began
var spray := 0.0
var steady := false                      # a new scene: the camera goes straight to its place
var eye := Vector3.ZERO
var look := Vector3.ZERO
var fov := 40.0


func _ready():
	add_child(drive)
	drive.process_mode = Node.PROCESS_MODE_DISABLED          # step() moves it on, just before it's drawn
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("c98a86")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)
	sun.light_color = Color(1.0, 0.80, 0.55)
	sun.shadow_enabled = true
	sun.shadow_blur = 0.8
	sun.shadow_opacity = 0.94
	sun.shadow_bias = 0.06
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)
	sun.look_at_from_position(Vector3.ZERO, -SUN, Vector3.UP)
	cam.near = 0.3
	cam.far = 260.0
	add_child(cam)
	cam.current = true
	add_child(fx)
	fixed = _mat("fixed")
	solid = _mat("solid")
	solid.set_shader_parameter("wave", 0.16)
	ink = _mat("ink")
	grass = _mat("ground")
	grass.set_shader_parameter("grain", Fx.grain)
	sky = _still(self, shape("sky"), fixed)
	sky.custom_aabb = AABB(Vector3.ONE * -250, Vector3.ONE * 500)
	_street()
	_station()
	_office()
	for k in WHO:
		vehicles[k] = Vehicle.new(k, fixed)
		add_child(vehicles[k])
	for l in drive.lots:
		for c in l.cars:
			cars.append(Vehicle.new(c.kind, fixed))
			street.add_child(cars[-1])
	set_up("fire", "burning_house")


const SHAPES := ["sky", "street", "yard", "room", "banana"]


## Made ahead of time by bake/bake.gd. Only where that hasn't been done, on a computer, are the drawing scripts loaded
static func shape(name_: String):
	return Store.thing(name_, func():
		if name_ == "banana":
			return load("res://scripts/draw/vehicles.gd").banana().meshes()
		var t: GDScript = load("res://scripts/draw/town.gd")
		return t.call({sky = "heaven", street = "whole_street", yard = "yard", room = "room"}[name_]))


func _mat(name_: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % name_)
	return m


func _still(into: Node, mesh: Mesh, mat: Material, shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh = mesh
	o.material_override = mat
	o.cast_shadow = shadow
	into.add_child(o)
	return o


func _many(mesh: Mesh, at: Array, into: Node3D, shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
	var o := MultiMeshInstance3D.new()
	o.multimesh = mm
	o.material_override = fixed
	o.cast_shadow = shadow
	into.add_child(o)
	return mm


## A shape with its outline and the shadow it casts
func _figure(into: Node, made: Array, shadow := true) -> MeshInstance3D:
	var o := _still(into, made[0], solid)
	_still(o, made[1], ink)
	if shadow:
		_still(o, made[2], fixed, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	return o


func _street():
	var t: Dictionary = shape("street")
	add_child(street)
	for m in t.fixed:
		_still(street, m, fixed)
	_still(street, t.house, fixed).position = Plan.house()
	_still(street, t.shade, fixed, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	_still(street, t.ground, grass)
	tree = t.tree
	tree_far = t.tree_far
	lamps = t.lamps
	for i in t.trees.size():
		var park: bool = i == t.trees.size() - 1
		if t.trees[i].size():
			var mid: float = Plan.house_at() if park else lerpf(Plan.X0, Plan.X1, (i + 0.5) / (t.trees.size() - 1))
			woods.append([_many(tree, t.trees[i], street), mid])
			if not park:
				_many(t.tree_shade, t.trees[i], street, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
		if t.posts[i].size():
			_many(t.lamp, t.posts[i], street)
	_burning_house(t)


# ---------------------------------------------------------------- what can be at the end of the road, a function for each

func _burning_house(t: Dictionary):
	var into := Node3D.new()
	street.add_child(into)
	places.burning_house = into
	for p in Plan.PLACES.burning_house.fires:
		var q := QuadMesh.new()
		q.size = Vector2(2, 2)
		q.center_offset = Vector3(0, 1, 0)
		var m := _mat("flame")
		m.set_shader_parameter("lump", Fx.lump)
		m.set_shader_parameter("seed", flames.size() * 0.37)
		var f := _still(into, q, m)
		f.position = Plan.house() + p
		f.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 4, 4))
		flames.append(f)
	var strip := PlaneMesh.new()
	strip.size = Vector2(1, 1)
	strip.subdivide_width = 24
	jet_mat = _mat("water")
	jet_mat.set_shader_parameter("lump", Fx.lump)
	jet = _still(into, strip, jet_mat)
	jet.custom_aabb = AABB(Vector3.ONE * -400, Vector3.ONE * 800)
	jet.visible = false
	for p in t.family:
		var o := _figure(into, p)
		o.position = p[3]
		o.rotation.y = p[4]
		family.append(o)


func _station():
	var t: Dictionary = shape("yard")
	station.position = Plan.STATION
	add_child(station)
	var indoor := _mat("fixed")
	indoor.set_shader_parameter("shade", 0.80)
	_still(station, t.station, indoor).position = t.at
	_still(station, t.forecourt, grass)
	_many(tree, t.trees, station)
	for m in t.frames:
		frames.append(_still(station, m, fixed))
	cone = _still(station, t.beam, _mat("beam"))
	banana = Node3D.new()
	station.add_child(banana)
	_figure(banana, shape("banana"), false)


func _office():
	var t: Dictionary = shape("room")
	office.position = Plan.OFFICE
	add_child(office)
	_still(office, t.office, fixed)
	_still(office, t.desk, grass)
	for k in ["phone", "things", "handset"]:
		var o := _figure(office, t[k], false)
		o.position.y = 1.0
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if k == "handset":
			handset = o


# ---------------------------------------------------------------- scenes

## Ready for a call: who goes, and where to
func set_up(who: String, where: String):
	kind = who
	place = where
	for p in places:
		places[p].visible = p == where
	drive.begin_again(Plan.PLACES[where].fires.size())


func to(s: String):
	steady = not (s == "end" and scene == "rescue")          # from there it glides
	scene = s
	since = clock
	fool = -1
	leaving = -1.0
	var at_station := s in ["choose", "title"]
	station.visible = at_station
	office.visible = s == "ring"
	street.visible = not at_station and s != "ring"
	sun.light_energy = (0.40 if at_station else (0.52 if s == "ring" else SUNNY)) * now.sun
	sun.directional_shadow_max_distance = {title = 34.0, ring = 14.0, choose = 42.0, call = 48.0, drive = 52.0, rescue = 46.0, end = 46.0}[s]
	for k in vehicles:
		vehicles[k].visible = s == "choose" or (s == "title" and k == "fire") or (s in ["drive", "rescue", "end"] and k == kind)
		vehicles[k].dim = 1.0
		vehicles[k].brake = 0.0
		vehicles[k].lit = true
		vehicles[k].transform = Transform3D.IDENTITY
	for c in cars:
		c.visible = s in ["drive", "rescue", "end"]
	for f in frames:
		f.visible = false
	cone.visible = false
	banana.visible = false
	jet.visible = false
	if s == "choose":
		out_by = [0.0, 0.0, 0.0]
	if not (s == "end" or s == "rescue"):
		fx.clear()
	if s == "drive":                       # everything in its place from the very first picture
		_traffic(0.0)
		_vehicle(0.0)
	if s == "end":
		fx.party(Vector3(Plan.house_at() + 4.5, 4.6, -3.4), Vector3(6.5, 1.9, 3.6))


func pick(i: int):
	picked = i


## The wrong one drives onto a banana, turns right over in the air, and lands with a bump
func be_silly(i: int):
	fool = i
	fool_t = 0.0
	bumped = false


## Is it in the air?
func flying() -> bool:
	return fool >= 0 and fool_t < 1.3


## The right one sets off
func leave():
	leaving = 0.0


## From quality.gd
func use(n: Dictionary):
	now = n
	sun.shadow_enabled = n.shadow > 0
	for v in vehicles.values() + cars:
		v.blob.visible = n.shadow <= 0
	if scene:
		sun.light_energy = (0.40 if station.visible else SUNNY) * n.sun


## Everything that only comes up now and then, in front of the camera, so that it's drawn once behind the intro
func show_off():
	jet.visible = scene in ["rescue", "end"]
	jet_mat.set_shader_parameter("from", flames[0].position + Vector3(-8, 0, 8))
	jet_mat.set_shader_parameter("to", flames[0].position)
	banana.visible = scene == "choose"
	banana.position = Vector3(2, 0, 4)
	cone.visible = scene == "choose"
	for f in frames:
		f.visible = scene == "choose"
	fx.puff(look, Vector3.ZERO, 0.5, 0.3, 0.5, Color(1, 1, 1, 0.5))
	fx.party(look - Vector3(0, 3, 0), Vector3(3, 1, 1))
	for b in fx.falling:
		b.t = 0.0


# ---------------------------------------------------------------- every frame

func _process(dt: float):
	dt = minf(dt, 0.1)
	clock += dt
	if scene in ["drive", "rescue", "end"]:      # after Back it must stand still, or it would still arrive, and take the child there
		drive.step(dt)
	for k in vehicles:
		vehicles[k].lamp_clock = clock
	_camera(dt)
	fx.dark()
	match scene:
		"ring":
			_phone()
		"call", "drive", "rescue", "end":
			_trees()
			if scene != "call":
				_traffic(dt)
				_vehicle(dt)
			if places.burning_house.visible:
				_fires(dt)
				_people()
			_street_lights()
		"choose":
			_choice(dt)
		"title":
			_title()
	fx.lay()


## The phone rings for a second, and then rests for nearly as long
func ringing() -> bool:
	return scene == "ring" and fmod(clock - since, 1.9) < 1.0


func _phone():
	var on := float(ringing())
	handset.position = Vector3(0, 1.0 + 0.90 + absf(sin(clock * 19.0)) * 0.13 * on, -0.24)
	handset.rotation = Vector3(0, 0, sin(clock * 38.0) * 0.06 * on)
	fx.pool(Plan.OFFICE + Vector3(0, 1.012, 0.3), 3.0, 1.9, 0.0, WHITE_LIGHT, 0.34)


## Trees a long way off are simpler ones
func _trees():
	for w in woods:
		var m: Mesh = tree if absf(w[1] - eye.x) < now.trees else tree_far
		if w[0].mesh != m:
			w[0].mesh = m


func _traffic(dt: float):
	for l in drive.lots:
		for c in l.cars:
			var o: Node3D = cars[c.id]
			var u := Drive.aside(c)
			var to_ := Vector3(c.x / Plan.UNIT + Plan.ROOM + u * 2.6, 0, c.side * Plan.SIDE * u)
			var by: float = to_.x - o.position.x
			if by > 0.0 and by < 1.0:
				o.drive(by, dt)
			o.position = to_
			o.skins[1].visible = to_.x - eye.x < now.ink
			o.rotation.y = -c.side * 0.24 * sin(u * PI)
			o.brake = 0.85 if u == 0.0 or u > 0.9 else 0.0
			if u > 0.0 and u < 1.0:
				o.push(Vector3(0, 0, -c.side * dt * 1.5))
			if absf(c.x - drive.at) < 1600:
				var tail: float = o.position.x - c.wide / Plan.UNIT * 0.44
				if o.brake > 0.0:
					for s in [-0.72, 0.72]:
						fx.glow(Vector3(tail - 0.2, 0.9, o.position.z + s * (1.3 if c.kind == "bus_orange" else 1.0)), 0.50, Color("ff3020"), 0.30)
				fx.pool(Vector3(o.position.x + c.wide / Plan.UNIT / 2 + 2.6, 0.04, o.position.z), 2.6, 1.5, 0.0, WHITE_LIGHT, 0.20)


func _vehicle(dt: float):
	var v: Node3D = vehicles[kind]
	var d: Dictionary = Plan.KINDS[kind]
	v.position = Vector3(drive.at / Plan.UNIT - d.nose, 0, 0)
	v.drive(drive.moved / Plan.UNIT, dt)
	v.brake = 0.9 if drive.waiting or not drive.going else 0.0
	if not lights:
		return
	_lamps(v, 1.0)
	var h: Vector3 = d.heads
	fx.pool(v.position + Vector3(h.x + 4.6, 0.045, 0), 5.2, 2.5, 0.0, WHITE_LIGHT, 0.42)
	if drive.going and not drive.waiting and randf() < dt * 14.0:
		fx.puff(v.position + Vector3(d.tail - 0.1, 0.35, 0.7), Vector3(-0.8, 0.5, 0.2), 0.7, 0.16, 0.6, Color(0.75, 0.68, 0.66, 0.30))


## Where the siren's sound comes from
func horn() -> Vector3:
	var l: Array = Plan.KINDS[kind].lamps
	return vehicles[kind].to_global((l[0][0] + l[1][0]) / 2.0)


## The emergency lights: a soft glow round each lamp, and a little of it on the road beside the vehicle. It's small, and it swells
## and fades as slowly as the lamp does.
func _lamps(v: Node3D, much: float):
	for l in Plan.KINDS[v.kind].lamps:
		var b: float = v.beat[l[1] - 1]
		var p: Vector3 = v.to_global(l[0] + Vector3(v.spring.y, v.spring.x, v.spring.z))
		fx.glow(p, 1.25 + 0.35 * b, l[2], b * 0.72 * much)
		var side: Vector3 = v.to_global(Vector3(l[0].x, 0, l[0].z * 2.5))
		fx.pool(Vector3(side.x, 0.05, side.z), 2.6, 1.7, v.global_rotation.y, l[2], b * 0.42 * much)


func _street_lights():
	for p in lamps:
		if absf(p.x - look.x - 8.0) < now.glows:
			fx.glow(p - Vector3(0, 0.1, 0), 0.9, LAMPLIGHT, 0.55, 0.1)
			fx.pool(Vector3(p.x, 0.05, p.z), 3.4, 2.8, 0.0, LAMPLIGHT, 0.20)


func _fires(dt: float):
	for i in flames.size():
		var f: MeshInstance3D = flames[i]
		var s: float = drive.fires[i].size
		f.visible = s > 0.0
		if s <= 0.0:
			continue
		var big := (1.25 if i == 0 else 1.0) * (0.35 + 0.65 * s)
		f.scale = Vector3.ONE * big
		if scene == "drive" and Plan.house_at() - look.x > 60.0:
			continue
		fx.glow(f.position + Vector3(0, 0.9 * big, 0.5), 3.0 * big, Color("ff7a22"), 0.36 + 0.04 * sin(clock * 3.1 + i))
		if scene != "drive" and randf() < dt * 5.0 * s:
			fx.puff(f.position + Vector3(randf_range(-0.3, 0.3), 1.9 * big, 0.3), Vector3(0.5, 1.6, 0.1), 2.6, 0.35, 1.25, Color(0.40, 0.36, 0.40, 0.55), 0.3)
	_jet(dt, drive.target() if drive.rescue and scene == "rescue" else -1)


func _jet(dt: float, wet: int):
	if warming:
		return
	jet.visible = wet >= 0
	if wet < 0:
		jet_out = 0.0
		return
	jet_out = minf(1.0, jet_out + dt * 2.0)
	var to_: Vector3 = flames[wet].position + Vector3(0, 0.75, 0.1)
	jet_mat.set_shader_parameter("from", vehicles[kind].to_global(Plan.KINDS[kind].spout))
	jet_mat.set_shader_parameter("to", to_)
	jet_mat.set_shader_parameter("along", jet_out)
	if jet_out < 1.0:
		return
	spray += dt * 42.0
	while spray > 1.0:
		spray -= 1.0
		fx.puff(to_ + Vector3(randf_range(-0.5, 0.5), randf_range(-0.3, 0.5), 0.3), Vector3(randf_range(-2.4, 2.4), randf_range(0.2, 2.8), randf_range(0.5, 2.2)), 0.55, 0.10, 0.36, Color(0.82, 0.93, 1.0, 0.9), 1.0, -7.0)
		if randf() < 0.20:
			fx.puff(to_ + Vector3(randf_range(-0.4, 0.4), 0.7, 0.2), Vector3(0.5, 1.9, 0.3), 1.9, 0.45, 1.3, Color(0.94, 0.92, 0.94, 0.55), 0.4)


## They wave, and when the fire is out they jump for joy
func _people():
	for i in family.size():
		var o: Node3D = family[i]
		o.visible = scene != "drive" or Plan.house_at() - look.x < 45.0
		var hop := absf(sin(clock * 5.2 + i * 1.1)) if scene == "end" else 0.0
		o.position.y = 0.16 + 0.34 * hop
		o.rotation.z = sin(clock * 2.6 + i * 2.0) * (0.07 if scene == "end" else 0.0)


func _choice(dt: float):
	if leaving >= 0.0:
		leaving += dt
	if fool >= 0:
		fool_t += dt
		if fool_t > SILLY:
			fool = -1
	banana.visible = warming
	for i in 3:
		var v: Node3D = vehicles[WHO[i]]
		var on := i == picked
		var was: float = out_by[i]
		out_by[i] = move_toward(was, 1.0 if on else 0.0, dt * 1.8)
		var e := smoothstep(0.0, 1.0, out_by[i])
		var far := Plan.OUT * e
		if on and leaving > 0.0:             # away it goes, faster and faster
			far += minf(leaving * leaving * 0.9, 4.0)
		var ahead := Plan.ahead()
		var home: Vector3 = Plan.STATION + Plan.STAND[i]
		var before: float = (v.position - home).dot(ahead)
		v.rotation = Vector3(0, Plan.TURN, 0)
		v.scale = Vector3.ONE
		v.position = home + ahead * far
		v.lit = on
		v.dim = lerpf(0.66, 1.05, e)
		var d: Dictionary = Plan.KINDS[WHO[i]]
		if i == fool:
			_silly(v, home + ahead * far, d, dt)
		elif absf(far - before) < 1.0:
			v.drive(far - before, dt)
		var mid: Vector3 = home + ahead * (Plan.OUT * e + (d.nose + d.tail) / 2)
		frames[i].position = mid - Plan.STATION
		frames[i].rotation.y = Plan.TURN
		frames[i].visible = e > 0.5
		if on:
			_lamps(v, 1.0)
			fx.pool(Vector3(mid.x, 0.04, mid.z), 7.0, 4.4, Plan.TURN, WHITE_LIGHT, 0.62 * e)
			for s in [-1.0, 1.0]:
				fx.glow(v.to_global(Vector3(d.heads.x + 0.1, d.heads.y, d.heads.z * s)), 0.85, WHITE_LIGHT, 0.75 * e, 0.2)
			cone.position = mid - Plan.STATION
			cone.visible = true
	_lanterns()


func _silly(v: Node3D, at: Vector3, d: Dictionary, dt: float):
	var s := Plan.silly(fool_t)
	var b := Basis(Vector3.UP, Plan.TURN) * Basis(Vector3.BACK, s[2])
	var mid := Vector3(0, 1.5, 0)
	v.transform = Transform3D(b.scaled_local(Vector3(1.0 + s[3] * 0.35, 1.0 - s[3], 1.0 + s[3] * 0.35)), at + Plan.ahead() * s[0] + mid + Vector3(0, s[1], 0) - b * mid)
	v.rolled += dt * 16.0 * float(fool_t < 1.05)
	var front: Vector3 = at - Plan.STATION + Plan.ahead() * (d.nose + 0.5)
	banana.visible = true
	var u := clampf((fool_t - 0.3) / 0.9, 0.0, 1.0)          # it flies off towards the front, and lies there
	banana.position = front + Vector3(1.5 * u, sin(u * PI) * 2.4, 2.0 * u)
	banana.rotation = Vector3(u * 7.0, 0.6, u * TAU)
	if fool_t >= 1.05 and not bumped:
		bumped = true
		v.push(Vector3(-2.2, 0, 0))
		for i in 12:
			var a := i * TAU / 12
			fx.puff(at + Plan.ahead() * 0.9 + Vector3(cos(a) * 2.4, 0.2, sin(a) * 1.6), Vector3(cos(a) * 2.2, 0.7, sin(a) * 1.8), 0.8, 0.3, 0.9, Color(0.80, 0.72, 0.66, 0.6))


func _lanterns():
	for i in 4:
		fx.glow(Plan.STATION + Vector3((i - 1.5) * Plan.BAY, 3.45, -7.0), 1.0, LAMPLIGHT, 0.55, 0.1)
	for i in 3:
		fx.pool(Plan.STATION + Vector3((i - 1) * Plan.BAY, 0.04, -6.2), 3.0, 3.4, 0.0, LAMPLIGHT, 0.30)


func _title():
	var v: Node3D = vehicles.fire
	v.position = Plan.STATION + Plan.TITLE
	v.rotation.y = Plan.TITLE_TURN
	_lamps(v, 1.0)
	fx.pool(v.position + Vector3(1.0, 0.04, 2.0), 7.5, 5.0, v.rotation.y, WHITE_LIGHT, 0.35)
	for s in [-1.0, 1.0]:
		fx.glow(v.to_global(Vector3(4.35, 1.14, 0.90 * s)), 1.0, WHITE_LIGHT, 0.8, 0.2)
	_lanterns()


func _camera(dt: float):
	var to_ := Plan.view(scene, drive.at / Plan.UNIT, smoothstep(0.0, 5.0, clock - since))
	var k := 1.0 if steady or scene != "end" else 1.0 - exp(-dt * 2.2)
	eye = eye.lerp(to_[0], k)
	look = look.lerp(to_[1], k)
	fov = lerpf(fov, to_[2], k)
	steady = false
	cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(fov) / 2.0) * spread))
	cam.look_at_from_position(eye, look)
	sky.position = Vector3(eye.x, 0, eye.z)
