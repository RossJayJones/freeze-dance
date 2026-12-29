extends "res://test/kit.gd"
## Test only: with recordings. Give it clips=<file made by tools/voice.sh>, "main" if the numbers and gems were left out, and
## "silent" for a machine that has no voice of its own. See test/clips.py. Sounds don't speed up, so neither can this.


func _ready():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("clips="):
			load("res://scripts/speech.gd").recorded = a.substr(6)
	await open()
	print("      %d recorded lines" % ear.lines.size())
	await wait(0.5)
	await tap(KEY_RIGHT)
	await wait(0.8)
	await tap(KEY_LEFT)
	game.kept.gems = 41
	for m in [[0, false, 1], [1, false, 4], [0, true, 1], [1, true, 4]]:
		await play_map(m[0], m[1], m[2], "v")
		await wait(0.4)
		var want: float = ear.left()
		check((want == 0.0 and ear.voice.is_empty() and ear.lines.is_empty()) or want > 1.0 and game.sound.duck > want - 0.3, "the start of a map takes %.1f s, and the music makes way that long" % want)
		await wait(want + 0.4)
		check(ear.left() == 0.0 and ear.queue.is_empty() and not ear.players[0].playing, "  and then it's quiet")
		await solve()
		await until(func(): return game.scene == "end", 25)
		await wait(ear.left() + 0.3)
	game.turn_over()
	await wait(2.0)
	var kinds := {}
	for l in ear.log_:
		if not kinds.has(l[1]):
			kinds[l[1]] = []
		if not kinds[l[1]].has(l[2]):
			kinds[l[1]].append(l[2])
	for k in kinds:
		print("      %s: %d different%s" % [k if k else "(silence)", kinds[k].size(), kinds[k] if kinds[k].size() < 6 else ""])
	if ear.lines.size():
		check(not kinds.has("text"), "only recordings were heard: %s" % [kinds.get("text", [])])
	else:
		check(kinds.keys() == [""] if opt.has("silent") else kinds.keys() == ["text"], "no recordings: all in the machine's voice, or none at all")
	finish()
