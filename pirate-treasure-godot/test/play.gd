extends "res://test/kit.gd"
## Test only: sails every voyage from the title to the X with real keys, and asks the parrot about every different word.
##   -- [from=0] [to=7] [speed=4] [level=...]

func _ready():
	await open()
	Engine.time_scale = float(opt.get("speed", "4"))
	var asked := {}
	for k in range(int(opt.get("from", "0")), int(opt.get("to", str(game.LV.voyages.size() - 1))) + 1):
		var had: int = game.save.coins
		await play(k)
		check(game.cur == k and game.V.title == game.LV.voyages[k].title, "voyage %d, %s" % [k + 1, game.V.title])
		check(game.sound.song.ends_with(game.Sound.TUNES[game.V.tune if game.V.tune >= 0 else k % 3]) and game.sound.music.playing, "    its own tune: " + game.sound.song)
		var words := 0
		for i in game.V.clues.size():
			var c: Dictionary = game.V.clues[i]
			if not await until(func(): return game.clue_i == i and game.up and not game.showing, 30):
				check(false, "    clue %d came" % (i + 1))
				break
			check(" ".join(game.hud.clue.words.map(func(w): return w.word + w.punct)) == " ".join(c.text.split(" ", false)), "    clue %d: %s" % [i + 1, c.text])
			var paid := 0
			var first := true
			for w in game.hud.clue.words.size():
				var o: Dictionary = game.hud.clue.words[w]
				if asked.has(o.low) or (o.kind != "sound" and asked.has(o.low)):
					continue
				asked[o.low] = 1
				if first:
					await tap(KEY_ENTER)
					first = false
				while game.word != w:
					await tap(KEY_RIGHT if w > game.word else KEY_LEFT)
				var from := said.size()
				var coins: int = game.save.coins
				await tap(KEY_ENTER)
				await until(func(): return not game.word_busy, 12)
				await wait(0.8)
				var heard := said.slice(from).map(func(s): return s[0])
				var L: GDScript = game.Lines
				var want: Array = []
				if o.kind == "sound":
					for g in o.gs:
						want.append(g if game.speech.letters else L.SOUNDS.get(g.to_lower(), g))
				want.append(L.WHOLE.get(o.low, o.low))
				if game.speech.letters:       # a group of letters is one or two clips, each told by the group's name
					var one := []
					for h in heard:
						if one.is_empty() or one[-1] != h or not h in o.gs:
							one.append(h)
					heard = one
					want = Array(want)
				check(heard.map(func(h): return h.to_lower()) == want.map(func(h): return h.to_lower()), "    \"%s\": %s" % [o.word, " ".join(heard)])
				paid += game.save.coins - coins
			if not first:
				check(paid <= 2, "    %d coins for words" % paid)
				await tap(KEY_ESCAPE)
				check(not game.reading, "    Back stops picking words")
			words += paid
			# somewhere wrong first
			if i == 0 and game.V.islands.size() > 2:
				var wrong: int = range(game.voyage.isl.size()).filter(func(n): return n != c.to and not game.voyage.isl[n].cloud)[k % 2]
				var from := said.size()
				if await sail_to(wrong):
					await still()
					await wait(0.3)
					var near: Array = game.voyage.near_to(game.sail.square(game.ms()))
					if not c.to in near:
						check(said.size() > from and said.slice(from).any(func(s): return s[0].contains("Read the clue again")) and game.clue_i == i, "    a wrong island: %s" % [said.slice(from).map(func(s): return s[0])])
			var before: int = game.save.coins
			check(await sail_to(c.to, i % 2 == 0), "    sailed to it")
			if not c.last:
				await until(func(): return game.save.coins > before, 5)
				check(game.save.coins == before + 1, "    a coin for reading")
			else:
				await until(func(): return game.save.coins > before, 8)
				check(game.voyage.shown and game.save.coins == before + 5, "    the treasure, and 5 coins")
		check(await until(func(): return game.scene == "chart" and not game.busy, 25), "    back at the chart")
		check(game.save.done.has(game.LV.voyages[k].title) and await until(func(): return not game.hud.chart.sailing, 15), "    with its flag, and the ship has sailed on")
		check(game.save.coins == had + 5 + game.LV.voyages[k].clues.size() - 1 + words, "    %d coins" % game.save.coins)
		check(game.hud.chart.sel == game.hud.chart.next, "    the next island is picked")
		game.to_title()
		await wait(0.5)
	# saved, and there again after starting afresh
	var was := [game.save.coins, game.save.done.duplicate(), game.save.voyage]
	await close()
	await start()
	check([game.save.coins, game.save.done, game.save.voyage] == was, "everything's still there after starting again: %s" % [was])
	print("words asked about: %d" % asked.size())
	finish()
