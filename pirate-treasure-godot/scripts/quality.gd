extends Node
## How much the picture costs. Full is the desktop game; medium and low are for a slow TV. The 3D is drawn smaller and
## stretched, but the words and buttons are always drawn at the screen's own size, so they stay sharp.
##
## Computer:  godot --path . -- level=low log
## TV:        am start ... --es level low       (works while it's running too; see README)
## A phone or a tablet starts on full if it looks strong enough, and goes down a level, between voyages, if it turns out too slow.
## Either can also take tweak=, to try one thing at a time: tweak=shadow=0,cap=30

const LEVELS := {
	# scale: 3D lines, as a share of 1080    smooth: the edge-smoothing pass    msaa: 0, 2 or 4
	# shadow: 1 crisp ones, 0 soft ovals     few: share of the sparkles     bird: the parrot's own window, in pixels
	# cap: most frames a second, 0 for as many as the screen shows
	full = {scale = 1.0, smooth = 1, msaa = 0, shadow = 1, few = 1.0, bird = 384, cap = 0},
	medium = {scale = 0.6667, smooth = 0, msaa = 0, shadow = 1, few = 0.8, bird = 288, cap = 0},
	low = {scale = 0.5, smooth = 0, msaa = 0, shadow = 0, few = 0.6, bird = 224, cap = 0}}
const TAG := "PT3D"
const BLOBS := 24
const Thing := preload("res://scripts/thing.gd")

var game: Node3D
var app: Object                          # the Android app (android-tv/GodotApp.java), or null on a computer
var opt := {}
var level := ""
var tweak := ""
var now := {}
var logging := false
var steps := false                       # may go down a level by itself: never on a TV, nor when a level was asked for
var rough := 0                           # seconds of play in a row that weren't smooth
var since := 0
var gpu := false                         # tweak gpu=1: also time the graphics chip, if its driver can
var blobs: MultiMeshInstance3D
var last := 0
var asked := 0
var times := PackedFloat32Array()
var playing := false                     # the intro is over: a long frame from now on is worth a line of its own
var at := PackedInt64Array([0, 0, 0])    # when this frame's scripts began, then its drawing, and when that was done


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
		get_tree().process_frame.connect(_begin)
		RenderingServer.frame_pre_draw.connect(_mark.bind(1))
		RenderingServer.frame_post_draw.connect(_mark.bind(2))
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


## Called between voyages, where a hitch won't be noticed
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
	RenderingServer.global_shader_parameter_set("ink_px", 1.5 / pow(clampf(now.scale, 0.25, 1.0), 0.6))
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), gpu)
	game.get_node("Smooth").visible = now.smooth > 0
	Thing.shadows = now.shadow > 0
	for a in Thing.everyone:
		if a.dark:
			a.dark.visible = Thing.shadows
	game.fx.few = now.few
	game.hud.parrot.vp.size = Vector2i.ONE * int(now.bird)
	game.hud.parrot.vp.msaa_3d = Viewport.MSAA_4X if l == "full" else Viewport.MSAA_2X
	if blobs == null and now.shadow <= 0:
		_make_blobs()
	if blobs:
		blobs.visible = now.shadow <= 0
	times.clear()
	if logging:
		print("%s level=%s tweak=%s %s" % [TAG, level, tweak if tweak else "none", now])


# ---------------------------------------------------------------- soft oval shadows, in one draw, when there are no real ones

func _make_blobs():
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 16:
		for q in [[0.0, 0.0, 1.0], [cos(TAU * (i + 1) / 16), sin(TAU * (i + 1) / 16), 0.0], [cos(TAU * i / 16), sin(TAU * i / 16), 0.0]]:
			st.set_color(Color(1, 1, 1, q[2]))
			st.set_uv(Vector2.ZERO)
			st.add_vertex(Vector3(q[0], 0, q[1]))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = st.commit()
	mm.instance_count = BLOBS
	blobs = MultiMeshInstance3D.new()
	blobs.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/blob.gdshader")
	blobs.material_override = mat
	blobs.custom_aabb = AABB(Vector3(-30, -1, -20), Vector3(60, 4, 40))
	blobs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.add_child(blobs)


## Under the ship, the hazards, and whatever stands on the islands
func _place_blobs():
	var i := 0
	for a in Thing.everyone:
		if not a.dark or i >= BLOBS or not a.is_visible_in_tree() or a.get_viewport() != get_viewport():      # the parrot has a window of its own
			continue
		if not a.has_meta("wide"):
			var b: AABB = a.body.transform * a.body.mesh.get_aabb()
			a.set_meta("wide", Vector3(b.size.x * 0.46, 0, maxf(0.16, b.size.z * 0.32)))
			a.set_meta("mid", Vector3(b.get_center().x, 0, b.end.z - b.size.z * 0.38))
		if a.get_meta("wide").x > 1.4:
			continue
		var y: float = a.dark_mat.get_shader_parameter(&"ground") if a.dark_mat.get_shader_parameter(&"ground") else 0.0
		var p: Vector3 = a.global_transform * a.get_meta("mid")
		var up := maxf(0.0, a.global_position.y - y)
		var w: Vector3 = a.get_meta("wide")
		blobs.multimesh.set_instance_transform(i, Transform3D(a.global_basis.orthonormalized() * Basis.from_scale(Vector3(w.x, 1, w.z)), Vector3(p.x + 0.08 + up * 0.42, y + 0.02, p.z + 0.06 + up * 0.2)))
		blobs.multimesh.set_instance_color(i, Color(0.10, 0.16, 0.20, 0.42))
		i += 1
	blobs.multimesh.visible_instance_count = i


# ---------------------------------------------------------------- every frame

func _mark(i: int):
	at[i] = Time.get_ticks_usec()


## A freeze gets a line of its own, that says which part of the frame took the time: the scripts, drawing, or the rest,
## which is a press being dealt with, showing the picture, and anything else the TV was busy with.
func _begin():
	var t := Time.get_ticks_usec()
	var ms := (t - at[0]) / 1000.0
	if playing and at[0] and ms > 150.0:
		var scripts: float = (at[1] - at[0]) / 1000.0
		var draw: float = (at[2] - at[1]) / 1000.0
		print("%s freeze %.0f ms: scripts %.0f, drawing %.0f, the rest %.0f. %.1f s after the engine started, scene=%s-%d for %.1f s, saving=%s, in front=%s" % [TAG, ms,
			scripts, draw, ms - scripts - draw, t / 1000000.0, game.scene, game.clue_i + 1, game.clock - game.scene_at, game.save.busy, DisplayServer.window_is_focused()])
	at = PackedInt64Array([t, t, t])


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
		if game.scene == "play" and game.clock - game.scene_at > 2.0:      # less than about 45 frames a second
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
	var line := "%s level=%s scene=%s-%d fps=%.1f avg=%.1f p50=%.1f p95=%.1f max=%.1f slow=%d/%d draws=%d tris=%.1fk mem=%dM" % [TAG, level + ("*" if tweak else ""), game.scene, game.clue_i + 1 if game.scene == "play" else 0, s.size() * 1000.0 / sum,
		sum / s.size(), s[s.size() / 2], s[mini(s.size() - 1, int(s.size() * 0.95))], s[-1], slow, s.size(),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0, OS.get_static_memory_usage() / 1048576]
	if gpu:
		line += " gpu=%.1f" % RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	print(line)
