extends CanvasLayer
## The Funny Monkey intro, about 2.5 s, as at the start of every game: he ducks out of his window, peeks, pops back up
## and winks. The same drawings and timing as shared/funny-monkey. It opens on the same picture as the Android splash,
## and the game gets itself ready behind it. OK, Back or a tap skips it.

const Pictures := preload("res://scripts/pictures.gd")
const LONG := 2500.0

signal fading                           # what's behind it is about to be seen
signal done
var showing := true
var going := false
var t := 0.0
var leaving := -1.0
var faded := false
var root := Control.new()
var stage := Control.new()              # 1920 x 1080
var badge := Control.new()
var pop := Control.new()
var face := Control.new()
var part := {}
var stars := []
var letters := []                       # [node, which way it hops]


func _ready():
	layer = 50
	root.size = Vector2(1920, 1080)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	stage.size = Vector2(1920, 1080)
	get_viewport().size_changed.connect(_fit)
	var plan := Pictures.intro_layers()
	var win := Rect2(plan.window[0] * 1920, plan.window[1] * 1080, plan.window[2] * 1920, plan.window[3] * 1080)
	var window := Control.new()          # cuts off what goes below it; a copy of the badge with a hole hides the corners
	window.clip_contents = true
	window.position = win.position
	window.size = win.size
	for c in [pop, face]:
		c.size = win.size
	face.pivot_offset = win.size * Vector2(0.5, 0.851)
	badge.size = stage.size
	badge.pivot_offset = stage.size / 2
	var after := []
	for l in plan.layers:
		var into := win.size if l.face else stage.size
		var box := Rect2(l.box[0] * into.x, l.box[1] * into.y, l.box[2] * into.x, l.box[3] * into.y)
		var n := TextureRect.new()
		n.texture = Pictures.intro(l.name, int(box.size.x) if l.name != "fmBg" else 960)
		n.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		n.stretch_mode = TextureRect.STRETCH_SCALE
		n.position = box.position
		n.size = box.size
		n.pivot_offset = box.size / 2
		part[l.name] = n
		if l.name == "fmBg":
			root.add_child(n)
			root.add_child(stage)
			n.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		elif l.name.begins_with("fmStar"):
			stage.add_child(n)
			stars.append(n)
		elif l.name == "fmP":
			stage.add_child(badge)
			badge.add_child(n)
			badge.add_child(window)
			window.add_child(pop)
			pop.add_child(face)
			var ring := n.duplicate()
			ring.texture = Pictures.ring(n.texture)
			badge.add_child(ring)
		elif l.name == "fmPuff":
			window.add_child(n)
		elif l.face:
			face.add_child(n)
		else:
			after.append([n, Vector2(l.out[0], l.out[1]) * 44.0])
	for l in after:
		badge.add_child(l[0])
	letters = after
	for n in ["fmWink", "fmSpark", "fmPuff"]:
		part[n].modulate.a = 0.0
	_fit()


## The badge is in the middle, and what's behind it fills a screen of any shape. android-tv/GodotApp.java does the same.
func _fit():
	var all := get_viewport().get_visible_rect().size
	root.size = all
	part.fmBg.position = Vector2.ZERO
	part.fmBg.size = all
	stage.position = (all - stage.size) / 2


## The value at time t from keys [ms, value, ease]: "in", "out" or in and out
static func at(keys: Array, time: float):
	if time <= keys[0][0]:
		return keys[0][1]
	for i in range(1, keys.size()):
		if time < keys[i][0]:
			var a: Array = keys[i - 1]
			var u: float = (time - a[0]) / (keys[i][0] - a[0])
			var how: String = a[2] if a.size() > 2 else ""
			u = u * u if how == "in" else (1.0 - (1.0 - u) * (1.0 - u) if how == "out" else u * u * (3.0 - 2.0 * u))
			return lerp(a[1], keys[i][1], u)
	return keys[-1][1]


func begin():
	going = true
	t = 0.0


func skip():
	if showing and leaving < 0.0:
		leaving = 0.0
		_fade()
		if not going:
			going = true


func _process(dt: float):
	if not showing or not going:
		return
	dt = minf(dt, 0.05) * 1000.0
	if leaving >= 0.0:
		leaving += dt
		root.modulate.a = minf(root.modulate.a, 1.0 - leaving / 200.0)
		if leaving >= 200.0:
			_finish()
		return
	t += dt
	var one := Vector2.ONE
	var down := func(k: float) -> Vector2: return Vector2(0, k * pop.size.y)
	pop.position = at([[300, down.call(0.0)], [470, down.call(0.0), "in"], [660, down.call(1.12)], [860, down.call(1.12), "out"], [990, down.call(0.40)], [1250, down.call(0.40), "in"], [1400, down.call(-0.09), "out"], [1520, down.call(0.0)]], t)
	face.scale = at([[300, one, "out"], [470, Vector2(1.12, 0.84), "in"], [560, Vector2(0.86, 1.18)], [860, one], [1250, one, "in"], [1400, Vector2(0.88, 1.16), "out"], [1520, Vector2(1.14, 0.86)], [1620, Vector2(0.96, 1.05)], [1720, one]], t)
	face.rotation_degrees = at([[1720, 0.0], [1800, -6.0], [2080, -6.0], [2160, 0.0]], t)
	var o := Vector2.ZERO
	var u := 1.86
	_shift("fmEyes", at([[990, o], [1050, Vector2(-8, 2) * u], [1130, Vector2(-8, 2) * u], [1190, Vector2(8, 2) * u], [1260, Vector2(8, 2) * u], [1340, o]], t))
	part.fmWink.modulate.a = at([[1780, 0.0], [1820, 1.0], [2060, 1.0], [2100, 0.0]], t)
	_shift("fmBrowL", at([[1760, o], [1820, Vector2(0, 6) * u], [2060, Vector2(0, 6) * u], [2120, o]], t))
	_shift("fmBrowR", at([[1760, o], [1840, Vector2(0, -12) * u], [2060, Vector2(0, -12) * u], [2140, o]], t))
	part.fmBrowR.rotation_degrees = at([[1760, 0.0], [1840, -8.0], [2060, -8.0], [2140, 0.0]], t)
	part.fmSpark.modulate.a = at([[1820, 0.0], [1980, 1.0], [2140, 0.0]], t)
	part.fmSpark.scale = at([[1820, o], [1980, one * 1.3], [2140, o]], t)
	part.fmSpark.rotation_degrees = at([[1820, 0.0], [2140, 90.0]], t)
	part.fmPuff.modulate.a = at([[600, 0.0], [726, 1.0], [1020, 0.0]], t)
	part.fmPuff.scale = at([[600, one * 0.5], [726, one], [1020, one * 1.25]], t)
	for i in letters.size():
		var n: Control = letters[i][0]
		if not n.has_meta("home"):
			n.set_meta("home", n.position)
		var s := 1420.0 + i * 55
		n.position = n.get_meta("home") + at([[s, o, "out"], [s + 189, letters[i][1]], [s + 336, o]], t)
		n.scale = at([[s, one, "out"], [s + 189, one * 1.14], [s + 336, Vector2(1.04, 0.94)], [s + 420, one]], t)
		n.rotation_degrees = at([[s, 0.0, "out"], [s + 189, 6.0 if i % 2 else -6.0], [s + 336, 0.0]], t)
	for i in stars.size():
		var v := fmod(maxf(0.0, t - i * 400), 800.0)
		stars[i].scale = one * at([[0, 1.0], [400, 1.4], [800, 1.0]], v)
		stars[i].rotation_degrees = at([[0, 0.0], [400, 45.0], [800, 0.0]], v)
	badge.scale = at([[1880, one, "out"], [1960, Vector2(1.06, 0.94)], [2060, Vector2(0.97, 1.04)], [2150, one]], t)
	root.modulate.a = at([[2150, 1.0], [2500, 0.0]], t)
	if t >= 2150.0:
		_fade()
	if t >= LONG:
		_finish()


func _shift(n: String, by: Vector2):
	var c: Control = part[n]
	if not c.has_meta("home"):
		c.set_meta("home", c.position)
	c.position = c.get_meta("home") + by


func _fade():
	if not faded:
		faded = true
		fading.emit()


func _finish():
	showing = false
	visible = false
	done.emit()
	queue_free()
