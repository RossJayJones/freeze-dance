extends "res://test/kit.gd"
## Test only: every word from start to finish, with what is said and when; hints; Back and hush in the middle of a letter.
## -- out=<folder> level=medium have=all|none    (what baked/voice.res should hold)


func _ready():
	await open()
	var all: bool = opt.get("have", "all") == "all"
	check(ear.letters.size() == (26 if all else 0), "%d letters are recorded, %d lines" % [ear.letters.size(), ear.lines.size()])
	var some: String = opt.get("words", ",".join(game.Save.Pictures.WORDS))
	for w in some.split(","):
		await word_(w, all)
	await hints(all)
	await hushes(all)
	check(ear.clashes.is_empty(), "never two things at once: %s" % [ear.clashes])
	await finish()


func said(from: int, kind := "") -> Array:
	return ear.log_.slice(from).filter(func(e): return kind == "" or e[1] == kind)


func word_(w: String, all: bool):
	var kind := "letter" if all else "text"
	game.save.words = [w, "cat" if w != "cat" else "dog", "sun" if w != "sun" else "pig"]
	game.save.n = 0
	game.start_word()
	await wait(2.6)
	var n: int = ear.log_.size()
	await visit(game.letters[-1])
	var wrong := said(n)
	check(game.got == 0 and wrong.map(func(e): return [e[1], e[2]]).has([kind, w[-1] if all else ear.SOUNDS[w[-1]]]), "%s: the wrong letter: %s" % [w, wrong.map(func(e): return e[2])])
	n = ear.log_.size()
	var many := w.length()
	for i in many:
		if game.got <= i:
			await visit(game.letters[i])
	await until(func(): return game.scene == "ready")
	var got: Array = said(n).filter(func(e): return e[1] == kind and (all or e[2] in ear.SOUNDS.values())).map(func(e): return e[2])
	check(got == Array(w.split("")).map(func(c): return c if all else ear.SOUNDS[c]), "%s: picking up says %s" % [w, got])
	await wait(2.6)
	n = ear.log_.size()
	var over := []
	await tap(KEY_ENTER)
	var t := get_process_delta_time()
	while game.scene == "jump":
		if over.size() < many and game.jump.x >= game.spot(over.size()):
			over.append(ear.clock)
		await get_tree().process_frame
	await wait(0.7)
	var j := said(n)
	var off := []
	for i in many:
		off.append(snappedf(j[i][0] + (j[i][3] / 2.0 if all else 0.1) - over[i], 0.01))
	check(j.size() > many and j.slice(0, many).map(func(e): return e[2]) == Array(w.split("")).map(func(c): return c if all else ear.SOUNDS[c]) and ear.key(j[many][2]) == w,
		"%s: the jump says %s" % [w, j.map(func(e): return "%s at %.2f for %.2f" % [e[2], e[0] - j[0][0], e[3]])])
	check(off.all(func(o): return absf(o) < (0.12 if many < 4 else 0.2)), "%s: each sound's middle is this far from its letter: %s s" % [w, off])
	check(j[many - 1][0] + j[many - 1][3] < j[many][0] or not all, "%s: and the whole word comes after the last sound" % w)
	await until(func(): return game.scene == "play")


func hints(all: bool):
	game.save.words = ["dog", "cat", "sun"]
	game.save.n = 0
	game.start_word(0, 0)
	await wait(5.0)
	for i in 3:
		var n: int = ear.log_.size()
		game.last_in = game.clock - 20.0
		game.nag_at = game.last_in
		await wait(0.1)
		await until(func(): return not ear.busy())
		var h := said(n)
		print("      ", h.map(func(e): return "%s at %.2f for %.2f" % [e[2], e[0] - h[0][0], e[3]]))
		var want: Array = [["dog."], ["d", "o", "g", "dog."], ["Listen.", "d", "Can you find it?"]][i]
		check(h.map(func(e): return ear.key(e[2])) == want.map(func(x): return ear.key(x if all or x.length() > 1 else ear.SOUNDS[x])), "hint %d is right" % (i + 1))
	# picking a letter up in the middle of a hint ends the hint
	game.last_in = game.clock - 20.0
	game.nag_at = game.last_in
	game.nag = 1
	await wait(0.5)
	var n: int = ear.log_.size()
	game.take(game.letters[0])
	await wait(3.0)
	var h := said(n)
	check(not "o" in h.map(func(e): return e[2]) and h[-1][2] in ["d", "duh"], "picking up a letter ends a hint: %s" % [h.map(func(e): return e[2])])


func hushes(all: bool):
	for how in ["back", "away"]:
		game.start_word(0, 0)
		await wait(4.0)
		ear.letter("m")
		await wait(0.2)
		check(ear.busy() and ear.player.playing == all, "%s: in the middle of a letter" % how)
		var n: int = ear.log_.size()
		if how == "back":
			await tap(KEY_ESCAPE, 0.02)
			check(game.scene == "title", "Back goes to the title")
		else:
			get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
		await get_tree().process_frame
		check(not ear.player.playing and not ear.queue, "and it's quiet at once")
		await wait(0.8)
		check(not "m" in ear.log_.slice(n).map(func(e): return e[2]), "and stays so")
