extends "res://test/kit.gd"
## Test only: a whole show, played with the keys from a fresh save to the trophy, with a wrong letter and every trick on
## the way, then closing the game and carrying on.  -- out=<folder> level=medium [words=in,frog,his]


func _ready():
	plain = true
	seed(int(opt.get("seed", "5")))
	if opt_words():
		await open({show = {words = opt_words(), n = 0.0, left = []}})
	else:
		await open()
	var had := []
	check(game.scene == "title" and game.save.words[0] == (opt_words()[0] if opt_words() else "mud"), "a fresh game starts on the title, and its first word is mud: %s" % [game.save.words])
	await wait(0.5)
	await snap("t_title_first")
	await tap(KEY_ENTER)
	for w in 3:
		check(game.scene == "play" and game.word == game.save.words[w], "word %d is %s, layout %d, order %d" % [w + 1, game.word, game.layout, game.order])
		check(game.letters.size() == game.word.length() and game.letters.all(func(l): return l.node.visible), "all its letters are in the arena")
		check(game.hud.slots.all(func(s): return s[1].text == ""), "and the scoreboard shows only blanks")
		had.append(game.word)
		await wait(2.4)
		if w == 0:
			await tricks()
		if w == 1:   # close the game half-way through, and open it again
			await visit(game.letters[0])
			await close()
			await start()
			check(game.save.n == 1 and game.save.words[1] == had[1] and game.save.coins == 5, "opened again: same show, word 2, 5 coins")
			check(game.word == had[1], "and %s is next" % had[1])
			await wait(0.5)
			await tap(KEY_ENTER)
			await wait(1.5)
		await spell(w)
		check(await until(func(): return game.scene == "ready"), "the big jump is set up")
		await wait(1.3)
		if w == 0:
			await snap("t_ready")
		check(ear.heard[-1] == "The big jump! Press OK!", "says: " + ear.heard[-1])
		await tap(KEY_ENTER)
		check(game.scene == "jump", "OK jumps")
		if w == 0:
			await until(func(): return game.jump.phase == 1)
			await wait(0.9)
			await snap("t_jump")
		check(await until(func(): return game.scene == "party"), "over the word")
		var coins: int = game.save.coins
		check(coins == [5, 10, 20][w], "%d coins saved" % coins)
		await wait(2.9)
		check(ear.heard.slice(-2) == [game.word + "!", "You spelled %s! Hooray!" % game.word], "says: %s" % [ear.heard.slice(-2)])
		await snap("t_party%d" % w)
		check(game.hud.shown == [5, 10, 15][w], "the counter shows %d" % game.hud.shown)
		if w == 1:
			await tap(KEY_ENTER)      # OK goes on sooner; the others wait
		if w < 2:
			check(await until(func(): return game.scene == "play", 6.0), "on to the next word")
	check(await until(func(): return game.scene == "trophy", 6.0), "the trophy")
	await wait(0.62)
	await snap("t_trophy0")
	await wait(1.6)
	await snap("t_trophy1")
	check(await until(func(): return game.scene == "done", 8.0), "ends with two buttons")
	await wait(0.6)
	await snap("t_done")
	check(game.hud.shown == 20, "20 coins on the counter")
	check(ear.heard.slice(-5) == ["You won the trophy!", had[0] + ".", had[1] + ".", had[2] + ".", "Press OK to play again!"], "says: %s" % [ear.heard.slice(-5)])
	# to the garage and back again, and then another show
	await tap(KEY_RIGHT)
	await wait(0.4)
	check(ear.heard[-1] == "Garage!", "says: " + ear.heard[-1])
	await tap(KEY_ENTER)
	check(game.scene == "garage", "the garage opens from here too")
	await wait(0.5)
	await tap(KEY_ESCAPE)
	check(game.scene == "done", "and Back returns here")
	await wait(0.5)
	await snap("t_done_again")
	await tap(KEY_ENTER)
	check(await until(func(): return game.scene == "play"), "play again")
	check(game.save.n == 0 and game.save.words.all(func(w): return not w in had), "with new words: %s" % [game.save.words])
	await tap(KEY_ESCAPE)
	check(game.scene == "title", "Back goes to the title")
	await finish()


func opt_words() -> Array:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("words="):
			return Array(a.trim_prefix("words=").split(","))
	return []


## Letters in order, with a wrong one first
func spell(w: int):
	for i in game.word.length():
		if game.got > i:
			continue
		if i == 0:
			var other: Dictionary = game.letters[-1]
			var heard: int = ear.heard.size()
			await visit(other)
			check(game.got == 0 and not other.gone and other.node.visible, "a wrong letter (%s, %s) stays" % [other.ch, other.mode])
			check(game.speech.SOUNDS[other.ch] in ear.heard.slice(heard), "and says its sound")
			await snap("t_wrong%d" % w)
			await wait(0.5)
		var l: Dictionary = game.letters[i]
		var was: String = l.mode
		await visit(l)
		check(game.got == i + 1 and l.gone, "%s is taken (%s)" % [l.ch, was])
		await until(func(): return game.hud.slots[i][1].text == l.ch or game.scene != "play", 3.0)
		check(game.hud.slots[i][1].text == l.ch, "and lands on the scoreboard")


func tricks():
	put(1455, 1180)
	await wait(0.3)
	hold([KEY_RIGHT])
	await wait(0.3)
	await tap(KEY_C)
	check(not game.spin.is_empty(), "circle: a donut")
	await wait(0.4)
	await snap("t_donut")
	await wait(0.9)
	hold([])
	put(700, 1190)
	hold([KEY_RIGHT])
	await wait(0.35)
	key(KEY_T, true)
	await wait(0.4)
	check(not game.wheelie.is_empty(), "triangle: a wheelie")
	await snap("t_wheelie")
	key(KEY_T, false)
	await wait(1.2)
	hold([])
	put(1455, 1180)
	await wait(0.3)
	await tap(KEY_F)
	check(not game.flip.is_empty() and game.air, "the right trigger: a flip from the ground")
	await wait(1.2)
	# off the ramp with a letter over it, flipping in front of it
	for l in game.letters:
		if l.mode == "air" and l.i != game.got:
			put(l.x, l.y + 300)
			await wait(0.3)
			hold([KEY_UP])
			await until(func(): return game.air and game.sz > 70, 2.0)
			key(KEY_T, true)
			await wait(0.03)
			key(KEY_T, false)
			for i in 4:
				await wait(0.10)
				await snap("t_flip%d" % i)
			hold([])
			check(game.flips >= 2, "triangle in the air: a flip")
			await wait(1.0)
			break
	await tap(KEY_ENTER)
	await wait(0.8)
	check(ear.heard[-1] == game.word + ".", "OK sounds the horn and says the word: " + ear.heard[-1])
