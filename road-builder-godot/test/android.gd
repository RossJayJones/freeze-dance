extends "res://test/kit.gd"
## Test only: speech as it is on the TV, with the game's own speech.gd and a stand-in for the Android app. Like the real one
## (android-tv/GodotApp.java) its say(), hush() and ready() give nothing back, so using what they return is an error here too.
## Run it with "log", as the TV does.


class Phone extends RefCounted:
	var said := []
	var calls := {}
	var chosen := "en-us-x-one"
	var level := ""

	func _count(k: String):
		calls[k] = calls.get(k, 0) + 1

	func say(text: String) -> void:
		_count("say")
		said.append(text)

	func hush() -> void:
		_count("hush")

	func ready() -> void:
		_count("ready")

	func option(name_: String) -> String:
		_count("option")
		return level if name_ == "level" else ""

	func voices() -> String:
		_count("voices")
		return "[\"en-us-x-one\",\"en-us-x-two\",\"en-gb-x-three\"]"

	func voice() -> String:
		_count("voice")
		return chosen

	func setVoice(name_: String) -> void:
		_count("setVoice")
		chosen = name_


var phone := Phone.new()


func _ready():
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		opt[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Save.path = "user://test-android.json"
	if FileAccess.file_exists(Save.path):
		DirAccess.remove_absolute(Save.path)
	main = load("res://main.tscn").instantiate()
	add_child(main)
	while main.game == null or main.game.speech == null:
		await get_tree().process_frame
	game = main.game
	for n in [game, game.quality, game.speech]:
		n.app = phone
	game.quality.logging = true          # as it always is on the TV
	game.speech.voices = []
	game.speech.lines = {}
	while not main.intro.going:
		await get_tree().process_frame
	check(phone.calls.get("ready", 0) == 1, "the app is told once that the game is ready")
	check(not game.visible, "the game isn't drawn behind the intro")
	await main.playing
	check(game.visible, "but is by the time the intro has gone")
	await wait(0.6)
	phone.level = "low"
	await wait(1.5)
	check(game.quality.level == "low", "started again with another level, it changes")
	phone.level = "medium"
	await wait(1.5)
	check(game.quality.level == "medium", "and back")
	await tap(KEY_RIGHT)
	check(phone.said[-1] == "Big road", "said: " + phone.said[-1])
	check(game.sound.duck > 0.3, "the music makes way for it")
	await tap(KEY_LEFT)
	game.garage()
	for i in 4:
		await tap(KEY_DOWN)
	check(phone.said[-1] == "Voice. Voice 1" and game.hud.rows[4].size() == 3, "three voices to choose from")
	await tap(KEY_RIGHT)
	check(phone.chosen == "en-us-x-two" and phone.said[-1].begins_with("Hello"), "the second is chosen")
	check(phone.calls.voices <= 2, "the list is asked for once or twice only")
	game.home(false)
	await play_map(0, false, 5, "a")
	await wait(0.6)
	check(phone.said[-1].begins_with("Drive the bulldozer to the house!"), "a map: " + phone.said[-1])
	check(await solve(), "driven to the house")
	await until(func(): return game.scene == "end", 25)
	await wait(0.5)
	check(phone.said[-1].begins_with("Hooray! You did it! You have") and phone.said[-1].ends_with("Press OK for a new road."), phone.said[-1])
	game.notification(NOTIFICATION_APPLICATION_PAUSED)
	game.notification(NOTIFICATION_APPLICATION_RESUMED)
	print("      calls: ", phone.calls)
	finish()
