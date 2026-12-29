extends "res://test/kit.gd"
## Test only: damaged saves, and new courses arriving while the title shows. For the second part, serve a folder that has
## a changed levels.md, and give its address: -- from=http://localhost:8467/levels.md
## gone=<an address with nothing there> checks that the game carries on without.

func _ready():
	var good := {v = 1.0, title = "Lily Pond", n = 1.0, hi = 1.0, score = [[2.0]], stars = [1.0], who = ["bear"]}
	await open({round = good, who = ["penguin", "fox"], course = 2.0})
	check(game.items == ["resume", "one", "two"] and game.who == ["penguin", "fox"], "a good save is used")
	var n := 0
	for bad_ in [{round = 5}, {round = {title = "Gone"}}, {round = []}, {who = ["fox", "fox"]}, {who = "cow"}, {course = "x"}, {course = 99}, {levels = 3},
			{title = 4}, {n = 3}, {n = "1"}, {hi = 3}, {hi = -1}, {score = null}, {score = [[]]}, {score = [["a"]]}, {score = [[1, 2, 3, 4]]}, {who = [1]}, {stars = "s"},
			{mid = true}, {mid = true, pos = [[99, 99]], holed = [false], shots = [[]], turn = 0}, {mid = true, pos = [[1, 1]], holed = [true], shots = [[]], turn = 0},
			{mid = true, pos = [["a", 1]], holed = [false], shots = [[]], turn = 0}, {mid = true, pos = [[3, 9]], holed = [false], shots = [[]], turn = 7}]:
		var top: String = bad_.keys()[0]
		game.save.d = {"round": good.duplicate()}
		if top in ["round", "course", "levels"] or (top == "who" and n < 5):
			game.save.d.merge(bad_, true)
		else:
			game.save.d.round.merge(bad_, true)
		n += 1
		game.home()
		game.who = game.save.who()
		game.save.course(3)
		game.save.levels()
		await get_tree().process_frame
		if game.items[0] == "resume":
			game.menu_ok()
			await wait(0.7)
			game.press("ok")
			await wait(0.1)
			check(game.step == "aim", "carries on in spite of %s" % bad_)
		else:
			check(game.items == ["one", "two"], "no carrying on with %s" % bad_)
	# saving happens on a spare thread: the last thing said must be what's kept, however fast they come
	await close()
	await open()
	var worst := 0
	for i in 300:
		game.save.d.course = i % 3
		game.save.d.count = i
		var from := Time.get_ticks_usec()
		game.save.write()
		worst = maxi(worst, Time.get_ticks_usec() - from)
		if i % 50 == 0:
			await get_tree().process_frame
	game.save.finish()
	check(Save.new().d.get("count") == 299.0, "300 saves at once end with the last one kept, and hold up the picture for %.1f ms at most" % (worst / 1000.0))
	# GitHub has no such file, or there's no network: the last good copy is used, or the one in the app
	if opt.has("gone"):
		var old := FileAccess.get_file_as_string("res://levels.md").replace("Hello hole", "Kept hole")
		for kept in [old, ""]:
			await close()
			await open({levels = kept, round = good, who = ["penguin", "fox"]} if kept else {round = good})
			game.LIVE = opt.gone
			game.live = true
			if kept:
				game._use_levels(game._read(game.save.levels()))
			game._fetch()
			await wait(5.0)
			game.live = false
			check(game.LV.courses[0].holes[0].title == ("Kept hole" if kept else "Hello hole") and game.save.levels() == kept, "no file at %s: %s courses, %s" % [opt.gone, game.LV.courses.size(), "the kept copy" if kept else "the app's own"])
			check(game.items[0] == "resume", "and the round left part way is still there")
	if opt.has("from"):
		await close()
		await open()
		game.LIVE = opt.from
		game.live = true
		var was: int = game.LV.courses.size()
		game._fetch()
		check(await until(func(): return game.LV.courses.size() > was, 20), "new courses arrived: %s" % [game.LV.courses.map(func(c): return c.title)])
		game.live = false
		check(game.save.levels() != "", "and were kept")
		await wait(0.5)
		await tap(KEY_ENTER)
		await wait(0.5)
		await tap(KEY_ENTER)
		await until(func(): return game.scr == "courses")
		await wait(0.6)
		await snap("many-courses")
		await tap(KEY_LEFT)
		await tap(KEY_ENTER)
		await turn()
		check(game.g.title == "Brand new", "playing one of them")
		await wait(0.6)
		await snap("new-hole")
	finish()
