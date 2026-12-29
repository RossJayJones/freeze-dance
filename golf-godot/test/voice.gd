extends "res://test/kit.gd"
## Test only: recorded lines, with beeps for a voice.  -- voice=<a .res made by bake/voice.gd from placeholder.py's folder>
## Plays a hole with two players, and lists what started when, and whether anything was cut short.

class Listener extends "res://scripts/speech.gd":
	var heard := []           # [words, was it recorded, seconds it needs, when]
	var cut := []
	func say(text: String):
		if heard and heard[-1][1] and until - Time.get_ticks_msec() > 80:
			cut.append([heard[-1][0], text, (until - Time.get_ticks_msec()) / 1000.0])
		super(text)
		heard.append([text, clips, (until - Time.get_ticks_msec()) / 1000.0, Time.get_ticks_msec()])
	func words(from := 0) -> Array:
		return heard.slice(from).map(func(h): return h[0])


func _ready():
	await open()
	var S: GDScript = load("res://scripts/speech.gd")
	S.recorded = opt.voice
	ear.queue_free()
	ear = Listener.new()
	add_child(ear)
	game.speech = ear
	await get_tree().process_frame
	check(ear.lines.size() > 100, "%d lines are recorded" % ear.lines.size())
	for l in ["Fox's turn! Point the arrow. Then press OK.", "4 and 2 makes 6!", "Penguin got it in 10. Bear got it in 3. The same! Great golfing, both of you!",
			"Iron! Count the squares to the flag! The edge is 2 squares away.", "Bear, Hole in one! Amazing!", "Well done, Rabbit! You finished the round! Here's your trophy! And 2 gold stars! Super golfing!"]:
		var p: Array = S.parts(l, ear.lines)
		var secs := 0.0
		for k in p:
			secs += ear.lines[k].get_length()
		ear.say(l)
		check(not p.is_empty() and ear.busy() and absf(ear.left() - secs) < 0.12 * p.size(), "%s in %.2f s, for %.2f s of recordings" % [p, ear.left(), secs])
	ear.say("Fox's turn! This one isn't recorded.")
	check(not ear.clips and ear.queue.is_empty() and not ear.players[0].playing, "one part missing: the machine says it all")
	ear.say("Fox's turn!")
	await wait(0.2)
	check(ear.players[0].playing, "a recording plays")
	ear.hush()
	check(not ear.players[0].playing and not ear.busy(), "and hushes at once")
	ear.say("Fox's turn!")
	await wait(0.2)
	await wait(ear.left() + 0.08)
	check(not ear.players[0].playing and not ear.busy(), "it's busy for just as long as it plays")

	await begin_at(2, 2, [Vector2i(13, 6), Vector2i(7, 9)])
	await wait(2.5)
	ear.cut.clear()
	await shoot("down", "iron", 3)
	await turn()
	var n: int = ear.heard.size()
	await wait(4.5)
	ear.cut.clear()
	await shoot("right", "iron", 4)
	await turn()
	await wait(4.5)
	await shoot("right", "putter", 2)
	await until(func(): return game.step == "holeEnd")
	await wait(9)
	print("\n".join(ear.heard.slice(n).map(func(h): return "      %6.2f  %-9s %5.2f s  %s" % [(h[3] - ear.heard[n][3]) / 1000.0, "recorded" if h[1] else "MACHINE", h[2], h[0]])))
	print("      cut short: ", ear.cut)
	check(ear.heard.slice(n).all(func(h): return h[1]), "all of it in the recorded voice")
	var bad_cuts: Array = ear.cut.filter(func(c): return not c[1].is_valid_int() and not c[0].is_valid_int() and not c[0].ends_with("squares.") and not c[0].begins_with("Point") and not "Pick a club" in c[0] and not "Count" in c[0])
	check(bad_cuts.is_empty(), "nothing cut short except by the player's own presses: %s" % [bad_cuts])
	ear.heard = ear.heard.filter(func(h): return not "isn't recorded" in h[0])
	S.recorded = "res://baked/voice.res"
	finish()
