extends Node3D
## Pirate Treasure: read the clue, and sail to the island it tells of. Treasure pops up there, and the parrot brings the next
## clue, until the clouds part and the chest is at the X. There's no way to lose, and no clue is ever read out.
##
## This is what happens and when. How the ship sails is in sailing.gd, the sea and its islands are in voyage.gd, and
## everything flat is in hud.gd. Delays are in seconds.

const Facts := preload("res://scripts/facts.gd")
const Chart := preload("res://scripts/chart.gd")
const Fx := preload("res://scripts/fx.gd")
const Hud := preload("res://scripts/hud.gd")
const Isles := preload("res://scripts/isles.gd")
const Levels := preload("res://scripts/levels.gd")
const Lines := preload("res://scripts/lines.gd")
const Quality := preload("res://scripts/quality.gd")
const Sailing := preload("res://scripts/sailing.gd")
const Save := preload("res://scripts/save.gd")
const Ship := preload("res://scripts/ship.gd")
const Sound := preload("res://scripts/sound.gd")
const Speech := preload("res://scripts/speech.gd")
const Store := preload("res://scripts/store.gd")
const Thing := preload("res://scripts/thing.gd")
const UI := preload("res://scripts/ui.gd")
const Voyage := preload("res://scripts/voyage.gd")
const World := preload("res://scripts/world.gd")

const ARROWS := {KEY_LEFT: "L", KEY_RIGHT: "R", KEY_UP: "U", KEY_DOWN: "D"}
const PAD := {JOY_BUTTON_DPAD_LEFT: "L", JOY_BUTTON_DPAD_RIGHT: "R", JOY_BUTTON_DPAD_UP: "U", JOY_BUTTON_DPAD_DOWN: "D"}
const TITLE_WAYS := [{D = 1, R = 2}, {U = 0, R = 2}, {L = 1, U = 0}]
const CHEST_COINS := 5
const WORD_COINS := 2                    # at most, for each clue
const LIVE := "https://raw.githubusercontent.com/funny-monkey-games/games/main/pirate-treasure-godot/levels.md"
## If even the file in the game can't be read, this one voyage keeps it going
const EMBED := "## Special words\nthe, is, was, has, and, are\n## Words\npot, cup, bag, box, tub, pig, cat, frog, hill, in, on, X\n## Voyage: Pig in the tub\nIslands: pig in tub, cat on hut, frog on rock, dog in mud, hen, crab\n- The pot is in the tub. → pig\n- The cup is on the cat. → cat\n- The bag is on the frog. → frog\n- The box is on the hill! → X\n"

static var live := true                  # tests turn this off, so that they never ask GitHub
static var url := LIVE
static var bundled := "res://levels.md"

var scene := "boot"                      # boot, title, play, chart, ship, parent
var scene_at := 0.0
var busy := false                        # fading from one screen to another
var clock := 0.0
var later_ := []                         # [when, what to do]: all forgotten when a voyage ends
var waits := []                          # the same, but these also wait for the talking to stop: [soonest, latest, what]
var app: Object                          # on the TV, the Android app itself (android-tv/GodotApp.java)

var save: Save
var LV := {}                             # the voyages, from levels.gd, with where they came from: src, at, text
var next_lv := {}                        # newer ones, waiting for the voyage in play to be over
var cur := 0
var V := {}
var note := ""                           # what the grown-ups' screen says about GitHub
var live_problems := []
var checking := false
var check_says := ""
var task := -1
var solved := {}                         # voyages laid out ahead of time
var fresh = null                         # what the spare thread has read

var clue_i := -1
var up := false                          # is there a clue on the screen,
var showing := false                     # is something happening to watch,
var reading := false                     # or is a word being picked?
var word := 0
var word_busy := false
var help_id := 0
var last_wrong := -1
var paid := {}                           # the words of this clue that have earned a coin

var held := {}                           # arrows that are down: way -> when
var until := {}                          # a quick tap still counts for a moment
var last_way := ""
var stick := ""
var pad_way := ""                        # a controller's arrow that's held on a menu, and when it presses again
var pad_next := 0.0
var stun := 0.0
var last_fire := -9.0
var finger := {}                         # a press on the sea that's still down: {at, way, since}
var pressed_on := ""                     # the screen a press began on
var tapping := false                     # is it a finger or a mouse?
var with_pad := false
var title_sel := 0

var sail := Sailing.new()
var sea: MeshInstance3D
var voyage: Voyage
var title_set := Node3D.new()
var title_ship: Ship
var fx: Fx
var hud: Hud
var sound: Sound
var speech: Speech
var quality: Quality
var cam: Camera3D
var ball: Thing
var cannon_t := 9.0


func _ready():
	randomize()
	if OS.has_feature("android"):
		app = Engine.get_singleton("AndroidRuntime").getActivity()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	quality = Quality.new()
	quality.app = app
	quality.game = self
	save = Save.new()
	RenderingServer.global_shader_parameter_set("paper", Store.thing("paper_grain", Store.maker("paper", "grain")))
	RenderingServer.global_shader_parameter_set("paint", Store.thing("paper_paint", Store.maker("paper", "paint")))
	cam = World.camera()
	add_child(cam)
	cam.current = true
	_make_sea()
	voyage = Voyage.new(self)
	add_child(voyage)
	_make_title()
	fx = Fx.new()
	add_child(fx)
	ball = Thing.new("ball", Store.maker("sea_art", "ball"), [], World.flat(), 0.9)
	ball.visible = false
	add_child(ball)
	sound = Sound.new()
	sound.volume = save.music
	sound.tunes = save.tunes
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
	hud = Hud.new(self)
	hud.layer = 2
	add_child(hud)
	add_child(quality)
	sail.free = voyage.free_at
	sail.hazard = func(q): return voyage.beast_at(q).get("name", "")
	sail.held = func(_t): return way()
	sail.bumped.connect(func(_d):
		sound.play("bump")
		voyage.ship.nudge(12, 0.38))
	sail.struck.connect(func(n, at): struck(n, at, Vector2i.ZERO))
	sail.stopped.connect(rest)
	_first_levels()
	_show("title")
	scene = "boot"


func _make_sea():
	sea = MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(1720, 980) / World.T
	sea.mesh = q
	sea.position = World.at(800, 450)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/sea.gdshader")
	sea.material_override = mat
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)


## The title's own picture: the ship sailing towards an island that hides under a cloud
func _make_title():
	add_child(title_set)
	title_ship = Ship.new()
	title_ship.scale = Vector3.ONE * 2.37
	title_ship.position = World.at(310, 590)
	title_ship.face(90)
	title_ship.go = true
	title_set.add_child(title_ship)
	var land := Isles.land(2, "")
	land.position = World.at(1310, 570)
	land.scale = Vector3.ONE * 1.75
	title_set.add_child(land)
	var cloud := Thing.new("cloud", Store.maker("sea_art", "cloud"), [], World.lean(), 1.7)
	cloud.name = "Cloud"
	cloud.position = World.under(Vector2(1310, 505), 1.6)
	cloud.ground(0.3)
	title_set.add_child(cloud)


func ms() -> float:
	return clock * 1000.0


func quiet() -> bool:
	return reading or showing or scene != "play"


# ---------------------------------------------------------------- start-up

## Draw everything there is once, out of sight behind the intro, so that nothing has to be got ready in the middle of play
func warm():
	hud.warm(true)
	var all := Node3D.new()
	add_child(all)
	var n := 0
	var put := func(t: Thing):
		t.position = World.sq(n % 17, (n / 17) * 2)
		all.add_child(t)
		n += 1
	for id in ["pig", "pig_bath", "dog", "dog_mud", "cat", "hen", "frog", "crab", "xmark", "pot", "cup", "bag", "box", "chest", "lid", "coins"]:
		put.call(Thing.new(id, Store.maker("art", "make", [id]), Facts.life(id), World.lean()))
	for id in ["croc", "kraken", "shark" if save.shark == "a" else "fin"]:
		put.call(Thing.new(id, Store.maker("sea_art", id), Facts.beast_life(id), World.flat()))
	for p in ["", "tub", "mud", "hut", "rock"]:
		put.call(Isles.land(1 if p in ["", "rock"] else 2, p))
	for p in ["hill", "decoy_palm", "decoy_rocks"]:
		put.call(Thing.new("prop_" + p, Store.maker("sea_art", "prop", [p]), [], World.flat()))
	put.call(Thing.new("cloud", Store.maker("sea_art", "cloud"), [], World.lean()))
	put.call(Thing.new("gull", Store.maker("sea_art", "gull"), Facts.gull_life(), World.flat()))
	ball.visible = true
	fx.visible = true                    # the title hides it, and then its shader would only be compiled at the first splash
	fx.warm()
	hud.pages.play.visible = true
	hud.clue.set_words("The pot is in the tub.", LV.special)
	hud.clue.unroll()
	hud.clue.page.modulate.a = 1.0
	hud.parrot.at(Vector2(600, 300))
	hud.parrot.visible = true
	for f in 3:
		await RenderingServer.frame_post_draw
	hud.chart.warm()
	title_ship.wear(save.look)
	hud.draw_little(save.look)
	for f in 2:
		await RenderingServer.frame_post_draw
	# every screen, one at a time, and My ship's 3D part, which is built the first time it shows
	hud.parents.open()
	hud.curtain.visible = true
	for p in ["chart", "ship", "parent"]:
		hud.show_page(p)
		hud.shop.stage(p == "ship")
		if p == "ship":
			hud.shop.open()
		for f in 2:
			await RenderingServer.frame_post_draw
	hud.shop.stage(false)
	cam.current = true
	hud.curtain.visible = false
	all.queue_free()
	ball.visible = false
	fx.clear()
	hud.warm(false)
	hud.clue.put_away()
	hud.parrot.visible = false
	fx.visible = false
	hud.show_page("title")


func start():
	to_title()
	quality.playing = true
	check_levels()


func later(secs: float, f: Callable):
	later_.append([clock + secs, f])


## The same, but not before whoever is talking has finished, however slowly it was recorded
func after_talk(secs: float, f: Callable, most := 5.0):
	waits.append([clock + secs, clock + secs + most, f])


func _run_later():
	# one at a time, the earliest first, because any of them may forget the rest
	for n in 50:
		var best := []
		var from: Array
		for l in later_:
			if clock >= l[0] and (best.is_empty() or l[0] < best[0]):
				best = l
				from = later_
		for l in waits:
			if clock >= l[0] and (not speech.busy() or clock >= l[1]) and (best.is_empty() or l[0] < best[0]):
				best = l
				from = waits
		if best.is_empty():
			return
		from.erase(best)
		best[-1].call()


func say(what):
	speech.say(what)


func ok_or(with_ok, with_tap):
	return with_tap if tapping else with_ok


# ---------------------------------------------------------------- the levels: first the last good copy from GitHub, then the
# file in the game; and then GitHub is asked, without anything waiting for it

static func read(text: String, src: String, at: float, solved_ := {}) -> Dictionary:
	var L: Dictionary = Levels.parse(text, solved_)
	if L.is_empty() or L.voyages.is_empty():
		return {}
	L.src = src
	L.at = at
	L.text = text
	return L


func _first_levels():
	solved = Store.thing("solved", func(): return {})
	var L := {}
	var inside := FileAccess.get_file_as_string(bundled) if FileAccess.file_exists(bundled) else ""
	if not _local() and save.levels:
		L = read(save.levels, "saved", save.levels_at, solved)
	if L.is_empty():
		L = read(inside, "built-in", 0, solved)
	if L.is_empty():
		L = read(EMBED, "emergency", 0)
	V = {title = save.title}
	use_levels(L)
	if _local():
		note = "GitHub skipped (levels=local)."


func _local() -> bool:
	return quality.opt.get("levels", "") == "local"


func problems() -> Array:
	return LV.problems + (["The GitHub copy of levels.md couldn't be used:"] + live_problems if live_problems else [])


func use_levels(L: Dictionary):
	var t: String = V.get("title", "")
	LV = L
	cur = -1
	for k in L.voyages.size():
		if L.voyages[k].title == t:
			cur = k
			break
	if cur < 0:
		cur = save.voyage if save.voyage < L.voyages.size() else 0
	set_up(cur)
	hud.warn.visible = not problems().is_empty()
	hud.chart.levels_changed()
	if scene == "chart":
		hud.chart.open(-1)
	elif scene == "parent":
		hud.parents.fill()


## New levels wait until the voyage in play is over
func _adopt(L: Dictionary):
	if scene == "play" or busy or hud.chart.sailing:
		next_lv = L
	else:
		use_levels(L)


func _take_new():
	if next_lv:
		var L := next_lv
		next_lv = {}
		use_levels(L)


func check_levels():
	if checking or not live or _local():
		return
	checking = true
	check_says = "Checking…"
	_tell_parents()
	var h := HTTPRequest.new()
	h.timeout = 4.0
	h.use_threads = false                # with a thread, giving up waits for the thread, and a silent server freezes the game
	h.body_size_limit = 500000
	add_child(h)
	h.request_completed.connect(func(result, code, _headers, body):
		h.queue_free()
		if result != HTTPRequest.RESULT_SUCCESS or code != 200:
			var why := "no answer within 4 seconds" if result == HTTPRequest.RESULT_TIMEOUT else ("no network" if result != HTTPRequest.RESULT_SUCCESS else ("not found (404)" if code == 404 else "error %d" % code))
			note = "Couldn't get the levels from GitHub: %s." % why
			check_says = "Couldn't reach GitHub: %s." % why
			_checked()
			return
		var text: String = body.get_string_from_utf8()
		if text == LV.text:
			LV.src = "github"
			LV.at = Time.get_unix_time_from_system()
			_keep(text, LV.at)
			check_says = "Up to date."
			_checked()
			return
		# laying out new voyages takes the TV a moment, so a spare thread does it
		task = WorkerThreadPool.add_task(func():
			var L := read(text, "github", Time.get_unix_time_from_system(), solved)
			var P := Levels.parse(text) if L.is_empty() else {}
			fresh = [L, P.get("problems", [])]))
	if h.request(url + "?t=%d" % int(Time.get_unix_time_from_system() * 1000)) != OK:
		h.request_completed.emit(HTTPRequest.RESULT_CANT_CONNECT, 0, [], PackedByteArray())


func _keep(text: String, at: float):
	live_problems = []
	note = ""
	save.levels = text
	save.levels_at = at
	save.write()


func _tend_task():
	if task < 0 or not WorkerThreadPool.is_task_completed(task):
		return
	WorkerThreadPool.wait_for_task_completion(task)
	task = -1
	var L: Dictionary = fresh[0]
	if L:
		_keep(L.text, L.at)
		check_says = "Got new levels from GitHub."
		_adopt(L)
	else:
		live_problems = fresh[1] if fresh[1] else ["It has no \"## Voyage:\" sections the game can read."]
		note = "The file from GitHub has no voyages that can be played, so it isn't used."
		check_says = "The file from GitHub has problems: see the list."
	fresh = null
	_checked()


func _checked():
	checking = false
	hud.warn.visible = not problems().is_empty()
	_tell_parents()


func _tell_parents():
	if scene == "parent":
		hud.parents.fill()


func _exit_tree():
	if task >= 0:
		WorkerThreadPool.wait_for_task_completion(task)
	save.finish()


# ---------------------------------------------------------------- from screen to screen

func _show(s: String):
	scene = s
	scene_at = clock
	finger = {}
	pad_way = ""
	hud.show_page(s)
	voyage.visible = s == "play"
	voyage.process_mode = PROCESS_MODE_INHERIT if s == "play" else PROCESS_MODE_DISABLED
	title_set.visible = s == "title"
	title_set.process_mode = PROCESS_MODE_INHERIT if s == "title" else PROCESS_MODE_DISABLED
	sea.visible = s in ["play", "title"]
	fx.visible = s == "play"
	hud.shop.stage(s == "ship")
	if s != "ship":
		cam.current = true
	hud.using(tapping, with_pad)


func _fade_to(go: Callable):
	busy = true
	hud.fade(go)


## Put a voyage's sea together, with everything at its start
func set_up(k: int):
	cur = clampi(k, 0, LV.voyages.size() - 1)
	V = LV.voyages[cur]
	voyage.build(V, save.shark)
	_reset()


func _reset():
	later_.clear()
	waits.clear()
	help_id += 1
	clue_i = -1
	up = false
	showing = false
	reading = false
	word_busy = false
	last_wrong = -1
	held.clear()
	until.clear()
	finger = {}
	last_way = ""
	stun = 0.0
	sail.reset(V.L.start, ms())
	voyage.ship.wear(save.look)
	voyage.ship.go = false
	_place_ship()
	ball.visible = false
	fx.clear()
	for c in get_tree().get_nodes_in_group("found"):
		c.queue_free()
	hud.reset(V, save.coins)


func start_voyage(k: int, fade := true):
	if busy:
		return
	var go := func():
		speech.hush()
		_take_new()
		set_up(k)
		save.voyage = cur
		save.title = V.title
		save.write()
		_show("play")
		_music()
		hud.show_heading(true)
		later(0.3, func(): say(Lines.FOLLOW))
		after_talk(1.9, func(): deliver(0))
	if fade:
		_fade_to(go)
	else:
		go.call()


func _music():
	sound.start_music(V.tune if V.tune >= 0 else cur % 3)


func to_title():
	speech.hush()
	sound.stop_music()
	_take_new()
	set_up(cur)
	title_ship.wear(save.look)
	hud.draw_little(save.look)
	hud.title_purse.count(save.coins)
	_show("title")
	choose(0)
	later(0.25, func(): say(ok_or(Lines.SAIL, Lines.SAIL_TAP)))


## The sea chart. from is the voyage just finished, or -1.
func open_chart(from := -1):
	if busy:
		return
	_fade_to(func():
		speech.hush()
		sound.stop_music()
		_reset()
		_take_new()
		_show("chart")
		hud.chart.open(from))


func open_ship():
	speech.hush()
	sound.stop_music()
	_show("ship")
	hud.shop.open()
	later(0.25, func(): say(Lines.SHOP))


func open_parents():
	speech.hush()
	sound.stop_music()
	_show("parent")
	hud.parents.open()
	sound.play("tick")


func choose(i: int):
	title_sel = i
	hud.choose(i)


# ---------------------------------------------------------------- a voyage: the clues, and what's found

func deliver(i: int):
	clue_i = i
	showing = true
	last_wrong = -1
	paid = {}
	leave_words()
	hud.show_tray()
	var p: Node = hud.parrot
	var c: Dictionary = V.clues[i]
	var go := func():
		hud.clue.put_away()
		hud.clue.set_words(c.text, LV.special)
		p.visible = true
		p.carry(true)
		p.side = -1.0
		p.flap(true)
		var extra := 0.0
		if c.last and not voyage.shown and voyage.clouds:
			# the last clue: it flies over the clouds, they part, and there's the treasure island
			extra = 2.3
			var x: Vector2 = voyage.top_of(voyage.x_isle())
			p.fly([Vector2(1760, -180), x + Vector2(60, -160), x + Vector2(-60, -110), Vector2(520, 420), Vector2(150, 600)], 1.7 + extra)
			later(0.9, voyage.reveal)
			later(1.5, func(): say(Lines.LOOK))
		else:
			p.fly([Vector2(1760, -180), Vector2(1100, 120), Vector2(520, 420), Vector2(150, 600)], 1.7)
		later(1.75 + extra, func():
			p.drop()
			later(0.24, func():
				hud.clue.unroll()
				sound.play("unroll")
				p.fly([Vector2(150, 600), Vector2(90, 640), p.PERCH], 0.5, [0.0, 0.0, 0.58, 1.0])
				later(0.32, func():
					p.face(false)
					p.flap(false))
				later(0.82, func():
					hud.clue.show_words()
					showing = false
					up = true
					say(Lines.READ)
					p.hop())))
	hud.show_heading(false)
	if up:
		up = false
		hud.clue.roll_up()
		p.face(true)
		p.flap(true)
		p.fly([p.PERCH, Vector2(300, 500), Vector2(-260, 200)], 0.9, [0.42, 0.0, 1.0, 1.0])
		later(1.3, go)
	else:
		go.call()


## The ship has stopped. Is this the place?
func rest():
	voyage.ship.go = false
	if scene != "play" or not up or showing or reading:
		return
	var by: Array = voyage.near_to(sail.square(ms()))
	var c: Dictionary = V.clues[clue_i]
	if c.to in by:
		showing = true
		var chest: bool = c.last and c.item == "box"
		_find(c, clue_i, chest)
		_glad()
		if c.last:
			later(0.3 if chest else 1.2, _treasure)
			return
		later(0.7, func(): earn(1, voyage.top_of(c.to) - Vector2(0, 20)))
		sound.play("praise")
		say([Lines.GOOD, Lines.FOUND[c.item]])
		var i := clue_i
		after_talk(2.9, func(): deliver(i + 1))
		return
	# beside a cloud before the last clue: just a soft puff, no words
	var wrong := []
	for k in by:
		if voyage.isl[k].cloud and not voyage.shown:
			voyage.puff(voyage.isl[k])
		else:
			wrong.append(k)
	if wrong.is_empty():
		last_wrong = -1
	elif wrong[0] != last_wrong:
		last_wrong = wrong[0]
		say([voyage.isl[wrong[0]].say, Lines.AGAIN])
		hud.parrot.hop()
		hud.clue.pulse()


func _glad():
	hud.parrot.flap(true, true)
	hud.parrot.hop()
	later(1.2, func(): hud.parrot.flap(false))


## Treasure pops up out of the island, turns to show itself, and flies to the tray. The chest opens first.
func _find(c: Dictionary, i: int, chest: bool):
	var at: Vector2 = voyage.top_of(c.to) + (Vector2(0, 22) if chest else Vector2.ZERO)
	at.y = maxf(at.y, 104 if chest else 66)   # all of it on the screen
	var node := Node3D.new()
	node.add_to_group("found")
	add_child(node)
	var size := 1.63 if not chest else 1.85
	var body := Thing.new("chest" if chest else c.item, Store.maker("art", "make", ["chest" if chest else c.item]), [], World.lean(), size)
	body.near(0.02)
	node.add_child(body)
	var lid: Thing
	if chest:
		lid = Thing.new("lid", Store.maker("art", "make", ["lid"]), [], World.lean(), size)
		lid.near(0.02)
		node.add_child(lid)
	node.position = World.under(at + Vector2(0, 40), 0.9)
	node.scale = Vector3.ONE * 0.1
	var home := World.under(at, 1.1)
	var tw := node.create_tween()
	tw.tween_property(node, "scale", Vector3.ONE * 1.2, 0.36).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(node, "position", World.under(at - Vector2(0, 30), 1.1), 0.36).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(node, "scale", Vector3.ONE, 0.24)
	tw.parallel().tween_property(node, "position", home, 0.24)
	if not chest:
		# a little turn each way, about its own upright line
		var line: Vector3 = World.lean() * Vector3.UP
		tw.parallel().tween_method(func(a: float): node.basis = Basis(line, sin(a) * 0.5), 0.0, TAU, 0.6)
	sound.play("pop")
	fx.sparkles(at)
	if chest:
		later(0.65, func():
			var hinge: Vector3 = World.lean() * Vector3(0, 10, -22) * World.UNIT * size
			lid.create_tween().tween_method(func(a: float):
				var b := Basis(Vector3.RIGHT, -a)
				lid.transform = Transform3D(b, hinge - b * hinge), 0.0, 1.25, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			later(0.3, func():
				fx.sparkles(at - Vector2(0, 14), 14, 50, 1.2)
				hud.sparkle(at - Vector2(0, 26), 5, 46)))
	later(2.2 if chest else 0.95, func():
		node.queue_free()
		hud.send(c.item, at, i, func(): sound.play("tick")))


func _treasure():
	sound.play("jingle")
	later(0.5, func(): say(Lines.HOORAY))
	save.done[V.title] = 1
	save.write()
	var at: Vector2 = voyage.top_of(voyage.x_isle())
	for b in [[0.0, 18], [0.7, 14], [1.5, 18]]:
		later(b[0], func(): fx.sparkles(at, b[1], 85, 1.15))
	voyage.cheer()
	_glad()
	later(1.4, hud.parrot.hop)
	hud.show_banner(116.0 if at.y > 330 else at.y + 130)
	later(1.7, func(): earn(CHEST_COINS, at))
	var k := cur
	after_talk(6.8, func(): open_chart(k))


## Coins are saved straight away, and then fly to the purse
func earn(n: int, from: Vector2):
	save.coins += n
	save.write()
	hud.coins(n, from, save.coins)


# ---------------------------------------------------------------- the parrot's help with one word. The clue itself is never read out.

func enter_words():
	if not up or showing:
		return
	reading = true
	word = 0
	sail.queued = ""
	held.clear()
	until.clear()
	finger = {}
	sail.steer(ms())
	sound.play("tick")
	hud.clue.pick(0)


func leave_words():
	if not reading:
		return
	reading = false
	word_busy = false
	help_id += 1
	hud.clue.dim()
	hud.clue.pick(-1)


func move_word(d: int):
	if word_busy:
		return
	var n := clampi(word + d, 0, hud.clue.words.size() - 1)
	if n != word:
		word = n
		sound.play("tick")
		hud.clue.pick(n)


func help():
	if word_busy:
		return
	var i := word
	var w: Dictionary = hud.clue.words[i]
	word_busy = true
	help_id += 1
	var id := help_id
	hud.parrot.hop()
	var done := func():
		if id == help_id:
			hud.clue.dim()
			word_busy = false
	if w.kind != "sound":
		say(Lines.WHOLE.get(w.low, w.low))
		_word_coin(w, i, 0.7)
		if w.kind == "special":
			hud.clue.wiggle()
		hud.clue.light(i, [0])
		after_talk(0.9, done, 2.0)
		return
	_sound(w, i, 0, id, done)


func _sound(w: Dictionary, i: int, k: int, id: int, done: Callable):
	if id != help_id:
		return
	if k < w.gs.size():
		hud.clue.light(i, [k])
		var secs: float = speech.sound_out(w.gs[k])
		later(maxf(0.62, secs + Speech.LETTER) if secs > 0.0 else 0.75, func(): _sound(w, i, k + 1, id, done))
		return
	hud.clue.light(i, range(w.gs.size()))
	say(w.low)
	_word_coin(w, i, 0.7)
	after_talk(1.0, done, 2.0)


## One coin for each different word asked about, two for a clue at most, so that pressing OK over and over doesn't pay
func _word_coin(w: Dictionary, i: int, secs: float):
	if paid.has(w.low) or paid.size() >= WORD_COINS:
		return
	paid[w.low] = 1
	var at: Vector2 = hud.clue.top_of(i)
	later(secs, func(): earn(1, at))


# ---------------------------------------------------------------- hazards. Bumping into one splashes, and the ship slides a square
# back to safety. Nothing is ever lost.

func struck(name_: String, at: Vector2i, push: Vector2i):
	var t := ms()
	sail.hit_at = t
	var from := sail.pos(t)
	var to := sail.pushed(at, push, voyage.in_lane, t)
	sail.halt(t)
	sail.queued = ""
	sail.spot = to
	stun = t + 700
	held.clear()
	until.clear()
	finger = {}
	voyage.ship.go = false
	slide = [from, Vector2(to), t]
	voyage.ship.wobble([-9, 7, -4], 0.8)
	fx.splash(Vector2(Levels.OX + ((from.x + at.x) / 2 + 0.5) * World.T, Levels.OY + ((from.y + at.y) / 2 + 0.5) * World.T))
	sound.play("splash")
	say(Lines.WHOA % name_)
	if up:
		hud.parrot.hop()
	# landing next to the right island counts too
	later(0.7, func():
		if sail.g == null:
			rest())


var slide := []                          # sliding back: from, to, since


## The cannon, for a controller. The ball follows the squares ahead: 5 at most, or to land, the edge, or something in the water.
func fire() -> bool:
	if scene != "play" or busy or not up or showing or reading or clock - last_fire < 1.0:
		return false
	last_fire = clock
	var t := ms()
	var a := int(fposmod(roundf(sail.want / 90.0) * 90.0, 360.0))
	var d: Vector2i = Sailing.DIRS[{0: "U", 90: "R", 180: "D", 270: "L"}[a]]
	var here := Vector2i(sail.pos(t).round())
	var end := Vector2(here + d * 5)
	var hit := {}
	for n in range(1, 6):
		var q := here + d * n
		if not voyage.free_at(q):
			end = Vector2(q) - Vector2(d) * 0.55
			break
		var z: Dictionary = voyage.beast_at(q)
		if z:
			hit = z
			end = q
			break
	sound.play("boom")
	cannon_t = 0.0
	voyage.ship.nudge(-10, 0.35)
	var mid := func(p: Vector2) -> Vector2: return Vector2(Levels.OX + (p.x + 0.5) * World.T, Levels.OY + (p.y + 0.5) * World.T)
	var m: Vector2 = mid.call(sail.pos(t)) + Vector2(d) * World.T * 0.78
	var e: Vector2 = mid.call(end)
	fx.smoke(m)
	var far := m.distance_to(e)
	ball.visible = true
	var tw := UI.tween(ball)
	tw.tween_method(func(u: float): ball.position = World.at(lerpf(m.x, e.x, u), lerpf(m.y, e.y, u), 0.25 + 4.0 * u * (1 - u) * minf(1.5, far / World.T * 0.35)), 0.0, 1.0, (140 + far * 0.55) / 1000.0)
	tw.tween_callback(func():
		ball.visible = false
		fx.splash(e)
		sound.play("splash")
		if hit and not hit.gone:
			voyage.scare(hit, e))
	return true


# ---------------------------------------------------------------- controls: the remote's arrows, OK and Back, a controller,
# and a mouse or a finger

## Which way the ship is being asked to go
func way() -> String:
	if scene != "play" or busy or reading or ms() < stun:
		return ""
	var on := func(w: String) -> bool: return held.has(w) or clock < until.get(w, -1.0) or stick == w or (finger and clock - finger.since > 0.35 and _finger_way() == w)
	if last_way and on.call(last_way):
		return last_way
	for w in ["L", "R", "U", "D"]:
		if on.call(w):
			return w
	return ""


func _hold(w: String, on: bool):
	if on:
		held[w] = clock
	elif held.has(w):
		if clock - held[w] < 0.16:
			until[w] = held[w] + 0.2     # a quick tap sails one square
		held.erase(w)


func arrow(w: String, again := false):
	if busy or scene == "boot":
		return
	match scene:
		"play":
			if reading:
				if again:
					return
				if w in ["L", "R"]:
					move_word(-1 if w == "L" else 1)
				else:
					leave_words()
				return
			last_way = w
			if not again and sail.g and sail.dir != w and ms() >= stun:
				sail.queued = w
			sail.steer(ms())
		"title":
			if not again and TITLE_WAYS[title_sel].has(w):
				choose(TITLE_WAYS[title_sel][w])
				sound.play("tick")
				if title_sel == 0:
					say(ok_or(Lines.SAIL, Lines.SAIL_TAP))
				elif title_sel == 1:
					say(Lines.SHIP)
		"chart": hud.chart.arrow(w)
		"ship": hud.shop.arrow(w)
		"parent": hud.parents.arrow(w)


func ok():
	if busy or scene == "boot" or clock - scene_at < 0.25:
		return
	match scene:
		"play":
			if reading:
				help()
			elif up and not showing:
				enter_words()
			else:
				bell()
		"title":
			if title_sel == 2:
				open_parents()
				return
			sound.play("pop")
			if title_sel == 0:
				open_chart()
			else:
				open_ship()
		"chart": hud.chart.ok()
		"ship": hud.shop.ok()
		"parent": hud.parents.ok()


func bell():
	sound.play("bell")
	voyage.ship.wobble([-7, 6], 0.5)


func back():
	if busy or scene == "boot":
		return
	match scene:
		"title":
			get_tree().quit()
		"play":
			if reading:
				leave_words()
			else:
				open_chart()
		_: to_title()


func _used(finger_: bool, pad: bool):
	if tapping != finger_ or with_pad != pad:
		tapping = finger_
		with_pad = pad
		hud.using(tapping, with_pad)


func _input(e: InputEvent):
	if e is InputEventKey:
		if ARROWS.has(e.keycode):
			var w: String = ARROWS[e.keycode]
			if not e.echo:
				_hold(w, e.pressed)
			if scene != "boot" and e.pressed:
				_used(false, false)
				arrow(w, e.echo)
			return
		if scene == "boot" or e.echo or not e.pressed:
			return
		match e.keycode:
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_used(false, false)
				ok()
			KEY_ESCAPE, KEY_BACKSPACE:       # Android's Back comes as a notification, below, too
				_used(false, false)
				back()
			KEY_F:
				fire()
	elif e is InputEventJoypadButton:
		var w: String = PAD.get(e.button_index, "")
		if w:
			_hold(w, e.pressed)
			_pad_arrow(w if e.pressed else "")
		if scene == "boot" or not e.pressed:
			return
		_used(false, true)
		match e.button_index:
			JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_START: ok()
			JOY_BUTTON_X: back()
			JOY_BUTTON_Y: fire()
	elif e is InputEventJoypadMotion:
		if e.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			_stick(e.device)
	elif e is InputEventMouse and scene != "boot":
		_pointer(e)


func _stick(device: int):
	var s := Vector2(Input.get_joy_axis(device, JOY_AXIS_LEFT_X), Input.get_joy_axis(device, JOY_AXIS_LEFT_Y))
	var w := ""
	if maxf(absf(s.x), absf(s.y)) > (0.36 if stick else 0.45):
		w = ("R" if s.x > 0 else "L") if absf(s.x) > absf(s.y) else ("D" if s.y > 0 else "U")
	if w != stick:
		stick = w
		if w:
			_used(false, true)
		_pad_arrow(w)


## A controller's arrows press again by themselves on the menus, as the remote's do
func _pad_arrow(w: String):
	pad_way = w
	pad_next = clock + 0.45
	if w and scene != "boot":
		arrow(w)


## A tap picks the thing under it and presses OK. On the sea it sails a square towards the finger, and holding sails on.
func _pointer(e: InputEventMouse):
	var touch := e.device == InputEvent.DEVICE_ID_EMULATION
	if not touch and Input.mouse_mode == Input.MOUSE_MODE_HIDDEN and (e is InputEventMouseButton or e.relative.length() > 2.0):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_used(true, false)
	var at: Vector2 = e.position / UI.S
	if e is InputEventMouseMotion:
		if finger:
			finger.at = at
		elif scene == "parent":
			hud.parents.drag(at, e.button_mask & MOUSE_BUTTON_MASK_LEFT)
		return
	if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if scene == "parent" and e.pressed:
			hud.parents.scroll_by(-90 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 90)
		return
	if e.button_index != MOUSE_BUTTON_LEFT:
		return
	if e.pressed:
		_used(true, false)
		pressed_on = scene
		if hud.back.visible and hud.back.get_rect().grow(12).has_point(e.position):
			pressed_on = "back"
		elif scene == "play" and not busy:
			_sea_down(at)
		elif scene == "parent":
			hud.parents.grab(at)
		return
	finger = {}
	sail.steer(ms())
	var from := pressed_on
	pressed_on = ""
	if busy or clock - scene_at < 0.4:
		return
	if from == "back":
		if hud.back.visible and hud.back.get_rect().grow(20).has_point(e.position):
			back()
		return
	if from != scene:
		return
	match scene:
		"title":
			for i in 3:
				if hud.buttons[i].get_global_rect().grow(8).has_point(e.position):
					choose(i)
					ok()
					return
		"chart": hud.chart.tap(at)
		"ship": hud.shop.tap(at)
		"parent": hud.parents.tap(at)


func _sea_down(at: Vector2):
	if up and not showing:
		var w: int = hud.clue.word_at(at)
		if w >= 0:
			if word_busy:
				return
			if not reading:
				enter_words()
			word = w
			hud.clue.pick(w)
			help()
			return
		if hud.clue.over(at) or (at.x < 190 and at.y > 640):
			ok()
			return
		leave_words()
	finger = {at = at, way = "", since = clock}
	var w := _finger_way()
	if w.is_empty():
		finger = {}
		bell()
		return
	last_way = w
	if ms() >= stun:
		sail.queued = w
	sail.steer(ms())


## Which way the finger is from the ship's square, or nothing when it's there. It keeps on one way until it's level with
## the finger and then turns, so that the ship doesn't zigzag.
func _finger_way() -> String:
	var q := sail.square(ms())
	var d: Vector2 = finger.at - Vector2(Levels.OX + (q.x + 0.5) * World.T, Levels.OY + (q.y + 0.5) * World.T)
	var h := "L" if d.x < 0 else "R"
	var v := "U" if d.y < 0 else "D"
	var least := World.T * 0.5
	if not ((finger.way == h and absf(d.x) >= least) or (finger.way == v and absf(d.y) >= least)):
		finger.way = "" if maxf(absf(d.x), absf(d.y)) < least else (h if absf(d.x) >= absf(d.y) else v)
	return finger.way


func _notification(what):
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_used(false, with_pad)
		back()
	elif what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		held.clear()                     # let go of everything, so that it doesn't sail on by itself
		until.clear()
		finger = {}
		stick = ""
		pad_way = ""
		if what == NOTIFICATION_APPLICATION_PAUSED and sound:
			sound.hush()
			speech.hush()
		if what == NOTIFICATION_APPLICATION_PAUSED and save:
			save.finish()                # the TV may stop the app at any time now
	elif what == NOTIFICATION_APPLICATION_RESUMED and sound and scene == "play":
		_music()


# ---------------------------------------------------------------- every frame

func _place_ship():
	var t := ms()
	var p := sail.pos(t)
	if slide:
		var u := clampf((t - slide[2]) / 520.0, 0, 1)
		p = slide[0].lerp(slide[1], 1.0 - pow(1.0 - u, 3))
		if u >= 1.0:
			slide = []
	voyage.ship.position = World.sq(p.x, p.y)
	voyage.ship.face(sail.angle(t))
	if scene == "play":
		hud.dim_tray(p.y < 0.95 and Levels.OX + (p.x + 1) * World.T > hud.tray_x and Levels.OX + p.x * World.T < hud.tray_x + V.clues.size() * 90 + 14)


func _process(real: float):
	clock += minf(real, 0.25)
	_run_later()
	_tend_task()
	sound.talking = speech.busy()
	if pad_way and clock > pad_next and scene in ["chart", "ship", "parent"]:
		pad_next = clock + 0.16
		arrow(pad_way, true)
	if scene == "title":
		var c := title_set.get_node("Cloud") as Node3D
		c.position = World.under(Vector2(1310 + sin(clock * 0.9) * 7, 505 + cos(clock * 0.9) * 3), 1.6)
		title_ship.position = World.at(310 + sin(clock * 0.8) * 7, 590)
	if scene != "play":
		return
	if slide.is_empty():
		sail.tick(ms())
		if slide.is_empty() and sail.g:
			voyage.ship.go = true
	_place_ship()
	# the cannon pokes out for a second
	cannon_t += real
	var k: Thing = voyage.ship.cannon
	k.visible = cannon_t < 1.0
	if k.visible:
		k.position.z = lerpf(0.25, -0.03, smoothstep(0.0, 0.12, cannon_t)) + (0.25 * smoothstep(0.8, 1.0, cannon_t)) + 0.08 * sin(clampf((cannon_t - 0.12) / 0.3, 0, 1) * PI)
