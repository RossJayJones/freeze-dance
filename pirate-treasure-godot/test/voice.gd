extends "res://test/kit.gd"
## Test only: with made-up recordings of every line, each is played whole, and the game waits for it.

## Stands in for the Android app, and so for the machine's voice
class App extends RefCounted:
	var lines := []
	var t := 0.0
	func say(text):
		lines.append(text)
		t = Time.get_ticks_msec() + 300.0
	func hush():
		t = 0.0
	func talking() -> bool:
		return Time.get_ticks_msec() < t


func clip(secs: float) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_8_BITS
	w.mix_rate = 8000
	w.data = PackedByteArray()
	w.data.resize(int(8000 * secs))
	return w


func _ready():
	var lines := {}
	for l in FileAccess.get_file_as_string("res://bake/lines.txt").split("\n", false):
		if not l.begins_with("You have "):
			lines[Speech.key(l)] = clip(0.9 + 0.04 * l.length())
	var letters := {}
	for c in "abcdefghijklmnopqrstuvwxyz":
		letters[c] = clip(0.5)
	var r := Resource.new()
	r.set_meta("lines", lines)
	r.set_meta("letters", letters)
	ResourceSaver.save(r, "user://made-up.res")
	Speech.recorded = "user://made-up.res"
	var cut := []
	await open({coins = 9})
	var sp = game.speech
	var on := ["", 0.0, 0.0]
	sp.began.connect(func(k, w, s):
		if on[0] and game.clock < on[1] + on[2] - 0.05:
			cut.append([on[0], w, snappedf(game.clock - on[1], 0.1), snappedf(on[2], 0.1)])
		on[0] = w
		on[1] = game.clock
		on[2] = s
		check(k == "line", "\"%s\" is a recording" % w))
	Engine.time_scale = 2.0
	await play(0)
	for i in game.V.clues.size():
		await until(func(): return game.clue_i == i and game.up and not game.showing, 30)
		await wait(1.6)
		await sail_to(game.V.clues[i].to)
	await until(func(): return game.scene == "chart" and not game.hud.chart.sailing and not game.busy, 40)
	await wait(3)
	check(cut.is_empty(), "nobody is cut short when only sailing: %s" % [cut])
	# letters, one after another with gaps
	await play(0)
	await ready_()
	await wait(1.6)
	await tap(KEY_ENTER)
	await tap(KEY_RIGHT)
	var n := said.size()
	await tap(KEY_ENTER)
	await until(func(): return not game.word_busy)
	var at := said.slice(n).map(func(s): return snappedf(s[1] - said[n][1], 0.01))
	check(said.slice(n).map(func(s): return s[0]) == ["p", "o", "t", "pot"] and at[1] - at[0] > 0.7, "p, o, t, pot, with gaps: %s" % [at])
	# asking for more coins: the number there is isn't recorded, so it's left out
	game.to_title()
	await wait(0.4)
	game.open_ship()
	await wait(0.6)
	for i in 5:
		await tap(KEY_RIGHT)
	n = said.size()
	game.save.coins = 3
	await tap(KEY_ENTER)
	await wait(6)
	check(said.slice(n).map(func(s): return s[0]) == ["That needs 20 coins.", "Find more treasure!"], "too dear: %s" % [said.slice(n).map(func(s): return s[0])])
	await _one_voice(sp)
	DirAccess.remove_absolute("user://made-up.res")
	finish()


## Lines that are said together are all recordings, or all the machine's
func _one_voice(sp):
	for c in sp.began.get_connections():
		sp.began.disconnect(c.callable)
	var heard := []
	sp.began.connect(func(k, w, _s): heard.append([k, w]))
	var a := App.new()
	sp.app = a
	var got := "You got the sun sail!"
	var nice := "Looking good!"
	var dear := ["That needs 20 coins.", "You have 3.", "Find more treasure!"]
	var try := func(what, gone: Array) -> Array:
		var kept := {}
		for l in gone:
			kept[l] = sp.lines.get(Speech.key(l))
			sp.lines.erase(Speech.key(l))
		heard.clear()
		sp.say(what)
		await until(func(): return not sp.busy(), 20)
		for l in kept:
			if kept[l]:
				sp.lines[Speech.key(l)] = kept[l]
		return heard.duplicate(true)
	var r: Array = await try.call([got, nice], [])
	check(r == [["line", got], ["line", nice]], "both recorded: both are played %s" % [r])
	for g in [got, nice]:
		r = await try.call([got, nice], [g])
		check(r == [["text", got + " " + nice]], "without \"%s\" the machine says both, in one go %s" % [g, r])
	r = await try.call(dear, [])
	check(r == [["line", dear[0]], ["line", dear[2]]], "\"You have 3.\" is left out, and the rest are recordings %s" % [r])
	r = await try.call(dear, [dear[2]])
	check(r == [["text", " ".join(dear)]], "but if another is missing, the machine says it all %s" % [r])
	r = await try.call(nice, [nice])
	check(r == [["text", nice]], "a line by itself falls back by itself %s" % [r])
	r = await try.call(got, [nice])
	check(r == [["line", got]], "    and isn't changed by another's being missing %s" % [r])
	# word help: the letters are always the recordings, and the word is whichever there is
	for with in [true, false]:
		var pot = sp.lines["pot"]
		if not with:
			sp.lines.erase("pot")
		await play(0)
		await ready_()
		await until(func(): return not sp.busy(), 20)
		await tap(KEY_ENTER)
		await tap(KEY_RIGHT)
		heard.clear()
		await tap(KEY_ENTER)
		await until(func(): return not game.word_busy)
		await wait(0.1)
		check(heard == [["line", "p"], ["line", "o"], ["line", "t"], ["line" if with else "text", "pot"]], "word help, the word %s: %s" % ["recorded" if with else "not recorded", heard])
		sp.lines["pot"] = pot
	# with no machine's voice at all, what's recorded is still played
	sp.hush()
	sp.app = null
	var v: String = sp.voice
	sp.voice = ""
	r = await try.call([got, nice], [got])
	check(r == [["line", nice]], "no machine's voice: the one that's recorded %s" % [r])
	sp.voice = v
