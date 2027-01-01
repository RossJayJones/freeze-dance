extends "res://test/kit.gd"
## Test only: every stunt job, played with the keys: the wrong things first, then the right one, with help on the way; then
## closing and carrying on, Back, a controller, a mouse, and the trophy.  -- out=<folder> level=medium

const Jobs := preload("res://scripts/jobs.gd")


func _ready():
	plain = true
	await open({show = {words = ["mud", "hat", "box"], n = 1.0, left = ["pig"]}, garage = {coins = 7.0}})
	for j in Jobs.JOBS:
		check(j[0].right(1) in [".", "!"] and not j[0].contains(","), "job: %s" % j[0])
		for w in Jobs.words(j[0]):
			for pair in ["sh", "th", "ch", "ck", "ng", "wh", "ph", "qu", "ee", "oo", "ll", "ss"]:
				if w.contains(pair) and not w in Jobs.BY_SIGHT:
					check(false, "'%s' in %s has no sound of its own" % [pair, w])
	await wait(0.5)
	await tap(KEY_RIGHT)
	await tap(KEY_RIGHT)
	await wait(0.4)
	check(ear.heard[-1] == "Stunt jobs!" and game.sel == 2, "two to the right on the title is: " + ear.heard[-1])
	await snap("j_title")
	await tap(KEY_ENTER)
	check(await until(func(): return game.scene == "job"), "OK opens the stunt jobs")
	await wait(4.0)
	check(ear.heard.slice(-2) == ["Read the job, then do it!", "Press OK to hear the sounds."], "says: %s" % [ear.heard.slice(-2)])
	for i in Jobs.JOBS.size():
		await job(i)
		if i == 1:
			await again()
	check(await until(func(): return game.scene == "done", 25.0), "after the last job, the trophy")
	await wait(0.6)
	await snap("j_trophy")
	check(ear.heard.slice(-2) == ["You won the trophy!", "Press OK to play again!"], "says: %s" % [ear.heard.slice(-2)])
	check(game.save.coins == 7 + 45 and game.hud.shown == game.save.coins, "%d coins, and %d on the counter" % [game.save.coins, game.hud.shown])
	check(game.save.words == ["mud", "hat", "box"] and game.save.n == 1 and game.save.job == 0, "the spelling show is where it was, and the jobs start again")
	await tap(KEY_ENTER)
	check(await until(func(): return game.scene == "job" and game.stunts.at == 0), "play again starts the jobs again")
	await wait(2.0)
	await others()
	await tap(KEY_ESCAPE)
	check(game.scene == "title" and not game.hud.sentence.visible and game.stunts.things.is_empty(), "Back goes to the title")
	await wait(0.5)
	await tap(KEY_ENTER)
	check(await until(func(): return game.scene == "play") and game.letters.size() == 3 and game.word == "hat", "and Play still spells, from the same word: " + game.word)
	check(ear.clashes.is_empty(), "never two things at once: %s" % [ear.clashes])
	await finish()


## Drive at a thing from open ground, with one arrow
func go_to(t: Dictionary):
	var down: bool = t.y > 1250
	put(t.x, t.y + (-300.0 if down else 300.0))
	await wait(0.3)
	hold([KEY_DOWN if down else KEY_UP])
	await until(func(): return t.up >= 0.0 or t.gone, 2.5)
	hold([])


func job(i: int):
	var st = game.stunts
	var line: String = Jobs.JOBS[i][0]
	var from: int = ear.heard.size()
	check(st.at == i and st.phase == "do" and game.hud.sentence.words.size() == line.split(" ").size(), "job %d is up: %s" % [i + 1, line])
	await wait(1.6)
	await snap("j_%d_read" % (i + 1))
	if i in [0, 5]:
		await help(i)
	for t in st.things.duplicate():
		if t.right:
			continue
		await go_to(t)
		check(t.up >= 0.0 and st.phase == "do" and not t.gone, "%s: %s flies up, and nothing is lost" % [line, t.id])
		await wait(0.35)
		await snap("j_%d_wrong" % (i + 1))
		put(1455, 1130)
		check(await until(func(): return t.up < 0.0, 4.0) and t.parts.all(func(p): return p.node.position.is_equal_approx(p.home)), "and comes back")
	var before: Array = ear.heard.slice(from).filter(func(h): return h in [line, Jobs.praise(line)])
	check(before.is_empty(), "the sentence hasn't been read out")
	for t in st.things:
		if t.right:
			await go_to(t)
			check(t.gone and st.phase == "won", "%s is right" % t.id)
			break
	await wait(0.5)
	await snap("j_%d_done" % (i + 1))
	await wait(1.6)
	check(ear.heard[-1] == Jobs.praise(line), "then it says: " + ear.heard[-1])
	check(game.save.job == (i + 1) % Jobs.JOBS.size(), "and the place is saved")
	await wait(0.6)
	await snap("j_%d_free" % (i + 1))
	# free driving still works, and the next comes by itself, or sooner with OK
	put(1455, 1130)
	hold([KEY_RIGHT])
	var x: float = game.sx
	await wait(0.6)
	hold([])
	check(game.sx > x + 100, "free driving")
	if i % 2 and i < 7:
		await tap(KEY_ENTER)
	if i < 7:
		check(await until(func(): return st.phase == "do", 14.0), "the next job comes")


func help(i: int):
	var st = game.stunts
	var words := Jobs.words(Jobs.JOBS[i][0])
	put(1100, 1130)
	hold([KEY_RIGHT])
	await wait(0.4)
	await tap(KEY_ENTER)
	hold([])
	var x: float = game.sx
	check(st.helping(), "OK opens help")
	for w in words.size():
		var from: int = ear.heard.size()
		if w == 0:
			from = maxi(0, from - 1)
		else:
			await tap(KEY_RIGHT)
		await wait(0.55)
		if w == words.size() - 1:
			await snap("j_help%d" % (i + 1))
		await until(func(): return not ear.busy(), 8.0)
		var want := ["The."] if words[w] == "the" else Array(words[w].split("")).map(func(c): return ear.SOUNDS[c])
		check(ear.heard.slice(from).slice(-want.size()) == want, "%s sounds as %s" % [words[w], ear.heard.slice(from)])
	check(absf(game.sx - x) < 5, "and the truck has waited")
	await tap(KEY_RIGHT)
	check(st.picked == words.size() - 1, "it stops at the last word")
	if i:
		await tap(KEY_ESCAPE)
		check(not st.helping() and game.scene == "job", "Back closes help, and stays in the job")
	else:
		await tap(KEY_UP)
		check(not st.helping(), "an arrow up drives on")


## Close the game, open it again and carry on
func again():
	await close()
	await start()
	check(game.save.job == 2, "opened again: job 3 is next")
	await wait(0.5)
	await tap(KEY_RIGHT)
	await tap(KEY_RIGHT)
	await tap(KEY_ENTER)
	await until(func(): return game.scene == "job" and game.stunts.phase == "do")


func others():
	await pad(JOY_BUTTON_A)
	check(game.stunts.helping(), "cross opens help")
	await pad(JOY_BUTTON_DPAD_RIGHT)
	check(game.stunts.picked == 1, "the D-pad moves along")
	await pad(JOY_BUTTON_X)
	check(not game.stunts.helping(), "square closes it")
	put(1455, 1130)
	await wait(0.5)
	await pad(JOY_BUTTON_B)
	check(not game.spin.is_empty(), "circle still spins")
	await wait(1.4)
	var s = game.hud.sentence
	await click(s.board.position + s.card.position + s.words[2].rect.get_center())
	check(game.stunts.picked == 2, "a tap on a word sounds it")
	await click(Vector2(960, 700))
	check(not game.stunts.helping(), "and a tap on the ground drives on")
	await wait(1.0)      # a letter that was cut off counts as heard to its end
	put(1455, 1130)
	game.target = {}
	game.last_in = game.clock - 30.0
	await wait(0.4)
	check(ear.heard[-1] == "Read the job, then do it!", "if nobody drives it says: " + ear.heard[-1])
