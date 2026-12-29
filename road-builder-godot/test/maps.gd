extends "res://test/kit.gd"
## Test only: sets out many maps of every size, mode and level, to see that there's always room for everything on them, and how
## long that takes. Options: many=<of each, 60>


func _ready():
	await open()
	game.set_process(false)
	var most := {}
	var slow := 0
	var n := 0
	for size_ in 2:
		for hard in [false, true]:
			for level in range(1, 7):
				for i in int(opt.get("many", "60")):
					game.quality.opt.seed = str(i)
					game.sel = size_
					game.hard = hard
					game.level = level
					game.board = game._make(size_, hard, level)
					var t := Time.get_ticks_usec()
					game.new_turn(false)
					slow = maxi(slow, Time.get_ticks_usec() - t)
					game.stage._live(0.016)
					game.stage._shadows()
					n += 1
					for k in game.stage.many:
						most[k] = maxi(most.get(k, 0), game.stage.many[k].multimesh.visible_instance_count)
					if i % 20 == 0:
						await get_tree().process_frame
	var tight := {}
	for k in most:
		if most[k] >= game.stage.many[k].multimesh.instance_count:
			tight[k] = most[k]
	check(true, "%d maps set out, the slowest in %.1f ms" % [n, slow / 1000.0])
	check(tight.keys().all(func(k): return k in ["grass", "mound:0", "mound:1", "mound:2", "pot", "brush", "pencil", "barrier", "sign_dig"]), "full up: %s" % tight)
	print("      the most of each: ", most)
	finish()
