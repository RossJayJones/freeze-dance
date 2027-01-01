extends Node3D
## Road Builder: drive a bulldozer to the house, square by square, laying a road behind it. This holds the rules, the menus and the
## controls. What a map is like is worked out by board.gd, and how it all looks is up to stage.gd, dozer.gd and folk.gd.
## Nobody loses: when the hard hats run out it's somebody else's turn on the same map.

const Actor := preload("res://scripts/actor.gd")
const Board := preload("res://scripts/board.gd")
const Dozer := preload("res://scripts/dozer.gd")
const Folk := preload("res://scripts/folk.gd")
const Fx := preload("res://scripts/fx.gd")
const Hud := preload("res://scripts/hud.gd")
const Lines := preload("res://scripts/lines.gd")
const Looks := preload("res://scripts/looks.gd")
const Quality := preload("res://scripts/quality.gd")
const Save := preload("res://scripts/save.gd")
const Shape := preload("res://scripts/screen.gd")
const Sound := preload("res://scripts/sound.gd")
const Speech := preload("res://scripts/speech.gd")
const Stage := preload("res://scripts/stage.gd")

const MOVE := 0.24                       # a square
const HOLD := 0.40                       # hold an arrow this long to keep going
const AGAIN := 0.26                      # and in the garage, on to the next every so often
const ARROWS := {KEY_LEFT: Vector2i(-1, 0), KEY_RIGHT: Vector2i(1, 0), KEY_UP: Vector2i(0, -1), KEY_DOWN: Vector2i(0, 1)}
const PADS := {JOY_BUTTON_DPAD_LEFT: Vector2i(-1, 0), JOY_BUTTON_DPAD_RIGHT: Vector2i(1, 0), JOY_BUTTON_DPAD_UP: Vector2i(0, -1), JOY_BUTTON_DPAD_DOWN: Vector2i(0, 1)}
const NONE := Vector2i.ZERO
const NAMES := {bridge = "Bridge!", dirt = "Dirt!", hammer = "Hammer!", hat = "Hard hat!", key = "Key!"}
const USES := {bridge = "Bridge!", dirt = "Filled!", hammer = "Smash!", key = "Open!"}

var scene := "boot"                      # boot, title, garage, play, end
var scene_at := 0.0
var clock := 0.0
var later := []                          # [when, what to do]: all forgotten when the scene changes
var app: Object                          # on the TV, the Android app itself (android-tv/GodotApp.java)
var kept := {}                           # what's saved: gems, mode, music, look, voice

# the menus
var row := 0                             # the title: 0 the sizes, 1 the buttons under them
var sel := 0
var button := 0
var gr := 0                              # the garage: the row and the gift
var gc := 0

# this map
var board: Board
var level := 1
var hard := false
var g := PackedByteArray()               # the squares as they are now
var pos := 0
var next := -1                           # the square it's on its way to
var hats := 5
var bag := []                            # power-ups in hand
var taken := []                          # Hard: those picked up, [square, kind], which come back once used
var ups := []                            # things on the board (folk.gd)
var gems := []
var sheep := []
var boulders := {}
var rabbits := {}
var sleepers := {}
var edges := {}                          # which squares the road joins
var busy := false
var queued := NONE
var last_in := 0.0
var nags := 0
var won := false
var songs := -1
var ahead := {}                          # the next map, made while there's time
var tasks := []

# driving
var move_from := Vector3.ZERO
var move_to := Vector3.ZERO
var move_t := 9.0
var held := []                           # arrows that are down, the latest last
var due := 0.0
var stuck := false                       # wait until it's let go of
var stuck_way := NONE                    # with a finger, sliding it to go another way will do too
var stick := NONE
var finger = null                        # where a mouse button or a finger is held down
var which := -1                          # and which finger it is

var screen: Node                         # its shape, and whether it's a TV or in the hand
var tapping := false                     # playing with a finger, so nothing should mention OK or the arrows
var stage := Stage.new()
var dozer: Dozer
var car: Folk.Car
var car_path := []
var car_t := -1.0
var fx: Node3D
var hud: CanvasLayer
var sound: Node
var speech: Node
var quality: Node
var smooth := CanvasLayer.new()
var smoke_at := 0.0


func _ready():
	randomize()
	if OS.has_feature("android"):
		app = Engine.get_singleton("AndroidRuntime").getActivity()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	quality = Quality.new()
	quality.app = app
	quality.game = self
	screen = Shape.new()
	screen.app = app
	screen.opt = quality.opt
	add_child(screen)
	tapping = screen.hand
	stage.screen = screen
	kept = Save.read()
	add_child(stage)
	stage.build()
	stage.cam.current = true
	fx = Fx.new()
	add_child(fx)
	dozer = Dozer.new()
	dozer.fx = fx
	add_child(dozer)
	car = Folk.Car.new()
	add_child(car)
	sound = Sound.new()
	add_child(sound)
	speech = Speech.new()
	speech.app = app
	add_child(speech)
	if kept.voice:
		if app:
			app.setVoice(kept.voice)
		elif speech.voices.has(kept.voice):
			speech.voice = kept.voice
	speech.spoke.connect(func(s): sound.duck = s + 0.15)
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
	dress()
	home(false)
	scene = "boot"
	screen.changed.connect(_shape)


## The window has another shape, or the phone is the other way up
func _shape():
	hud.arrange()
	hud.using(false, tapping, screen.tv)
	stage.lens(stage.fov_now)
	match scene:
		"title":
			hud.choose(row, sel, kept.mode, button, kept.music)
		"garage":
			hud.fill_garage(kept.gems, speech.choices().size())
			_gifts()
			_stand()
		"play":
			if not won:
				stage.frame()
				stage.see(stage.home, Stage.FOV)


# ---------------------------------------------------------------- start-up

## Draw everything there is once, out of sight behind the intro, so that nothing has to be got ready in the middle of play
func warm():
	hud.warm(true)
	hud.show_gems(kept.gems)
	var all := []
	for id in ["dragon", "lion"]:
		var s := Folk.Sleeper.new(id == "lion")
		s.position = Vector3(all.size(), 0, 0)
		add_child(s)
		all.append(s)
	car.visible = true
	for h in dozer.hats:
		h.visible = true
	fx.dust(Vector3.ZERO, 3)
	fx.burst(Vector3.ZERO, 3, Fx.EARTH)
	fx.sparkles(Vector3.ZERO, 3)
	fx.confetti()
	fx.zed(Vector3.ZERO)
	var shown := {}
	stage.set_process(false)             # it would clear away what moves
	for k in stage.many:                 # one of each in the middle of the picture; home() puts them all back
		var m: MultiMeshInstance3D = stage.many[k]
		shown[k] = [m.multimesh.visible_instance_count, m.visible]
		m.multimesh.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * (1.0 if k.begins_with("road") or k.begins_with("pond") or k in ["grass", "hole", "spot", "show_road"] else 0.01)), Vector3(0, 0.1, 0)))
		m.multimesh.visible_instance_count = maxi(1, m.multimesh.visible_instance_count)
		m.visible = true
	for i in 3:
		await RenderingServer.frame_post_draw
	for k in shown:
		stage.many[k].multimesh.visible_instance_count = shown[k][0]
		stage.many[k].visible = shown[k][1]
	stage.set_process(true)
	for s in all:
		s.queue_free()
	car.visible = false
	dress()
	fx.clear()
	garage(false)
	for i in 2:
		await RenderingServer.frame_post_draw
	hud.warm(false)
	home(false)
	scene = "boot"
	for i in 2:
		await RenderingServer.frame_post_draw


## The intro has finished
func start():
	scene = "title"
	scene_at = clock
	later.clear()
	_title_life()
	var want: String = quality.option("play")      # for a look at one map: play=1h4 is the big road, Hard, level 4
	if want:
		sel = 1 if want.begins_with("1") else 0
		kept.mode = 1 if want.contains("h") else 0
		begin(maxi(1, int(want.right(1))))


# ---------------------------------------------------------------- time

func after(ms: float, what: Callable):
	later.append([clock + ms / 1000.0, what])


func _run_later():
	var i := 0
	while i < later.size():
		if clock >= later[i][0]:
			var f: Callable = later[i][1]
			later.remove_at(i)
			f.call()
			i = 0
		else:
			i += 1


## A big word on the screen, and if there's anything to say about it, that too
func say(words: String, spoken := ""):
	hud.say(words)
	if spoken:
		speech.say(spoken)


func show_scene(s: String):
	scene = s
	scene_at = clock
	held.clear()
	stick = NONE
	finger = null
	which = -1
	hud.show_only(s)


# ---------------------------------------------------------------- the title

func home(speak := true):
	later.clear()
	speech.hush()
	sound.stop_music()
	sound.rev(false)
	hud.stop_flying()
	busy = false
	queued = NONE
	_empty()
	_model_village()
	row = 0
	show_scene("title")
	hud.choose(row, sel, kept.mode, button, kept.music)
	hud.show_gems(kept.gems)
	_prepare(sel, kept.mode == 1, 1)
	if speak:
		sound.play("pop")
	_title_life()


## The title's picture: a map that's half done, seen from close by
func _model_village():
	var b := Board.new(0, false, 1)
	b.g.resize(45)
	b.start = 27
	b.goal = 8
	b.side = "r"
	for q in [[1, 1], [20, 1], [23, 2], [14, 2], [13, 2], [43, 2], [42, 2], [6, 1]]:
		b.g[q[0]] = q[1]
	stage.lay_out(b, b.g, 21)
	for i in 3:
		stage.lay(27 + i, 28 + i)
	for i in stage.road:
		for k in 4:
			if stage.road[i][k] != 0.0:
				stage.road[i][k] = -999.0
	stage.show_road()
	stage.folk.clear()
	var s := _thing("sheep", 12)
	s.yaw = -1.9
	dozer.place(stage.spot(30) + Vector3(-0.04, 0, 0), Vector2i(1, 0))
	dozer.show_off = -0.62
	dozer.yaw = -0.62
	dozer.going = false
	dozer.arms_to = 0.0
	dozer.look_at_us = 1.0
	var d := dozer.at
	stage.see(Stage.eye(d + Vector3(1.75, 1.85, 3.5), d + Vector3(1.12, 0.40, 0.0)), 30.0)


func _title_life():
	if scene != "title":
		return
	dozer.wave = 1.5
	after(6500 + randf() * 5000, _title_life)


func _choose():
	hud.choose(row, sel, kept.mode, button, kept.music)


func pick(i: int, speak := true):
	sel = posmod(i, 2)
	_choose()
	_prepare(sel, kept.mode == 1, 1)
	if speak:
		sound.play("tick")
		speech.say(Board.SIZES[sel].name)


## Easy and Hard are chosen by stopping on them. Music and the garage wait for OK.
func over(i: int, speak := true):
	button = clampi(i, 0, 3)
	if button < 2 and kept.mode != button:
		kept.mode = button
		Save.write(kept)
		_prepare(sel, kept.mode == 1, 1)
	_choose()
	if speak:
		sound.play("tick")
		speech.say(Lines.MODES[button] if button < 2 else (Lines.GARAGE if button == 3 else (Lines.MUSIC_ON if kept.music else Lines.MUSIC_OFF)))


func toggle_music():
	kept.music = not kept.music
	Save.write(kept)
	_choose()
	sound.play("pop")
	speech.say(Lines.MUSIC_ON if kept.music else Lines.MUSIC_OFF)


# ---------------------------------------------------------------- the garage

func garage(speak := true):
	later.clear()
	hud.stop_flying()
	_empty()
	stage.to_workshop()
	show_scene("garage")
	gr = 0
	gc = kept.look.paint
	hud.fill_garage(kept.gems, speech.choices().size())
	dozer.place(stage.show_place + Vector3(0, 0.23, 0), Vector2i(1, 0))
	dozer.show_off = -0.62
	dozer.yaw = -0.62
	dozer.look_at_us = 1.0
	var p := stage.show_place
	stage.see(Stage.eye(p + Vector3(1.14, 1.68, 4.35), p + Vector3(1.14, 0.58, 0.0)), 34.0)
	_stand()
	_gifts()
	if speak:
		speech.say(Lines.WELCOME)


## On a phone the gifts are bigger, so the bulldozer moves over, and a little further away
func _stand():
	if not screen.small:
		return
	var p := stage.show_place
	var far := maxf(1.14, 615.0 / hud.stand_wide)
	stage.see(Stage.eye(p + Vector3(1.14, 0.63, 0.0) + Vector3(0, 1.18, 5.0) * far, p + Vector3(1.14, 0.63, 0.0)), 34.0)
	var it := p + Vector3(0, 0.6, 0)
	var x: float = stage.cam.unproject_position(it).x
	var a := stage.cam.project_position(Vector2(x, screen.size.y / 2), 5.0 * far)
	var b := stage.cam.project_position(Vector2(hud.stand, screen.size.y / 2), 5.0 * far)
	stage.cam.h_offset = (a - b).x


func _gifts():
	var on: Dictionary = kept.look.duplicate()
	on.voice = speech.current()
	hud.garage_at(gr, gc, on)


## Up and down go from row to row, and stop at what's chosen there
func garage_row(r: int):
	gr = clampi(r, 0, hud.kinds.size() - 1)
	var k: String = hud.kinds[gr]
	gc = speech.current() if k == "voice" else kept.look[k]
	sound.play("tick")
	speech.say("Voice. Voice %d" % (gc + 1) if k == "voice" else "%s. %s" % [Looks.ROWS[gr][1], Looks.ALL[k][gc][0]])
	_gifts()


## Stopping on a gift puts it on, if it's been won
func garage_gift(r: int, c: int):
	gr = clampi(r, 0, hud.kinds.size() - 1)
	var k: String = hud.kinds[gr]
	gc = clampi(c, 0, hud.rows[gr].size() - 1)
	if k == "voice":
		speech.choose(gc)
		kept.voice = speech.voices[gc]
		Save.write(kept)
		sound.play("tick")
		speech.machine(Lines.HELLO)
		dozer.wave = 1.2
	elif kept.gems >= Looks.need(k, gc):
		kept.look[k] = gc
		Save.write(kept)
		dress()
		dozer.honk()
		sound.play("horn%d" % gc if k == "horn" else "tick")
		speech.say(Looks.ALL[k][gc][0])
	else:
		sound.play("tick")
		speech.say(Lines.NEED % [Looks.need(k, gc), Looks.ALL[k][gc][1]])
	_gifts()


func dress():
	dozer.dress(kept.look)
	stage.set_style(kept.look.road)


# ---------------------------------------------------------------- a map

func _make(size_: int, hard_: bool, level_: int) -> Board:
	var b := Board.new(size_, hard_, level_)
	var r := RandomNumberGenerator.new()
	var s: String = quality.option("seed")
	if s:
		r.seed = hash([s, size_, hard_, level_])
	b.random = r.randf
	b.make()
	return b


## Making a map can take a TV a moment, so the next one is made ahead, on another thread
func _prepare(size_: int, hard_: bool, level_: int):
	var key := [size_, hard_, level_]
	if ahead.get("key") == key:
		return
	var one := {key = key, board = null}
	ahead = one
	one.task = WorkerThreadPool.add_task(func(): one.board = _make(size_, hard_, level_))
	tasks.append(one.task)


func _take(size_: int, hard_: bool, level_: int) -> Board:
	if ahead.get("key") == [size_, hard_, level_]:
		var one := ahead
		ahead = {}
		if tasks.has(one.task):
			WorkerThreadPool.wait_for_task_completion(one.task)
			tasks.erase(one.task)
		return one.board
	return _make(size_, hard_, level_)


func begin(level_ := 1):
	level = level_
	hard = kept.mode == 1
	bag = []
	new_map()
	# down from the title to where we play
	stage.frame()
	stage.cam.transform = Stage.eye(dozer.at + Vector3(1.6, 1.9, 3.4), dozer.at + Vector3(0.9, 0.3, 0.0))
	stage.lens(30.0)
	stage.see(stage.home, Stage.FOV, 0.75)


func new_map():
	quality.rest()
	board = _take(sel, hard, level)
	songs += 1
	new_turn(false)
	stage.frame()
	stage.see(stage.home, Stage.FOV)


## again: the next builder has the same map as it was, but not the power-ups
func new_turn(again: bool):
	later.clear()
	hud.stop_flying()
	_empty()
	won = false
	g = board.g.duplicate()
	stage.lay_out(board, g, hash(g))
	if again:
		bag = []
	taken = []
	hats = 3 if hard else 5
	pos = board.start
	next = -1
	edges = {}
	for u in board.ups:
		ups.append(_thing("medal:" + u[1], u[0]))
	for q in board.gems:
		gems.append(_thing("gem", q[0], q[1]))
	for i in board.sheep:
		var s := _thing("sheep", i)
		s.yaw = -PI / 2 + randf_range(-1.3, 1.3)
		sheep.append(s)
		after(1500 + randf() * 2500, _wander.bind(s))
	for i in g.size():
		if g[i] == Board.BOULDER:
			boulders[i] = _thing("boulder", i)
		elif g[i] in [Board.DRAGON, Board.LION]:
			_sleeper(i, g[i] == Board.LION)
	for i in board.port_of:
		rabbits[i] = _thing("rabbit", i)
		rabbits[i].next = stage.clock + randf() * 5.0
	dozer.show_off = null
	dozer.arms_to = 0.0
	dozer.wave = 0.0
	dozer.going = false
	dozer.look_at_us = 1.0
	dozer.posing = false
	dozer.place(stage.spot(pos), Vector2i(1, 0))
	move_t = 9.0
	show_scene("play")
	hud.show_hats(hats, hats)
	_show_bag()
	busy = false
	queued = NONE
	last_in = clock
	nags = 0
	if kept.music:
		sound.start_music(songs)
	sound.rev(true)
	after(300, func(): say("Drive to the house!", _instructions(again)))
	stage.set_meta("look", clock)


func _instructions(again: bool) -> String:
	var l := [Lines.NEXT] if again else []
	l.append(Lines.DRIVE)
	if g.has(Board.ROCK):
		l.append(Lines.ROCKS)
	var w := g.has(Board.WATER)
	var p := g.has(Board.PIT)
	if w or p:
		l.append(Lines.FALL % Lines.FALLS[2 if w and p else (0 if w else 1)])
	var d := g.has(Board.DRAGON)
	var n := g.has(Board.LION)
	if d or n:
		l.append(Lines.WAKE % Lines.WAKES[2 if d and n else (0 if d else 1)])
	if g.has(Board.BOULDER):
		l.append(Lines.PUSH)
	if sheep:
		l.append(Lines.SHEEP)
	if board.ports:
		l.append(Lines.HOLES)
	if hard:
		for i in board.walls.size():
			l.append((Lines.THEN if i else Lines.FIND) % Lines.FINDS[board.walls[i]])
	elif ups:
		l.append(Lines.BUBBLES)
	return " ".join(l)


func _thing(kind: String, i: int, colour := 0) -> Folk.Thing:
	var f := Folk.Thing.new()
	f.kind = kind
	f.i = i
	f.p = stage.spot(i)
	f.colour = colour
	f.phase = i * 1.7
	f.born = -1.0
	stage.folk.append(f)
	return f


func _sleeper(i: int, lion: bool):
	var s := Folk.Sleeper.new(lion)
	s.fx = fx
	s.position = stage.spot(i)
	s.scale = Vector3.ONE * 0.96
	add_child(s)
	sleepers[i] = s


func _empty():
	for s in sleepers.values():
		s.queue_free()
	sleepers.clear()
	stage.folk.clear()
	stage.people.clear()
	ups = []
	gems = []
	sheep = []
	boulders = {}
	rabbits = {}
	car.visible = false
	car_t = -1.0
	fx.clear()


func _show_bag():
	hud.show_bag(bag, board.ups.map(func(u): return u[1]))


# ---------------------------------------------------------------- driving

func _road(i: int) -> bool:
	return i == board.start or i == board.goal or edges.has(i)


## Is anything on this square, so that a boulder can't be pushed there?
func _taken(i: int) -> bool:
	return _road(i) or i == pos or i == next or board.port_of.has(i) or _on(sheep, i) != null or _on(ups, i) != null or _on(gems, i) != null


func _on(list: Array, i: int):
	for f in list:
		if f.i == i:
			return f
	return null


func drive(d: Vector2i):
	if busy:
		queued = d
		return
	last_in = clock
	dozer.way = d
	var c := board.at(pos) + d
	if not board.inside(c):
		return bump(d)
	var to := board.id(c)
	var t := int(g[to])
	if Board.FIX.has(t) and bag.has(Board.FIX[t]):
		if t == Board.ROCK:              # two good knocks, and it's in pieces
			busy = true
			dozer.knock(d, 0.9)
			sound.play("bump", 0.6)
			after(220, func(): dozer.knock(d, 1.1))
			after(440, func():
				use("hammer", to, d)
				busy = false
				drive(d))
			return
		use(Board.FIX[t], to, d)
		t = Board.GRASS
	var s = _on(sheep, to)
	if s != null:
		return _baa(d, s)
	if t == Board.BOULDER:
		var b := c + d
		if not board.inside(b) or not board.push_ok(g, to, board.id(b), _taken(board.id(b)), _on(sheep, board.id(b)) != null, bag):
			return bump(d)
		_push(to, board.id(b), d)
		t = Board.GRASS
	if t in [Board.ROCK, Board.FENCE]:
		return bump(d, t == Board.ROCK)
	if t == Board.GATE:
		sound.play("gateshut", 1.6)
		return bump(d)
	if t in [Board.DRAGON, Board.LION]:
		return _wake(to, d, t == Board.LION)
	busy = true
	next = to
	sound.play("move")
	fx.dust(stage.spot(pos) - Vector3(d.x, 0, d.y) * 0.35, 2, 0.8)
	move_from = _ground(pos)
	move_to = _ground(to)
	if t in [Board.WATER, Board.PIT]:
		move_to = stage.spot(to)
	move_t = 0.0
	dozer.going = true
	if not t in [Board.WATER, Board.PIT]:
		stage.lay(pos, to)
	after(MOVE * 1000, _arrive.bind(pos, to, t, d))


## Where it stands: up on a rabbits' hill, or flat on the ground
func _ground(i: int) -> Vector3:
	return stage.spot(i) + Vector3(0, 0.21 if board.port_of.has(i) else 0.0, 0)


func _arrive(from: int, to: int, t: int, d: Vector2i):
	if t in [Board.WATER, Board.PIT]:
		return _fall(t, from, to, d)
	_join(from, to)
	sound.play("tar", 1.0, randf_range(0.94, 1.06))
	pos = to
	next = -1
	if to == board.goal:
		return win()
	if board.port_of.has(to):
		return _tunnel(to, board.port_of[to])
	_grab(to)
	_free()


func _join(a: int, b: int):
	for q in [[a, b], [b, a]]:
		if not edges.has(q[0]):
			edges[q[0]] = []
		if not edges[q[0]].has(q[1]):
			edges[q[0]].append(q[1])


## Ready for the next square: one asked for meanwhile, or straight on while the arrow's held
func _free():
	busy = false
	if queued != NONE:
		var q := queued
		queued = NONE
		drive(q)
	elif _way() != NONE and clock >= due and not stuck:
		drive(_way())
	if not busy:
		dozer.going = false


## After something has gone wrong: forget what was asked for meanwhile, and wait for the arrow to be let go of
func _free_quietly(wait: bool):
	busy = false
	queued = NONE
	if wait and (_way() != NONE or finger != null):
		stuck = true
		stuck_way = _towards(finger) if finger != null else NONE


func bump(d: Vector2i, rock := false):
	busy = true
	dozer.going = false
	sound.play("bump")
	dozer.knock(d)
	if rock:
		sound.play("boing")
		say("Bonk!")
		fx.sparkles(dozer.at + Vector3(d.x, 0.4, d.y) * 0.6, 6)
	due = maxf(due, clock + 0.70)
	after(260, _free_quietly.bind(false))


## Bumping a sheep: it baas and trots off, and you stay put
func _baa(d: Vector2i, s: Folk.Thing):
	bump(d)
	say("Baa!")
	s.nod = 0.0
	after(380, _run_off.bind(s))


func _push(from: int, to: int, d: Vector2i):
	var b: Folk.Thing = boulders[from]
	var t := int(g[to])
	boulders.erase(from)
	g[from] = Board.GRASS
	b.i = to
	b.go(stage.spot(to), MOVE)
	b.set_meta("roll", d)
	sound.play("roll")
	fx.dust(stage.spot(from), 2, 0.8)
	if t == Board.GRASS:
		g[to] = Board.BOULDER
		boulders[to] = b
		stage.flatten(to)
		return
	# into a hole or the water: it fills it, and you can drive across
	g[to] = Board.GRASS
	after(MOVE * 1000, func():
		b.fall = 0.0
		sound.play("plop" if t == Board.WATER else "thud")
		if t == Board.WATER:
			fx.burst(stage.spot(to), 12, Fx.WATER)
		else:
			fx.dust(stage.spot(to), 6, 1.2)
		say("Plop!" if t == Board.WATER else "Filled!"))
	after(MOVE * 1000 + 160, func(): stage.set_down("island" if t == Board.WATER else "filled", to))


## Use a power-up that's in hand on this square, which becomes open ground
func use(k: String, to: int, d: Vector2i):
	bag.erase(k)
	_show_bag()
	hud.bag_bounce(k)
	# Hard: the bubble comes back, so a power-up spent in the wrong place can't leave you stuck
	if hard:
		for i in taken.size():
			if taken[i][1] == k:
				var u: Array = taken.pop_at(i)
				after(1500, func():
					var f := _thing("medal:" + k, u[0])
					f.born = stage.clock
					ups.append(f)
					fx.sparkles(f.p, 6))
				break
	g[to] = Board.GRASS
	say(USES[k])
	stage.mend(k, to, d)
	var p := stage.spot(to)
	match k:
		"bridge":
			sound.play("build")
			fx.sparkles(p, 6)
		"dirt":
			sound.play("dirt")
			fx.dust(p, 6, 1.2)
			fx.burst(p, 7, Fx.EARTH, 0.7)
		"key":
			sound.play("gate", 1.3)
			fx.sparkles(p, 8)
		"hammer":
			sound.play("smash")
			fx.dust(p, 7, 1.4)
			fx.burst(p, 12, [Color("a79fb9"), Color("9a91ae"), Color("c2b9d0")])


## Down one rabbit hole and up the other
func _tunnel(a: int, b: int):
	sound.play("tunnel")
	dozer.going = false
	rabbits[b].up = 0.75
	rabbits[a].up = -1.0
	rabbits[a].next = stage.clock + 5.0
	dozer.play("down")
	after(500, func():
		pos = b
		_join(a, b)
		move_t = 9.0
		dozer.place(_ground(b))
		dozer.play("up")
		fx.dust(stage.spot(b) + Vector3(0, 0.2, 0), 5, 1.0)
		after(450, _free))


# ---------------------------------------------------------------- treasure

func _grab(i: int):
	var u = _on(ups, i)
	if u != null:
		var k: String = u.kind.split(":")[1]
		ups.erase(u)
		u.gone = true
		stage.folk.erase(u)
		sound.play("got")
		fx.sparkles(u.p, 10)
		if k == "hat":
			hats += 1
			hud.show_hats(hats, 3 if hard else 5, true)
		else:
			if hard:
				taken.append([i, k])
			bag.append(k)                # it can be used at once, though the counter waits for it to land
			hud.send("medal_" + k, Color.WHITE, _seen(u.p), k, 0.8, func():
				if scene == "play":
					_show_bag()
					hud.bag_bounce(k))
		say(NAMES[k], Lines.GOT[k])
	var q = _on(gems, i)
	if q != null:
		gems.erase(q)
		q.gone = true
		stage.folk.erase(q)
		sound.play("gem")
		fx.sparkles(q.p, 6)
		hud.send("gem", Stage.GEMS[q.colour], _seen(q.p), "gems", 0.7, _gem)


func _seen(p: Vector3) -> Vector2:
	return stage.cam.unproject_position(p + Vector3(0, 0.3, 0))


## One more gem has landed in the counter. Every tenth wins the next gift, and it's put on at once.
func _gem():
	kept.gems += 1
	var n: int = kept.gems
	var gift = Looks.UNLOCK[n / 10 - 1] if n % 10 == 0 and n / 10 <= Looks.UNLOCK.size() else null
	if gift:
		kept.look[gift[0]] = gift[1]
		dress()
	Save.write(kept)
	hud.show_gems(n, true)
	if n % 10 or scene != "play":
		return
	sound.play("got")
	if gift:
		var it: Array = Looks.ALL[gift[0]][gift[1]]
		dozer.play("gift")
		fx.sparkles(dozer.at + Vector3(0, 0.5, 0), 14)
		if gift[0] == "horn":
			after(600, func(): sound.play("horn%d" % gift[1]))
		say(it[0] + "!", Lines.GIFT % [n, it[1]])
	else:
		say("%d gems!" % n, Lines.WOW % n)


# ---------------------------------------------------------------- whoops

func _lose_hat():
	hats -= 1
	hud.lose_hat(hats)
	sound.play("hatfly", 0.8)


func _fall(t: int, from: int, to: int, d: Vector2i):
	speech.hush()
	_lose_hat()
	dozer.going = false
	var p := stage.spot(to)
	if t == Board.PIT:
		sound.play("hole")
		dozer.play("hole")
		dozer.lose_hat(Vector3(0, 2.4, 0), 0.02)
		say("Whoops!")
		fx.dust(p, 5)
	else:
		sound.play("splash")
		dozer.play("sink")
		dozer.lose_hat(Vector3(0, 1.4, 0.1), -0.62)
		say("Splash!")
		fx.burst(p, 16, Fx.WATER, 1.1)
		after(330, func(): fx.burst(p, 7, Fx.WATER, 0.7))
	after(1700, func():
		if hats <= 0:
			dozer.place(_ground(from), d)
			return turn_over()
		next = -1
		dozer.place(_ground(from), d)
		dozer.play("pop")
		sound.play("pop")
		fx.dust(stage.spot(from), 4)
		if hats == 1:
			after(300, func(): sound.play("uhoh"))
		_free_quietly(true))


## Waking a sleeper: the dragon sneezes, the lion roars, and the bulldozer is blown back
func _wake(to: int, d: Vector2i, lion: bool):
	busy = true
	speech.hush()
	var home_ := _ground(pos)
	var who: Folk.Sleeper = sleepers.get(to)
	move_from = home_
	move_to = home_ + Vector3(d.x, 0, d.y) * 0.24
	move_t = 0.0
	dozer.going = true
	sound.play("move")
	after(250, func():
		dozer.going = false
		sound.play("roar" if lion else "achoo")
		say("Roar!" if lion else "Achoo!")
		if who:
			who.rouse()
		after(380, func():
			fx.dust(home_ + Vector3(d.x, 0.2, d.y) * 0.5, 8, 1.5)
			_lose_hat()
			dozer.lose_hat(Vector3(-d.x * 0.8, 3.0, -d.y * 0.8), 0.02)
			move_t = 9.0
			dozer.at = home_
			dozer.play("blown"))
		after(1500, func(): dozer.hat_free = null)
		after(1600, func():
			if who:
				who.doze())
		after(1800, func():
			if hats <= 0:
				return turn_over()
			if hats == 1:
				sound.play("uhoh")
			_free_quietly(true)))


func turn_over():
	busy = true
	won = false
	sound.stop_music()
	sound.rev(false)
	sound.play("try")
	dozer.hat_free = null
	dozer.act = ""
	dozer.show_off = -0.85
	dozer.wave = 2.4
	_finish("Great try!", "Next builder", " ".join(Lines.TRY_TAP if tapping else Lines.TRY))
	stage.clear_view(pos)
	dozer.posing = true
	var p := dozer.at
	stage.see(Stage.eye(p + Vector3(0.35, 2.5, 3.5), p + Vector3(0.05, 0.52, 0.0)), 32.0, 0.7)


# ---------------------------------------------------------------- the house

func win():
	busy = true
	won = true
	dozer.going = false
	sheep = []                           # they stay to watch
	sound.stop_music()
	sound.rev(false)
	sound.play("win")
	say("Hooray!")
	fx.confetti(Vector3.ZERO, board.cols, board.rows)
	dozer.arms_to = 1.0
	after(700, func(): sound.play("cheer", 2.6))
	for f in stage.folk:
		if f.kind == "sheep":
			_glad(f)
	for s in sleepers.values():
		after(500 + randf() * 600, s.rouse.bind(true))
	_prepare(sel, hard, level + 1)
	# the shortest way along the road, so the car skips any loops
	var prev := {board.start: -1}
	var q := [board.start]
	while q:
		var a: int = q.pop_front()
		for n in edges.get(a, []):
			if not prev.has(n):
				prev[n] = a
				q.append(n)
	var path := []
	var i: int = prev.get(board.goal, -1)      # it stops just before the bulldozer
	while i >= 0:
		path.push_front(i)
		i = prev[i]
	car_path = [[stage.spot(board.start) - Vector3(1.55, 0, 0), false]]
	for n in path.size():
		car_path.append([_ground(path[n]), n > 0 and board.port_of.get(path[n - 1], -1) == path[n]])
	var took := car_path.size() * 300.0
	after(1200, func():
		car_t = 0.0
		car.visible = true
		sound.play("horn0", 1.0, 1.12)
		after(took, _at_home))


## A sheep hops on the spot
func _glad(f: Folk.Thing):
	if scene in ["play", "end"] and won:
		f.nod = 0.0
		after(420 + randf() * 300, _glad.bind(f))


func _at_home():
	sound.play("horn0", 1.0, 1.12)
	sound.play("door")
	sound.play("cheer", 2.6)
	stage.set_meta("hop", clock)
	var where: Array = {r = [Vector3(-0.02, 0.05, 0.56), Vector3(0.36, 0, 0.50)], t = [Vector3(-0.78, 0, 0.30), Vector3(-0.46, 0, 0.66)], b = [Vector3(-0.62, 0, 0.16), Vector3(-0.84, 0, -0.30)]}[board.side]
	for n in 2:
		stage.people.append([n, stage.house_at + where[n], stage.clock + n * 0.12])
	var gift: bool = (int(kept.gems) + 2) / 10 > int(kept.gems) / 10
	for n in 2:                          # two gems, for getting there
		after(500 + n * 350, func():
			sound.play("gem")
			hud.send("gem", Stage.GEMS[n], _seen(stage.house_at + Vector3(0, 0.6, 0)), "gems", 0.9, _gem))
	after(1500, func():
		stage.clear_view(board.goal)
		dozer.posing = true
		var p := (stage.house_at + dozer.at) / 2
		# from where neither the house nor the bulldozer hides the other, and it turns round to us
		var from: Vector3 = {r = Vector3(-0.2, 2.9, 4.3), t = Vector3(-2.9, 2.7, 3.5), b = Vector3(-3.1, 3.3, 3.0)}[board.side]
		dozer.show_off = {r = -0.95, t = -2.0, b = -2.3}[board.side]
		stage.see(Stage.eye(p + from, p + Vector3(0.0, 0.42, 0.0)), 34.0, 1.5))
	after(3600 if gift else 2200, func():
		fx.confetti((stage.house_at + dozer.at) / 2, 5.0, 3.0, 3.0)
		_finish("Hooray!", "New road", "%s %s %s" % [Lines.WIN, Lines.have(kept.gems), Lines.AGAIN_TAP if tapping else Lines.AGAIN]))


func _finish(words: String, button_: String, spoken: String):
	hud.stop_flying()
	scene = "end"
	scene_at = clock
	finger = null
	which = -1
	hud.show_end(words, button_)
	speech.say(spoken)


func go_on():
	if clock - scene_at < 0.7:
		return
	sound.play("pop")
	if won:
		level += 1
		new_map()
	else:
		new_turn(true)
		stage.see(stage.home, Stage.FOV, 0.5)


# ---------------------------------------------------------------- sheep and the horn

func _sheep_ok(i: int) -> bool:
	return g[i] == Board.GRASS and not _road(i) and i != pos and i != next and not board.port_of.has(i) and _on(sheep, i) == null


func _hop(s: Folk.Thing, i: int, secs := 0.42, high := 0.22):
	var d := stage.spot(i) - stage.spot(s.i)
	s.i = i
	s.yaw = atan2(-d.z, d.x)
	s.go(stage.spot(i), secs, high)


func _wander(s: Folk.Thing):
	if scene != "play" or not sheep.has(s):
		return
	if randf() < 0.6:
		var n = board.beside(s.i).filter(_sheep_ok)
		if n:
			_hop(s, n[randi() % n.size()])
	after(2200 + randf() * 2600, _wander.bind(s))


## Up to two squares away from the bulldozer. If it's boxed in it leaps to the nearest free square instead, so a sheep can never
## leave you stuck.
func _run_off(s: Folk.Thing):
	if not sheep.has(s):
		return
	sound.play("baa")
	var further := func(a, b): return board.far(a, pos) > board.far(b, pos)
	var away := board.beside(s.i).filter(_sheep_ok)
	if away.is_empty():
		var best := -1
		var bd := 999
		for i in g.size():
			if _sheep_ok(i) and board.far(i, pos) >= 2 and board.far(i, s.i) < bd:
				bd = board.far(i, s.i)
				best = i
		if best >= 0:
			_hop(s, best, 0.7, 1.1)
		return
	away.sort_custom(further)
	_hop(s, away[0], 0.32)
	after(330, func():
		var m := board.beside(s.i).filter(_sheep_ok).filter(func(i): return board.far(i, pos) > board.far(s.i, pos))
		if m:
			m.sort_custom(further)
			_hop(s, m[0], 0.32))


func honk():
	sound.play("horn%d" % kept.look.horn)
	dozer.honk()
	last_in = clock
	var n := 0
	for s in sheep:
		if board.far(s.i, pos) <= 3:
			after(250 + n * 120, _run_off.bind(s))
			n += 1


# ---------------------------------------------------------------- controls

func _input(e: InputEvent):
	if e is InputEventKey:
		if ARROWS.has(e.keycode) and not e.echo:
			_arrow(ARROWS[e.keycode], e.pressed, false)
		if scene == "boot" or e.echo or not e.pressed:
			return
		match e.keycode:
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_used(false)
				ok()
			KEY_ESCAPE, KEY_BACKSPACE:       # Android's Back comes as a notification, below, too
				_used(false)
				back()
	elif e is InputEventJoypadButton:
		if PADS.has(e.button_index):
			_arrow(PADS[e.button_index], e.pressed, true)
		if scene == "boot" or not e.pressed:
			return
		_used(true)
		match e.button_index:
			JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_Y, JOY_BUTTON_START: ok()
			JOY_BUTTON_X: back()
	elif e is InputEventJoypadMotion:
		if e.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			_stick(e.device)
	elif scene == "boot":
		return
	elif e is InputEventScreenTouch:
		_touch(e.index, e.position, e.pressed and not e.canceled)
	elif e is InputEventScreenDrag:
		if e.index == which:
			_slide(e.position)
	elif e is InputEventMouse and e.device != InputEvent.DEVICE_ID_EMULATION:      # Godot also makes a mouse of the first finger
		_mouse(e)


func _used(pad: bool, by_finger := false):
	tapping = by_finger
	hud.using(pad, by_finger, screen.tv)


func _arrow(d: Vector2i, down: bool, pad: bool):
	held.erase(d)
	if not down:
		if _way() == NONE:
			stuck = false
		return
	held.append(d)
	if scene != "boot":
		_used(pad)
		_press(d)


## The stick is an arrow, once it's pushed far enough
func _stick(device: int):
	var s := Vector2(Input.get_joy_axis(device, JOY_AXIS_LEFT_X), Input.get_joy_axis(device, JOY_AXIS_LEFT_Y))
	var d := NONE
	if maxf(absf(s.x), absf(s.y)) > (0.35 if stick != NONE else 0.55):
		d = Vector2i(int(signf(s.x)), 0) if absf(s.x) > absf(s.y) else Vector2i(0, int(signf(s.y)))
	if d == stick:
		return
	stick = d
	if d == NONE:
		if _way() == NONE:
			stuck = false
	elif scene != "boot":
		_used(true)
		_press(d)


## Which way is being held, if any
func _way() -> Vector2i:
	if held:
		return held[-1]
	return stick


func _press(d: Vector2i):
	due = clock + HOLD
	stuck = false
	match scene:
		"title":
			if d.y:
				if (d.y > 0) != (row == 1):
					row = 1 if d.y > 0 else 0
					if row:
						over(kept.mode)
					else:
						pick(sel)
			elif row:
				over(button + d.x)
			else:
				pick(sel + d.x)
		"garage":
			if d.y:
				garage_row(gr + d.y)
			else:
				garage_gift(gr, gc + d.x)
		"play":
			last_in = clock
			drive(d)


func ok():
	# not just after the screen changes, so that an eager second press doesn't undo it
	if clock - scene_at < 0.4:
		return
	match scene:
		"title":
			if row and button == 2:
				toggle_music()
			elif row and button == 3:
				garage()
			else:
				begin()
		"garage": home()
		"play":
			if not busy:
				honk()
		"end": go_on()


func back():
	if scene == "title":
		get_tree().quit()
	else:
		home()


func _mouse(e: InputEventMouse):
	if Input.mouse_mode == Input.MOUSE_MODE_HIDDEN and (e is InputEventMouseButton or e.relative.length() > 2.0):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if e is InputEventMouseMotion:
		if which == MOUSE:
			_slide(e.position)
	elif e.button_index == MOUSE_BUTTON_LEFT:
		_touch(MOUSE, e.position, e.pressed)


const MOUSE := 99

func _slide(at: Vector2):
	if finger == null:
		return
	finger = at
	if stuck and not _towards(at) in [NONE, stuck_way]:
		stuck = false


## Buttons work as you'd expect. On the board, tap to drive that way, hold to keep going, slide to change direction, and tap the
## bulldozer to honk. The latest finger to go down is the one that counts, so a palm that's already resting on the screen does
## no harm, and when that finger goes up the bulldozer stops. A hand holding the phone may also touch the very edge: that
## never takes over from a finger that's driving.
func _touch(id: int, at: Vector2, down: bool):
	if not down:
		if id == which:
			finger = null
			which = -1
			stuck = false
		return
	var by_finger := id != MOUSE
	if by_finger and finger != null and scene == "play" and not screen.safe.has_point(at) and hud.hit(at).is_empty():
		return
	_used(false, by_finger)
	var on: Array = hud.hit(at)
	var what: String = on[0] if on else ""
	# not just after the screen changes, so that an eager second tap doesn't press what has just appeared
	if scene != "play" and clock - scene_at < 0.4:
		return
	if what == "back":
		back()
		return
	match scene:
		"title":
			if what == "size":
				row = 0
				pick(on[1], false)
				begin()
			elif what == "mode":
				row = 1
				over(on[1], on[1] < 2)
				if on[1] == 2:
					toggle_music()
				elif on[1] == 3:
					garage()
		"garage":
			if what == "done":
				home()
			elif what == "gift":
				garage_gift(on[1], on[2])
		"play":
			last_in = clock
			finger = at
			which = id
			stuck = false
			due = clock + HOLD
			var d := _towards(at)
			if d != NONE:
				drive(d)
			elif not busy:
				honk()
		"end": go_on()


## Which way a point on the screen is from the bulldozer, or neither if it's on it
func _towards(p: Vector2) -> Vector2i:
	var q := stage.under(p) - stage.spot(pos if next < 0 else next)
	if maxf(absf(q.x), absf(q.z)) < 0.5:
		return NONE
	return Vector2i(int(signf(q.x)), 0) if absf(q.x) > absf(q.z) else Vector2i(0, int(signf(q.z)))


func _exit_tree():
	Save.finish()


func _notification(what):
	if what == NOTIFICATION_APPLICATION_PAUSED:
		Save.finish()                    # the TV may close it at any time from here on
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if scene != "boot":
			back()
	elif what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		held.clear()                     # let go of everything, so it doesn't drive on by itself
		stick = NONE
		finger = null
		which = -1
		stuck = false
		queued = NONE
		if what == NOTIFICATION_APPLICATION_PAUSED and sound:
			get_tree().paused = true     # a phone may keep drawing for a while after it's been put away
			sound.hush()
			speech.hush()
	elif what == NOTIFICATION_APPLICATION_RESUMED and sound:
		get_tree().paused = false
		if scene == "play" and not won:
			last_in = clock
			if kept.music:
				sound.start_music(songs)
			sound.rev(true)
	elif what == NOTIFICATION_PREDELETE:
		for t in tasks:
			WorkerThreadPool.wait_for_task_completion(t)


# ---------------------------------------------------------------- every frame

func _process(real: float):
	clock += minf(real, 0.25)
	var dt := minf(real, 0.05)
	var i := 0
	while i < tasks.size():
		if WorkerThreadPool.is_task_completed(tasks[i]):
			WorkerThreadPool.wait_for_task_completion(tasks[i])
			tasks.remove_at(i)
		else:
			i += 1
	if move_t < MOVE:
		move_t += minf(real, 0.25)
		dozer.at = move_from.lerp(move_to, clampf(move_t / MOVE, 0.0, 1.0))
	_run_later()
	if clock >= due and not stuck:
		if scene == "garage" and _way() != NONE:
			due = clock + AGAIN
			if _way().y:
				garage_row(gr + _way().y)
			else:
				garage_gift(gr, gc + _way().x)
		elif scene == "play" and not busy:
			if _way() != NONE:
				drive(_way())
			elif finger != null and _towards(finger) != NONE:
				drive(_towards(finger))
	if scene == "play" and not won:
		sound.rev(true, dozer.going)
		if speech.left() > 0.0:          # not in the middle of the talking, nor straight after it
			last_in = maxf(last_in, clock - 5.0)
		if not busy and nags < 2 and clock - last_in > 15.0:
			nags += 1
			last_in = clock
			say("Drive to the house!", Lines.NAG_TAP if tapping else Lines.NAG)
			stage.set_meta("look", clock)
	for b in boulders.values():
		_rolling(b)
	for f in stage.folk:
		if f.kind == "boulder" and f.fall >= 0.0:
			_rolling(f)
	_house(dt)
	if car_t >= 0.0:
		_car(dt)


func _rolling(b: Folk.Thing):
	if b.t <= b.dur + 0.1 and b.has_meta("roll"):
		var d: Vector2i = b.get_meta("roll")
		var k := clampf(b.t / b.dur, 0.0, 1.0)
		if not b.has_meta("was") or b.get_meta("was")[0] != b.i:
			b.set_meta("was", [b.i, b.basis])
		b.basis = Basis(Vector3(d.y, 0, -d.x), k * k * (3.0 - 2.0 * k) * 2.77) * b.get_meta("was")[1]


## The house wiggles to say "over here", hops when they come home, and always has a fire lit
func _house(dt: float):
	if stage.workshop.visible:
		return
	var a: float = clock - stage.get_meta("look", -9.0)
	var h: float = clock - stage.get_meta("hop", -9.0)
	var k: float = stage.house.get_meta("k", 1.0)
	var lean := 0.0
	var tall := 1.0
	var up := 0.0
	if a < 1.6:
		lean = sin(a * 15.0) * 0.07 * (1.0 - a / 1.6)
		tall = 1.0 + 0.10 * sin(a / 1.6 * PI)
	if h < 1.8:
		up = absf(sin(h * 7.0)) * 0.16 * (1.0 - h / 1.8)
		tall = 1.0 + 0.06 * cos(h * 14.0) * (1.0 - h / 1.8)
	stage.house.transform = Transform3D(Basis(Vector3.BACK, lean) * Basis.from_scale(Vector3(1.0 / tall, tall, 1.0 / tall) * 0.01 * k), stage.house_at + Vector3(0, up, 0))
	smoke_at -= dt
	if smoke_at < 0.0 and scene != "boot":
		smoke_at = 0.7
		var s = fx._add("puff", stage.house_at + Vector3(0.24, 1.06, -0.16) * k, Vector3(0.10, 0.30, -0.06), 2.0, 0.075, Color("efe6d2"))
		s.grow = 2.0


## Along the finished road: straight through each square, round the corners, and skipping over the rabbits' tunnels
func _car(dt: float):
	car_t += dt / 0.3
	var last := car_path.size() - 1
	var u := minf(car_t, last)
	var i := mini(int(round(u)), last)
	var here: Vector3 = car_path[i][0]
	var a: Vector3 = here if i == 0 or car_path[i][1] else (car_path[i - 1][0] + here) / 2.0
	var b: Vector3 = here if i == last or car_path[i + 1][1] else (here + car_path[i + 1][0]) / 2.0
	var f := clampf(u - i + 0.5, 0.0, 1.0)
	if i == 0:
		f = clampf((u - i) * 2.0, 0.0, 1.0)
	elif i == last:
		f = clampf((u - i + 0.5) * 2.0, 0.0, 1.0)
	var p: Vector3 = a.lerp(here, f).lerp(here.lerp(b, f), f)
	var d: Vector3 = (here - a).lerp(b - here, f)
	if i == 0:
		p = here.lerp(b, f)
		d = b - here
	elif i == last:
		p = a.lerp(here, f)
		d = here - a
	if d.length() > 0.01:
		var yaw := atan2(-d.z, d.x)
		car.rotation.y = yaw if car_t < 0.1 else lerp_angle(car.rotation.y, yaw, 1.0 - exp(-dt * 18.0))
	var down := 1.0                      # into a rabbit hole and out again
	if i < last and car_path[i + 1][1] and f > 0.5:
		down = 1.0 - (f - 0.5) * 2.0
	if car_path[i][1] and f < 0.5:
		down = minf(down, f * 2.0)
	car.scale = Vector3.ONE * 0.92 * maxf(0.001, down)
	car.position = p + Vector3(0, 0.055, 0)
