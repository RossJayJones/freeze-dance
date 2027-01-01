extends Node
## How much the picture costs. Full is the desktop game; medium and low are for a slow TV. The 3D is drawn smaller and
## stretched, but the words and buttons are always drawn at the screen's own size, so they stay sharp.
##
## Computer:  godot --path . -- level=low log
## TV:        am start ... --es level low       (works while it's running too; see README)
## A phone or a tablet starts on full if it looks strong enough, and goes down a level, between dances, if it turns out too slow.
## Either can also take tweak=, to try one thing at a time: tweak=shadow=0,mirror=0

const Dancer := preload("res://scripts/dancer.gd")
const TAG := "FD3D"
const LEVELS := {
	# scale: 3D lines, as a share of 1080    smooth: the edge-smoothing pass    shadow: 1 crisp, 0 soft ovals
	# mirror: 2 everyone is reflected in the floor, 1 only the one who's dancing, 0 nobody
	# beams: how many of the five beams of light    paper: share of the confetti    msaa: 0, 2 or 4    cap: most frames a second, 0 for any
	full = {scale = 1.0, smooth = 1, shadow = 1, mirror = 2, beams = 5, paper = 1.0, msaa = 0, cap = 0},
	medium = {scale = 0.6667, smooth = 0, shadow = 1, mirror = 1, beams = 3, paper = 0.75, msaa = 0, cap = 0},
	low = {scale = 0.5, smooth = 0, shadow = 0, mirror = 0, beams = 0, paper = 0.5, msaa = 0, cap = 0}}

var game: Node3D
var app: Object                          # the Android app (android-tv/GodotApp.java), or null on a computer
var opt := {}
var level := ""
var tweak := ""
var now := {}
var logging := false
var steps := false                       # may go down a level by itself: never on a TV, nor when a level was asked for
var rough := 0                           # seconds of dancing in a row that weren't smooth
var since := 0
var gpu := false                         # tweak gpu=1: also time the graphics chip, if its driver can
var blobs: MultiMeshInstance3D
var last := 0
var asked := 0
var times := PackedFloat32Array()


## An option from the command line, or on the TV from the launch command
func option(name_: String) -> String:
	if app:
		return app.option(name_)
	return opt.get(name_, "")


func _init():
	for a in OS.get_cmdline_user_args():
		var cut := a.find("=")
		opt[a.left(cut) if cut > 0 else a] = a.substr(cut + 1) if cut > 0 else "1"


func _ready():
	logging = opt.has("log") or app != null
	if logging:
		print("%s start %s %s, %s, %s, window %s, safe %s, %d MB" % [TAG, OS.get_model_name(), Engine.get_architecture_name(), RenderingServer.get_video_adapter_name(),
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


## Called while everybody stands still, where a hitch won't be noticed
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
	Engine.max_fps = int(now.cap)
	# outlines a little heavier when the picture is stretched, or they break up into dots
	RenderingServer.global_shader_parameter_set("ink_px", 1.6 / pow(clampf(now.scale, 0.25, 1.0), 0.6))
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), gpu)
	game.get_node("Smooth").visible = now.smooth > 0
	game.stage.floor_mat.set_shader_parameter("mirror", 0.17 if now.mirror > 0 else 0.0)
	for i in 5:
		game.stage.beams[i].visible = now.beams >= 5 or (now.beams >= 3 and i % 2 == 0) or (now.beams == 1 and i == 2)
	game.fx.few = now.paper
	dress()
	if blobs == null and now.shadow <= 0:
		_make_blobs()
	if blobs:
		blobs.visible = now.shadow <= 0
	times.clear()
	if logging:
		print("%s level=%s tweak=%s %s" % [TAG, level, tweak if tweak else "none", now])


## Who has a shadow and a reflection. The game calls this when somebody else comes to the front.
func dress():
	if now.is_empty():
		return
	for d in Dancer.everyone:
		d.dark.visible = now.shadow > 0
		d.twin.visible = now.mirror >= 2 or (now.mirror >= 1 and d == game.hero)


# ---------------------------------------------------------------- soft oval shadows, in one draw, when there are no crisp ones

func _make_blobs():
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := [[0.0, 0.50], [0.55, 0.42], [1.0, 0.0]]
	for r in 2:
		for i in 18:
			var c := []
			for q in [[r, i], [r, i + 1], [r + 1, i + 1], [r + 1, i]]:
				var a: float = TAU * q[1] / 18
				c.append([Vector3(cos(a), 0, sin(a) * 0.55) * rows[q[0]][0], rows[q[0]][1]])
			for j in [0, 1, 2, 0, 2, 3]:
				st.set_color(Color(0.07, 0.04, 0.10, c[j][1]))
				st.add_vertex(c[j][0])
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.render_priority = -1
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = 4
	blobs = MultiMeshInstance3D.new()
	blobs.multimesh = mm
	blobs.material_override = m
	blobs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blobs.custom_aabb = AABB(Vector3(-6, -1, -4), Vector3(12, 2, 8))
	game.add_child(blobs)


func _place_blobs():
	var i := 0
	for d in Dancer.everyone:
		if not d.is_visible_in_tree() or i >= 4:
			continue
		var up: float = d.root_y
		var lying := absf(sin(deg_to_rad(d.pose[d.Moves.ROLL])))
		var w: float = d.who.wide * lerpf(1.25, 2.4, lying) * (1.0 - minf(0.45, up * 0.7) * (1.0 - lying))
		blobs.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(w, 1, w)), d.position * Vector3(1, 0, 1) + Vector3(0.04, 0.008, 0)))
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
		if logging and t - last > 150000:            # anybody would see that
			print("%s late frame: %d ms, scene=%s for %.1f s, %.1f s after the start" % [TAG, (t - last) / 1000, game.scene, game.clock - game.scene_at, t / 1000000.0])
	last = t
	if t - asked < 1000000:
		return
	asked = t
	if times.size() > 2:
		if logging:
			_tell()
		if game.scene in ["dance", "ex"] and game.clock - game.scene_at > 1.5:      # less than about 45 frames a second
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
	var line := "%s level=%s scene=%s fps=%.1f avg=%.1f p50=%.1f p95=%.1f max=%.1f slow=%d/%d draws=%d tris=%dk cpu=%.1f latency=%d mem=%dM" % [TAG, level + ("*" if tweak else ""), game.scene, s.size() * 1000.0 / sum,
		sum / s.size(), s[s.size() / 2], s[mini(s.size() - 1, int(s.size() * 0.95))], s[-1], slow, s.size(),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000,
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, int(game.sound.latency * 1000), OS.get_static_memory_usage() / 1048576]
	if gpu:
		line += " gpu=%.1f" % RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	print(line)
