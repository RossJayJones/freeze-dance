extends "res://test/kit.gd"
## Test only: a picture of every screen.   -- out=<folder> size=1920x1080 only=<number of one call>

func _ready():
	await open()
	await wait(0.8)
	await snap("0-title")
	for n in 5:
		if opt.has("only") and int(opt.only) != n:
			continue
		await until(func(): return game.scr == "title")
		await wait(0.5)
		await tap(KEY_ENTER)
		game.deck = game.Calls.CALLS.duplicate()
		game.nth = n
		if n % 2:
			game.turn += 1
			game.to_turn()
		await wait(0.8)
		var p := "%d-" % (n + 1)
		await snap(p + "a-turn")
		await tap(KEY_ENTER)
		await wait(0.6)
		await snap(p + "b-ring")
		await tap(KEY_ENTER)
		await wait(2.0)
		await snap(p + "c-call")
		await tap(KEY_ENTER)
		await wait(0.5)
		await choose((game.Calls.VEHICLES.find(the_call().vehicle) + 1) % 3)
		await tap(KEY_ENTER)
		await wait(0.55)
		await snap(p + "d-silly")
		await wait(1.5)
		await choose()
		await wait(0.4)
		await snap(p + "e-picked")
		await tap(KEY_ENTER)
		await scene("drive")
		var i := 0
		while await waiting():
			i += 1
			if i == 1:
				await wait(3.4)
			await snap(p + "f-waiting-%d" % i)
			key(KEY_ENTER, true)
			await wait(0.8)
			key(KEY_ENTER, false)
			await wait(0.5)
			await snap(p + "f-waiting-%d-gone" % i)
		for k in 8:
			if game.scr != "rescue":
				break
			await wait(0.85 if k else 0.5)
			await snap(p + "g-rescue-%d" % k)
		await scene("end")
		await wait(2.0)
		await snap(p + "h-end")
		if n < 4:
			await tap(KEY_ESCAPE)
	if not opt.has("only"):
		await scene("party", 30)
		await wait(4.0)
		await snap("6-party")
	finish()
