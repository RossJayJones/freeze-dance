extends "res://test/kit.gd"
## Test only: the game with a stand-in for the Android app (android-tv/GodotApp.java). As there, what's void in Java gives
## nothing back.


class App extends RefCounted:
	var log_ := []
	var opts := {level = "low", sync = "30"}
	var pick_state := 0
	var song_state := 0
	var until := 0
	var ready_ := false
	var made := []
	var can := true

	func isTv() -> bool: return true
	func ready() -> void: ready_ = true
	func option(n: String) -> String: return opts.get(n, "")
	func say(t: String) -> void:
		log_.append(t)
		until = Time.get_ticks_msec() + 900
	func hush() -> void: until = 0
	func talking() -> bool: return Time.get_ticks_msec() < until
	func prepare(l: String) -> void: made = Array(l.split("\n"))
	func prepared() -> String:
		return "%s\t%s" % [made.pop_front(), ProjectSettings.globalize_path("res://art/sounds/tick.wav")] if made.size() > 3 else ""
	func soundDelay() -> int: return 60
	func calm() -> bool: return false
	func canPick() -> bool: return can
	func pick() -> void:
		log_.append("pick")
		pick_state = 1
	func pickState() -> int: return pick_state
	func songPlay(p: String, v: float) -> void: log_.append("song " + p.get_file())
	func songPause() -> void: log_.append("pause")
	func songVolume(_v: float) -> void: pass
	func songState() -> int:
		var s := song_state
		song_state = 0
		return s


func _ready():
	var app := App.new()
	Engine.set_meta("stand_in", app)
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await main.playing
	game = main.game
	check(app.ready_, "the cover comes off")
	check(game.quality.level == "low", "the level comes from the launch command")
	check(absf(game.sound.latency - 0.060 - 0.030 - 2048.0 / AudioServer.get_mix_rate()) < 0.002, "the sound's lateness is taken into account: %d ms" % (game.sound.latency * 1000))
	await wait(1.0)
	await tap(KEY_RIGHT)
	check(app.log_[-1] == "Stomper!" and game.speech.busy() and game.sound.duck > 0.0, "the TV's voice says it, and counts as talking")
	await wait(0.6)
	check(game.speech.busy(), "still talking")
	await wait(1.0)
	check(not game.speech.busy(), "and then it isn't")
	await until(func(): return app.made.size() <= 3, 60)
	await wait(0.6)
	await tap(KEY_ENTER)
	await wait(0.6)
	await tap(KEY_RIGHT)
	await tap(KEY_ENTER)
	await wait(1.0)
	await tap(KEY_ENTER)
	check(game.scene == "freeze" and game.speech.now == "made" and app.log_[-1] != "Freeze!", "\"Freeze!\" comes from a file made ahead of time")
	await tap(KEY_ESCAPE)
	await wait(0.5)
	# the TV's own file picker
	await tap(KEY_DOWN)
	await tap(KEY_RIGHT)
	await tap(KEY_ENTER)
	check(app.log_.has("pick") and game.songs.picking, "OK on our music opens the picker")
	app.pick_state = 4
	await wait(0.4)
	check(game.hud.msg.text != "", game.hud.msg.text)
	app.pick_state = 3
	await wait(0.4)
	check(not game.songs.picking and game.hud.msg.text.begins_with("Those"), game.hud.msg.text)
	app.pick_state = 0
	game.songs.files = ["user://songs/000.flac", "user://songs/001.m4a"]
	game.songs.at = 0
	await tap(KEY_UP)
	await wait(0.4)
	await tap(KEY_ENTER)
	await wait(0.5)
	await tap(KEY_ENTER)
	await wait(0.5)
	check(app.log_.has("song 000.flac") and not game.sound.playing, "Android plays the song")
	app.song_state = 1
	await wait(0.2)
	check(app.log_[-1] == "song 001.m4a", "and the next")
	app.song_state = 2
	await wait(0.2)
	check(app.log_[-1] == "song 000.flac" and game.songs.files.size() == 1, "one that won't play is left out")
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	check(app.log_[-1] == "pause" or app.log_.slice(-4).has("pause"), "Back stops it")
	# no picker on this TV
	game.songs.files = []
	app.can = false
	game.home()
	await wait(0.4)
	await tap(KEY_DOWN)
	await tap(KEY_RIGHT)
	check(not game.hud.tiles[1].visible and not game.ours, "without a picker, our music isn't offered")
	Engine.remove_meta("stand_in")
	finish()
