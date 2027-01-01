extends Node3D
## Counting golf: aim, pick a club, count the squares to the flag, and hit. Three holes make a round.
##
## The rules are in levels.gd. Square (x, y) of a hole's map has its middle at (x, 0, y) here. Anything that waits checks
## `gen` afterwards: it goes up whenever the player moves on, so what was waiting knows to give up.

const Animals := preload("res://scripts/animals.gd")
const Course := preload("res://scripts/course.gd")
const Fx := preload("res://scripts/fx.gd")
const Hud := preload("res://scripts/hud.gd")
const Levels := preload("res://scripts/levels.gd")
const Marks := preload("res://scripts/marks.gd")
const Quality := preload("res://scripts/quality.gd")
const Rig := preload("res://scripts/rig.gd")
const Save := preload("res://scripts/save.gd")
const Shape := preload("res://scripts/screen.gd")
const Sound := preload("res://scripts/sound.gd")
const Speech := preload("res://scripts/speech.gd")
const Store := preload("res://scripts/store.gd")
const Things := preload("res://scripts/things.gd")
const Pictures := preload("res://scripts/pictures.gd")

static var LIVE := "https://raw.githubusercontent.com/funny-monkey-games/games/main/golf-godot/levels.md"
const TILT := 58.0                       # how steeply the camera looks down on a hole
const FOV := 18.0
const FLAT := 0.848                      # sin(TILT): how tall a square looks beside how wide
const MAX_SHOTS := 10
const R := 0.165                         # the ball
const PRAISE := ["Good shot!", "Lovely!", "Great hit!", "Nice one!", "Well done!"]
const CAPS := [[Color("d9483b"), Color("8e2a22")], [Color("4a86d6"), Color("23508f")]]
const MSAY := {resume = "Carry on", one = "One player", two = "Two players"}
const KEYS := {KEY_UP: "up", KEY_DOWN: "down", KEY_LEFT: "left", KEY_RIGHT: "right"}
const TURN := {right = PI / 2, left = -PI / 2, up = PI, down = 0.0}
const SETTLE := 0.5                      # a finger that lands this soon after the screen changes was meant for what was there before
const COUNT_EVERY := 0.2                 # holding an arrow counts no faster than this
## The title's own little course, which is also where the winners stand
const PARK := {title = "The park", w = 13, h = 6, S = Vector2i(2, 4), H = Vector2i(10, 1), par = 2, least = 1, look = 0,
	rows = ["^...........^", ".............", ".............", "....~~.......", "....~~....::.", ".............",]}

static var live := true                  # tests turn this off, so they never fetch the courses

var scr := "boot"                        # boot, title, golfers, courses, play
var gen := 0
var clock := 0.0
var scene_at := 0.0
var last_in := 0.0
var nags := 0

var save: Save
var LV := {courses = [], problems = [], text = ""}
var items := []                          # the title's buttons
var msel := 0
var players := 1
var who := ["fox", "bear"]
var gpick := 0                           # which player is picking a golfer, and what's in focus
var gsel := 0
var locked := false
var csel := 0

# ---- the round ----
var course := {}
var holes := []
var n := 1                               # players
var crew := []                           # their golfers
var hi := 0
var g := {}                              # the hole
var step := ""                           # intro, aim, club, num, look, busy, holeEnd, roundEnd
var turn := 0
var pos := []
var holed := []
var shots := []                          # squares each good shot went, for the sum at the end
var score := []
var stars := []
var aim := "right"
var club := {}
var csel_club := 1
var num := 1
var near := 1
var far := 1
var fetched := 0
var look_from := ""
var look_how := ""
var ok_down := -1.0                      # when OK went down while aiming
var look_down := 0.0
var counted_at := 0.0
var club_cam := Vector3.ZERO

# ---- the picture ----
var app: Object                          # on the TV, the Android app itself (android-tv/GodotApp.java)
var cam := Camera3D.new()
var sky: MeshInstance3D
var clouds: MultiMeshInstance3D
var cast := {}                           # the four golfers: there's only ever one of each
var hole: Course
var park: Course
var minis := []
var lineup := Node3D.new()
var stand := Node3D.new()                # the winners' stand
var prizes := []
var host := Node3D.new()                 # the mole on the title
var host_paw: Node3D
var caddie := Node3D.new()               # the mole in the corner
var cup_mole := Node3D.new()
var cup_paw: Node3D
var peek := {}                           # {t, secs, cheer}
var arrow: MeshInstance3D
var arrow_yaw := 0.0
var balls := []
var critter: Node3D
var frog: Node3D
var duck: Node3D
var flag_num: MeshInstance3D
var marks: Marks
var fx: Fx
var hud: Hud
var sound: Sound
var speech: Node
var said := ""                            # the last thing, for the log
var quality: Quality
var view := Vector3(0, 0, 1)             # the camera over a hole: x, z and zoom, and where it's going
var goal := Vector3(0, 0, 1)
var path := []                           # [seconds, view] stops on the way
var path_t := 0.0
var path_ease := true
var stick := ""
var held_t := 0.0
var pad_on := false
var screen: Node                         # its shape, and whether it's a TV or in the hand
var tapping := false                     # playing with a finger, so nothing should mention OK or the arrow keys
var finger := {}                         # the one that counts: {id, from, at, what, when, slid}
var place_was := ""                      # what was on the screen, and since when
var place_at := 0.0
var fov_now := FOV                       # as it would be on a 16:9 screen
var task := -1                           # working out new courses on a spare thread
var fresh := {}


func _ready():
	randomize()
	if OS.has_feature("android"):
		app = Engine.get_singleton("AndroidRuntime").getActivity()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	quality = Quality.new()
	quality.game = self
	quality.app = app
	screen = Shape.new()
	screen.app = app
	screen.opt = quality.opt
	add_child(screen)
	tapping = screen.hand
	save = Save.new()
	who = save.who()
	Things.mats()
	Course.ground_shader = load("res://shaders/ground.gdshader")
	add_child(cam)
	cam.current = true
	cam.near = 1.0
	cam.far = 130.0
	_make_sky()
	for k in Animals.KINDS:
		cast[k] = Rig.new(k)
		add_child(cast[k])
	marks = Marks.new()
	add_child(marks)
	fx = Fx.new()
	add_child(fx)
	_furnish()
	sound = Sound.new()
	add_child(sound)
	speech = Speech.new()
	speech.app = app
	add_child(speech)
	var smooth := CanvasLayer.new()
	smooth.name = "Smooth"
	var pane := ColorRect.new()
	pane.set_anchors_preset(Control.PRESET_FULL_RECT)
	pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fxaa := ShaderMaterial.new()
	fxaa.shader = load("res://shaders/fxaa.gdshader")
	pane.material = fxaa
	smooth.add_child(pane)
	add_child(smooth)
	hud = Hud.new()
	hud.layer = 2
	hud.screen = screen
	add_child(hud)
	add_child(quality)
	var inside := FileAccess.get_file_as_string("res://levels.md")
	var L := {}
	if live and save.levels() and save.levels() != inside:
		L = _read(save.levels())
	if L.is_empty():
		L = _read(inside)
	_use_levels(L)
	home()
	scr = "boot"
	screen.changed.connect(_shape)


## The window has another shape, or the phone is the other way up
func _shape():
	hud.arrange()
	hud.using(pad_on, tapping)
	lens(fov_now)
	match scr:
		"golfers": _line_up()
		"courses": _seat_minis()
		"play":
			if step in ["aim", "club", "num"]:
				cam_to(_cam_for(step), 0.3)


func _read(text: String) -> Dictionary:
	var L := Levels.parse(text, Store.thing("solved", func(): return {}))
	L.text = text
	return L if L.courses.size() else {}


func _use_levels(L: Dictionary):
	LV = L
	if L.problems.size():
		print("levels.md:\n  " + "\n  ".join(L.problems))
	for m in minis:
		m.queue_free()
	minis.clear()
	_prepare(L)
	if scr == "title":
		_menu()


## Holes that weren't worked out ahead of time are worked out on a spare thread
func _prepare(L: Dictionary):
	var todo := []
	for c in L.courses:
		for h in c.holes.slice(0, 3):
			if not Store.has(Course.id_of(h)):
				todo.append(h)
	if todo.size() and task < 0:
		task = WorkerThreadPool.add_task(func():
			for h in todo:
				Course.prepare(h))


func _exit_tree():
	save.finish()
	if not flag_num.get_parent():
		flag_num.free()
	if task >= 0:
		WorkerThreadPool.wait_for_task_completion(task)


## Wait for a hole that's still being worked out, behind a plain screen
func _until_made(hs: Array):
	var id := gen
	while gen == id and task >= 0 and hs.any(func(h): return not Store.has(Course.id_of(h))):
		hud.fade.modulate.a = 1.0
		await get_tree().process_frame
	if hud.fade.modulate.a > 0.0:
		hud.fade.create_tween().tween_property(hud.fade, "modulate:a", 0.0, 0.3)


# ---------------------------------------------------------------- the newest courses, from GitHub

func _fetch():
	if not live or "levels=local" in OS.get_cmdline_user_args():
		return
	var h := HTTPRequest.new()
	h.timeout = 4.0
	h.use_threads = false                # with a thread, giving up waits for it, and a silent server freezes the game
	h.body_size_limit = 200000
	add_child(h)
	h.request_completed.connect(func(result, code, _headers, body):
		h.queue_free()
		if result != HTTPRequest.RESULT_SUCCESS or code != 200:
			return
		var text: String = body.get_string_from_utf8()
		if text == LV.text:
			return
		# read it on the spare thread: checking that a new hole can be finished takes the TV a while
		if task >= 0:
			return
		task = WorkerThreadPool.add_task(func():
			var L := _read(text)
			if L.size():
				for c in L.courses:
					for x in c.holes.slice(0, 3):
						Course.prepare(x)
			fresh = L))
	h.request(LIVE + "?t=%d" % Time.get_unix_time_from_system())


func _tend_task():
	if task >= 0 and WorkerThreadPool.is_task_completed(task):
		WorkerThreadPool.wait_for_task_completion(task)
		task = -1
		if fresh.size():
			save.d.levels = fresh.text
			save.write()
			if scr == "title":
				_use_levels(fresh)
			fresh = {}


# ---------------------------------------------------------------- things made once and kept

func _make_sky():
	var m := ArrayMesh.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-1, 1, 0), Vector3(1, 1, 0), Vector3(-1, 0.1, 0), Vector3(1, 0.1, 0), Vector3(-1, -1, 0), Vector3(1, -1, 0)])
	a[Mesh.ARRAY_COLOR] = PackedColorArray([Color("7fbcc4"), Color("7fbcc4"), Color("b5d8d0"), Color("b5d8d0"), Color("d9e8d2"), Color("d9e8d2")])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 2, 1, 3, 2, 3, 4, 4, 3, 5])
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	sky = MeshInstance3D.new()
	sky.mesh = m
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/sky.gdshader")
	sky.material_override = mat
	sky.extra_cull_margin = 100.0
	cam.add_child(sky)
	var places := []
	for p in [[-13, -5.5, 3, 1.0], [11, -7, -4, 1.3], [3, -8.5, 9, 1.1], [-5, -9, -9, 1.4], [16, -6, 8, 0.9], [-18, -8, -6, 1.2], [7, -10, -13, 1.5]]:
		places.append([Transform3D(Basis.from_scale(Vector3.ONE * p[3]), Vector3(p[0], p[1], p[2])), Color(1, 1, 1)])
	clouds = Things.many(Things.mesh("cloud"), places)
	add_child(clouds)


func _mole(into: Node3D) -> Node3D:
	into.add_child(Things.node("mole"))
	var paw := Things.node("paw")
	paw.position = Vector3(0.50, 0.32, 0.1)
	into.add_child(paw)
	return paw


func _furnish():
	park = Course.new(PARK)
	add_child(park)
	arrow = Things.node("arrow")
	arrow.visible = false
	add_child(arrow)
	for p in 2:
		var b := Things.node("ball%d" % p)
		b.visible = false
		add_child(b)
		balls.append(b)
	frog = Things.node("frog")
	duck = Things.node("duck")
	for c in [frog, duck]:
		c.visible = false
		add_child(c)
	cup_paw = _mole(cup_mole)
	cup_mole.scale = Vector3.ONE * 0.62
	cup_mole.visible = false
	add_child(cup_mole)
	host_paw = _mole(host)
	host.add_child(Things.node("mound"))
	var stick_ := Things.node("putter")
	stick_.position = Vector3(-0.56, 0.05, 0.42)
	host.add_child(stick_)
	add_child(host)
	# the caddie rides on the camera, so he stays in his corner
	_mole(caddie)
	caddie.add_child(Things.node("mound"))
	caddie.get_child(1).visible = false
	cam.add_child(caddie)
	add_child(lineup)
	for i in 4:
		lineup.add_child(Things.node("plinth"))
	add_child(stand)
	for s in [[-1, 0.62, "e8b33a"], [1, 0.40, "c3cad2"]]:
		var b := Things.node("step", _tinted(Color(s[2])))
		b.scale = Vector3(1.5, s[1], 1.2)
		b.position = Vector3(s[0] * 0.95, 0, 0)
		stand.add_child(b)
	for id in ["trophy", "trophy", "medal"]:
		var t := Things.node(id)
		stand.add_child(t)
		prizes.append(t)
	var q := PlaneMesh.new()
	q.size = Vector2(0.40, 0.40)
	q.orientation = PlaneMesh.FACE_Z
	q.subdivide_width = 6
	flag_num = MeshInstance3D.new()
	flag_num.mesh = q
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/print.gdshader")
	m.set_shader_parameter("prints", Pictures.pic("prints"))
	m.set_shader_parameter("ink", Color("fbf0d6"))
	m.set_shader_parameter("pick", 1.0)
	m.set_shader_parameter("wave", 1.0)
	m.set_shader_parameter("along", 0.36)
	flag_num.material_override = m


func _tinted(c: Color) -> Material:
	var m: ShaderMaterial = Things.solid.duplicate()
	m.set_shader_parameter("tint", c)
	return m


func rigs() -> Array:
	return cast.values()


func trimmings() -> Array:
	var out := [clouds]
	for c in [park, hole] + minis:
		if is_instance_valid(c):
			out.append_array(c.extras)
	return out


func where() -> String:
	return scr if scr != "play" else step


## Draw one of everything, behind the intro. The first time a thing is drawn the TV stops to get it ready, which would
## otherwise happen in the middle of play.
func warm():
	hud.warm(true)
	if task < 0:
		_make_minis()
	home()
	for c in [frog, duck, arrow, cup_mole, caddie, stand, lineup, park, host]:
		c.visible = true
	for b in balls:
		b.visible = true
	hud.play.visible = true
	hud.picker.visible = true
	if tapping:
		for b in [hud.go, hud.hit_it, hud.plus, hud.minus]:
			b.visible = true
	marks.lay([[Vector3(5, 0, 2), 0.0], [Vector3(6, 0, 2), 0.0]], 1)
	marks.badge(Vector3(4, 0, 2), 0.0, 3)
	# the number on the flag: a print by itself is drawn in another way than the many on the ground
	park.cloth.add_child(flag_num)
	flag_num.position = Vector3(0.36, 1.37, 0.045)
	fx.sparkle(Vector3(5, 0, 2), 3)
	for k in ["pine", "willow", "blossom", "oak", "fir", "bush", "lily"]:
		var o := Things.many(Things.mesh(k), [[Transform3D(Basis.IDENTITY, Vector3(6, 0, 3)), Color.WHITE]])
		o.add_to_group("warm")
		add_child(o)
	for i in 3:
		await RenderingServer.frame_post_draw
	get_tree().call_group("warm", "queue_free")
	park.cloth.remove_child(flag_num)
	marks.clear()
	fx.clear()
	hud.warm(false)
	hud.tools("", "")
	home()
	scr = "boot"
	for i in 2:
		await RenderingServer.frame_post_draw


## The intro has finished
func start():
	quality.playing = true
	scr = "title"
	scene_at = clock
	talk("Counting golf! Tap to play." if tapping else "Counting golf! Press OK to play.")
	_fetch()


# ---------------------------------------------------------------- little helpers

func wait(secs: float):
	await get_tree().create_timer(maxf(secs, 0.001), false).timeout


## Do something later, unless the player has moved on by then
func later(secs: float, what: Callable):
	var id := gen
	get_tree().create_timer(maxf(secs, 0.001), false).timeout.connect(func():
		if id == gen:
			what.call())


func talk(words: String):
	said = words
	speech.say(words)


func talk_soon(words: String):
	later(maxf(0.0, (speech.until - Time.get_ticks_msec()) / 1000.0), func(): talk(words))


## A recording is heard out before the next line. The machine's voice isn't waited for: nobody knows when it ends.
func hear_out():
	if speech.left() > 0.0:
		await wait(minf(speech.left() + 0.1, 5.0))


func say(words: String, spoken := ""):
	hud.say(words)
	talk(spoken if spoken else words)


func bubble(words: String, pic: String):
	hud.bubble(words, pic, (speech.until - Time.get_ticks_msec()) / 1000.0 + 0.9)


static func way(d: String) -> Vector3:
	var v: Vector2i = Levels.DIRS[d]
	return Vector3(v.x, 0, v.y)


func spot(c: Vector2i) -> Vector3:
	return Vector3(c.x, hole.height(c.x, c.y), c.y)


func name_of(p: int) -> String:
	return Animals.NAMES[crew[p]]


func in_sand(c: Vector2i) -> bool:
	return Levels.cell(g, c) == ":"


# ---------------------------------------------------------------- the camera

## A squarer screen sees more above and below, so that as much fits across it as on a TV. So wherever the camera is, 100 units
## of the flat picture stay as big.
func lens(fov: float):
	fov_now = fov
	cam.fov = fov if screen.spread == 1.0 else rad_to_deg(atan(tan(deg_to_rad(fov) / 2) * screen.spread)) * 2.0


## Over a hole: v is the point on the ground in the middle of the picture (a little above the middle), and the zoom.
## At zoom 1 the picture is 16 squares wide.
func _aim_cam(v: Vector3):
	view = v
	lens(FOV)
	var b := Basis(Vector3.RIGHT, deg_to_rad(-TILT))
	var d := 4.5 / tan(deg_to_rad(FOV / 2)) / v.z
	cam.transform = Transform3D(b, Vector3(v.x, 0, v.y + 0.2 / FLAT / v.z) + b.z * d)


## Where a point on the ground would be on the page with the camera at v
func _page_from(v: Vector3, x: float, z: float) -> Vector2:
	var b := Basis(Vector3.RIGHT, deg_to_rad(-TILT))
	var d := 4.5 / tan(deg_to_rad(FOV / 2)) / v.z
	var p := b.transposed() * (Vector3(x, 0, z) - Vector3(v.x, 0, v.y + 0.2 / FLAT / v.z)) - Vector3(0, 0, d)
	return screen.size / 2 + Vector2(p.x, -p.y) / -p.z * 450.0 / tan(deg_to_rad(FOV / 2))


func cam_to(to: Vector3, secs: float, ease_ := true):
	goal = to
	path = [[0.0, view], [maxf(secs, 0.01), to]]
	path_t = 0.0
	path_ease = ease_


func cam_set(to: Vector3):
	goal = to
	path = []
	_aim_cam(to)


static func _lim(v: float, a: float, b: float) -> float:
	return (a + b) / 2 if a > b else clampf(v, a, b)


## Keep the picture on the land. more: how much further out it may go
func clamp_cam(x: float, z: float, zoom := 1.0, more := 0.0) -> Vector3:
	var half: float = screen.size.x / 200.0                       # 8 squares on a TV
	var tall: float = (screen.size.y - 900.0) / 200.0
	var up := (4.30 + tall) / FLAT / zoom   # from the point looked at to the top and the bottom of the picture
	var dn := (4.70 + tall) / FLAT / zoom
	var top := -0.5 - Course.BACK - 1.4        # a strip of sky, so that nobody at the back is behind the score
	var low: float = g.h - 0.5 + Course.FRONT + 1.5
	return Vector3(_lim(x, -0.5 - Course.SIDE - 0.2 + half / zoom - more, g.w - 0.5 + Course.SIDE + 0.2 - half / zoom + more),
		_lim(z, top + up - more, low - dn + more), zoom)


func cam_on(c) -> Vector3:
	return clamp_cam(c.x, c.y)


## Both squares in the picture if they fit; otherwise centred on the first
func frame(a: Vector2i, b: Vector2i, clubs := false) -> Vector3:
	if screen.hand:
		return see_all(a, b, clubs)
	if absi(a.x - b.x) <= 13 and absi(a.y - b.y) <= 6:
		var c := clamp_cam((a.x + b.x) / 2.0, (a.y + b.y) / 2.0 + 0.25)
		# a ball at the top left would have its golfer behind the score: move over a little, as long as the flag stays in
		if a.x - c.x < -3.4 and a.y - c.y < -1.6:
			c.y = maxf(minf(c.y, a.y + 1.6), b.y - 3.6)
			c.x = maxf(minf(c.x, a.x + 3.7), b.x - 6.2)
		return c
	return cam_on(a)


## In the hand: every square from a to b in view, clear of the buttons and counters, as big as can be, and the picture on the land
## if possible. If b is too far off, it's as much of the way there as one shot can go. head: room above them, in squares, for the
## golfer and the flag.
func see_all(a: Vector2i, b: Vector2i, clubs := false, head := 0.9, hit := false) -> Vector3:
	var out := _fit(a, b, clubs, head, hit)
	if out.z < 0.72:
		out = _fit(a, a + (b - a).clampi(-10, 10), clubs, head, hit)
	return out


func _fit(a: Vector2i, b: Vector2i, clubs: bool, head: float, hit: bool) -> Vector3:
	var x0 := minf(a.x, b.x) - 0.56
	var x1 := maxf(a.x, b.x) + 0.56
	var z0 := minf(a.y, b.y) - 0.56 - head
	var z1 := maxf(a.y, b.y) + 0.56
	var best := Vector3(0, 0, -1)
	for w: Rect2 in hud.window(clubs, hit):
		var c := clamp_cam((x0 + x1) / 2, (z0 + z1) / 2, 1.15 if screen.small else 1.0)
		for go in 12:
			var box := Rect2(_page_from(c, x0, z0), Vector2.ZERO)
			for p in [[x1, z0], [x0, z1], [x1, z1]]:
				box = box.expand(_page_from(c, p[0], p[1]))
			var k := minf(w.size.x / box.size.x, w.size.y / box.size.y)
			if k < 0.999:
				c.z *= k * 0.995
				continue
			var by := Vector2(maxf(0.0, w.position.x - box.position.x) - maxf(0.0, box.end.x - w.end.x),
				maxf(0.0, w.position.y - box.position.y) - maxf(0.0, box.end.y - w.end.y))
			if by.length() < 1.0:
				break
			c.x -= by.x / 100.0 / c.z
			c.y -= by.y / 100.0 / FLAT / c.z
		if c.z > best.z + (0.001 if hit else 0.02):
			best = c
	return best


## Where the camera belongs at each step
func _cam_for(s: String) -> Vector3:
	match s:
		"aim": return frame(pos[turn], g.H)
		"club":
			if screen.hand:
				club_cam = frame(pos[turn], g.H, true)
			return club_cam
	return trail_cam(num, frame(pos[turn], trail_at(far)))


## A camera that keeps the end of the trail, and the next square of reach, clear of the score and the bubble, and the
## ball too if both fit. If they don't, the end wins and the ball goes off as little as it can.
func trail_cam(i: int, seed_: Vector3) -> Vector3:
	if screen.hand:                  # it all fits, so it stays still while the squares are counted
		return see_all(pos[turn], trail_at(far), false, 0.0 if aim == "up" else 0.9, true)
	var b: Vector2i = pos[turn]
	var e := trail_at(mini(i + 1, far))
	# a long trail up or down the middle: step back a little, so that it can be counted from the ball to its end
	var long := absi(e.y - b.y)
	if long > 6:
		var zoom := clampf(9.0 / (long + 0.4), 0.8, 1.0)
		return clamp_cam(seed_.x, (e.y + b.y) / 2.0 + 0.25 / zoom, zoom)
	var fit := func(a: float, c: float, s0: float, s1: float, cur: float) -> float:
		var c0 := c - s1
		var c1 := c - s0
		var lo := maxf(c0, a - s1)
		var hi_ := minf(c1, a - s0)
		return clampf(cur, lo, hi_) if lo <= hi_ else (c1 if a - s1 > c1 else c0)
	return clamp_cam(fit.call(b.x, e.x, -6.6, 6.6, seed_.x), fit.call(b.y, e.y, -3.0, 3.3, seed_.y))


## On the flat picture, in the units of screen.gd
func on_page(at: Vector3) -> Vector2:
	return cam.unproject_position(at)


# ---------------------------------------------------------------- the menus

func _show(s: String):
	scr = s
	scene_at = clock
	hud.show_screen(s)
	var menu_ := s in ["title", "golfers", "courses"]
	park.visible = s == "title"
	host.visible = s == "title"
	lineup.visible = s == "golfers"
	stand.visible = false
	for m in minis:
		m.visible = s == "courses"
	caddie.visible = s == "play"
	for k in cast:
		cast[k].visible = s in ["title", "golfers"]
		cast[k].skin.set_shader_parameter("grey", 0.0)
		cast[k].on_air = s == "golfers"
	for t in [arrow, frog, duck, cup_mole] + balls:
		t.visible = false
	marks.ring = null
	marks.clear()
	fx.clear()
	if menu_:
		_drop_hole()
	path = []


func home():
	gen += 1
	speech.hush()
	step = ""
	g = {}
	_show("title")
	_menu()
	# the golfers wait on the grass, with the mole in front
	lens(24.0)
	cam.look_at_from_position(Vector3(6.3, 4.1, 11.6), Vector3(6.3, 0.62, 2.0))
	host.position = Vector3(3.86, 0, 3.9)
	host.rotation.y = 0.28
	host.scale = Vector3.ONE * 0.82
	balls[0].visible = true
	balls[0].position = Vector3(4.72, R, 4.45)
	var i := 0
	for k in cast:
		cast[k].club = Rig.CLUBS[[1, 2, 0, 3][i]]
		cast[k].stand(Vector3([4.15, 5.6, 7.05, 8.5][i], 0, [2.15, 1.75, 1.85, 2.0][i]), [0.25, 0.1, -0.1, -0.25][i], false)
		cast[k].floor_y = 0.001
		_wear(cast[k], i % 2)
		cast[k].relax()
		i += 1
	clouds.position = Vector3(4, 14.0, -26)
	clouds.scale = Vector3.ONE * 1.1
	quality_dress()


func quality_dress():
	if quality:
		quality.dress()


func _wear(r: Rig, p: int):
	r.colours(CAPS[p][0], CAPS[p][1])


func _menu():
	items = (["resume"] if save.round_(LV.courses).size() else []) + ["one", "two"]
	msel = 0
	hud.menu(items)


func menu_focus(i: int, speak := true):
	msel = i
	hud.choose(i)
	if speak:
		sound.play("tick")
		talk(MSAY[items[i]])


func menu_ok():
	sound.play("pop3")
	if items[msel] == "resume":
		var s := save.round_(LV.courses)
		if s.size():
			start_round(s.ci, s.n, s)
		else:
			_menu()
		return
	players = 1 if items[msel] == "one" else 2
	to_golfers(0)


## Each player picks in turn. With two, the second can't have the first's animal.
func to_golfers(i: int):
	gpick = i
	locked = false
	_show("golfers")
	var gap: float = screen.gap(44, 3.0, hud.frames.scale.x)
	var wide := 384.0 - gap
	hud.deal("Pick a golfer", i if players > 1 else -1, Animals.KINDS.map(func(k): return Animals.NAMES[k]), hud.below_back(Rect2(224 - wide / 2, 196, wide, 624) if screen.small else Rect2(224 - wide / 2, 170, wide, 640)), gap,
		Animals.KINDS.find(who[0]) if i > 0 else -1)
	_line_up()
	for j in 4:
		var at: Vector3 = lineup.get_child(j).position
		var k: String = Animals.KINDS[j]
		lineup.get_child(j).scale = Vector3.ONE * 0.94
		cast[k].club = "iron"
		cast[k].floor_y = at.y + 0.001
		cast[k].stand(at, 0.0, false)
		cast[k].relax()
		_wear(cast[k], 0 if i > 0 and k == who[0] else i)
		cast[k].skin.set_shader_parameter("grey", 1.0 if i > 0 and k == who[0] else 0.0)
	clouds.position = Vector3(0, -3, -30)
	var j := maxi(0, Animals.KINDS.find(who[i]))
	if i > 0 and Animals.KINDS[j] == who[0]:
		j = 1 if j == 0 else 0
	golfer_focus(j, false)
	quality_dress()
	talk(("Player %s, pick" % ("two" if i else "one") if players > 1 else "Pick") + " a golfer! %s." % Animals.NAMES[Animals.KINDS[j]])


## Each on its plinth, in the middle of its frame
func _line_up():
	lens(20.0)
	cam.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-20.0)), Vector3.ZERO)
	var flat: Transform2D = hud.frames.get_global_transform()
	for j in 4:
		var at := cam.project_position(flat * Vector2(54 + 170 + j * 384, 660 if screen.small else 650), 11.0 / flat.get_scale().x)
		lineup.get_child(j).position = at
		cast[Animals.KINDS[j]].position = at
		cast[Animals.KINDS[j]].floor_y = at.y + 0.001


func golfer_focus(j: int, speak := true):
	gsel = j
	hud.focus(j, Animals.KINDS.find(who[0]) if gpick > 0 else -1)
	for i in 4:
		if i == j:
			cast[Animals.KINDS[i]].bounce()
		else:
			cast[Animals.KINDS[i]].relax()
	if speak:
		sound.play("tick")
		talk(Animals.NAMES[Animals.KINDS[j]] + "!")


func golfer_step(d: int):
	if locked:
		return
	var j := gsel
	while true:
		j = posmod(j + d, 4)
		if not (gpick > 0 and Animals.KINDS[j] == who[0]):
			break
	golfer_focus(j)


func golfer_ok():
	var k: String = Animals.KINDS[gsel]
	if locked or (gpick > 0 and k == who[0]):
		return
	locked = true
	who[gpick] = k
	save.d.who = who.duplicate()
	save.write()
	sound.play("pop3")
	sound.play("yay")
	cast[k].cheer()
	fx.confetti(cam, 14, 9.0)
	talk(Animals.NAMES[k] + "!")
	later(0.9, func():
		if scr == "golfers":
			if gpick + 1 < players:
				to_golfers(gpick + 1)
			else:
				to_courses())


## Each course's first hole, as a little model
func to_courses():
	await _until_made(LV.courses.map(func(c): return c.holes[0]))
	if scr != "golfers" and scr != "courses":
		return
	var cs: Array = LV.courses
	_make_minis()
	_show("courses")
	csel = save.course(cs.size())
	var gap: float = screen.gap(44.0 if cs.size() <= 3 else 20.0, 3.0, hud.frames.scale.x)
	var wide := 440.0 if cs.size() <= 3 else floorf(1500.0 / cs.size() - gap)
	var x0 := (1600.0 - cs.size() * wide - (cs.size() - 1) * gap) / 2
	hud.deal("Pick a course", -1, cs.map(func(c): return c.title), hud.below_back(Rect2(x0, 200 if screen.small else 180, wide, 560)), gap, -1, range(cs.size()).map(func(i): return mini(2, i)))
	for i in cs.size():
		var h: Dictionary = cs[i].holes[0]
		minis[i].set_meta("page", Vector2(x0 + wide / 2 + i * (wide + gap), 418 if screen.small else 398))
		minis[i].set_meta("size", wide / 440.0 * 2.8 / maxf(h.w + 4.0, (h.h + 3.2) * 1.3))
		minis[i].set_meta("turn", 0.0)
	_seat_minis()
	clouds.position = Vector3(0, -12, -20)
	quality_dress()
	course_focus(csel, false)
	talk("Pick a course! %s." % cs[csel].title)


func _seat_minis():
	lens(20.0)
	cam.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-40.0)), Vector3.ZERO)
	var flat: Transform2D = hud.frames.get_global_transform()
	for m in minis:
		if m.has_meta("page"):
			m.set_meta("mid", cam.project_position(flat * m.get_meta("page"), 16.0 / flat.get_scale().x))


func course_focus(i: int, speak := true):
	csel = i
	hud.focus(i)
	if speak:
		sound.play("tick")
		talk(LV.courses[i].title)


func course_ok():
	save.d.course = csel
	save.write()
	sound.play("pop3")
	start_round(csel, players, {})


func _make_minis():
	if minis.is_empty():
		for c in LV.courses:
			var m := Course.new(c.holes[0])
			add_child(m)
			m.flag.scale = Vector3.ONE * 1.35
			m.visible = false
			minis.append(m)


## The model in focus turns gently to and fro
func _turn_minis(dt: float):
	for i in minis.size():
		var m: Course = minis[i]
		if not m.has_meta("mid"):
			continue
		var h: Dictionary = LV.courses[i].holes[0]
		var on := i == csel
		var a: float = lerpf(m.get_meta("turn"), sin(clock * 0.9) * 0.32 if on else 0.0, 1.0 - exp(-dt * 5.0))
		m.set_meta("turn", a)
		var s: float = m.get_meta("size") * (1.0 if on else 0.92)
		var b := Basis(Vector3.UP, a).scaled(Vector3.ONE * s)
		m.transform = Transform3D(b, m.get_meta("mid") - b * Vector3((h.w - 1) / 2.0, 0, (h.h - 1) / 2.0 - 0.4))


# ---------------------------------------------------------------- a round

func start_round(ci: int, players_: int, sv: Dictionary):
	course = LV.courses[ci]
	n = players_
	crew = sv.who.duplicate() if sv else who.slice(0, n)
	holes = course.holes.slice(0, 3)
	hi = 0
	score = []
	for p in n:
		score.append([])
	stars = []
	fetched = 0
	if sv:
		hi = sv.hi
		score = sv.score
		stars = sv.stars
	start_hole(sv if sv and sv.mid else {})


func save_round(mid: bool):
	var s := {v = 1, title = course.title, n = n, hi = hi, score = score, stars = stars, who = crew}
	if mid:
		s.merge({mid = true, pos = pos.map(func(c): return [c.x, c.y]), holed = holed, shots = shots, turn = turn})
	save.d.round = s
	save.write()


func forget_round():
	save.d.erase("round")
	save.write()


func start_hole(sv: Dictionary):
	gen += 1
	var id := gen
	g = holes[hi]
	quality.rest()
	if scr != "play":
		_show("play")
	step = "intro"
	await _until_made([g])
	if gen != id:
		return
	_show("play")
	hud.play.visible = true
	if sv:
		pos = sv.pos
		holed = sv.holed
		shots = sv.shots
		turn = sv.turn
	else:
		pos = []
		holed = []
		shots = []
		turn = 0
		for p in n:
			pos.append(g.S)
			holed.append(false)
			shots.append([])
			score[p].resize(hi)
			score[p].append(0)
	club = {}
	csel_club = 1
	aim = default_aim(pos[turn])
	hud.picker.visible = false
	hud.sheet.visible = false
	_drop_hole()
	hole = Course.new(g)
	add_child(hole)
	hole.cloth.add_child(flag_num)
	flag_num.position = Vector3(0.36, 1.37, 0.045)
	flag_num.material_override.set_shader_parameter("pick", float(hi + 1))
	hole.build()
	sound.play("build")
	clouds.position = Vector3((g.w - 1) / 2.0, 0, (g.h - 1) / 2.0)
	clouds.scale = Vector3.ONE
	cup_mole.position = Vector3(g.H.x, -2, g.H.y + 0.05)
	hud.show_screen("play")
	render_hud()
	hud.look.visible = false
	place_balls()
	place_golfers(false)
	quality_dress()
	for p in n:          # the golfers and the balls drop in once their squares have come up
		var r: Rig = cast[crew[p]]
		r.visible = false
		balls[p].visible = false
	later(0.6, func():
		for p in n:
			cast[crew[p]].visible = true
			cast[crew[p]].bounce()
			fx.puff(cast[crew[p]].position, Color("9cc564"))
		place_balls()
		later(0.45, func():
			for p in n:
				cast[crew[p]].relax()))
	# the fly-over, tee to flag and back
	cam_set(cam_on(g.S))
	var words := "Let's carry on!" if sv else "Here's the hole!"
	talk(words)
	bubble(words, "flag")
	await wait(1.1)
	if gen != id:
		return
	var a := cam_on(g.S)
	var b := cam_on(g.H)
	var d := Vector2(a.x - b.x, a.y - b.y).length()
	if d > 0.4:
		var secs := clampf(d * 0.32, 1.6, 3.8)
		cam_to(b, secs)
		await wait(secs)
		if gen != id:
			return
	if not sv:
		mole_peek(false)
	fx.sparkle(spot(g.H) + Vector3(0, 0.3, 0))
	await wait(1.5)
	if gen != id:
		return
	var back_ := clampf(d * 0.14, 0.7, 1.8)
	cam_to(frame(pos[turn], g.H), back_)
	await wait(back_)
	if gen == id:
		begin_turn()


## The number on the flag is kept for the next hole
func _drop_hole():
	if flag_num.get_parent():
		flag_num.get_parent().remove_child(flag_num)
	if is_instance_valid(hole):
		hole.queue_free()
	hole = null


func render_hud():
	hud.score(crew, range(n).map(func(p): return score[p][hi] if score[p].size() > hi else 0), g.par, turn, holed)
	hud.flags(holes.size(), hi)


## Two balls on one square sit side by side
func ball_rest(p: int) -> Vector3:
	var at := spot(pos[p])
	at.y += R
	if n > 1 and not holed[0] and not holed[1] and pos[0] == pos[1]:
		at.x += 0.19 if p else -0.19
	return at


func place_balls():
	for p in 2:
		balls[p].visible = p < n and not holed[p]
		if p < n:
			balls[p].position = ball_rest(p)
			balls[p].scale = Vector3.ONE


# ---------------------------------------------------------------- where the golfers stand

## Beside the ball, facing the way it will go, with the club just behind it
func address(p: int) -> Array:          # [place, facing, mirrored]
	var b := ball_rest(p)
	var out: float = Animals.PIVOT[crew[p]].club * Animals.S * 0.88
	var off: Vector3
	match aim:
		"right": off = Vector3(-0.54, 0, -out)
		"left": off = Vector3(0.54, 0, -out)
		"up": off = Vector3(-out, 0, 0.54)
		_: off = Vector3(-out, 0, -0.54)
	return [_foot(b + off), TURN[aim], aim in ["left", "down"]]


func _foot(at: Vector3) -> Vector3:
	at.y = hole.height(at.x, at.z)
	if at.y < -0.15:
		at.y = -0.06               # wading is fine, sinking isn't
	return at


## Out of the way of the trail, the ball and the other golfer
func aside(p: int) -> Array:
	var b := ball_rest(p)
	var pts := []
	if turn != p and not holed[turn]:
		var a := ball_rest(turn)
		var s: Vector3 = address(turn)[0]
		pts.append(Vector2(s.x, s.z))
		for i in range(0, 7):
			var q := a + way(aim) * i
			pts.append(Vector2(q.x, q.z))
	pts.append(Vector2(b.x, b.z))
	var best := -1e9
	var out := b
	for o in [[-0.8, -0.3], [0.8, -0.3], [-0.8, 0.8], [0.8, 0.8], [0.0, -1.05], [-1.3, 0.2], [1.3, 0.2], [0.0, 1.2]]:
		var q := Vector2(b.x + o[0], b.z + o[1])
		var d := 9.9
		for t in pts:
			# nobody may stand on it, nor just in front of it, where they'd hide it from the camera
			var up_ := Vector2(q.x, clampf(t.y, q.y - 0.95, q.y))
			d = minf(d, ((up_ - t) * Vector2(1.0, 1.2)).length())
		var sc := minf(d, 1.9) - Vector2(o[0], o[1]).length() * 0.15
		if Levels.cell(g, Vector2i(roundi(q.x), roundi(q.y))) in ["^", "~", ""]:
			sc -= 0.6
		if sc > best:
			best = sc
			out = Vector3(q.x, 0, q.y)
	return [_foot(out), 0.0, false]


func club_for(p: int) -> String:
	if club:
		return club.k
	return "wedge" if in_sand(pos[p]) else Levels.BAG[csel_club]


func place_golfers(walking: bool):
	for p in n:
		var r: Rig = cast[crew[p]]
		var me: bool = p == turn and not holed[p]
		var s: Array = address(p) if me else aside(p)
		r.visible = true
		r.floor_y = 0.0
		if me:
			r.club = club_for(p)
		_wear(r, p)
		_go(r, s, walking)
	duck_trees()


func _go(r: Rig, s: Array, walking: bool):
	var d := Vector2(s[0].x - r.position.x, s[0].z - r.position.z).length()
	if not walking:
		r.stand(s[0], s[1], s[2])
	elif d < 0.06:
		r.position = s[0]
		r.turn_to(s[1], s[2])
		r.relax()
	else:
		var secs := clampf(d * 0.24, 0.3, 1.1)
		r.walk(s[0], s[1], s[2], secs, d > 1.7)
		if secs > 0.4:
			var id := gen
			for i in r.hops:
				later(i * secs / r.hops, func(): sound.play("step", randf_range(0.95, 1.1)))


## Trees bob down wherever they'd hide a ball, a golfer or a square that's being counted
func duck_trees(trail := 0):
	if not is_instance_valid(hole):
		return
	var c := {}
	var low := func(q: Vector2i, how: int):
		if not c.has(q) or c[q] < how:
			c[q] = how
	low.call(g.H + Vector2i(0, 1), 1)
	for p in n:
		if not holed[p]:
			low.call(pos[p] + Vector2i(0, 1), 1)
		var at: Vector3 = cast[crew[p]].to
		for y in range(-1, 2):
			for x in range(-1, 2):
				var q := Vector2i(roundi(at.x) + x, roundi(at.z) + y)
				var d := Vector2(q.x - at.x, q.y - at.z).length()
				if d < 0.95:
					low.call(q, 2 if d < 0.55 else 1)
	for i in range(1, trail + 1):
		low.call(trail_at(i), 2)
		low.call(trail_at(i) + Vector2i(0, 1), 1)
		# the flag stands over the square behind it, and its cloth over the next one
		if trail_at(i) in [g.H + Vector2i(0, -1), g.H + Vector2i(1, -1)]:
			c["flag"] = 1
	for i in range(1, trail + 1):
		if trail_at(i) == g.H:
			c["flag"] = 2
	hole.duck(c)


# ---------------------------------------------------------------- a turn: aim, club, count

func default_aim(b: Vector2i) -> String:
	var d: Vector2i = g.H - b
	if absi(d.x) >= absi(d.y) and d.x != 0:
		return "right" if d.x > 0 else "left"
	return "down" if d.y > 0 else "up"


func begin_turn():
	step = "aim"
	aim = default_aim(pos[turn])
	club = {}
	csel_club = 1
	save_round(true)
	mole_away()
	cam_to(frame(pos[turn], g.H), 0.7)
	place_balls()
	render_hud()
	for p in n:
		if cast[crew[p]].act != "walk":
			cast[crew[p]].relax()
	place_golfers(true)
	var first: bool = score[turn][hi] == 0
	to_aim(("%s's turn! " % name_of(turn) if n > 1 else "") + ("You're in the sand! " if in_sand(pos[turn]) else "")
		+ aim_words(first), true)


func aim_words(first := false) -> String:
	if tapping:
		return "Tap the way to the flag. Then tap the green button." if first else "Tap which way to go. Then tap the green button."
	return "Point the arrow at the flag. Then press OK." if first else "Point the arrow. Then press OK."


func aim_bubble():
	if n > 1:
		bubble("%s, aim!" % name_of(turn), crew[turn] + str(turn))
	else:
		bubble("Aim!", "flag" if tapping else "pad")


func to_aim(words := "", fresh_ := false):
	step = "aim"
	clear_hold()
	marks.clear()
	hud.picker.visible = false
	hud.look.visible = true
	club = {}
	show_aim()
	place_balls()
	if not fresh_:
		place_golfers(true)
		cam_to(frame(pos[turn], g.H), 0.5)
	talk(words if words else aim_words())
	aim_bubble()
	last_in = clock
	nags = 0


func show_aim():
	if not arrow.visible:
		arrow_yaw = -atan2(way(aim).z, way(aim).x)
	arrow.visible = true


func set_aim(d: String):
	aim = d
	sound.play("tick")
	talk(d.capitalize())
	place_golfers(true)


## How many squares lie along the aim from the ball, up to 10: a shot never goes past the last one
func edge_n(b: Vector2i, d: String) -> int:
	var i := 0
	while i < 10 and Levels.cell(g, b + Levels.DIRS[d] * (i + 1)) != "":
		i += 1
	return i


func trail_at(i: int) -> Vector2i:
	return pos[turn] + Levels.DIRS[aim] * i


func aim_ok():
	if step != "aim":
		return
	if edge_n(pos[turn], aim) == 0:
		sound.play("bump")
		talk("That's the edge! Turn the arrow.")
		bubble("Turn!", "flag" if tapping else "pad")
		var tw := arrow.create_tween()
		for i in 2:
			tw.tween_property(arrow, "visible", false, 0.15)
			tw.tween_property(arrow, "visible", true, 0.15)
		return
	sound.play("pop2")
	hud.look.visible = false
	if in_sand(pos[turn]):
		club = Levels.CLUBS.wedge
		to_num("In the sand! Here's the sand wedge. Count the squares to the flag!")
	else:
		to_club()


func to_club():
	step = "club"
	marks.clear()
	duck_trees()
	show_aim()
	club = {}
	hud.pick_club(csel_club, false)
	cast[crew[turn]].club = club_for(turn)
	var L := club_layout() if not screen.hand else [frame(pos[turn], g.H, true), 0.0]
	club_cam = L[0]
	hud.open_picker(L[1])
	cam_to(club_cam, 0.5)
	var c: Dictionary = Levels.CLUBS[Levels.BAG[csel_club]]
	if tapping:          # all three are there to tap: the first time, hear about each
		talk("Pick a club!" + ("" if score[turn][hi] or hi else "".join(Levels.BAG.map(func(k): return " %s. %d to %d squares." % [Levels.CLUBS[k].n, Levels.CLUBS[k].lo, Levels.CLUBS[k].hi]))))
	else:
		talk("Pick a club! %s. %d to %d squares." % [c.n, c.lo, c.hi])
	bubble("Pick a club!", "iron")
	last_in = clock
	nags = 0


## While picking a club, keep the ball, its arrow and the golfer out from under the cards. Try the cards in the middle,
## a bit higher or a bit lower, each with the least camera move that clears them.
func club_layout() -> Array:
	var b := ball_rest(turn)
	var c0 := frame(pos[turn], g.H)
	var foot: Vector3 = address(turn)[0]
	var best := 1e18
	var out := [c0, 0.0]
	var mid: Vector2 = screen.size / 2
	var box_at := func(c: Vector3) -> Rect2:
		var p := Vector2(mid.x + (b.x - c.x) * 100, mid.y - 20 + (b.z - c.y) * 100 * FLAT)
		var r: Rect2
		match aim:
			"right": r = Rect2(p.x - 36, p.y - 48, 276, 96)
			"left": r = Rect2(p.x - 240, p.y - 48, 276, 96)
			"down": r = Rect2(p.x - 48, p.y - 36, 96, 240)
			_: r = Rect2(p.x - 48, p.y - 204, 96, 240)
		var f := Vector2(mid.x + (foot.x - c.x) * 100, mid.y - 20 + (foot.z - c.y) * 100 * FLAT)
		return r.merge(Rect2(f.x - 48, f.y - 96, 96, 112))
	var start_ := [0.0, -170.0, 130.0]
	for si in 3:
		var off: float = start_[si]
		var t := Rect2(mid.x - 634, mid.y - 186 + off, 1268, 512)
		var B: Rect2 = box_at.call(c0)
		for m in [Vector2.ZERO, Vector2(0, t.position.y - B.end.y), Vector2(0, t.end.y - B.position.y), Vector2(t.position.x - B.end.x, 0), Vector2(t.end.x - B.position.x, 0)]:
			var c := clamp_cam(c0.x - m.x / 100, c0.y - m.y / 100 / FLAT, 1.0, 2.6)
			var now: Rect2 = box_at.call(c)
			var over := now.intersection(t).get_area()
			var cost := over * 10 + (1e6 if now.position.x < 0 or now.end.x > screen.size.x or now.position.y < 84 or now.end.y > screen.size.y else 0.0) \
				+ Vector2(c.x - c0.x, (c.y - c0.y) * FLAT).length() * 100 + si * 150
			if cost < best:
				best = cost
				out = [c, off]
	return out


func club_focus(i: int, speak := true):
	if i < 0 or i > 2:
		sound.play("bump")
		hud.club_end(csel_club, -1 if i < 0 else 1)
		return
	csel_club = i
	hud.pick_club(i, true)
	cast[crew[turn]].club = Levels.BAG[i]
	if speak:
		sound.play("tick")
		var c: Dictionary = Levels.CLUBS[Levels.BAG[i]]
		talk("%s. %d to %d squares." % [c.n, c.lo, c.hi])


func club_ok():
	if step != "club":
		return
	sound.play("pop2")
	club = Levels.CLUBS[Levels.BAG[csel_club]]
	to_num("%s! Count the squares to the flag!" % club.n)


## The trail starts at the club's least, all lit. It can't go past the club's most, or off the course.
func to_num(words: String):
	var b: Vector2i = pos[turn]
	var e := edge_n(b, aim)
	step = "num"
	near = mini(club.lo, e)
	far = mini(club.hi, e)
	num = near
	hud.picker.visible = false
	hud.look.visible = false
	arrow.visible = false
	cast[crew[turn]].club = club.k
	var places := []
	for i in range(1, far + 1):
		var c := trail_at(i)
		places.append([Vector3(c.x, 0, c.y), 0.13 if Levels.cell(g, c) == "^" else 0.0])
	marks.lay(places, num)
	duck_trees(far)
	hud.ends(true, near == far)
	talk(words + (" The edge is %d square%s away." % [e, "s" if e > 1 else ""] if e < club.lo else "")
		+ (" Then tap the red button to hit." if tapping and hi == 0 and score[turn][hi] == 0 else ""))
	bubble("Count the squares!", "tile")
	cam_to(trail_cam(num, frame(b, trail_at(far))), 0.5)
	last_in = clock
	nags = 0


func num_set(k: int):
	if step != "num":
		return
	if k < near or k > far:
		sound.play("bump")
		marks.shove(way(aim) * (1 if k > num else -1))
		return
	if k == num:
		return
	sound.play(("more%d" if k > num else "less%d") % k)
	num = k
	marks.set_num(k)
	hud.ends(k == near, k == far)
	talk(str(k))
	var c := trail_cam(k, goal)
	if (c - goal).length() > 0.01:
		cam_to(c, 0.42)


## The arrow along the aim adds a square, the opposite one takes one away. Aiming sideways, up and down do too.
func num_key(d: String):
	var opp := {up = "down", down = "up", left = "right", right = "left"}
	if d == aim:
		num_set(num + 1)
	elif d == opp[aim]:
		num_set(num - 1)
	elif aim in ["left", "right"]:
		num_set(num + (1 if d == "up" else -1))


func instruction(k: int) -> String:
	if tapping:
		match step:
			"aim": return "Tap the way to the flag. Then tap the green button." + (" To see the whole hole, tap the eye." if k > 1 else "")
			"club": return "Tap the club you want."
			"num": return "Count the squares to the flag! Tap a square to count to it. Then tap the red button to hit."
		return ""
	match step:
		"aim": return "Use the arrows to point at the flag. Then press OK." + (" To see the whole hole, hold OK down." if k > 1 else "")
		"club": return "Use left and right to choose a club. Then press OK."
		"num": return "Count the squares to the flag! Use the arrows to add a square or take one away. Then press OK."
	return ""


func instruction_bubble(k: int):
	match step:
		"aim":
			if k > 1:
				bubble("Tap the eye!" if tapping else "Hold OK to look!", "eye")
			else:
				aim_bubble()
		"club": bubble("Pick a club!", "iron")
		"num":
			if tapping:
				bubble("Hit the ball!", club.k)
			else:
				bubble("Press OK!", "ok")


# ---------------------------------------------------------------- Look: the whole hole

func hold_start():
	if ok_down >= 0.0:
		return
	ok_down = clock
	hud.filling(true)


func clear_hold():
	ok_down = -1.0
	hud.filling(false)


## how: "hold" ends when OK is let go; "key" and "tap" stay until OK, Back, Look or a tap
func look(how: String):
	if not step in ["aim", "club", "num"]:
		return
	clear_hold()
	look_from = step
	step = "look"
	look_how = how
	hud.look.visible = false
	hud.picker.visible = false
	sound.play("pop1")
	var zoom := minf(1.0, minf((screen.size.x / 100.0 - 0.4) / (g.w + 2.6), (screen.size.y / 100.0 - 2.0) / FLAT / (g.h + 1.4)))
	talk("Here's the whole hole! There's the flag.")
	bubble("The whole hole!", "eye")
	cam_to(Vector3((g.w - 1) / 2.0, (g.h - 1) / 2.0 - 0.1 / zoom, zoom), 0.9)
	later(0.9, func():
		if step == "look":
			fx.sparkle(spot(g.H) + Vector3(0, 0.4, 0), 10, 1.4))


func end_look():
	if step != "look":
		return
	step = look_from
	look_how = ""
	hud.look.visible = step == "aim"
	hud.picker.visible = step == "club"
	hud.bub_tab()
	sound.play("tick")
	cam_to(_cam_for(step), 0.7)
	last_in = clock


# ---------------------------------------------------------------- the shot

func hit():
	gen += 1
	var id := gen
	var p := turn
	var from: Vector2i = pos[p]
	var c := club
	var d := aim
	var res := Levels.shot(g, from, d, c, num)
	step = "busy"
	arrow.visible = false
	marks.clear()
	hud.bub_hide()
	duck_trees()
	score[p][hi] += 1
	place_balls()
	render_hud()
	# the golfer swings; the ball goes at the moment the club meets it
	var r: Rig = cast[crew[p]]
	r.position = r.to
	var hit_at := r.swing(c.k)
	await wait(hit_at)
	if gen != id:
		return
	var b := ball_rest(p)
	if c.roll:
		sound.play("putt")
	else:
		sound.play("thwack")
		if c.k == "wedge":
			sound.play("sand")
			fx.sand(b - Vector3(0, R, 0))
		else:
			fx.grass(b - Vector3(0, R, 0), way(d))
	await fly(p, from, d, c, res, id)
	if gen != id:
		return
	if res.how == "water":
		await fetch_ball(p, from, res, id)
		if gen != id:
			return
		pos[p] = from
	else:
		pos[p] = res.p
		if res.land:
			shots[p].append(res.land)
	place_balls()
	if res.how == "hole":
		holed[p] = true
		await hole_in(p, id)
	elif res.how == "sand":
		sound.play("sand")
		fx.sand(spot(res.p), 14)
		say("Sand!", "In the sand! That's OK.")
		await wait(1.7)
	elif res.how == "grass" and not res.why:
		talk(PRAISE.pick_random())
		await wait(1.3)
	await hear_out()
	if gen != id:
		return
	marks.clear(true)
	if not holed[p] and score[p][hi] >= MAX_SHOTS:
		await help_in(p, id)
		if gen != id:
			return
	if holed.all(func(x): return x):
		hole_done()
		return
	if n > 1:
		turn = (turn + 1) % n
		if holed[turn]:
			turn = (turn + 1) % n
	begin_turn()


## The ball crosses the squares one by one, and each is counted as it passes
func fly(p: int, from: Vector2i, d: String, c: Dictionary, res: Dictionary, id: int):
	var k: int = res.k
	var dir := way(d)
	var ball: Node3D = balls[p]
	var a := ball_rest(p)
	var base := Vector3(from.x, a.y, from.y)
	if k == 0:
		sound.play("bump")
		var tw := ball.create_tween()
		tw.tween_property(ball, "position", a + dir * 0.2, 0.15)
		tw.tween_property(ball, "position", a, 0.15)
		talk("Bonk! A tree is in the way. Try another way." if res.why == "tree" else "That's the edge! Try another way.")
		await wait(2.2)
		return
	var rolls: bool = c.roll
	var secs := (0.5 if rolls else 0.46) * k + (0.2 if rolls else 0.3)
	var end := base + dir * k
	var last := Levels.cell(g, from + Levels.DIRS[d] * k)
	end.y = (hole.height(end.x, end.z) + R + (0.045 if last != "~" else 0.0)) if last != "^" else 0.95 + R
	if last == "":
		end = base + dir * (k - 0.62)             # the hedge, not the square beyond it
		end.y = 0.24 + R
	var high := 0.9 + k * 0.20
	# the ball and the camera move together
	path = [[0.0, view]]
	path_t = 0.0
	path_ease = false
	for i in range(1, k + 1):
		var q: Vector2i = from + Levels.DIRS[d] * i
		path.append([secs * (1.0 - sqrt(1.0 - float(i) / k) if rolls else float(i) / k), cam_on(q)])
	goal = path[-1][1]
	var spin := Vector3.UP.cross(dir)
	if not rolls:
		sound.play("whoosh%d" % clampi(int(secs / 1.7), 0, 2))
	var move := func(t: float):
		var u := 1.0 - (1.0 - t) * (1.0 - t) if rolls else t
		var at := a.lerp(end, u)
		if rolls:
			at.y = hole.height(at.x, at.z) + R + (0.045 if u * k > 0.6 else 0.0)
		else:
			at.y = lerpf(a.y, end.y, u) + 4.0 * high * t * (1.0 - t)
		ball.position = at
		ball.basis = Basis(spin, u * k * (1.0 / R if rolls else 4.0))
	ball.create_tween().tween_method(move, 0.0, 1.0, secs)
	var counted: int = k - 1 if res.why == "edge" and not rolls else k
	for i in range(1, counted + 1):
		var t: float = secs * (1.0 - sqrt(1.0 - float(i) / k)) - 0.06 if rolls else secs * i / k
		later(t, func():
			var q: Vector2i = from + Levels.DIRS[d] * i
			marks.badge(Vector3(q.x, 0, q.y), 0.82 if Levels.cell(g, q) == "^" else 0.0, i)
			sound.play("pop%d" % i)
			talk(str(i)))
	await wait(secs)
	if gen != id:
		return
	if not rolls:
		sound.play("land")
		if last in [".", ":"] and res.how != "hole":
			fx.puff(end - Vector3(0, R, 0), Color("9cc564") if last == "." else Color("e3c684"), 6)
			_bounce(ball, end, 0.16, 0.26)
	if res.land < k:              # back off a tree or the hedge
		sound.play("bonk")
		fx.leaves(end)
		for t in hole.trees:
			if t.cell == from + Levels.DIRS[d] * k:
				t.duck = 0.55          # it shakes
				hole.still = 0
		await wait(0.35)
		if gen != id:
			return
		var back_: int = k - res.land
		var ms := 0.26 + back_ * 0.2
		var to := spot(res.p)
		to.y += R + 0.045 * int(res.land > 0)
		if res.land == 0:
			to = a
		var hop := func(t: float):
			ball.position = end.lerp(to, t) + Vector3(0, sin(t * PI) * 0.5, 0)
			ball.basis = Basis(spin, -t * back_ * 4.0)
		ball.create_tween().tween_method(hop, 0.0, 1.0, ms)
		cam_to(cam_on(res.p), ms)
		talk("Bonk! The hedge bounced it back." if res.why == "edge" else "Bonk! The tree bounced it back.")
		await wait(ms + 1.6)
	elif rolls and res.why:
		sound.play("bump")
		var tw := ball.create_tween()
		tw.tween_property(ball, "position", end + dir * 0.2, 0.13)
		tw.tween_property(ball, "position", end, 0.13)
		talk("The tree stopped it!" if res.why == "tree" else "The edge stopped it!")
		await wait(1.6)
	else:
		await wait(0.25)


func _bounce(node: Node3D, at: Vector3, high: float, secs: float):
	node.create_tween().tween_method(func(t: float): node.position = at + Vector3(0, sin(t * PI) * high, 0), 0.0, 1.0, secs)


# ---------------------------------------------------------------- water: a frog or a duck brings the ball back

func fetch_ball(p: int, from: Vector2i, res: Dictionary, id: int):
	var ball: Node3D = balls[p]
	var at := spot(res.p)
	fx.splash(at)
	sound.play("splash")
	for i in 3:
		marks.hoops.append({at = at + Vector3(0, 0.03, 0), t = -i * 0.22, size = 0.9})
	ball.create_tween().tween_property(ball, "position:y", at.y - 0.5, 0.3)
	say("Splash!")
	await wait(1.1)
	if gen != id:
		return
	ball.visible = false
	marks.pick_up()
	var is_frog := fetched % 2 == 0
	fetched += 1
	critter = frog if is_frog else duck
	critter.visible = true
	critter.scale = Vector3.ONE * 0.95
	critter.rotation.y = 0.0
	var home_ := Vector3(from.x, hole.height(from.x, from.y), from.y)
	# up out of the water, with the ball
	var rise := func(t: float):
		critter.position = at + Vector3(0, lerpf(-1.2, 0.0 if is_frog else -0.05, minf(1.0, t * 1.4)) + sin(minf(1.0, t) * PI) * 0.35, 0)
		_carry(p, is_frog)
	critter.create_tween().tween_method(rise, 0.0, 1.0, 0.5)
	sound.play("croak" if is_frog else "quack")
	var r: Rig = cast[crew[p]]
	later(0.2, func():
		r.shrug()
		sound.play("shrug"))
	talk("Froggy found your ball!" if is_frog else "Ducky found your ball!")
	fx.splash(at, true)
	marks.hoops.append({at = at + Vector3(0, 0.03, 0), t = 0.0, size = 1.1})
	await wait(1.5)
	if gen != id:
		return
	# hop, or waddle, back to where it was hit from, with the camera following
	var dist := Vector2(home_.x - at.x, home_.z - at.z).length()
	var hops := maxi(1, roundi(dist / 1.5))
	var secs := hops * 0.48
	var turn_ := atan2(home_.x - at.x, home_.z - at.z)
	var trip := func(t: float):
		var q := at.lerp(home_, t)
		q.y = maxf(hole.height(q.x, q.z), -0.05 if is_frog else -0.17)
		var j := fmod(t * hops, 1.0) if t < 1.0 else 0.0
		var up := sin(j * PI)
		critter.position = q + Vector3(0, up * (0.55 if is_frog else 0.08), 0)
		critter.rotation = Vector3(0, turn_, 0.0 if is_frog else sin(t * hops * TAU) * 0.12)
		critter.scale = Vector3(1.0 - up * 0.08, 1.0 + up * 0.12, 1.0 - up * 0.08) * 0.95 if is_frog else Vector3.ONE * 0.95
		_carry(p, is_frog)
	critter.create_tween().tween_method(trip, 0.0, 1.0, secs)
	for i in hops:
		later(i * 0.48, func(): sound.play("hop" if is_frog else "quack"))
	cam_to(cam_on(from), secs, false)
	await wait(secs + 0.15)
	if gen != id:
		return
	# it puts the ball down
	pos[p] = from
	var put := ball_rest(p)
	critter.create_tween().tween_property(critter, "rotation", Vector3(0, 0.0, 0), 0.2)
	var start_ := ball.position
	ball.create_tween().tween_method(func(t: float): ball.position = start_.lerp(put, t) + Vector3(0, sin(t * PI) * 0.35, 0), 0.0, 1.0, 0.35)
	critter.create_tween().tween_property(critter, "position", home_ + Vector3(0.62, 0, 0.1), 0.35)
	talk("Here you go! Have another go.")
	r.relax()
	later(0.4, func(): _bounce(critter, home_ + Vector3(0.62, 0, 0.1), 0.2, 0.4))
	later(0.8, func(): _bounce(critter, home_ + Vector3(0.62, 0, 0.1), 0.2, 0.4))
	await wait(1.5)
	if gen != id:
		return
	var c := critter
	c.create_tween().tween_property(c, "scale", Vector3.ONE * 0.01, 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	fx.puff(c.position, Color("9cc564"))
	await wait(0.5)
	c.visible = false


func _carry(p: int, is_frog: bool):
	balls[p].visible = true
	var top := critter.transform * (Vector3(0, 0.91, 0.12) if is_frog else Vector3(0, 0.60, 0.84))
	balls[p].position = top
	balls[p].basis = Basis.IDENTITY


# ---------------------------------------------------------------- in the hole

func hole_in(p: int, id: int):
	var ball: Node3D = balls[p]
	var at := spot(g.H)
	sound.play("cup")
	var from := ball.position
	var drop := func(t: float):
		ball.position = from.lerp(Vector3(at.x, from.y, at.z), minf(1.0, t * 2.0)) - Vector3(0, 0.55 * t * t, 0)
		ball.scale = Vector3.ONE * lerpf(1.0, 0.8, t)
	ball.create_tween().tween_method(drop, 0.0, 1.0, 0.42)
	# the golfer hurries over to the flag, then jumps for joy, while the camera leans in
	var r: Rig = cast[crew[p]]
	r.position = r.to
	var s := aside(p)
	var d := Vector2(s[0].x - r.position.x, s[0].z - r.position.z).length()
	_go(r, s, true)
	duck_trees()
	var near_ := clamp_cam(at.x, at.z - 0.35, 1.5)
	cam_to(near_, 0.9)
	later(clampf(d * 0.24, 0.3, 1.1) if d > 0.06 else 0.05, func():
		r.cheer()
		sound.play("yay"))
	await wait(0.45)
	if gen != id:
		return
	ball.visible = false
	marks.pick_up()
	var k: int = score[p][hi]
	var one := k == 1
	mole_peek(true)
	sound.play("cheer")
	fx.confetti(cam, 70 if one else 38)
	fx.sparkle(at + Vector3(0, 0.5, 0), 12, 1.3)
	say("Hole in one!" if one else "In the hole!", ("%s, " % name_of(p) if n > 1 else "") + ("Hole in one! Amazing!" if one else "In the hole! Brilliant!"))
	var sh: Array = shots[p]
	if sh.size() >= 2 and sh.size() <= 4:
		var total := 0
		for v in sh:
			total += v
		talk_soon("%s makes %d!" % [" and ".join(sh.map(func(v): return str(v))), total])
	render_hud()
	await wait(3.8 if one else 3.6)


## After 10 shots the mole helps it in, so a hole never goes on and on
func help_in(p: int, id: int):
	talk("Let me help!")
	bubble("Let me help!", "star")
	mole_peek(false)
	await wait(1.0)
	if gen != id:
		return
	var ball: Node3D = balls[p]
	var a := ball.position
	var b := spot(g.H) + Vector3(0, R, 0)
	var secs := 0.9 + Vector2(a.x - b.x, a.z - b.z).length() * 0.12
	ball.create_tween().tween_method(func(t: float): ball.position = a.lerp(b, Rig.ease_io(t)) + Vector3(0, sin(t * PI) * 1.2, 0), 0.0, 1.0, secs)
	cam_to(cam_on(g.H), secs)
	await wait(secs)
	if gen != id:
		return
	pos[p] = g.H
	holed[p] = true
	shots[p] = []
	await hole_in(p, id)


func mole_peek(cheer: bool):
	peek = {t = 0.0, secs = 3.2 if cheer else 2.6, cheer = cheer}
	cup_mole.visible = true


func mole_away():
	peek = {}
	cup_mole.visible = false


func hole_done():
	step = "holeEnd"
	hud.bub_hide()
	scene_at = clock
	var sc := score.map(func(s): return s[hi])
	if n == 1:
		while stars.size() <= hi:
			stars.append(0)
		stars[hi] = 1 if sc[0] <= g.par else 0
	var best: int = sc.min()
	var win: int = sc.find(best) if sc.count(best) == 1 and n > 1 else -1
	var rows := []
	for p in n:
		rows.append({who = crew[p], p = p, shots = sc[p], places = maxi(sc[p], g.par if n == 1 else 0), star = (n == 1 and stars[hi] == 1) or (n > 1 and p == win)})
	hud.hole_sheet(hi + 1, rows, "Next" if hi + 1 < holes.size() else "Finish")
	var words: String
	if n == 1:
		words = "%s got it in %d! " % [name_of(0), sc[0]] + ("You got a gold star! " if stars[hi] else "") + ["Super golfing!", "Brilliant!", "Well done!"].pick_random()
	else:
		words = "%s got it in %d. %s got it in %d. " % [name_of(0), sc[0], name_of(1), sc[1]] + ("The same! " if win < 0 else "%s wins this hole! " % name_of(win)) + "Great golfing, both of you!"
	later(0.3, func():
		sound.play("cheer")
		talk(words))
	if hi + 1 < holes.size():
		hi += 1
		save_round(false)
		hi -= 1
	else:
		forget_round()


func next_hole():
	if step != "holeEnd":
		return
	sound.play("pop3")
	if hi + 1 >= holes.size():
		round_done()
	else:
		hi += 1
		start_hole({})


# ---------------------------------------------------------------- the end of the round: a trophy, and a medal

func round_done():
	gen += 1
	forget_round()
	_show("play")
	step = "roundEnd"
	hud.play.visible = false
	hud.back_btn.visible = true
	caddie.visible = false
	hole.visible = false
	park.visible = true
	stand.visible = true
	host.visible = true
	var tot := score.map(func(s): return s.reduce(func(a, b): return a + b, 0))
	var best: int = tot.min()
	lens(22.0)
	cam.look_at_from_position(Vector3(6.2, 4.4, 13.6), Vector3(6.2, 0.62, 2.0))
	stand.position = Vector3(6.2, 0, 2.6)
	host.position = Vector3(8.35, 0, 4.0)
	host.rotation.y = -0.35
	host.scale = Vector3.ONE * 0.62
	for i in 3:
		prizes[i].visible = false
	var first: int = 0 if tot[0] == best else 1       # whoever has the higher step
	stand.get_child(1).visible = n > 1
	stand.get_child(0).position.x = -0.95 if n > 1 else 0.0
	stand.get_child(1).material_override.set_shader_parameter("tint", Color("e8b33a") if n > 1 and tot[0] == tot[1] else Color("c3cad2"))
	stand.get_child(1).scale.y = 0.62 if n > 1 and tot[0] == tot[1] else 0.40
	for p in n:
		var x := (-0.95 if p == first else 0.95) if n > 1 else 0.0
		var won: bool = tot[p] == best
		var high := 0.62 if won else 0.40
		var r: Rig = cast[crew[p]]
		r.visible = true
		_wear(r, p)
		r.floor_y = high + 0.002
		r.stand(stand.position + Vector3(x, high, -0.1), 0.0, false)
		r.club = "driver"
		var prize: Node3D = prizes[(0 if p == first else 1) if won else 2]
		prize.visible = true
		prize.position = Vector3(x, 0, 1.15)
		prize.scale = Vector3.ONE * 0.01
		var tw := prize.create_tween()
		tw.tween_interval(0.3 + p * 0.3)
		tw.tween_property(prize, "scale", Vector3.ONE * 0.62, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		later(0.2 + p * 0.3, func(): r.cheer())
		later(3.6 + p * 0.4, func(): r.cheer())
		later(7.0 + p * 0.4, func(): r.cheer())
	var cols := []
	for p in n:
		cols.append({who = crew[p], p = p, holes = score[p].duplicate(), stars = stars.duplicate() if n == 1 else []})
	if n > 1 and first == 1:       # the cards stand on the same side as the players
		cols.reverse()
	hud.round_sheet(cols)
	quality_dress()
	fx.confetti(cam, 80)
	later(2.2, func(): fx.confetti(cam, 50))
	sound.play("cheer")
	later(0.6, func(): sound.play("cheer"))
	var words: String
	var got: int = stars.count(1)
	if n == 1:
		words = "Well done, %s! You finished the round! Here's your trophy!" % name_of(0) + (" And %d gold star%s!" % [got, "s" if got > 1 else ""] if got else "") + " Super golfing!"
	elif tot[0] == tot[1]:
		words = "It's a tie! Trophies for both of you! Brilliant golfing!"
	else:
		words = "%s wins the trophy! %s gets a medal! Brilliant golfing, both of you!" % [name_of(first), name_of(1 - first)]
	talk(words)
	scene_at = clock


# ---------------------------------------------------------------- the controls

func back() -> bool:
	match scr:
		"title": return false
		"golfers":
			if locked:
				return true
			if gpick > 0:
				to_golfers(gpick - 1)
			else:
				home()
			return true
		"courses":
			to_golfers(players - 1)
			return true
	match step:
		"look": end_look()
		"num":
			if in_sand(pos[turn]):
				to_aim()
			else:
				to_club()
		"club": to_aim()
		_: home()
	return true


## what: up, down, left, right, ok, back or look. again: held down and repeating
func press(what: String, again := false):
	if scr == "boot":
		return
	last_in = clock
	nags = 0
	if what == "back":
		if not again and not back():
			get_tree().quit()
		return
	if what == "ok" and clock - scene_at < 0.35:
		return
	var dir := what in ["up", "down", "left", "right"]
	if again and not (scr == "play" and step == "num" and dir):
		return
	if what == "look":
		if scr == "play":
			if step == "look":
				end_look()
			elif step in ["aim", "club", "num"]:
				look_down = clock
				look("key")
		return
	var fore := -1 if what in ["left", "up"] else 1
	match scr:
		"title":
			if dir:
				menu_focus(posmod(msel + fore, items.size()))
			else:
				menu_ok()
			return
		"golfers":
			if dir:
				golfer_step(fore)
			else:
				golfer_ok()
			return
		"courses":
			if dir:
				course_focus(posmod(csel + fore, LV.courses.size()))
			else:
				course_ok()
			return
	match step:
		"look":
			if not dir:
				end_look()
		"intro":
			if not dir and is_instance_valid(hole):
				gen += 1
				speech.hush()
				hole.finish()
				path = []
				begin_turn()
		"aim":           # OK acts when it's let go, so that holding it can mean Look instead
			if dir:
				set_aim(what)
			else:
				hold_start()
		"club":
			if what == "left":
				club_focus(csel_club - 1)
			elif what == "right":
				club_focus(csel_club + 1)
			elif what == "ok":
				club_ok()
		"num":
			if dir:
				if again and clock - counted_at < COUNT_EVERY:
					return
				counted_at = clock
				num_key(what)
			else:
				hit()
		"holeEnd":
			if not dir:
				next_hole()
		"roundEnd":
			if not dir:
				home()


func release(what: String):
	if scr != "play":
		return
	if what == "ok":
		if ok_down >= 0.0:
			clear_hold()
			if step == "aim":
				aim_ok()
		elif step == "look" and look_how == "hold":
			end_look()
	if what == "look" and step == "look" and look_how == "key" and clock - look_down > 0.6:
		end_look()


func _input(e: InputEvent):
	if scr == "boot":
		return
	var from := Time.get_ticks_usec()
	_take(e)
	quality.input += (Time.get_ticks_usec() - from) / 1000.0


func _take(e: InputEvent):
	if e is InputEventKey:
		var what: String = KEYS.get(e.keycode, "")
		match e.keycode:
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: what = "ok"
			KEY_ESCAPE, KEY_BACKSPACE: what = "back"       # Android's Back comes as a notification, below
			KEY_L: what = "look"
		if what:
			_using(false)
			if e.pressed:
				press(what, e.echo)
			else:
				release(what)
	elif e is InputEventJoypadButton:
		var what: String = {JOY_BUTTON_A: "ok", JOY_BUTTON_B: "ok", JOY_BUTTON_START: "ok", JOY_BUTTON_X: "back", JOY_BUTTON_Y: "look",
			JOY_BUTTON_DPAD_UP: "up", JOY_BUTTON_DPAD_DOWN: "down", JOY_BUTTON_DPAD_LEFT: "left", JOY_BUTTON_DPAD_RIGHT: "right"}.get(e.button_index, "")
		if what:
			_using(true)
			if what in Levels.DIRS:
				_steer(what if e.pressed else "")
			elif e.pressed:
				press(what)
			else:
				release(what)
	elif e is InputEventJoypadMotion:
		if e.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			var s := Vector2(Input.get_joy_axis(e.device, JOY_AXIS_LEFT_X), Input.get_joy_axis(e.device, JOY_AXIS_LEFT_Y))
			if maxf(absf(s.x), absf(s.y)) < (0.35 if stick else 0.55):
				_steer("")
			else:
				_using(true)
				_steer(("right" if s.x > 0 else "left") if absf(s.x) > absf(s.y) else ("down" if s.y > 0 else "up"))
	elif e is InputEventScreenTouch:
		_touch(e.index, e.position, e.pressed and not e.canceled, e.canceled)
	elif e is InputEventScreenDrag:
		_slide(e.index, e.position)
	elif e is InputEventMouse and e.device != InputEvent.DEVICE_ID_EMULATION:      # Godot also makes a mouse of the first finger
		_pointer(e)


## A stick or a D-pad pushed one way is an arrow key, repeating while it's held
func _steer(d: String):
	if d == stick:
		return
	stick = d
	held_t = -0.4
	if d:
		press(d)


func _using(pad: bool, by_finger := false):
	if pad != pad_on or by_finger != tapping:
		pad_on = pad
		tapping = by_finger
		hud.using(pad, by_finger)


func _pointer(e: InputEventMouse):
	if Input.mouse_mode == Input.MOUSE_MODE_HIDDEN and (e is InputEventMouseButton or e.relative.length() > 2.0):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not e is InputEventMouseButton or e.button_index != MOUSE_BUTTON_LEFT or not e.pressed:
		return
	_using(false)
	last_in = clock
	nags = 0
	var what := hud.hit(e.position)
	if what != "back" and clock - scene_at < 0.35:
		return
	if not what and step in ["aim", "club", "num"] and e.position.distance_to(_caddie_page()) < 74:
		what = "say"
	if _choose(what):
		return
	# on the course
	var d := _from_ball(e.position)
	if step == "num":
		# a square to count to it; the end square, the ball or the golfer to hit
		var w := way(aim)
		var i := roundi(d.x * w.x + d.y * w.z)
		var off := absf(d.y if w.x else d.x)
		var feet := on_page(cast[crew[turn]].position)
		if absf(e.position.x - feet.x) < 46 and e.position.y < feet.y + 8 and e.position.y > feet.y - 104:
			hit()
		elif off < 0.5 and (i == 0 or i == num):
			hit()
		elif off < 0.5 and i >= 1:
			num_set(i)
	elif step == "aim":
		_point(d)


## A button, or whatever a press anywhere does on this screen. False if it's up to the course.
func _choose(what: String) -> bool:
	if what == "back":
		if not back():
			get_tree().quit()
		return true
	match scr:
		"title":
			if what.begins_with("menu"):
				menu_focus(int(what.right(1)), false)
				menu_ok()
			return true
		"golfers":
			if what.begins_with("frame") and not locked:
				var i := int(what.right(1))
				if not (gpick > 0 and Animals.KINDS[i] == who[0]):
					golfer_focus(i, false)
					golfer_ok()
			return true
		"courses":
			if what.begins_with("frame"):
				course_focus(int(what.substr(5)), false)
				course_ok()
			return true
	if what == "next":
		if step == "holeEnd":
			next_hole()
		else:
			home()
		return true
	if step == "look":
		end_look()
		return true
	if step == "intro":
		press("ok")
		return true
	if not step in ["aim", "club", "num"]:
		return true
	match what:
		"say":
			talk(instruction(1))
			instruction_bubble(1)
			return true
		"look":
			look("tap")
			return true
		"go":
			aim_ok()
			return true
		"plus", "minus":
			num_set(num + (1 if what == "plus" else -1))
			return true
		"hit":
			if step == "num":
				hit()
			return true
	if step == "club":
		if what.begins_with("chev"):
			club_focus(csel_club + int(what.substr(4)))
		elif what.begins_with("card"):
			var i := int(what.right(1))
			if i == csel_club or (tapping and screen.hand):
				if i != csel_club:
					club_focus(i, false)
				club_ok()
			else:
				club_focus(i)
		return true
	return false


## How far a point of the picture is from the ball on the ground, in squares
func _from_ball(p: Vector2) -> Vector2:
	var from := cam.project_ray_origin(p)
	var to := cam.project_ray_normal(p)
	var at := from - to * from.y / to.y
	var b := ball_rest(turn)
	return Vector2(at.x - b.x, at.z - b.z)


static func _mostly(d: Vector2) -> String:
	return ("right" if d.x > 0 else "left") if absf(d.x) > absf(d.y) else ("down" if d.y > 0 else "up")


## Turn the arrow that way. If it already points there, go on.
func _point(d: Vector2):
	var w := _mostly(d)
	if w == aim and d.length() > 0.6:
		aim_ok()
	else:
		set_aim(w)


# ---- fingers ----

## Nothing happens until a finger is lifted, so sliding off a button is a way out. The latest finger to go down is the one that
## counts: a palm that's already resting does no harm, and two fingers can't do two things. Only the red button hits the ball.
func _touch(id: int, at: Vector2, down: bool, canceled := false):
	if not down:
		if finger and finger.id == id:
			var f := finger
			_let_go()
			if not canceled:
				_tapped(f, at)
		return
	var what := hud.hit(at)
	# a hand that holds the phone may touch the very edge: that never takes over from a finger
	if finger and what.is_empty() and not screen.safe.has_point(at):
		return
	_let_go()
	_using(false, true)
	_mind_place()
	finger = {id = id, from = at, at = at, what = what, ready = clock - place_at > SETTLE, place = _place(), slid = false}
	hud.down(what, true)


func _let_go():
	if finger:
		hud.down(finger.what, false)
	finger = {}


## What's on the screen: a finger that went down on one screen does nothing on the next
func _place() -> String:
	return "%s %s %d %d" % [scr, step, gen, gpick]


func _mind_place():
	var p := _place()
	if p != place_was:
		place_was = p
		place_at = clock


## How many units a finger moves before it's a slide: 5 mm
func _slop() -> float:
	return 70.0 if screen.small else 45.0


func _slide(id: int, at: Vector2):
	if finger.is_empty() or finger.id != id:
		return
	finger.at = at
	finger.slid = finger.slid or at.distance_to(finger.from) > _slop()
	if finger.what:
		hud.down(finger.what, hud.still_on(finger.what, at, _slop() * 0.6))
	elif finger.slid and finger.ready and finger.place == _place() and step == "num":
		last_in = clock
		_count_to(at, true)              # the count follows the finger along the squares


func _tapped(f: Dictionary, at: Vector2):
	if not f.ready or f.place != _place():
		return
	last_in = clock
	nags = 0
	if f.what:
		if hud.still_on(f.what, at, _slop() * 0.6):
			_choose(f.what)
		return
	var slid: bool = f.slid or at.distance_to(f.from) > _slop()
	if slid and step != "aim" and step != "num":
		return
	if at.distance_to(_caddie_page()) < 74 and not slid:
		_choose("say")
		return
	if _choose(""):
		return
	if step == "num":
		if slid or not hud.beside(at):
			_count_to(at, slid)
	elif slid:                           # a swipe points the arrow, and never goes on
		set_aim(_mostly(at - f.from))
	else:
		var d := _from_ball(at)
		if d.length() > 0.6:
			_point(d)
		else:
			_choose("say")


## However far above or below the row a finger is, it counts to the square level with it
func _count_to(at: Vector2, slid: bool):
	var d := _from_ball(at)
	var w := way(aim)
	var i := roundi(d.x * w.x + d.y * w.z)
	if i < 1 and not slid:
		_choose("say")
	elif clampi(i, near, far) != num:
		num_set(clampi(i, near, far))
	elif i != num and not slid:
		num_set(i)                       # past the end: it bumps


func _notification(what):
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if scr != "boot":
			press("back")
	elif what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		# if it loses focus mid-press, the letting go never comes: forget the press
		stick = ""
		if hud:
			_let_go()
			clear_hold()
			if step == "look" and look_how == "hold":
				end_look()
		if what != NOTIFICATION_WM_WINDOW_FOCUS_OUT and sound:
			sound.hush()
			speech.hush()
		if what == NOTIFICATION_APPLICATION_PAUSED and save:
			get_tree().paused = true     # a phone may keep drawing for a while after it's been put away
			save.finish()
	elif what == NOTIFICATION_APPLICATION_RESUMED and save:
		get_tree().paused = false
		last_in = clock
		nags = 0


# ---------------------------------------------------------------- every frame

func _process(dt: float):
	clock += dt
	_mind_place()
	hud.tools(step if scr == "play" else "", club.k if club else "")
	_tend_task()
	if path.size():
		path_t += dt
		var i := 1
		while i < path.size() - 1 and path_t > path[i][0]:
			i += 1
		var u := clampf((path_t - path[i - 1][0]) / maxf(0.001, path[i][0] - path[i - 1][0]), 0.0, 1.0)
		_aim_cam(path[i - 1][1].lerp(path[i][1], Rig.ease_io(u) if path_ease else u))
		if path_t >= path[-1][0]:
			path = []
	if stick:
		held_t += dt
		if held_t >= 0.0:
			held_t -= 0.26
			press(stick, true)
	if ok_down >= 0.0 and clock - ok_down > 0.6:
		look("hold")
	_seat_sky()
	clouds.position.x += sin(clock * 0.05) * dt * 0.12
	if scr == "courses":
		_turn_minis(dt)
	if host.visible:
		_wave(host_paw, 1.0)
		host.get_child(0).position.y = absf(sin(clock * 5.0)) * 0.05 if speech.busy() else 0.0
	if scr == "play":
		_tend_play(dt)
	var i_ := 0
	if quality.now.get("shape", 1) == 0 or scr == "golfers":
		for r in rigs():
			if r.visible:
				marks.spots.append([Vector3(r.position.x + 0.12, r.floor_y + 0.02 if r.floor_y else r.position.y + 0.02, r.position.z - 0.04), 1.15 * (1.0 - r.hop * 0.6), 0.42])
	if critter and critter.visible:
		marks.spots.append([Vector3(critter.position.x + 0.05, maxf(hole.height(critter.position.x, critter.position.z), -0.17) + 0.02, critter.position.z), 1.1, 0.35])


func _wave(paw: Node3D, k: float):
	paw.rotation = Vector3(0, 0, -0.5 - 0.35 * sin(clock * 7.0) * k)


func _seat_sky():
	var d := 118.0
	var h := tan(deg_to_rad(cam.fov / 2.0)) * d * 1.04
	sky.position.z = -d
	sky.scale = Vector3(h * screen.size.x / screen.size.y, h, 1)


func _caddie_page() -> Vector2:
	return Vector2(screen.edge(0, 16) + 64, screen.size.y - screen.edge(3, 28) - 54)


func _tend_play(dt: float):
	# the caddie bobs while he talks
	if caddie.visible:
		var away := 12.0
		var s : float = tan(deg_to_rad(cam.fov / 2.0)) * away / (screen.size.y / 2)        # squares to a unit of the flat picture, that far off
		var bob := absf(sin(clock * 7.0)) if speech.busy() else 0.0
		var at := _caddie_page() + Vector2(0, 54)
		caddie.position = Vector3((at.x - screen.size.x / 2) * s, (screen.size.y / 2 - at.y) * s, -away)
		caddie.scale = Vector3.ONE * s * 100.0
		caddie.rotation = Vector3(0.32, 0.22, 0)
		caddie.get_child(0).position.y = bob * 0.09 - 0.02
		caddie.get_child(0).rotation.z = sin(clock * 7.0) * 0.05 if speech.busy() else 0.0
	if not is_instance_valid(hole) or not hole.visible:
		return
	# the mole in the cup
	if peek:
		peek.t += dt
		var u: float = peek.t / peek.secs
		var up: float = Rig.ease_io(u / 0.13) * (1.0 - Rig.ease_io((u - 0.87) / 0.13))
		var hop := absf(sin(peek.t * 6.0)) * 0.22 if peek.cheer and u > 0.13 and u < 0.8 else 0.0
		cup_mole.position = Vector3(g.H.x, lerpf(-0.95, 0.03, up) + hop, g.H.y + 0.05)
		cup_mole.rotation.z = sin(peek.t * 6.0) * 0.12 if peek.cheer else 0.0
		_wave(cup_paw, 1.4)
		if u >= 1.0:
			mole_away()
	# the arrow swings round to the aim, and nods along it
	if arrow.visible:
		arrow_yaw = lerp_angle(arrow_yaw, -atan2(way(aim).z, way(aim).x), 1.0 - exp(-dt * 16.0))
		var out := Vector3(cos(arrow_yaw), 0, -sin(arrow_yaw))
		arrow.rotation.y = arrow_yaw
		var b := ball_rest(turn)
		arrow.position = Vector3(b.x, 0.16, b.z) + out * (0.36 + 0.07 * sin(clock * 5.2))
		arrow.scale = Vector3(1.0, 1.0, 1.0)
	# the ball's ring and shadow
	marks.ring = null
	for p in n:
		if not balls[p].visible:
			continue
		var at: Vector3 = balls[p].position
		var floor_: float = hole.height(at.x, at.z)
		var up := maxf(0.0, at.y - R - floor_)
		if floor_ > -0.15:
			marks.spots.append([Vector3(at.x + 0.05 + minf(up, 1.0) * 0.05, floor_ + 0.02 + (0.05 if up > 0.03 and up < 0.1 else 0.0), at.z - 0.02), 0.52 * (1.0 - minf(0.45, up * 0.12)), 0.55 - minf(0.3, up * 0.1)])
		if n > 1 and p == turn and step in ["aim", "club", "num"]:
			marks.ring = Vector3(at.x, floor_ + 0.025, at.z)
	# a gentle reminder if nothing happens for a while
	if step in ["aim", "club", "num"]:
		if clock - last_in > 20.0 and not speech.busy() and nags < 2:
			nags += 1
			last_in = clock
			talk(instruction(nags))
			instruction_bubble(nags)
	if hud.bub.visible and not hud.tab and step in ["aim", "club", "num"] and hud.clock > (hud.bub_from + 0.3 if screen.hand else hud.bub_until - 2.9):
		_mind_bubble()


## The bubble shrinks to a tab at once if it would hide the ball, the golfer or the trail
func _mind_bubble():
	var r: Rect2 = hud.bub_at().grow(8)
	var b := on_page(balls[turn].position)
	var f := on_page(cast[crew[turn]].position)
	if r.intersects(Rect2(b.x - 24, b.y - 24, 48, 48)) or r.intersects(Rect2(f.x - 42, f.y - 92, 84, 92)):
		hud.bub_tab()
		return
	if screen.hand and step != "num":      # nor the way to the flag
		var d: Vector2i = g.H - pos[turn]
		for leg in [[pos[turn], pos[turn] + Vector2i(d.x, 0)], [pos[turn], pos[turn] + Vector2i(0, d.y)], [g.H, g.H - Vector2i(d.x, 0)], [g.H, g.H - Vector2i(0, d.y)]]:
			var row := Rect2(on_page(Vector3(leg[0].x, 0, leg[0].y)), Vector2.ZERO).expand(on_page(Vector3(leg[1].x, 0, leg[1].y)))
			if r.intersects(row.grow(58)):
				hud.bub_tab()
				return
	if step == "num":
		for i in range(1, (far if screen.hand else num) + 1):
			var c := trail_at(i)
			var t := on_page(Vector3(c.x, 0, c.y))
			if r.intersects(Rect2(t.x - 44, t.y - 38, 88, 76)):
				hud.bub_tab()
				return
