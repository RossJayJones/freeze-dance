extends Node
## Start-up, in the order that gets something on the screen soonest: the Funny Monkey's picture, then the whole game
## built and drawn once behind it, and only then the intro moves. On the TV the Android app shows the same picture, with
## something moving on it, until ready() is called (android-tv/GodotApp.java).

const Intro := preload("res://scripts/intro.gd")

var intro: CanvasLayer
var game: Node3D
signal playing


func _ready():
	var t := [Time.get_ticks_msec()]
	intro = Intro.new()
	add_child(intro)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	t.append(Time.get_ticks_msec())
	game = load("res://scripts/game.gd").new()
	game.name = "Game"
	add_child(game)
	t.append(Time.get_ticks_msec())
	await game.warm()
	t.append(Time.get_ticks_msec())
	if game.quality.logging:
		print("MT3D start-up ms: engine %d, picture %d, build %d, warm %d" % [t[0], t[1] - t[0], t[2] - t[1], t[3] - t[2]])
	if game.app:
		game.app.ready()
		await get_tree().create_timer(0.25).timeout
	if intro.showing:
		# no need to draw the game while the intro hides it, on a phone. The TV is left as it was.
		if game.screen.hand:
			game.visible = false
			intro.fading.connect(func(): game.visible = true)
		intro.begin()
		await intro.done
	game.start()
	playing.emit()


## While the intro shows, every key is its own: OK and Back skip it, and the rest do nothing
func _input(e: InputEvent):
	if intro == null or not is_instance_valid(intro) or not intro.showing:
		return
	get_viewport().set_input_as_handled()
	if not game or not intro.going or not e.is_pressed() or e.is_echo():
		return
	if e is InputEventKey and e.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE, KEY_BACKSPACE]:
		intro.skip()
	elif e is InputEventJoypadButton and e.button_index in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_START]:
		intro.skip()
	elif e is InputEventMouseButton or e is InputEventScreenTouch:
		intro.skip()


func _notification(what):
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_instance_valid(intro) and intro.showing and intro.going:
		intro.skip()
