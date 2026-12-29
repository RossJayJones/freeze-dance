extends "res://test/kit.gd"
## Test only: with made-up recordings of every line, each is played whole, and the game waits for it.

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
	DirAccess.remove_absolute("user://made-up.res")
	finish()
