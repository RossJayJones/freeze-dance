extends Node3D
## Freeze dance, or musical statues. Pick a dancer and copy the moves; when the music stops, everybody freezes. In DJ mode the
## child stops the music, and in exercise mode the dancer leads ten exercises and counts them. There's no way to lose.
##
## The dancing follows the music as it's heard (sound.gd, beat), never a clock of its own.

const Dancer := preload("res://scripts/dancer.gd")
const Dancers := preload("res://scripts/who.gd")
const Moves := preload("res://scripts/moves.gd")
const Lines := preload("res://scripts/lines.gd")
const Stage := preload("res://scripts/stage.gd")
const Store := preload("res://scripts/store.gd")
const Hud := preload("res://scripts/hud.gd")
const Fx := preload("res://scripts/fx.gd")
const Away := preload("res://scripts/away.gd")
const Shape := preload("res://scripts/screen.gd")
const Quality := preload("res://scripts/quality.gd")
const Save := preload("res://scripts/save.gd")
const Songs := preload("res://scripts/songs.gd")
const Sound := preload("res://scripts/sound.gd")
const Speech := preload("res://scripts/speech.gd")

const ROUNDS := 7
const PICK_X := [-2.46, -0.82, 0.82, 2.46]
const PICK_MOVES := ["wiggle", "stomp", "groove", "wave"]        # what each does when it's chosen
const MODE_X := [-1.95, 0.0, 1.95]
const HINTS := ["", "Press OK to freeze everyone", "Press OK to dance again", "Grown-ups: press OK if you saw someone wobble", "Copy %s!", "Have a little rest",
	"Press OK to play again"]
const HINTS_TAP := ["", "Tap to freeze everyone", "Tap to dance again", "Grown-ups: tap if you saw someone wobble", "Copy %s!", "Have a little rest",
	"Tap to play again"]                 # with a finger, nothing mentions OK or the arrows
const TIPS := ["The music stops by itself. Freeze when it does!", "DJ: press OK to freeze everyone, OK again to dance.", "Copy along: jumps, stretches and more."]
const TIPS_TAP := ["The music stops by itself. Freeze when it does!", "DJ: tap to freeze everyone, tap again to dance.", "Copy along: jumps, stretches and more."]

var scene := "boot"                      # boot, pick, mode, dance, freeze, ex, rest, bow, sleep
var scene_at := 0.0
var clock := 0.0
var later := []                          # [when, what to do]: all forgotten when the scene changes
var app: Object                          # on the TV, the Android app itself (android-tv/GodotApp.java)

var sel := 0
var row := 0                             # on the first screen: 0 the dancers, 1 the music
var ours := false                        # our music, rather than the party tunes
var mode := 0                            # 0 freeze dance, 1 DJ, 2 exercise
var round_n := 0
var move: Dictionary = Moves.DANCES[0]
var statue: Dictionary = Moves.STATUES[0]
var ex: Dictionary = Moves.EXERCISES[0]
var bags := {}
var counted := 0                         # exercise: how many have been counted, and the beat the first one lands on
var first_beat := 0.0
var resting := false
var own_beat := 0.0                      # the beat when their own songs play: nobody knows their tempo, so it's the dancer's
var last_beat := 0.0
var lead := 0.02                         # what's drawn now is seen a frame or two later, so it's drawn that much ahead
var started := false                     # has the tune been started this game?

var dancers := []
var hero: Node3D
var stage: Node3D
var fx: Node3D
var hud: CanvasLayer
var sound: Node
var songs: Node
var speech: Node
var quality: Node
var screen: Node                         # its shape, and whether it's a TV or in the hand
var away: CanvasLayer
var tapping := false                     # playing with a finger
var hint_n := 0
var desk: MeshInstance3D
var knob: MeshInstance3D
var watch: MeshInstance3D
var hand: MeshInstance3D
var pillow: MeshInstance3D
var block := MeshInstance3D.new()
var block_mat := ShaderMaterial.new()
var pressed_t := 9.0                     # since the DJ's button went down
var cam := Camera3D.new()
var eye := Vector3(0, 1.4, 8)
var look := Vector3(0, 1, 0)
var push := 0.0                          # a small push in as everybody freezes
var jolt := 0.0
var stick_dir := ""


func _ready():
	randomize()
	if OS.has_feature("android"):
		app = Engine.get_singleton("AndroidRuntime").getActivity()
	elif Engine.has_meta("stand_in"):    # test/tv.gd
		app = Engine.get_meta("stand_in")
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	if app.calm() if app else DisplayServer.accessibility_should_reduce_animation() == 1:
		Dancer.calm = 0.45
	quality = Quality.new()
	quality.app = app
	quality.game = self
	screen = Shape.new()
	screen.app = app
	screen.opt = quality.opt
	add_child(screen)
	tapping = screen.hand
	_lens()
	cam.near = 0.4
	cam.far = 40
	add_child(cam)
	cam.current = true
	stage = Stage.new()
	add_child(stage)
	for id in Dancers.ORDER:
		var d := Dancer.new(id)
		add_child(d)
		dancers.append(d)
	desk = Stage.thing("desk", "props", "desk")
	knob = Stage.thing("knob", "props", "knob")
	watch = Stage.thing("watch", "props", "watch")
	hand = Stage.thing("hand", "props", "hand")
	pillow = Stage.thing("pillow", "props", "pillow")
	add_child(desk)
	desk.add_child(knob)
	add_child(watch)
	watch.add_child(hand)
	hand.position = Vector3(0, 0.80, 0.148)
	add_child(pillow)
	block.mesh = Store.thing("block", Store.maker("props", "block"))
	block_mat.shader = load("res://shaders/block.gdshader")
	block_mat.render_priority = 2
	block.material_override = block_mat
	block.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	block.visible = false
	add_child(block)
	fx = Fx.new()
	add_child(fx)
	sound = Sound.new()
	sound.app = app
	add_child(sound)
	songs = Songs.new()
	songs.app = app
	add_child(songs)
	songs.changed.connect(_new_songs)
	songs.broken.connect(_bad_songs)
	songs.copying.connect(func(): hud.msg.text = "Fetching your songs…")
	songs.closed.connect(_no_songs)
	speech = Speech.new()
	speech.app = app
	add_child(speech)
	speech.spoke.connect(_talking)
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
	hud.finger = tapping
	add_child(hud)
	var s := Save.read()
	sel = s.dancer
	ours = s.ours
	hero = dancers[sel]
	add_child(quality)
	home(false)
	scene = "boot"
	_camera(9.0)
	screen.changed.connect(_shape)
	away = Away.new()
	away.game = self
	add_child(away)


## The middle of the picture is the same on any shape of screen: a wide one shows more at the sides, a squarer one above and below
func _lens():
	cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(15.0)) * screen.spread))


## The window has another shape, or the phone is the other way up
func _shape():
	_lens()
	hud.arrange()
	_stand()


func _stand():
	if scene in ["boot", "pick"]:
		_tell_pick()
		hud.stand(hud.names, PICK_X.map(func(x): return cam.unproject_position(Vector3(x, 0, 0.2)).x))
	elif scene == "mode":
		hud.choose_mode(mode, (TIPS_TAP if tapping else TIPS)[mode])
		hud.stand(hud.plates, MODE_X.map(func(x): return cam.unproject_position(Vector3(x, 0, 0.2)).x))


## What was used last: a controller, a finger, or something else. The words on the screen follow.
func _used(pad: bool, by_finger := false):
	var new := tapping != by_finger
	tapping = by_finger
	hud.using(pad, by_finger)
	if new:
		_hint(hint_n)
		if scene == "pick":
			_tell_pick()
		elif scene == "mode":
			hud.mode_tip.text = (TIPS_TAP if tapping else TIPS)[mode]


func _hint(i: int):
	hint_n = i
	var words: String = (HINTS_TAP if tapping else HINTS)[i]
	hud.hint.text = words % hero.who.name if words.contains("%s") else words


func _talking(secs: float):
	sound.duck = secs
	songs.duck = secs


# ---------------------------------------------------------------- start-up

## Draw everything there is once, out of sight behind the intro, so that nothing has to be got ready in the middle of a
## dance: the TV takes a second over each new shader. The game stands still meanwhile, or it would put things away again
## before they were ever drawn. test/first.gd checks that nothing is left over.
func warm():
	set_process(false)
	var big := "Wobble!Next: You did it! Take a bow!Good night, Phew! Rest time, "
	for m in Moves.DANCES + Moves.STATUES + Moves.EXERCISES:
		big += m.say
	for p in Lines.PRAISE:
		big += p
	for d in dancers:
		big += d.who.name
	hud.warm(true, big, "".join(HINTS + HINTS_TAP) + "BiscuitStomperBeepPip")
	stage.ice = 0.5
	stage.night = 0.5
	stage.drop = 1.0
	stage.step(0.0, 0.0, 0.0, _top(0.6))
	for o in [desk, watch, pillow, block]:
		o.visible = true
	pillow.position = Vector3(0, 0, 1)
	block.position = Vector3(0, 0, 0.5)
	block_mat.set_shader_parameter("shown", 0.5)
	for d in dancers:
		d.twin.visible = quality.now.mirror > 0
		d.dark.visible = quality.now.shadow > 0
		d.frost = 0.5
		d.step(0.0, 0.0)
	fx.puffs(Vector3(0, 0.5, 0), 2)
	fx.sparkles(Vector3(0, 1, 0), 2)
	fx.chips(Vector3(0, 1, 0), 2)
	fx.confetti(true)
	fx._process(0.0)
	for f in 2:
		await RenderingServer.frame_post_draw
	if quality.steps:                    # it may go down to these in the middle of a game
		var was: String = quality.level
		for l in ["low", "medium"]:
			quality.use(l)
			await RenderingServer.frame_post_draw
		quality.use(was)
	hud.warm(false)
	for s in ["mode", "play", "pick"]:   # the scenery needs no drawing again for these
		visible = false
		hud.show_only(s)
		await RenderingServer.frame_post_draw
	visible = true
	sound.music.volume_db = -80         # and hear nothing, once: the first sound of all is slow to start
	sound.music.stream = sound.stream(Dancers.ORDER[sel])
	sound.music.play()
	for p in sound.players:
		p.stream = sound.all.tick
		p.volume_db = -80
		p.play()
	await RenderingServer.frame_post_draw
	sound.hush()
	sound.music.stop()
	fx.clear()
	stage.ice = 0.0
	stage.night = 0.0
	stage.drop = 0.0
	stage.drop_v = 0.0
	home(false)
	quality.dress()
	scene = "boot"
	set_process(true)
	await RenderingServer.frame_post_draw


## While the intro covers everything there's no need to draw it
func show_behind(on: bool):
	visible = on
	hud.visible = on


## The intro has finished
func start():
	scene = "pick"
	scene_at = clock


# ---------------------------------------------------------------- time

func after(secs: float, what: Callable):
	later.append([clock + secs, what])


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


## One of a list, all of them used before any comes again
func draw(from: Array, bag: String) -> Dictionary:
	if bags.get(bag, []).is_empty():
		bags[bag] = from.duplicate()
		bags[bag].shuffle()
	return bags[bag].pop_back()


func beat() -> float:
	return own_beat if _own() else sound.beat(lead)


func _own() -> bool:
	return ours and not songs.files.is_empty()


# ---------------------------------------------------------------- the screens

func show_scene(s: String):
	later.clear()
	scene = s
	scene_at = clock
	hud.show_only("pick" if s == "pick" else ("mode" if s == "mode" else "play"))
	hud.count("")
	hud.snore(Vector2.ZERO, false)
	if s == "pick":
		hud.msg.text = ""


## Everything quiet and warm again
func _still():
	sound.stop()
	songs.stop()
	stage.ice_to = 0.0
	stage.night_to = 0.0
	block.visible = false
	desk.visible = false
	watch.visible = false
	pillow.visible = false
	push = 0.0
	fx.clear()


## The first screen: choose a dancer, and the music
func home(sound_too := true):
	_still()
	sound.hush()
	speech.hush()
	show_scene("pick")
	row = 0
	for i in 4:
		var d: Node3D = dancers[i]
		d.visible = true
		d.settle("breathe")
		d.rotation = Vector3.ZERO
		d.scale = Vector3.ONE
		d.position = Vector3(PICK_X[i], 0, 0)
	choose(sel, false)
	if not sound_too:
		stage.colour(Color(hero.who.stage), true)
	_camera(9.0)
	_stand()


func choose(i: int, speak := true):
	sel = posmod(i, 4)
	hero = dancers[sel]
	for k in 4:
		var on: bool = k == sel
		dancers[k].dim_to = 0.0 if on else 0.55
		dancers[k].go(PICK_MOVES[k] if on else "breathe", 0.35)
	stage.colour(Color(hero.who.stage))
	stage.light(Vector3(PICK_X[sel], 0, 0.45), 0.95)
	_tell_pick()
	Save.write(sel, ours)
	quality.dress()
	if speak:
		sound.play("tick")
		speech.say(Lines.who(hero.id))


func _tell_pick():
	hud.choose(sel, row, int(ours), songs.files.size(), can_add())


func can_add() -> bool:
	return songs.possible()


## Choosing a tile is choosing the music. "Our music" with no songs in it yet plays the party tunes.
func pick_tune(i: int, speak := true):
	ours = i == 1 and (can_add() or songs.files.size() > 0)
	hud.msg.text = ""
	if ours and tapping:
		hud.msg.text = "Tap again to change the songs" if songs.files.size() else "Grown-ups: tap again to add music"
	_tell_pick()
	Save.write(sel, ours)
	if speak:
		sound.play("tick")
		speech.say(Lines.PARTY if not ours else (Lines.OURS if songs.files.size() else (Lines.ADD_TAP if tapping else Lines.ADD)))


func _new_songs():
	hud.msg.text = ""
	ours = true
	scene_at = clock
	_tell_pick()
	Save.write(sel, ours)
	sound.play("win")


## The picker went away with nothing chosen
func _no_songs():
	scene_at = clock
	if scene == "pick" and tapping:
		hud.msg.text = ""
		if songs.files.is_empty():
			pick_tune(0, false)


func _bad_songs():
	if scene == "pick":
		hud.msg.text = "Those files would not play. Try others."
		scene_at = clock
		_tell_pick()
	elif scene in ["dance", "ex", "rest"]:
		started = false
		_music()                         # the dancer's tune takes over
		if scene == "ex":
			_line_up()


func _add_songs():
	if can_add():
		songs.pick()


func modes():
	_still()
	show_scene("mode")
	for d in dancers:
		d.visible = d == hero
	hero.position = Vector3(MODE_X[0], 0, 0)
	hero.dim_to = 0.0
	hero.settle("groove")
	desk.visible = true
	watch.visible = true
	desk.rotation = Vector3.ZERO
	desk.position = Vector3(MODE_X[1], 0, 0)
	watch.position = Vector3(MODE_X[2], 0, 0)
	set_mode(0, false)
	_camera(9.0)
	_stand()
	speech.say(Lines.WHAT)


func set_mode(i: int, speak := true):
	mode = clampi(i, 0, 2)
	hud.choose_mode(mode, (TIPS_TAP if tapping else TIPS)[mode])
	hero.go(["groove", "star", "jacks"][mode], 0.3)
	stage.light(Vector3(MODE_X[mode], 0, 0.1), 1.0)
	if speak:
		sound.play("tick")
		speech.say(Lines.MODES[mode])


func begin():
	round_n = 0
	bags.clear()
	started = false
	watch.visible = false
	for d in dancers:
		d.visible = d == hero
	hero.position = Vector3.ZERO
	hero.dim_to = 0.0
	hero.settle("breathe")
	desk.visible = mode == 1
	desk.position = Vector3(1.75, 0, 0.55)
	desk.rotation.y = -0.25
	stage.light(Vector3.ZERO, 1.25)
	hud.row_of_stars(Moves.EXERCISES.size() if mode == 2 else ROUNDS)
	if mode == 2:
		_music()
		exercise()
	else:
		dance()


func _music():
	if _own():
		own_beat = 0.0
		songs.start(0.5 if mode == 2 else 1.0)
	else:
		sound.start(hero.id, 0.55 if mode == 2 else 1.0, not started)
	started = true
	last_beat = beat()


# ---------------------------------------------------------------- dancing and freezing

func dance():
	show_scene("dance")
	stage.ice_to = 0.0
	hero.thaw()
	hud.light_stars(round_n)
	move = draw(Moves.DANCES, "dances") if round_n else Moves.DANCES[0]
	hero.go(move.f, 0.28)
	hud.say(move.say)
	speech.say(move.say)
	_hint(1 if mode == 1 else 0)
	_music()
	if mode == 1:
		return
	var long := 5.5 + randf() * 6.0
	if round_n > 2 and randf() < 0.45:
		after(long * 0.55, func():
			sound.dip()
			songs.dip())
	if long > 8.5:
		after(long * 0.5, func():
			move = draw(Moves.DANCES, "dances")
			hero.go(move.f, 0.3)
			hud.say(move.say)
			speech.say(move.say))
	after(long, freeze)


## The music stops dead, and everything with it
func freeze():
	sound.stop()
	songs.stop()
	statue = draw(Moves.STATUES, "statues") if round_n else Moves.STATUES[0]
	speech.say(statue.say)
	sound.play("ice")
	show_scene("freeze")
	hero.freeze(statue.f)
	stage.ice_to = 1.0
	push = 1.0
	hud.say(statue.say, true)
	fx.chips(Vector3(0, hero.who.size * 0.5, 0), 9, 0.7)
	if mode == 1:
		_hint(2)
	else:
		_hint(3)
		after(4.6 + randf() * 2.0, thaw)
	after(1.5, quality.rest)


func thaw():
	round_n += 1
	sound.play("thaw")
	fx.chips(Vector3(0, hero.who.size * 0.5, 0.1), 22)
	push = 0.0
	if round_n >= ROUNDS:
		finale()
	else:
		dance()


## A grown-up saw somebody move: the dancer wobbles and falls over too, giggling, then stands still again
func wobble():
	if hero.wobble > 0.0:
		return
	later.clear()
	hero.still = 0.0
	hero.wobble = 2.3
	hero.thaw()
	sound.play("giggle")
	hud.say("Wobble!")
	after(1.05, func():
		sound.play("bump")
		fx.puffs(Vector3(0.1, 0, 0.2), 6, 1.3))
	after(2.4, func():
		hud.say(statue.say, true)
		hero.frost_to = 1.0
		after(2.6, thaw))


# ---------------------------------------------------------------- exercises

func exercise():
	show_scene("ex")
	hud.light_stars(round_n)
	ex = Moves.EXERCISES[round_n]
	hero.go(ex.f, 0.3)
	hud.say(ex.say + "!")
	_hint(4)
	speech.say(Lines.exercise(ex))
	_line_up()


## The counting lands on the beat where each one ends, starting a couple of beats after the dancer does
func _line_up():
	counted = 0
	resting = false
	first_beat = ceilf((beat() + 2.0) / ex.per) * ex.per


func _count(b: float):
	while counted < ex.reps and b >= first_beat + counted * ex.per:
		counted += 1
		hud.count(str(counted))
		speech.say(Lines.COUNT[counted - 1])
	if counted >= ex.reps and not resting:
		resting = true
		after(0.7, rest)


func rest():
	round_n += 1
	if round_n >= Moves.EXERCISES.size():
		finale()
		return
	show_scene("rest")
	hud.light_stars(round_n)
	hero.go("puffed", 0.4)
	sound.play("tick")
	var p: String = Lines.PRAISE[randi() % Lines.PRAISE.size()]
	hud.say(p)
	speech.say(p)
	fx.sparkles(Vector3(0, hero.who.size * 0.55, 0), 12)
	_hint(5)
	after(1.4, func():
		hud.say("Next: " + Moves.EXERCISES[round_n].say)
		speech.say(Lines.after_that(Moves.EXERCISES[round_n])))
	after(1.0, quality.rest)
	after(4.8, exercise)


# ---------------------------------------------------------------- the end

func finale():
	_still()
	show_scene("bow")
	hero.thaw()
	hud.light_stars(round_n)
	_hint(0)
	sound.play("win")
	hud.say("You did it! Take a bow!")
	speech.say(Lines.BOW)
	fx.confetti()
	stage.light(Vector3.ZERO, 2.6)
	var side := 0
	for d in dancers:                    # the others run on to bow too
		if d == hero:
			d.go("cheer", 0.2)
			continue
		var x: float = [-1.55, 1.55, 2.75][side]
		d.visible = true
		d.dim = 0.0
		d.dim_to = 0.0
		d.settle("run")
		var z := -0.55 - 0.25 * float(side == 2)
		d.position = Vector3(signf(x) * maxf(absf(x) + 2.6, _side(z) + 0.5), 0, z)
		d.set_meta("to", x)
		side += 1
	quality.dress()
	after(5.7, func():
		for d in dancers:
			if d != hero:
				d.set_meta("to", maxf(5.2, _side(d.position.z) + 0.6) * signf(d.position.x)))
	after(6.5, sleep)


func sleep():
	show_scene("sleep")
	stage.night_to = 1.0
	stage.light(Vector3(0, 0, 0.1), 1.35, 0.8)
	hero.go("asleep", 0.9)
	pillow.visible = true
	pillow.scale = Vector3.ONE * 0.01
	sound.play("sleep")
	hud.say("Good night, %s" % hero.who.name if mode != 2 else "Phew! Rest time, %s" % hero.who.name)
	speech.say((Lines.PHEW if mode == 2 else Lines.NIGHT) % hero.who.name)
	_hint(6)


# ---------------------------------------------------------------- the controls

## OK does one thing on each screen. Not just after the screen changes, so that an eager second press doesn't undo it.
func ok():
	var t := clock - scene_at
	match scene:
		"pick":
			if t < 0.35 or songs.picking:
				return
			if row == 1 and ours and can_add():
				_add_songs()
			else:
				modes()
		"mode":
			if t > 0.35:
				begin()
		"dance":
			if mode == 1 and t > 0.7:
				_press()
				freeze()
		"freeze":
			if t > 0.7:
				if mode == 1:
					_press()
					thaw()
				else:
					wobble()
		"sleep":
			if t > 1.5:
				home()


func _press():
	pressed_t = 0.0
	sound.play("press")


## Back goes to the first screen from anywhere, and from there it leaves the game
func back():
	if scene == "boot":
		return
	if songs.picking and not app:
		return
	if scene == "pick":
		sound.hush()
		songs.stop()
		get_tree().quit()
	else:
		home()


## dx, dy: -1, 0 or 1
func arrow(dx: int, dy: int):
	if songs.picking:
		return
	if scene == "pick":
		if dx:
			if row == 1:
				if can_add() or songs.files.size():
					pick_tune(1 - int(ours))
			else:
				choose(sel + dx)
		elif dy < 0 and row == 1:
			row = 0
			_tell_pick()
			sound.play("tick")
			speech.say(Lines.who(hero.id))
		elif dy > 0 and row == 0:
			row = 1
			pick_tune(int(ours))
	elif scene == "mode" and dx:
		set_mode(mode + dx)


func _input(e: InputEvent):
	if e is InputEventKey:
		if scene == "boot" or e.echo or not e.pressed:
			return
		match e.keycode:
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_used(false)
				ok()
			KEY_ESCAPE, KEY_BACKSPACE:   # Android's Back comes as a notification, below, too
				_used(false)
				back()
			KEY_LEFT: _arrow_key(-1, 0, false)
			KEY_RIGHT: _arrow_key(1, 0, false)
			KEY_UP: _arrow_key(0, -1, false)
			KEY_DOWN: _arrow_key(0, 1, false)
	elif e is InputEventJoypadButton:
		if scene == "boot" or not e.pressed:
			return
		_used(true)
		match e.button_index:
			JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_Y, JOY_BUTTON_START: ok()
			JOY_BUTTON_X: back()
			JOY_BUTTON_DPAD_LEFT: _arrow_key(-1, 0, true)
			JOY_BUTTON_DPAD_RIGHT: _arrow_key(1, 0, true)
			JOY_BUTTON_DPAD_UP: _arrow_key(0, -1, true)
			JOY_BUTTON_DPAD_DOWN: _arrow_key(0, 1, true)
	elif e is InputEventJoypadMotion:
		if e.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			_stick(e)
	elif scene == "boot":
		return
	elif e is InputEventScreenTouch:
		if e.pressed and not e.canceled:
			_press_at(e.position, true)
	elif e is InputEventMouse and e.device != InputEvent.DEVICE_ID_EMULATION:      # Godot also makes a mouse of the first finger
		if Input.mouse_mode == Input.MOUSE_MODE_HIDDEN and (e is InputEventMouseButton or e.relative.length() > 2.0):
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_press_at(e.position, false)


func _arrow_key(dx: int, dy: int, pad: bool):
	_used(pad)
	arrow(dx, dy)

var _axes := Vector2.ZERO


## Pushing the stick one way works like an arrow, once a push
func _stick(e: InputEventJoypadMotion):
	if e.axis == JOY_AXIS_LEFT_X:
		_axes.x = e.axis_value
	else:
		_axes.y = e.axis_value
	var w := ""
	if maxf(absf(_axes.x), absf(_axes.y)) > (0.35 if stick_dir else 0.5):
		w = ("R" if _axes.x > 0 else "L") if absf(_axes.x) > absf(_axes.y) else ("D" if _axes.y > 0 else "U")
	if w != stick_dir:
		stick_dir = w
		if w and scene != "boot":
			_arrow_key(int(w == "R") - int(w == "L"), int(w == "D") - int(w == "U"), true)


## Buttons work as you'd expect. Anywhere else is OK while playing. Everything happens as a finger goes down, and nothing waits for
## it to come up, so a finger that slides away, a second one or a resting palm can't leave anything stuck.
func _press_at(at: Vector2, by_finger: bool):
	if songs.picking:
		return
	var on: String = hud.hit(at)
	if by_finger and on.is_empty() and not screen.safe.has_point(at):
		return                           # the hand that holds the phone, or a swipe that means Back
	_used(false, by_finger)
	if on == "back":
		back()
	elif clock - scene_at < 0.35:
		return
	elif scene == "pick":
		if on.begins_with("who"):
			row = 0
			choose(int(on[3]), false)
			modes()
		elif on.begins_with("tune"):
			var again: bool = row == 1 and ours and on == "tune1"
			row = 1
			if again or (on == "tune1" and not by_finger):      # a finger has to ask twice before it leaves the game for the device's files
				pick_tune(1, false)
				_add_songs()
			else:
				pick_tune(int(on[4]))
	elif scene == "mode":
		if on.begins_with("mode"):
			set_mode(int(on[4]), false)
			begin()
	else:
		ok()


func _notification(what):
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			back()
		NOTIFICATION_APPLICATION_PAUSED:
			_axes = Vector2.ZERO
			stick_dir = ""
			if screen.hand:
				away.gone = true
				away.decide()
			elif scene not in ["boot", "pick"]:
				home()
		NOTIFICATION_APPLICATION_RESUMED:
			if away:
				away.gone = false
				away.decide()
		NOTIFICATION_WM_CLOSE_REQUEST:
			sound.hush()


# ---------------------------------------------------------------- every frame

func _process(dt: float):
	if screen.hand:
		dt = minf(dt, 0.25)              # not all the time it was away
	clock += dt
	lead = lerpf(lead, minf(dt, 0.05) * 1.5, 0.05)
	_run_later()
	if _own() and songs.playing:
		own_beat += dt * sound.tunes[hero.id].bpm / 60.0
	var dancing := scene in ["dance", "ex", "rest"]
	var b := beat() if dancing else (clock * 1.8 if scene in ["pick", "mode"] else 0.0)
	var t := clock - scene_at
	var u := b - floorf(b)
	var thump := pow(1.0 - u, 2.5) if dancing else 0.0
	if scene == "ex":
		_count(b)
	for d in dancers:
		if not d.visible:
			continue
		d.pulse = thump if dancing else 0.35 + 0.2 * sin(clock * 2.0)
		if d.has_meta("to"):             # on the way to or from its place in the row
			var x: float = d.get_meta("to")
			d.position.x = move_toward(d.position.x, x, dt * 3.4)
			var there: bool = absf(d.position.x - x) < 0.01
			d.go("cheer" if there else "run", 0.2)
			d.rotation.y = lerp_angle(d.rotation.y, 0.0 if there else signf(x - d.position.x) * 1.1, 1.0 - exp(-dt * 10.0))
			if there:
				d.remove_meta("to")
				if absf(x) > 4.0:
					d.visible = false
		if scene == "bow" and not d.has_meta("to"):
			d.go("cheer" if fposmod(t, 2.6) < 1.3 else "bow", 0.28)
		d.step(dt, _time_for(d, b, t))
	if dancing:
		_feet(b)
	last_beat = b
	_things(dt, t)
	stage.step(dt, b, thump, _top(0.6) - 0.10, 0.0 if scene == "freeze" else 1.0)
	_camera(dt)


## Dances run on beats, everything else on seconds
func _time_for(d: Node3D, b: float, t: float) -> float:
	if d.doing in ["breathe", "puffed", "asleep", "bow"]:
		return clock
	if d.doing == "cheer":
		return t + d.position.x * 0.13
	if scene == "bow":                   # running on
		return clock * 2.1
	return b


## Dust and a thud under a stamp or a landing
func _feet(b: float):
	if floorf(b) <= floorf(last_beat) or b - last_beat > 2.0:
		return
	var n := int(floorf(b))
	var k: float = hero.k
	if hero.doing == "stomp":            # the foot that was up in the beat before
		var side := -1.0 if posmod(n - 1, 2) == 0 else 1.0
		fx.puffs(Vector3(side * 0.24 * k, 0, 0.12), 3, 0.9 + 0.5 * float(hero.id == "stomper"))
		jolt = 0.5 if hero.id == "stomper" else 0.3
	elif hero.doing == "jump" and posmod(n, 2) == 0:
		fx.puffs(Vector3(0, 0, 0.1), 5, 1.1)
		jolt = 0.45
	elif hero.doing == "jacks":
		fx.puffs(Vector3(0, 0, 0.1), 2, 0.6)


func _things(dt: float, t: float):
	pressed_t += dt
	var down := smoothstep(0.0, 0.05, pressed_t) * smoothstep(0.42, 0.20, pressed_t)
	knob.position.y = -0.13 * down
	var here := 0.80
	if scene == "mode":
		for q in [[desk, 1], [watch, 2]]:
			var on: bool = mode == q[1]
			var s: float = lerpf(q[0].scale.x, (0.98 + 0.03 * sin(clock * 5.0)) if on else 0.80, 1.0 - exp(-dt * 12.0))
			q[0].scale = Vector3.ONE * s
		watch.rotation.z = 0.05 * sin(clock * 5.0) * float(mode == 2)
		if mode == 1:
			knob.position.y = -0.07 * maxf(0.0, sin(clock * 3.0))
		hand.rotation.z = -clock * (2.0 if mode == 2 else 0.4)
		hero.scale = Vector3.ONE * lerpf(hero.scale.x, 1.0 if mode == 0 else 0.88, 1.0 - exp(-dt * 12.0))
	else:
		desk.scale = Vector3.ONE * here
		hero.scale = Vector3.ONE
	if scene == "pick":                  # whoever is chosen steps forward
		for i in 4:
			var d: Node3D = dancers[i]
			d.position.z = lerpf(d.position.z, 0.62 if i == sel else -0.25, 1.0 - exp(-dt * 9.0))
	# the ice block grows round the statue in a blink
	var iced: bool = scene == "freeze" and hero.wobble <= 0.0
	if iced:
		if not block.visible:
			block.visible = true
			block.set_meta("t", 0.0)
		var g: float = minf(1.0, block.get_meta("t") + dt / 0.14)
		block.set_meta("t", g)
		var box: AABB = hero.reach()
		block.position = Vector3(box.get_center().x, 0, box.get_center().z)
		var over := 1.0 + 0.10 * sin(g * PI)
		block.scale = Vector3(box.size.x, box.end.y, box.size.z) * lerpf(0.75, 1.0, g) * over
		block_mat.set_shader_parameter("shown", g)
	else:
		block.visible = false
	if scene == "sleep":
		var at: Vector3 = hero.head_at()
		pillow.position = Vector3(at.x, 0, at.z)
		pillow.scale = Vector3.ONE * minf(1.0, pillow.scale.x + dt * 2.2) * 1.0
		hud.snore(cam.unproject_position(at + Vector3(0, 0.25, 0)), t > 1.4)


# ---------------------------------------------------------------- the camera

## How high the top of the picture is, at this far forward
func _top(z: float) -> float:
	var d := cam.project_ray_normal(Vector2(cam.get_viewport().get_visible_rect().size.x / 2, 0))
	return cam.position.y + d.y / minf(d.z, -0.01) * (z - cam.position.z)


## How far out the side of the picture is, at this far forward, once the camera is there for the bow. Only asked of a screen in the
## hand, which may be wider than a TV
func _side(z: float) -> float:
	if not screen.hand:
		return 0.0
	return (7.2 - z) * tan(deg_to_rad(cam.fov / 2)) * screen.size.x / screen.size.y


## Where it wants to be: [where it is, what it looks at]
func _view() -> Array:
	var size: float = hero.who.size
	match scene:
		"boot", "pick": return [Vector3(0, 1.55, 7.75), Vector3(0, 0.70, 0)]
		"mode": return [Vector3(0, 1.45, 6.7), Vector3(0, 0.70, 0)]
		"bow": return [Vector3(0, 1.45, 7.2), Vector3(0, 1.02, 0)]
		"sleep": return [Vector3(0, 1.75, 5.6), Vector3(0.0, 0.80, 0)]
	# playing: near enough that a small dancer is as big on the screen as a tall one, with room to jump
	var far := 3.75 + 1.30 * size
	return [Vector3(0.30 * sin(clock * 0.35), 1.02 + 0.10 * size, far - 0.42 * push), Vector3(0, 0.12 + 0.58 * size, 0)]


func _camera(dt: float):
	var to := _view()
	var k := 1.0 if dt > 1.0 else 1.0 - exp(-dt * (9.0 if scene == "freeze" else 3.6))
	eye = eye.lerp(to[0], k)
	look = look.lerp(to[1], k)
	jolt = maxf(0.0, jolt - dt * 3.5)
	var shake := Vector3(0, -0.022 * jolt * cos(jolt * 14.0), 0)
	cam.position = eye + shake
	cam.look_at(look + shake)
