extends "res://test/kit.gd"
## Test only: everything that flies past, in every place: bumped into, slipped past, and met with an animal on the line.
## Options: only=<place>


func _ready():
	await open()
	await tap(KEY_ENTER)
	for i in game.order.size():
		game.turn = i
		game.put_up(game.order[i])
		if opt.get("only", game.place.key) == game.place.key:
			await _place()
	finish()


func _place():
	var p: String = game.place.key
	game.begin()
	await until(func(): return game.need.size() > 0)
	game.hz_next = INF
	check(await rescue(), p + ": the first rescue has a quiet sky" if game.hits + game.dodges == 0 else p)
	var hazards: Array = game.theme.hazards
	for k in hazards:
		# bump into it
		if not await _call(k, 700, 250):
			continue
		var said: int = ear.heard.size()
		var hits: int = game.hits
		await until(func(): return _fly_at(false) or game.hits > hits)
		hold([])
		check(game.hits == hits + 1 and game.hz.hit, "%s: bump into %s" % [p, k])
		await wait(0.18)
		await snap("%s-%s-bump" % [p, k])
		if k == "santa":
			await until(func(): return game.presents.size() > 0, 1.0)
			await wait(0.45)
			await snap("santa-treat")
			check(game.presents.size() == 1, "Santa drops a present")
		check(ear.heard.size() > said, "  says " + str(ear.heard.slice(said)))
		hold([KEY_LEFT])
		await wait(0.1)
		check(game._steer() != Vector2.ZERO and game.clock < game.dizzy and game.v * game.hz.dir > 0, "  dizzy: the arrows do nothing")
		hold([])
		await until(func(): return game.hz == null, 14)
		check(game.state == "fly" and game.clock > game.dizzy, "  and carries on")
		# slip past it
		await _call(k, 500, 160)
		var d: int = game.dodges
		await until(func(): return _fly_at(true) or game.hz == null, 14)
		hold([])
		check(game.dodges == d + 1 and game.hits == hits + 1, "%s: slip past %s" % [p, k])
		await until(func(): return game.hz == null, 14)
	# with an animal on the line
	if game.need.is_empty():
		game.spawn()
	await fly(game.need[0].x)
	await tap(KEY_ENTER)
	await until(func(): return game.state == "carry")
	var name_: String = game.heli.cargo.who.name
	await _call(hazards[0], 700, 200)
	var h: int = game.hits
	await until(func(): return _fly_at(false) or game.hits > h)
	hold([])
	await wait(0.3)
	await snap(p + "-whoa")
	check(game.hits == h + 1 and game.heli.cargo != null and game.state == "carry", "%s: a bump while carrying: %s holds on, %s" % [p, name_, ear.heard[-1]])
	await until(func(): return game.hz == null, 14)
	await _call(hazards[1], 700, 160)
	await until(func(): return game.hz.brushed or game.hz.passed or _under_it(), 14)
	hold([])
	check(game.hz.brushed and game.hits == h + 1, "%s: a brush past the animal below" % p)
	game.clear_sky()
	await wait(0.4)
	hold([KEY_RIGHT])
	check(await until(func(): return game.state == "deliver"), p + ": and home")
	hold([])
	await until(func(): return game.state == "fly")


## Ask for one of them, and wait for it, with a picture of the warning
func _call(k: String, x: float, y: float) -> bool:
	game.hz_next = INF                   # nothing else meanwhile
	await fly(x, y, 60, 6)
	hold([])
	game.last_in = game.clock
	game.saved = clampi(game.saved, 1, 3)
	game.force_hz = k
	game.hz_next = 0.0
	if not await until(func(): return not game.warn.is_empty(), 5):
		check(false, "warning for " + k)
		return false
	await wait(0.5)
	await snap("%s-%s-warn" % [game.place.key, k])
	check(game.warn.get("k", "") == k, "%s: \"%s\" for %s" % [game.place.key, ear.heard[-1], k])
	return await until(func(): return game.hz != null, 4)


## Fly into its way, or out of it
func _fly_at(away: bool) -> bool:
	if game.hz == null or game.hz.passed:
		return true
	var c: float = game.hz.here().y + game.hz.h.oy
	var to: float = c - 13
	if away:
		to = 370.0 if c < 250 else 150.0
		if absf(c - 270) < 70:
			to = 370.0 if absf(c - 370) > absf(c - 150) else 150.0
	hold([] if absf(game.y - to) < 14 else [KEY_DOWN if to > game.y else KEY_UP])
	return false


## High enough for it to pass between the helicopter and the animal
func _under_it() -> bool:
	if game.hz.t < 0.1:
		game.hz.y = game.y + 213 - game.hz.h.oy
	return false
