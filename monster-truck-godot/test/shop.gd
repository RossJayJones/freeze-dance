extends "res://test/kit.gd"
## Test only: pictures of the things in the garage, tried on there and then worn in the arena.
## "scenes": two whole outfits instead, close to letters, in the big jump, by the trophy, in the quicksand and carrying a prize.
## -- out=<folder> level=medium [scenes] [only=shark,crown] [over=paint:blue,top:crown]   (over: worn with every one)


func _ready():
	await open({show = {words = ["mud", "hat", "box"], n = 0.0, left = []}, garage = {coins = 130.0}})
	if opt.has("scenes"):
		await scenes("dragon", {pattern = "dragon", paint = "green", rims = "spikes", top = "crown", trail = "rainbow"})
		await scenes("shark", {pattern = "shark", paint = "blue", rims = "glow", top = "flag", trail = "bubbles"})
		await finish()
		return
	var base: Dictionary = game.save.look.duplicate()
	for o in opt.get("over", "").split(",", false):
		base[o.get_slice(":", 0)] = o.get_slice(":", 1)
	var shop: Array = game.Looks.SHOP
	for r in shop.size():
		for c in shop[r][1].size():
			var it: Array = shop[r][1][c]
			var id := "%s_%s" % [shop[r][0], it[0]]
			if opt.has("only") and not it[0] in opt.only.split(","):
				continue
			if not opt.has("only") and it[2] in [0, 5, 15]:
				continue
			game.home()
			game.save.look = base.duplicate()
			game.open_garage()
			game.look_at_item(r, c)
			game.turn = -0.75
			await wait(1.0)
			await snap("s_%s_shelf" % id)
			game.save.look[shop[r][0]] = it[0]
			game.home()
			game.truck.wear(game.save.look)
			await wait(0.5)
			await snap("s_%s_title" % id)
			game.start_word(1, 0)
			await wait(2.2)
			put(1000, 1180)
			await wait(0.2)
			hold([KEY_RIGHT])
			await wait(0.95)
			await snap("s_%s_arena" % id)
			hold([])
	await finish()


func scenes(id: String, look: Dictionary):
	game.save.look = look
	game.home()
	game.start_word(1, 0)
	await wait(2.2)
	var l: Dictionary = game.letters[1]
	for way in [[-420, -140, KEY_RIGHT], [-420, 170, KEY_RIGHT]]:     # past a letter, behind it and in front
		put(l.x + way[0], l.y + way[1])
		hold([way[2]])
		await until(func(): return game.sx > l.x - 20 or game.sx > 2700, 2.0)
		await snap("z_%s_by%d" % [id, way[1]])
		await until(func(): return game.sx > l.x + 260, 1.0)
		await snap("z_%s_past%d" % [id, way[1]])
		hold([])
		await wait(0.5)
	game.finale()
	await wait(1.4)
	await snap("z_%s_ready" % id)
	game.launch()
	await until(func(): return game.scene == "jump" and game.jump.phase == 1)
	await wait(0.7)
	await snap("z_%s_jump" % id)
	await until(func(): return game.scene == "party")
	game.save.n = 3
	game.trophy()
	await until(func(): return game.scene == "done")
	await wait(1.0)
	await snap("z_%s_trophy" % id)
	game.home()
	game.start_word(1, 0)
	await wait(1.5)
	put(game.sand.at.x + 280, game.sand.at.y)
	hold([KEY_LEFT])
	await until(func(): return game.sand.stuck, 3.0)
	await wait(0.6)
	hold([])
	await snap("z_%s_sand" % id)
	game.home()
	game.start_jobs()
	await wait(1.0)
	game.stunts.open(1)
	await wait(1.5)
	for o in game.stunts.things:
		if o.right:
			put(o.x - 300, o.y)
			hold([KEY_RIGHT])
			await until(func(): return game.stunts.phase == "won", 3.0)
			hold([])
			break
	await wait(3.6)
	for k in [KEY_RIGHT, KEY_DOWN, KEY_UP]:
		put(1400, 1000)
		hold([k])
		await wait(0.45)
		await snap("z_%s_prize%d" % [id, k])
		hold([])
