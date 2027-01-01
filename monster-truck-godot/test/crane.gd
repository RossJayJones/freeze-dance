extends "res://test/kit.gd"
## Test only: pictures of the crane's rescue from the real driving camera.   -- out=<folder> level=medium layouts=0,2

const LOOKS := [["plain", {paint = "green"}], ["gold", {paint = "gold"}], ["hat", {paint = "blue", top = "crown"}], ["shark", {pattern = "shark", top = "flag"}], ["dragon", {pattern = "dragon", paint = "purple"}], ["black", {paint = "black"}]]


func _ready():
	await open({show = {words = ["mud", "hat", "box"], n = 0.0, left = ["pig"]}, garage = {coins = 7.0}})
	var sand: Node3D = game.sand
	for l in opt.get("layouts", "0,2").split(","):
		for i in LOOKS.size():
			if i and l != "0":
				break
			game.save.look = game.Looks.FIRST.duplicate()
			game.save.look.merge(LOOKS[i][1], true)
			game.home()
			game.start_word(int(l), 0)
			await wait(1.2)
			put(sand.at.x + 280, sand.at.y)
			hold([KEY_LEFT])
			await until(func(): return sand.stuck, 3.0)
			hold([])
			var n := "%s%s_" % [LOOKS[i][0], l]
			for m in [1.0, 1.9, 2.6, 3.4, 4.0, 4.7, 5.5, 5.8, 6.1, 6.8, 7.4, 7.9] if i == 0 else [1.9, 6.1]:
				await until(func(): return sand.t >= m, 5.0)
				await snap(n + "%.1f" % m)
			await until(func(): return not sand.stuck, 5.0)
			for j in 3:
				hold([KEY_RIGHT])
				await wait(0.5)
				await snap(n + "drive%d" % j)
			hold([])
	await finish()
