extends "res://test/kit.gd"
## Test only: one round in each place, with pictures of its best moments.
## Options: only=<place>, tag=<in front of the pictures' names>


func _ready():
	await open()
	var tag: String = opt.get("tag", "")
	await wait(1.0)
	await snap(tag + "title")
	await tap(KEY_ENTER)
	for i in game.order.size():
		var k: String = game.place.key
		if opt.get("only", k) == k:
			await until(func(): return game.need.size() > 0)
			await wait(1.5)
			await snap(tag + k + "-1start")
			for j in 5:
				check(await rescue(tag + k + "-2" if j == 0 else ""), "%s, rescue %d" % [k, j + 1])
			await wait(1.5)
			await snap(tag + k + "-3party")
			await wait(4.75)
			await snap(tag + k + "-4inside")
		if opt.has("only"):
			break
		await until(func(): return game.place.key != k, 20)
	finish()
