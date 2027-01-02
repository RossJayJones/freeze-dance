extends Node
## How much the picture costs. Full is the desktop game; medium and low are for a slow TV. The 3D is drawn smaller and
## stretched, but the words and buttons are always drawn at the screen's own size, so they stay sharp.
##
## Computer:  godot --path . -- level=low log
## TV:        am start ... --es level low       (works while it's running too; see README)
## A phone or a tablet starts on full if it looks strong enough, and goes down a level, between words, if it turns out too slow.
## Either can also take tweak=, to try one thing at a time: tweak=shadow=0,crowd=1

const LEVELS := {
	# scale: 3D lines, as a share of 1080    smooth: the edge-smoothing pass    shadow: map size, 0 for soft blobs
	# crowd: share of the seats filled       ink: 2 all outlines, 1 only the truck's and the letters'
	# dirt: pixels a metre on the floor      every: frames between tyre prints    msaa: 0, 2 or 4
	# sun: Godot adds a light without shadows in a duller way, so it's turned up to match
	full = {scale = 1.0, smooth = 1, shadow = 2048, soft = 1, crowd = 1.0, ink = 2, dirt = 33, every = 1, msaa = 0, sun = 1.0},
	medium = {scale = 0.6667, smooth = 0, shadow = 1024, soft = 0, crowd = 0.5, ink = 2, dirt = 24, every = 2, msaa = 0, sun = 1.0},
	low = {scale = 0.5, smooth = 0, shadow = 0, soft = 0, crowd = 0.34, ink = 1, dirt = 16, every = 3, msaa = 0, sun = 2.7}}
const BLOBS := 16

var game: Node3D
var app: Object                         # the Android app (android-tv/GodotApp.java), or null on a computer
var opt := {}
var level := ""
var tweak := ""
var now := {}
var logging := false
var steps := false                      # may go down a level by itself: never on a TV, nor when a level was asked for
var rough := 0                          # seconds of play in a row that weren't smooth
var gpu := false                        # tweak gpu=1: also time the graphics chip, if its driver can
var full_seats := {}
var blobs: MultiMeshInstance3D
var last := 0
var asked := 0
var since := 0
var times := PackedFloat32Array()


func _init():
	for a in OS.get_cmdline_user_args():
		var cut := a.find("=")
		opt[a.left(cut) if cut > 0 else a] = a.substr(cut + 1) if cut > 0 else "1"


func _ready():
	logging = opt.has("log") or app != null
	if logging:
		print("MT3D start %s %s, %s, %s, window %s, safe %s, %d MB" % [OS.get_model_name(), Engine.get_architecture_name(), RenderingServer.get_video_adapter_name(),
			RenderingServer.get_video_adapter_api_version(), DisplayServer.window_get_size(),
			DisplayServer.get_display_safe_area(), OS.get_memory_info().get("physical", 0) / 1048576])
	level = opt.get("level", "full" if app == null or strong() else "medium")
	steps = game.screen.hand and not opt.has("level")
	tweak = opt.get("tweak", "")
	if not LEVELS.has(level):
		level = "full"
	if app == null or not _ask():
		use(level, tweak)


## A phone or tablet that should manage the full picture: 64-bit, with a recent graphics chip and 5 GB of memory or more
func strong() -> bool:
	return game.screen.hand and Engine.get_architecture_name() == "arm64" and RenderingServer.get_video_adapter_api_version().contains("ES 3.2") \
		and OS.get_memory_info().get("physical", 0) > 5 * 1000000000


## Called between words, while the screen is dark, where a hitch won't be noticed
func rest():
	if steps and rough >= 4 and level != "low":
		use("medium" if level == "full" else "low", tweak)
	rough = 0


## Has the app been started again with another level? True if it was changed
func _ask() -> bool:
	var l: String = app.option("level")
	var t: String = app.option("tweak")
	if l.is_empty() and t.is_empty():
		return false
	if not LEVELS.has(l):
		l = level
	if l == level and t == tweak and not now.is_empty():
		return false
	steps = false
	use(l, t)
	return true


func use(l: String, t := ""):
	level = l
	tweak = t
	now = LEVELS[l].duplicate()
	gpu = false
	if t.contains("shadow=0"):
		now.sun = LEVELS.low.sun
	elif t.contains("shadow="):
		now.sun = 1.0
	for one in t.split(",", false):
		var kv := one.split("=")
		if kv.size() == 2 and now.has(kv[0]):
			now[kv[0]] = kv[1].to_float()
		elif one == "gpu=1":
			gpu = true
	var vp := get_viewport()
	# on a screen sharper than a TV, draw the 3D at 1080 lines at most and stretch it
	vp.scaling_3d_scale = clampf(now.scale, 0.25, 1.0) * minf(1.0, 1080.0 / maxf(1080.0, get_window().size.y))
	vp.msaa_3d = Viewport.MSAA_4X if now.msaa >= 4 else (Viewport.MSAA_2X if now.msaa >= 2 else Viewport.MSAA_DISABLED)
	# outlines a little heavier when the picture is stretched, or they break up into dots
	RenderingServer.global_shader_parameter_set("ink_px", 2.2 / pow(clampf(now.scale, 0.25, 1.0), 0.6))
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), gpu)
	game.get_node("Smooth").visible = now.smooth > 0
	game.sun.shadow_enabled = now.shadow > 0
	if now.shadow > 0:
		RenderingServer.directional_shadow_atlas_set_size(clampi(int(now.shadow), 256, 4096), true)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW if now.soft > 0 else RenderingServer.SHADOW_QUALITY_HARD)
	_seat(now.crowd)
	game.ground.every = maxi(1, int(now.every))
	game.ground.sharpness(now.dirt)
	if blobs == null and now.shadow <= 0:
		_make_blobs()
	if blobs:
		blobs.visible = now.shadow <= 0
	dress()
	times.clear()
	if logging:
		print("MT3D level=%s tweak=%s %s" % [level, tweak if tweak else "none", now])


## Fill only a share of the seats, spread evenly
func _seat(share: float):
	for o in game.crowd:
		var mm: MultiMesh = o.multimesh
		if not full_seats.has(o):
			if share >= 1.0:
				continue
			full_seats[o] = mm.buffer
		var all: PackedFloat32Array = full_seats[o]
		var each := 20                  # floats a person: 12 for the place, 4 colour, 4 custom
		var n := all.size() / each
		var some := PackedFloat32Array()
		for i in n:
			if int((i + 1) * share) > int(i * share):
				some.append_array(all.slice(i * each, (i + 1) * each))
		mm.instance_count = some.size() / each
		mm.buffer = some


## Show or hide the outlines. The game calls this after setting out a round, as that makes new things
func dress():
	if now.is_empty():
		return
	for n in game.find_children("Ink*", "MeshInstance3D", true, false):
		var keep: bool = now.ink >= 2
		if not keep and now.ink >= 1:
			keep = game.truck.is_ancestor_of(n) or game.letters.any(func(l): return l.node.is_ancestor_of(n))
		n.visible = keep
	game.wall.ink.visible = now.ink >= 2


# ---------------------------------------------------------------- soft round shadows, when there are no real ones

func _make_blobs():
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 64
	t.height = 64
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = t
	m.albedo_color = Color(0.16, 0.07, 0.07, 0.85)
	m.render_priority = -1
	var p := PlaneMesh.new()
	p.size = Vector2(2, 2)
	p.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = p
	mm.instance_count = BLOBS
	blobs = MultiMeshInstance3D.new()
	blobs.multimesh = mm
	blobs.custom_aabb = AABB(Vector3(-40, -2, -30), Vector3(80, 14, 60))
	game.add_child(blobs)


func _blob(i: int, at: Vector3, yaw: float, long: float, wide: float):
	var h := func(x: float, z: float) -> float: return game.height_at(x, z)
	# the light comes from the left, so it falls a little to the right, more so from higher up
	var y: float = h.call(at.x, at.z)
	var up := maxf(0.0, at.y - y)
	var x := at.x + 0.25 + up * 0.12
	y = h.call(x, at.z)
	var size := 1.0 / (1.0 + up * 0.10)
	var tilt := Vector3(h.call(x - 0.6, at.z) - h.call(x + 0.6, at.z), 1.2, h.call(x, at.z - 0.6) - h.call(x, at.z + 0.6)).normalized()
	var b := Basis(Quaternion(Vector3.UP, tilt)) * Basis(Vector3.UP, yaw)
	blobs.multimesh.set_instance_transform(i, Transform3D(b * Basis.from_scale(Vector3(long, 1, wide) * size), Vector3(x, y + 0.05, at.z)))


func _place_blobs():
	var i := 0
	var t: Node3D = game.truck
	_blob(i, t.position, t.rotation.y, 3.9, 3.1)
	i += 1
	for l in game.letters:
		if is_instance_valid(l.node) and l.node.is_visible_in_tree() and i < BLOBS:
			_blob(i, l.node.global_position - Vector3(0, 1.2, 0), 0.0, 1.9 * minf(1.0, l.node.scale.x), 1.1 * minf(1.0, l.node.scale.x))
			i += 1
	for c in game.cars:
		if is_instance_valid(c.node) and c.node.is_visible_in_tree() and i < BLOBS:
			_blob(i, c.node.global_position * Vector3(1, 0, 1), c.node.rotation.y, 3.3, 2.1)
			i += 1
	for o in game.stunts.things:
		if is_instance_valid(o.node) and not o.gone and i < BLOBS:
			_blob(i, o.node.position, 0.0, (o.rx - 50.0) * 0.024, (o.ry - 34.0) * 0.024)
			i += 1
	if game.wall.visible and game.wall.standing() > 10 and i < BLOBS:
		_blob(i, game.wall.position, game.wall.rotation.y, 4.6, 1.9)
		i += 1
	blobs.multimesh.visible_instance_count = i


# ---------------------------------------------------------------- every frame

func _process(_dt):
	if blobs and blobs.visible:
		_place_blobs()
	if not logging and not steps:
		return
	var t := Time.get_ticks_usec()
	if last:
		times.append((t - last) / 1000.0)
	last = t
	if t - asked < 1000000:
		return
	asked = t
	if times.size() > 2:
		if logging:
			_tell()
		if game.scene in ["play", "job"] and game.since > 2.0:      # less than about 45 frames a second
			rough = rough + 1 if times.size() * 1000000.0 / maxf(1.0, t - since) < 45.0 else maxi(0, rough - 1)
	since = t
	times.clear()
	if app:
		_ask()


## One line a second for logcat
func _tell():
	var s := times.duplicate()
	s.sort()
	var sum := 0.0
	var slow := 0
	for f in s:
		sum += f
		slow += int(f > 25.0)
	var line := "MT3D level=%s scene=%s fps=%.1f avg=%.1f p50=%.1f p95=%.1f max=%.1f slow=%d/%d draws=%d tris=%dk mem=%dM" % [level + ("*" if tweak else ""), game.scene, s.size() * 1000.0 / sum,
		sum / s.size(), s[s.size() / 2], s[mini(s.size() - 1, int(s.size() * 0.95))], s[-1], slow, s.size(),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000, OS.get_static_memory_usage() / 1048576]
	if gpu:
		line += " gpu=%.1f" % RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	print(line)
