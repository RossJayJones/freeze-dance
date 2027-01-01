extends CanvasLayer
## On a phone or a tablet: stops everything while the app is put away, or while a call or an alarm has the loudspeaker, and
## carries on from the same moment afterwards. The TV goes back to the first screen instead, as it always has (game.gd).

const Hud := preload("res://scripts/hud.gd")
const QUIET := ["boot", "pick", "mode"]  # nothing plays there, so there's nothing to stop

var game: Node3D
var gone := false                        # put away
var busy := false                        # something else has the loudspeaker. Android tells the app (GodotApp.java)
var held := false
var asked := 0.0
var pane := ColorRect.new()              # only seen when a call comes in over the game
var disc := Panel.new()


func _ready():
	layer = 3
	process_mode = Node.PROCESS_MODE_ALWAYS
	pane.color = Color(Hud.INK, 0.55)
	pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pane.visible = false
	add_child(pane)
	disc.size = Vector2(340, 340)
	disc.add_theme_stylebox_override("panel", Hud.plate(Hud.CREAM, Hud.INK, 12, 170, Vector2(4, 8)))
	pane.add_child(disc)
	var go := Polygon2D.new()            # "play"
	go.polygon = PackedVector2Array([Vector2(125, 85), Vector2(125, 255), Vector2(265, 170)])
	go.color = Hud.INK
	disc.add_child(go)


func _process(dt: float):
	if game.app and game.screen.hand:
		asked += dt
		if asked > 0.2:
			asked = 0.0
			var now: bool = game.app.interrupted()
			if now and not busy:
				game.speech.hush()
			busy = now
	decide()


func decide():
	var want: bool = (gone and game.scene != "boot") or (busy and not game.scene in QUIET)
	if want != held:
		held = want
		get_tree().paused = want         # the music stands still with it, and goes on from the same note
		if want:
			game.sound.pause()
			game.speech.hush()
			game.songs.pause()
		else:
			game.sound.carry_on()
			game.songs.carry_on()
	pane.visible = held and not gone
	if pane.visible:
		pane.size = game.screen.size
		disc.position = (pane.size - disc.size) / 2


## The game hears nothing while it stands still. A tap asks for the loudspeaker back, which a phone refuses during a call.
func _input(e: InputEvent):
	if not held or gone:
		return
	var press: bool = e.is_pressed() and not e.is_echo()
	if press and e is InputEventKey and e.keycode in [KEY_ESCAPE, KEY_BACKSPACE]:
		game.back()
	elif press and (e is InputEventScreenTouch or e is InputEventKey or e is InputEventJoypadButton):
		if game.app:
			busy = not game.app.listen()
		else:
			busy = false
	get_viewport().set_input_as_handled()
