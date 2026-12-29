extends "res://test/kit.gd"
## Test only: a game with recordings (clips=<file made by tools/voice.sh>), or on a machine with no voice at all (silent).


func _ready():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("clips="):
			load("res://scripts/speech.gd").recorded = a.substr(6)
	await open()
	print("      %d recorded lines" % ear.lines.size())
	await wait(0.5)
	await tap(KEY_RIGHT)
	await wait(1.0)
	await tap(KEY_ENTER)
	await wait(1.6)
	await tap(KEY_RIGHT)
	await wait(1.2)
	await tap(KEY_ENTER)
	await wait(1.5)
	var clip: AudioStreamWAV = ear.lines.get("freeze")
	if clip:
		var d := clip.data
		var first := 0
		while absi(d.decode_s16(first * 2)) < 200:
			first += 1
		check(first < clip.mix_rate * 0.01, "\"Freeze!\" starts %.1f ms into its recording" % (first * 1000.0 / clip.mix_rate))
	var t := Time.get_ticks_usec()
	key(KEY_ENTER, true)
	await until(func(): return ear.heard[-1] == "Freeze!")
	print("      \"Freeze!\" is said %.1f ms after the press" % ((Time.get_ticks_usec() - t) / 1000.0))
	key(KEY_ENTER, false)
	await wait(1.5)
	await tap(KEY_ESCAPE)
	await wait(0.6)
	await tap(KEY_ENTER)
	await wait(0.5)
	await tap(KEY_RIGHT)
	await tap(KEY_RIGHT)
	await wait(1.0)
	await tap(KEY_ENTER)
	await until(func(): return game.scene == "rest", 40)
	var counts: Array = ear.heard.filter(func(l): return l in load("res://scripts/lines.gd").COUNT)
	check(counts.size() == 10, "ten counted aloud")
	await until(func(): return game.scene == "ex", 10)
	await wait(0.5)
	check(ear.heard[-1] == "Jumping jacks!", ear.heard[-1])
	game.finale()
	await until(func(): return game.scene == "sleep", 10)
	await wait(2.5)
	var kinds := {}
	for l in ear.log_:
		kinds[l[1]] = kinds.get(l[1], 0) + 1
	print("      kinds: ", kinds)
	if ear.lines.size():
		check(kinds.keys() == ["line"], "only recordings were heard")
	elif ear.voice.is_empty():
		check(kinds.keys() == [""] and not game.speech.busy(), "no voice at all: the game goes on without it")
	check(ear.clashes.is_empty(), "never two voices at once " + str(ear.clashes))
	for c in ear.cut:
		print("      stopped early: " + c)
	finish()
