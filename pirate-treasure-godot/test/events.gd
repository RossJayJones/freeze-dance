extends "res://test/kit.gd"
## Test only: every hazard, sliding back, the cannon, clouds, bumps and the bell.   -- out=<folder>

func beast(n: String) -> Dictionary:
	for z in game.voyage.beasts:
		if z.name == n:
			return z
	return {}


## An open square beside another, with room to be pushed back to
func beside(q: Vector2i) -> Array:
	for d in ARROW:
		var p: Vector2i = q - game.Sailing.DIRS[d]
		if game.voyage.free_at(p) and not game.voyage.beast_at(p) and not game.voyage.near_to(p):
			return [p, d]
	return []


func hit(what: String):
	var z := beast(what)
	if z.is_empty():
		return check(false, "there's a %s" % what)
	var s := beside(z.occ[0])
	for q in z.occ:
		if s.is_empty():
			s = beside(q)
	put(s[0])
	var from := said.size()
	await tap(ARROW[s[1]], 0.3)
	await until(func(): return game.slide.size() > 0, 3)
	key(ARROW[s[1]], true)
	await get_tree().process_frame
	check(game.way() == "", "    the arrows wait a moment")
	key(ARROW[s[1]], false)
	if what == "shark" or what == "kraken":
		await wait(0.12)
		await snap("hit-" + what)
	check(said.slice(from).any(func(x): return x[0] == game.Lines.WHOA % what), "met the %s: \"%s\"" % [what, said[-1][0]])
	await still()
	var at: Vector2i = game.sail.square(game.ms())
	check(game.voyage.free_at(at) and game.voyage.beast_at(at).is_empty() and (Vector2(at) - Vector2(s[0])).length() <= 1.5, "    and the ship is safe at %s, from %s" % [at, s[0]])
	check(game.clue_i == 0 and game.up, "    the clue is still there")


func shoot(what: String):
	var z := beast(what)
	var s := []
	for q in z.occ:
		for d in ARROW:
			for n in range(2, 5):
				var p: Vector2i = q - game.Sailing.DIRS[d] * n
				if range(1, n + 1).all(func(m): return game.voyage.free_at(q - game.Sailing.DIRS[d] * m) and game.voyage.beast_at(q - game.Sailing.DIRS[d] * m).is_empty()):
					s = [p, d]
	if s.is_empty():
		return check(false, "somewhere to shoot from")
	put(s[0], {U = 0.0, R = 90.0, D = 180.0, L = -90.0}[s[1]])
	await wait(1.1)
	await pad(JOY_BUTTON_Y)
	check(game.cannon_t < 0.5 and game.ball.visible, "the cannon fires at the %s" % what)
	if what == "kraken":
		await snap("cannon")
	check(await until(func(): return z.gone, 3), "    which gets a fright")
	await wait(0.5)
	if what == "kraken":
		await snap("scared")
	check(game.voyage.beast_at(z.get("at", z.get("lane", [Vector2i(-9, -9)])[0])).is_empty(), "    and isn't in the way")
	put(Vector2i(0, 9))
	var t := 0.0
	while z.gone and t < 60:
		await wait(1.0)
		t += 1.0
	check(not z.gone, "    it's back after %d s" % t)


func _ready():
	await open()
	Engine.time_scale = 2.0
	await play(game.LV.voyages.size() - 1)
	await ready_()
	for w in ["shark", "crocodile", "kraken"]:
		await hit(w)
	for w in ["shark", "crocodile", "kraken"]:
		await shoot(w)
	# a shark swims into the ship when it waits in its lane
	var z := beast("shark")
	put(z.lane[z.lane.size() / 2])
	var n := said.size()
	check(await until(func(): return said.size() > n and said[-1][0].begins_with("Whoa"), 20), "a shark swims into a waiting ship")
	await still()
	check(not game.voyage.in_lane(game.sail.square(game.ms())), "    which is pushed out of its lane")
	# not while picking a word, and not twice in a second
	await tap(KEY_ENTER)
	var last: float = game.last_fire
	await pad(JOY_BUTTON_Y)
	check(game.reading and game.last_fire == last, "no cannon while picking a word")
	await tap(KEY_ESCAPE)
	await wait(1.1)
	await tap(KEY_F)
	last = game.last_fire
	await tap(KEY_F)
	check(game.last_fire == last, "one ball a second")
	# the edge, and an island
	put(Vector2i(0, 0))
	game.last_wrong = -1
	key(KEY_LEFT, true)
	await wait(0.8)
	key(KEY_LEFT, false)
	check(game.sail.square(game.ms()) == Vector2i(0, 0) and game.sail.bump_at > 0, "the edge of the sea just bumps")
	# a cloudy island: no words
	var cloud: Dictionary = game.voyage.clouds[0][1]
	for d in ARROW:
		var p: Vector2i = cloud.t[0] - game.Sailing.DIRS[d]
		if game.voyage.free_at(p) and not game.voyage.beast_at(p) and game.voyage.near_to(p).size() == 1:
			put(p)
			break
	n = said.size()
	game.rest()
	await wait(0.6)
	check(said.size() == n and game.voyage.near_to(game.sail.square(game.ms())).size() == 1, "beside a cloud nothing is said")
	# the bell, while there's no clue to read
	game.up = false
	await tap(KEY_ENTER)
	check(not game.reading, "OK rings the bell when there's no clue")
	game.up = true
	# the whole shark, from above
	game.save.shark = "a"
	game.set_up(game.cur)
	await wait(0.6)
	await snap("shark-whole")
	check(beast("shark").kind == "shark", "the other shark")
	finish()
