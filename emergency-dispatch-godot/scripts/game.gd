extends Node2D
## Emergency Dispatch: a phone rings, a picture shows what's wrong, the child picks who can help, and drives there with the
## siren clearing the way.
##
## The screens, in order: title, then for every call turn, ring, call, choose, drive, rescue and end, and after the last one party.
## The calls are in calls.gd. Anything that waits checks
## `gen` afterwards: it goes up whenever the game moves on, so what was waiting knows to give up.

const Calls := preload("res://scripts/calls.gd")
const Music := preload("res://scripts/music.gd")
const Plan := preload("res://scripts/plan.gd")
const Quality := preload("res://scripts/quality.gd")
const Shape := preload("res://scripts/screen.gd")
const Show := preload("res://scripts/show.gd")
const Siren := preload("res://scripts/siren.gd")
const Sound := preload("res://scripts/sound.gd")
const Speech := preload("res://scripts/speech.gd")
const Stage := preload("res://scripts/stage.gd")

const KEYS := {KEY_UP: "up", KEY_DOWN: "down", KEY_LEFT: "left", KEY_RIGHT: "right",
	KEY_ENTER: "ok", KEY_KP_ENTER: "ok", KEY_SPACE: "ok", KEY_ESCAPE: "back", KEY_BACKSPACE: "back"}      # Android's Back comes as a notification
const PADS := {JOY_BUTTON_A: "ok", JOY_BUTTON_B: "ok", JOY_BUTTON_START: "ok", JOY_BUTTON_X: "back",
	JOY_BUTTON_DPAD_UP: "up", JOY_BUTTON_DPAD_DOWN: "down", JOY_BUTTON_DPAD_LEFT: "left", JOY_BUTTON_DPAD_RIGHT: "right"}
const SETTLE := 0.35                     # an OK this soon after the screen changes was meant for the one before
const TASTE := 1.2                       # seconds of siren when a vehicle is highlighted: a whole rise of the slow one
const CHEER := 1.5                        # seconds of the cheer that no press skips
const NUDGE := 3.0                       # waiting this long behind the traffic brings up the picture of the OK button

var scr := "boot"                        # boot, title, turn, ring, call, choose, drive, rescue, end, party, lag
var gen := 0
var clock := 0.0
var scene_at := 0.0
var app: Object                          # on the TV, the Android app itself (android-tv/GodotApp.java)
var screen: Node
var quality: Quality
var stage: Stage                         # everything in 3D
var drive: Node                          # and the rules of the drive
var show_: Show
var siren: Siren
var sound: Sound
var music: Music
var speech: Node
var said := ""                           # the last thing, for the log
var talk_end := 0.0                      # when it should be over, by `clock`

var turn := 0                            # how many calls are done. Every other one is the duck's, and a game has an odd number of them,
                                         # so the other child begins the next one. A call that's left halfway is still the same child's turn
var games := 0
var deck := []                           # the calls of this game
var nth := 0                             # and which one it is
var call := {}
var busy_until := 0.0                    # the silly one is still spinning
var stick := ""
var ok_down := false
var ok_at := 0.0
var idle := 0.0                          # seconds of waiting without a press
var nudges := 0
var presses := 0
var delay := 0.0                         # ms from Godot making a sound to its being heard, as far as the device will say
var lag_by := 0                          # lag test: ms the picture is held back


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
	sound = Sound.new()
	add_child(sound)
	siren = Siren.new()
	for k in ["wail", "hilo", "yelp"]:
		siren.loops[k] = sound.sfx["siren_" + k]
	siren.quiet.connect(_siren_over)
	music = Music.new()
	add_child(music)
	add_child(siren)
	speech = Speech.new()
	speech.app = app
	add_child(speech)
	stage = Stage.new()
	add_child(stage)
	drive = stage.drive
	drive.moved_over.connect(func(): sound.play("beep", randf_range(0.9, 1.15), -7.0))
	drive.arrived.connect(to_rescue)
	drive.out.connect(func(_which): sound.play("psss", 1.0, -4.0))
	drive.water.connect(func(): sound.play("water", randf_range(0.95, 1.05), -8.0))
	drive.sounds.connect(func(which): sound.play(which, 1.0, -3.0))
	drive.rescued.connect(to_end)
	show_ = Show.new()
	add_child(show_)
	add_child(quality)
	# the device's own part, and Godot's two buffers of 1024, which it can't tell on Android
	delay = app.soundDelay() + 2048000.0 / AudioServer.get_mix_rate() if app else AudioServer.get_output_latency() * 1000.0
	if quality.logging:
		print("ED3D sound: %d a second, heard about %d ms after the game makes it, by what the device says" % [AudioServer.get_mix_rate(), delay])
	screen.changed.connect(_fit)
	_fit()
	home()
	scr = "boot"


func _fit():
	stage.spread = screen.spread
	show_.fit(screen)


## Draw and sound everything once, behind the intro, so that nothing is new to the TV later
func warm():
	stage.warming = true
	show_.picture(Calls.CALLS[0].place)
	show_.whose("duck")
	var all := [["lag", null], ["title", null], ["turn", null], ["ring", null], ["choose", null], ["drive", null], ["party", null]]
	for c in Calls.CALLS:                    # and every place, with what happens there
		for s in ["call", "rescue", "end"]:
			all.append([s, c])
	for a in all:
		var s: String = a[0]
		if a[1]:
			stage.set_up(a[1].vehicle, a[1].place, a[1].rescue)
		stage.child = "frog" if s == "turn" else "duck"
		_scene(s)
		if s == "lag":
			_lag_words()
		else:
			show_.hint.visible = true
			for i in 2 if s != "call" else 1:
				stage.show_off()
				show_.sounds(Vector2(400, 400))
				show_.round_.visible = true
				await get_tree().process_frame
		await RenderingServer.frame_post_draw
	var bus := AudioServer.get_bus_index(Siren.BUS)
	AudioServer.set_bus_mute(bus, true)
	siren.burst("wail", 0.05)
	await get_tree().create_timer(0.15).timeout
	AudioServer.set_bus_mute(bus, false)
	stage.warming = false
	home()
	scr = "boot"
	for i in 2:
		await RenderingServer.frame_post_draw


## The intro has finished
func start():
	quality.playing = true
	if quality.opt.has("lag") or (app and app.option("lag") != ""):
		to_lag()
	else:
		to_title()


# ---------------------------------------------------------------- little helpers

## Do something later, unless the game has moved on by then
func later(secs: float, what: Callable):
	var id := gen
	get_tree().create_timer(maxf(secs, 0.001), false).timeout.connect(func():
		if id == gen:
			what.call())


func talk(words: String):
	said = words
	talk_end = clock + 0.7 + words.length() * 0.062
	speech.say(words)
	if speech.left() > 0.0:              # a recording's length is known
		talk_end = clock + speech.left() + 0.1


func hush():
	said = ""
	talk_end = clock
	speech.hush()


## For the log
func where() -> String:
	return scr


func _scene(s: String):
	gen += 1
	scr = s
	scene_at = clock
	busy_until = 0.0
	show_.to(s)
	var hidden := s == "lag"
	if not hidden:
		stage.to(s)
	stage.visible = not hidden
	stage.process_mode = Node.PROCESS_MODE_DISABLED if hidden else Node.PROCESS_MODE_INHERIT
	quality.last = 0


# ---------------------------------------------------------------- the screens

func home():
	siren.stop()
	sound.hush()
	_scene("title")
	nth = 0
	deck = []


func to_title():
	home()
	quality.rest()
	music.play("town")
	talk("Emergency Dispatch! Press OK to play!")


func new_game():
	deck = Calls.deal(games == 0, call.get("vehicle", ""))
	nth = 0
	games += 1
	to_turn()


## Whose turn it is
func to_turn():
	var c: Dictionary = Calls.CHILDREN[turn % Calls.CHILDREN.size()]
	siren.stop()
	sound.hush()
	quality.rest()
	music.play("town")
	stage.child = c.name
	show_.whose(c.name)
	_scene("turn")
	sound.play(c.sound)
	later(1.9, func(): sound.play(c.sound, 1.06, -4.0))
	talk(c.say)
	later(3.4, to_ring)


func to_ring():
	call = deck[nth]
	stage.set_up(call.vehicle, call.place, call.rescue, turn)
	show_.picture(call.place)
	siren.stop()
	_scene("ring")
	hush()
	for i in 4:
		later(i * 1.9, func(): sound.play("ring"))
	later(1.1, func(): talk("Ring ring! Somebody needs help!"))
	later(6.6, to_call)                  # nobody has to press anything


func to_call():
	_scene("call")
	sound.hush()
	sound.play("answer")
	talk(call.say)
	later(talk_end - clock + 0.9, to_choose)


func to_choose():
	_scene("choose")
	stage.pick(1)                        # the one in the middle
	talk("Who can help?")


func focus(i: int):
	stage.pick(posmod(i, Calls.VEHICLES.size()))
	hush()
	sound.play("tick")
	siren.burst(Plan.KINDS[Calls.VEHICLES[stage.picked]].siren, TASTE)


func pick():
	siren.stop()
	sound.play("pick")
	var k: String = Calls.VEHICLES[stage.picked]
	if k == call.vehicle:
		busy_until = INF
		talk(call.yes)
		stage.leave()
		later(minf(talk_end - clock, 2.6), to_drive)
		return
	busy_until = clock + Stage.SILLY
	stage.be_silly(stage.picked)
	sound.play("whee", 1.0, -3.0)
	later(1.05, func(): sound.play("boing"))
	talk("Whoops! A banana! Try again!")


func to_drive():
	_scene("drive")
	idle = 0.0
	nudges = 0
	drive.set_off()
	talk("Hold OK for the siren!")


func to_rescue():
	siren.stop()
	_scene("rescue")
	sound.play("halt")
	hush()
	later(0.5, func(): drive.start_rescue(call.rescue))


func to_end():
	_scene("end")
	turn += 1
	sound.play("cheer")
	later(0.7, func(): sound.play("cheer", 1.12))
	talk(call.done)
	later(talk_end - clock + 2.2, on_from_here)


## To the next call, or to the celebration after the last
func on_from_here():
	nth += 1
	if nth < deck.size():
		to_turn()
	else:
		to_party()


func to_party():
	siren.stop()
	sound.hush()
	quality.rest()
	_scene("party")
	music.play("party")
	sound.play("cheer")
	later(0.8, func(): sound.play("quack", 1.0, -3.0))
	later(1.6, func(): sound.play("ribbit", 1.0, -3.0))
	talk("Hooray! You helped everybody!")
	later(talk_end - clock + 1.6, func(): talk("Press OK to play again!"))


# ---------------------------------------------------------------- the siren, in the drive

func siren_on(age: float):
	var was := siren.bursts
	var from := Time.get_ticks_usec()
	idle = 0.0
	show_.hint.visible = false
	hush()
	siren.press(Plan.KINDS[call.vehicle].siren)
	drive.burst()
	if quality.logging:
		if siren.bursts > was:
			var ours := (siren.started_us - from) / 1000.0
			print("ED3D OK %d: %d ms from the key to the game, %.1f ms more to start the siren, and about %d ms for the device to sound it: heard after about %d ms" % [
				presses, age, ours, delay, age + ours + delay])
		else:
			print("ED3D OK %d: %d ms from the key to the game. The siren was still sounding, so it carries on" % [presses, age])


func _siren_over(secs: float):
	if quality.logging and scr == "drive":
		print("ED3D siren quiet after %.2f s%s" % [secs, ": the longest it goes on. OK is still held" if siren.down else ""])


# ---------------------------------------------------------------- the lag test, for a grown-up

func to_lag():
	home()
	music.play("")
	_scene("lag")
	show_.lag_dot.visible = false
	_lag_words()


func _lag_words():
	show_.lag_text.text = "Press OK: a dot and a blip.\nLeft and right move the dot, until they come together.\nThe dot is %d ms late." % lag_by


func _lag_press(age: float):
	sound.play("blip")
	print("ED3D lag test: %d ms from the key to the game, %d ms more for the sound by what the device says, dot held back %d ms" % [age, delay, lag_by])
	var flash := func():
		show_.lag_dot.visible = true
		get_tree().create_timer(0.12).timeout.connect(func(): show_.lag_dot.visible = false)
	if lag_by:
		get_tree().create_timer(lag_by / 1000.0).timeout.connect(flash)
	else:
		flash.call()


# ---------------------------------------------------------------- the controls

## False if there's nowhere to go back to
func back() -> bool:
	if scr in ["title", "lag"]:
		return false
	to_title()
	return true


## Quiet first: Godot complains about a sound that's still playing when it stops
func leave():
	scr = "boot"
	gen += 1
	silence()
	await get_tree().create_timer(0.15).timeout
	get_tree().quit()


func silence():
	speech.hush()
	for p in find_children("*", "AudioStreamPlayer", true, false):
		p.stop()


func press(what: String):
	if scr == "boot":
		return
	if what == "back":
		siren.stop()
		if not back():
			leave()
		return
	if what == "ok":
		if ok_down:
			return
		ok_down = true
		ok_at = clock
		presses += 1
		var age := float(app.okAge()) if app else 0.0
		if scr == "drive":               # at once: whatever was pressed before this screen came up has to be let go first
			siren_on(age)
		elif scr == "lag":
			_lag_press(age)
		elif clock - scene_at >= SETTLE:
			_ok()
		return
	var by: int = {left = -1, right = 1}.get(what, 0)
	if scr == "choose" and by and clock >= busy_until:
		focus(stage.picked + by)
	elif scr == "lag" and by:
		lag_by = clampi(lag_by + by * 20, 0, 500)
		_lag_words()


func _ok():
	match scr:
		"title": new_game()
		"turn": to_ring()
		"end":
			if clock - scene_at >= CHEER:
				on_from_here()
		"party":
			if clock - scene_at >= Show.AGAIN:
				new_game()
		"ring": to_call()
		"call": to_choose()
		"choose":
			if clock >= busy_until:
				pick()


func release(what: String):
	if what != "ok" or not ok_down:
		return
	ok_down = false
	var held: float = app.okHeld() / 1000.0 if app else clock - ok_at
	if scr == "drive":
		siren.release(held)
	if quality.logging and scr in ["drive", "lag"]:
		print("ED3D OK %d let go after %d ms%s%s" % [presses, held * 1000, ", with %d repeats while held" % app.okRepeats() if app else "",
			". That's too quick for a finger: this remote can't tell how long OK is held" if held < Siren.INSTANT else ""])


func _input(e: InputEvent):
	if scr == "boot":
		return
	var from := Time.get_ticks_usec()
	_take(e)
	quality.input += (Time.get_ticks_usec() - from) / 1000.0


func _take(e: InputEvent):
	if e is InputEventKey:
		if e.keycode in KEYS and not e.echo:
			if e.pressed:
				press(KEYS[e.keycode])
			else:
				release(KEYS[e.keycode])
	elif e is InputEventJoypadButton:
		var what: String = PADS.get(e.button_index, "")
		if what and e.pressed:
			press(what)
		elif what:
			release(what)
	elif e is InputEventJoypadMotion and e.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var s := Vector2(Input.get_joy_axis(e.device, JOY_AXIS_LEFT_X), Input.get_joy_axis(e.device, JOY_AXIS_LEFT_Y))
		var d := ""
		if maxf(absf(s.x), absf(s.y)) >= (0.35 if stick else 0.55):
			d = ("right" if s.x > 0 else "left") if absf(s.x) > absf(s.y) else ("down" if s.y > 0 else "up")
		if d != stick:
			stick = d
			if d:
				press(d)


func _notification(what):
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if scr != "boot":
			press("back")
	elif what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		# if it loses focus while OK is held, the letting go never comes
		stick = ""
		ok_down = false
		if siren:
			siren.stop()
		if what != NOTIFICATION_WM_WINDOW_FOCUS_OUT and sound:
			hush()
			sound.hush()
			if music:
				music.hold(true)
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED] and music:
		music.hold(false)


func _process(dt: float):
	clock += dt
	music.speak(clock < talk_end, dt)
	show_.waves.visible = false
	show_.choose.visible = scr == "choose" and not stage.flying()
	if stage.ringing():
		show_.sounds(stage.cam.unproject_position(stage.handset.global_position), 300.0)
	elif siren.on and scr in ["choose", "drive"]:
		if scr == "choose":                  # a vehicle sounds its siren as it's picked out
			stage.kind = Calls.VEHICLES[stage.picked]
		show_.sounds(stage.cam.unproject_position(stage.horn()))
	if scr != "drive":
		return
	if siren.on:
		drive.sounding()
	if drive.waiting and not siren.on:
		idle += dt
		if idle >= NUDGE and not show_.hint.visible:
			show_.hint.visible = true
			if nudges < 2:
				nudges += 1
				talk("Hold OK for the siren!")
	else:
		idle = 0.0
		show_.hint.visible = false
