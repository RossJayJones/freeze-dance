extends "res://test/kit.gd"
## Test only: a picture of each word in the arena, before the big jump and after it, and on the trophy's cards.
## Also the words left in an older save, and what the next shows hold.  -- out=<folder> level=medium [words=in,frog]


func _ready():
	# a save from before there were any others: this show carries on, and the new words come before the old ones again
	await open({show = {words = ["mud", "hat", "box"], n = 1.0, left = ["pig", "sun", "cat"]}, garage = {coins = 7.0}})
	var s = game.save
	var pics = game.Save.Pictures
	check(s.words == ["mud", "hat", "box"] and s.n == 1 and s.coins == 7, "an older save carries on at the same word, with its coins")
	check(s.left.size() == 13 and pics.WORDS.all(func(w): return (w in s.left) == (w in ["pig", "sun", "cat"] or not w in pics.FIRST)), "with the added words mixed in: %s" % [s.left])
	var t := Time.get_ticks_usec()
	s.new_show()
	print("      next: %s, in %d us" % [s.words, Time.get_ticks_usec() - t])
	var again = game.Save.new()
	check(again.words == s.words and again.left == s.left, "and only once")
	var seen := {}
	var worst := 0
	var pairs := 0
	var plain := 0
	for i in 220:
		var was: Array = s.words
		t = Time.get_ticks_usec()
		s.new_show()
		worst = maxi(worst, Time.get_ticks_usec() - t)
		for w in s.words:
			seen[w] = seen.get(w, 0) + 1
			pairs += int(w in was and s.words[0] == was[-1])
		plain += int(s.words.filter(func(w): return w in pics.PLAIN).size() > 1)
	check(seen.size() == pics.WORDS.size() and seen.values().max() - seen.values().min() <= 2 and pairs == 0, "220 shows use every word equally: %s" % [seen])
	print("      %d of them have two words without a picture; the slowest took %d us" % [plain, worst])
	var some: PackedStringArray = opt.get("words", ",".join(pics.WORDS.slice(pics.FIRST.size()))).split(",")
	for w in some:
		game.save.words = [w, "cat", "dog"]
		game.save.n = 0
		game.start_word(some.find(w) % 3)
		await wait(2.6)
		check(game.letters.size() == w.length() and game.hud.slots.filter(func(x): return x[0].visible).size() == w.length(), "%s: %d letters and slots" % [w, w.length()])
		await snap("w_%s_play" % w)
		game.finale()
		await wait(1.4)
		await snap("w_%s_ready" % w)
		game.launch()
		await until(func(): return game.scene == "jump" and game.jump.phase == 1)
		await wait(0.9)
		await snap("w_%s_jump" % w)
		await until(func(): return game.scene == "party")
		await wait(2.9)
		await snap("w_%s_party" % w)
	for i in range(0, some.size() - 2, 2):
		game.save.words = Array(some.slice(i, i + 3))
		game.trophy()
		await until(func(): return game.scene == "done")
		await wait(0.6)
		await snap("w_cards%d" % (i / 2))
	await finish()
