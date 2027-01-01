extends "res://test/kit.gd"
## Test only: what the quicksand and the wall cost to work out, by themselves, however busy the computer is.


func _ready():
	await open({show = {words = ["mud", "hat", "box"], n = 0.0, left = []}})
	game.start_word(1, 0)
	await wait(3.0)
	each("quicksand, nobody in it", game.sand)
	each("wall, standing", game.wall)
	put(game.wall.at.x - 60, game.wall.at.y)
	game.vx = 690.0
	await until(func(): return game.wall.smashed > 0, 2.0)
	var t := Time.get_ticks_usec()
	for i in 60:
		game.wall._process(0.016)
	print("wall, all blocks flying: %.3f ms a frame" % ((Time.get_ticks_usec() - t) / 60000.0))
	await finish()


func each(what: String, n: Node):
	var t := Time.get_ticks_usec()
	for i in 200:
		n._process(0.016)
	print("%s: %.3f ms a frame" % [what, (Time.get_ticks_usec() - t) / 200000.0])
