extends Node
## How much the picture costs. Full is the desktop game; medium and low are for a slow TV. The 3D is drawn smaller and
## stretched, but the words and buttons are always drawn at the screen's own size, so they stay sharp.
##
## Computer:  godot --path . -- level=low log
## TV:        am start ... --es level low       (works while it's running too; see README)
## Either can also take tweak=, to try one thing at a time: tweak=shape=0,msaa=2

const LEVELS := {
	# scale: 3D lines, as a share of 1080    smooth: the edge-smoothing pass    shape: shadows in the animals' own shape, or soft blobs
	# trim: the flowers, tufts and clouds    msaa: 0, 2 or 4
	full = {scale = 1.0, smooth = 1, shape = 1, trim = 1, msaa = 0},
	medium = {scale = 0.6667, smooth = 0, shape = 1, trim = 1, msaa = 0},
	low = {scale = 0.5, smooth = 0, shape = 0, trim = 0, msaa = 0}}

var game: Node3D
var app: Object                         # the Android app (android-tv/GodotApp.java), or null on a computer
var level := ""
var tweak := ""
var now := {}
var logging := false
var gpu := false                        # tweak gpu=1: also time the graphics chip, if its driver can
var last := 0
var asked := 0
var times := PackedFloat32Array()
var playing := false                    # the intro is over
var at := PackedInt64Array([0, 0, 0])    # when this frame's scripts began, its drawing began, and its drawing ended, in us
var input := 0.0                        # ms spent on presses


func _ready():
	var opt := {}
	for a in OS.get_cmdline_user_args():
		var cut := a.find("=")
		opt[a.left(cut) if cut > 0 else a] = a.substr(cut + 1) if cut > 0 else "1"
	logging = opt.has("log") or app != null
	if logging:
		get_tree().process_frame.connect(_begin)
		RenderingServer.frame_pre_draw.connect(_mark.bind(1))
		RenderingServer.frame_post_draw.connect(_mark.bind(2))
		print("GOLF3D start %s %s, %s, %s, window %s" % [OS.get_model_name(), Engine.get_architecture_name(), RenderingServer.get_video_adapter_name(),
			RenderingServer.get_video_adapter_api_version(), DisplayServer.window_get_size()])
	level = opt.get("level", "full" if app == null else "medium")
	tweak = opt.get("tweak", "")
	if not LEVELS.has(level):
		level = "full"
	if app == null or not _ask():
		use(level, tweak)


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
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), gpu)
	game.get_node("Smooth").visible = now.smooth > 0
	dress()
	times.clear()
	if logging:
		print("GOLF3D level=%s tweak=%s %s" % [level, tweak if tweak else "none", now])


## The game calls this whenever it has made new things
func dress():
	if now.is_empty():
		return
	for r in game.rigs():
		r.shade.visible = now.shape > 0 and not r.on_air
	for n in game.trimmings():
		n.visible = now.trim > 0


func _process(_dt):
	if not logging:
		return
	var t := Time.get_ticks_usec()
	if last:
		times.append((t - last) / 1000.0)
	last = t
	if t - asked < 1000000:
		return
	asked = t
	if times.size() > 2:
		_tell()
	times.clear()
	if app:
		_ask()


func _mark(i: int):
	at[i] = Time.get_ticks_usec()


## A freeze gets a line of its own, that says which part of the frame took the time: what a press set off, the scripts,
## drawing, or the rest, which is showing the picture and anything else the TV was busy with.
func _begin():
	var t := Time.get_ticks_usec()
	var ms := (t - at[0]) / 1000.0
	if playing and at[0] and ms > 150.0:
		var scripts: float = (at[1] - at[0]) / 1000.0
		var draw: float = (at[2] - at[1]) / 1000.0
		print("GOLF3D freeze %.0f ms: press %.0f, scripts %.0f, drawing %.0f, the rest %.0f. %.1f s after the engine started, scene=%s for %.1f s, cubes=%d, saving=%s, in front=%s, saying \"%s\"" % [ms,
			input, scripts, draw, ms - input - scripts - draw, t / 1000000.0, game.where(), game.clock - game.scene_at, game.fx.live.size(), game.save.busy, DisplayServer.window_is_focused(), game.said])
	at = PackedInt64Array([t, t, t])
	input = 0.0


## One line a second for logcat
func _tell():
	var s := times.duplicate()
	s.sort()
	var sum := 0.0
	var slow := 0
	for f in s:
		sum += f
		slow += int(f > 25.0)
	var line := "GOLF3D level=%s scene=%s fps=%.1f avg=%.1f p50=%.1f p95=%.1f max=%.1f slow=%d/%d draws=%d tris=%dk mem=%dM" % [level + ("*" if tweak else ""), game.where(), s.size() * 1000.0 / sum,
		sum / s.size(), s[s.size() / 2], s[mini(s.size() - 1, int(s.size() * 0.95))], s[-1], slow, s.size(),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000, OS.get_static_memory_usage() / 1048576]
	if gpu:
		line += " gpu=%.1f" % RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	print(line)
