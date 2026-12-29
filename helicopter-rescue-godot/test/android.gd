extends "res://test/kit.gd"
## Test only: speech as it is on the TV, with the game's own speech.gd and a stand-in for the Android app. Like the real one
## (android-tv/GodotApp.java) its say(), hush() and ready() give nothing back, so using what they return is an error here
## too. Run it with "log", as the TV does. First the rules of who waits for whom, then a whole round, from the title to the next place.


class Phone extends RefCounted:
	var clock := 0.0
	var started := 0.0
	var ends := 0.0
	var on := false
	var said := []                       # [when, words, when it stopped, was it cut short]
	var calls := {}
	var mute := false                    # a device with no voice
	var stuck := false                   # a voice that never says that it has ended

	func say(text: String) -> void:
		calls.say = calls.get("say", 0) + 1
		_stop()
		if mute:
			return
		on = true
		started = clock
		ends = clock + 0.25 + text.length() * 0.06
		said.append([clock, text, INF, false])

	func hush() -> void:
		calls.hush = calls.get("hush", 0) + 1
		_stop()

	func ready() -> void:
		calls.ready = calls.get("ready", 0) + 1

	func talking() -> bool:
		calls.talking = calls.get("talking", 0) + 1
		return on

	func option(_name: String) -> String:
		calls.option = calls.get("option", 0) + 1
		return ""

	func _stop():
		if on:
			said[-1][2] = clock
			said[-1][3] = true
		on = false

	func step(dt: float):
		clock += dt
		if on and clock >= ends and not stuck:
			on = false
			said[-1][2] = clock


var phone := Phone.new()


func _process(dt):
	phone.step(dt)


func _ready():
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		opt[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Save.path = "user://test-android.json"
	await _phone_start()
	await _rules()
	await _round()
	finish()


func _phone_start():
	main = load("res://main.tscn").instantiate()
	add_child(main)
	while main.game == null or main.game.speech == null:
		await get_tree().process_frame
	game = main.game
	for n in [game, game.quality, game.speech]:
		n.app = phone
	game.speech.lines = {}
	while not main.intro.going:
		await get_tree().process_frame
	check(phone.calls.get("ready", 0) == 1, "the app is told once that the game is ready")
	check(not game.visible, "the game isn't drawn behind the intro")
	await main.playing
	check(game.visible, "but is by the time the intro has gone")


func words() -> Array:
	return phone.said.map(func(s): return s[1])


func fresh():
	game.speech.hush()
	await wait(0.2)
	phone.said.clear()


func _rules():
	var sp: Node = game.speech
	await fresh()
	sp.say("One line of words.")
	check(sp.busy() and sp.now == "text", "a line counts as being said")
	sp.soon("The second one.")
	sp.soon("And a third.")
	await wait(0.5)
	check(sp.busy() and words().size() == 1, "  still, half a second later, and the next waits")
	await wait(5)
	check(words() == ["One line of words.", "The second one.", "And a third."] and phone.said.all(func(s): return not s[3]), "three lines, each after the last, none cut")
	check(not sp.busy() and sp.quiet_for() > 0.5, "then it's quiet")
	await fresh()
	sp.say("A rather long line that takes a while to say.")
	sp.soon("The one that waits.")
	await wait(0.5)
	sp.say("Look out!")
	await wait(4)
	check(words() == ["A rather long line that takes a while to say.", "Look out!", "The one that waits."] and phone.said[0][3] and not phone.said[1][3], "a new line cuts in at once, and the one waiting comes after it")
	await fresh()
	sp.say("A line.")
	sp.soon("No longer true.", func(): return false)
	sp.soon("Still true.", func(): return true)
	await wait(3)
	check(words() == ["A line.", "Still true."], "a waiting line that's no longer true is left out")
	await fresh()
	sp.say("A rather long line that takes a while to say.")
	sp.soon("Never heard.")
	await wait(0.3)
	sp.hush()
	await wait(2)
	check(words().size() == 1 and phone.said[0][3] and not sp.busy(), "quiet stops it, and what was waiting")
	await fresh()
	phone.stuck = true
	sp.say("Words.")
	sp.soon("After it.")
	await wait(5)
	phone.stuck = false
	check(words().size() == 2, "a voice that never ends holds things up only for a while")
	await fresh()
	phone.mute = true
	sp.say("Words.")
	sp.soon("After it.")
	await wait(1.2)
	phone.mute = false
	check(words().is_empty() and not sp.busy(), "with no voice on the device, nothing waits for long")
	phone.stuck = false
	await fresh()


func _round():
	await tap(KEY_ENTER)
	var k: String = game.place.key
	for i in 5:
		check(await rescue(), "rescue %d" % (i + 1))
	check(await until(func(): return game.place.key != k and game.state == "fly", 25), "the party, and the next place")
	await wait(5)
	var i := 0
	for s in phone.said:
		var by: String = phone.said[i + 1][1] if s[3] and i + 1 < phone.said.size() else ""
		print("      %6.1f  %s%s" % [s[0] - phone.said[0][0], s[1], "   << cut after %.1f s by: %s" % [s[2] - s[0], by] if s[3] else ""])
		i += 1
	var w := words()
	check(w[0].begins_with("Fly the helicopter"), "it starts with how to fly")
	check(w.any(func(l): return l.begins_with("You saved all")), "the party is announced")
	# what's queued must never cut anything; only things that are said at once may
	for j in range(1, phone.said.size()):
		if phone.said[j - 1][3] and (w[j].ends_with("needs help!") or w[j].begins_with("You saved all")):
			check(false, "\"%s\" cut \"%s\" short" % [w[j], w[j - 1]])
	check(phone.calls.get("option", 0) > 5 and phone.calls.get("talking", 0) > 100 and phone.calls.get("hush", 0) > 0, "calls: " + str(phone.calls))
