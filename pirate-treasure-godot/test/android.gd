extends "res://test/kit.gd"
## Test only: speech through a stand-in for the Android app, whose methods give nothing back, as on the TV

class App extends RefCounted:
	var lines := []
	var t := 0.0
	func say(text):
		lines.append(text)
		t = Time.get_ticks_msec() + 1500.0
	func hush():
		t = 0.0
	func talking() -> bool:
		return Time.get_ticks_msec() < t


func _ready():
	Speech.recorded = "res://none.res"
	await open()
	var a := App.new()
	game.speech.app = a
	await wait(0.6)
	a.lines.clear()
	game.say("Hello there!")
	check(game.speech.busy() and a.lines == ["Hello there!"], "a line goes to the app, and counts as being said")
	await wait(1.0)
	check(game.speech.busy(), "    it still does after a second")
	await wait(0.9)
	check(not game.speech.busy(), "    and not when the app has finished")
	var ran := []
	game.say(["One.", "Two."])
	game.after_talk(0.1, func(): ran.append(game.clock))
	await wait(1.0)
	check(ran.is_empty() and a.lines[-1] == "One. Two.", "what comes next waits for it")
	await wait(1.0)
	check(ran.size() == 1, "    and then happens")
	await play(0)
	await ready_()
	await tap(KEY_ENTER)
	await tap(KEY_RIGHT)
	var n: int = a.lines.size()
	await tap(KEY_ENTER)
	await until(func(): return not game.word_busy)
	check(a.lines.slice(n) == ["puh", "aw", "tuh", "pot"], "sounding out without recordings: %s" % [a.lines.slice(n)])
	game.say("Hush now")
	game.speech.hush()
	check(not game.speech.busy() and not a.talking(), "and it can be hushed")
	opt.unlisted = "1"
	finish()
