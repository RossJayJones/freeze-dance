extends "res://test/kit.gd"
## Test only: the quicksand with its crane, and the wall, played with real keys. In from all sides, and lifted out with nothing
## pressed, arrows held, OK, everything at once, a controller or a tap; the mud; landing in it; the wall from every side and at
## every speed; both with something riding along; Back in the middle; and whether any of it stands in anybody's way.
## -- out=<folder> level=medium part=quick,more,bash,jobs   (it's long, so the parts can be run one by one)

const Jobs := preload("res://scripts/jobs.gd")
const Stunts := preload("res://scripts/stunts.gd")
const LINES := ["Uh oh! Stuck in the sand!", "Here comes the crane!", "All muddy!"]
const LONG := 7.95      # a rescue that nobody hurries, in seconds
var sand: Node3D
var wall: Node3D


func _ready():
	plain = true
	await open({show = {words = ["mud", "hat", "box"], n = 0.0, left = ["pig"]}, garage = {coins = 7.0}})
	sand = game.sand
	wall = game.wall
	check(not sand.on and not wall.on, "neither is on the title")
	routes()
	for l in 3:
		await round_(l)
		await wait(2.2)
		await snap("a_layout%d" % (l + 1))
	var parts: PackedStringArray = opt.get("part", "quick,more,bash,jobs").split(",")
	if "quick" in parts:
		await quick()
	if "more" in parts:
		await more()
	if "bash" in parts:
		await bash()
	if "jobs" in parts:
		await stunts_()
	check(ear.clashes.is_empty(), "never two things at once: %s" % [ear.clashes])
	for l in LINES + ["Smash!"]:
		check(ear.heard.count(l) <= 2, "%s said %d times at most twice" % [l, ear.heard.count(l)])
	check(game.save.coins >= 7, "no coins lost: %d" % game.save.coins)
	await finish()


func round_(l: int):
	game.home()
	game.start_word(l, 0)
	await wait(0.1)


# ---------------------------------------------------------------- does either stand in the way?

func flat(p: Vector2) -> Vector2:
	return Vector2(p.x, p.y / game.KY)


func gap(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> float:
	var near := Geometry2D.get_closest_points_between_segments(flat(a), flat(b), flat(c), flat(d))
	return near[0].distance_to(near[1])


func routes():
	for l in 4:
		var places := [Vector2(1455, 970)]
		if l < 3:
			for p in game.PLANS[l]:
				places.append(p[1] if p[0] == "ground" else game.RAMPS[p[1]] if p[0] == "air" else Vector2(game.CARS[p[1]][0], game.CARS[p[1]][1]))
		else:
			places.append_array(Stunts.SPOTS)
		var s: Vector2 = sand.PLACES[l]
		var w: Vector2 = wall.PLACES[l][0]
		var along: Vector2 = Vector2.from_angle(deg_to_rad(wall.PLACES[l][1])) * Vector2(1, game.KY) * wall.HALF
		var by_sand := INF
		var by_wall := INF
		for a in places:
			for b in places:
				if a != b:
					by_sand = minf(by_sand, gap(s, s, a, b))
					by_wall = minf(by_wall, gap(w - along, w + along, a, b))
		# and where a jump can come down: straight on from each ramp, up to 560 units
		var land_s := INF
		var land_w := INF
		for r in game.RAMPS:
			for d in [Vector2(560, 0), Vector2(0, 560 * game.KY)]:
				land_s = minf(land_s, gap(s, s, r - d, r + d))
				land_w = minf(land_w, gap(w - along, w + along, r - d, r + d))
		var car := INF
		for c in game.CARS:
			var at := Vector2(c[0], c[1])
			car = minf(car, minf(gap(s, s, at, at) - 100.0, gap(w - along, w + along, at, at)))
		var apart := gap(s, s, w - along, w + along)
		var what: String = "layout %d" % (l + 1) if l < 3 else "stunt jobs"
		check(by_sand > sand.CATCH + 60, "%s: the straight ways pass the quicksand by %d, and it catches at 150" % [what, by_sand])
		check(by_wall > 100, "%s: and the wall by %d, with half a truck 78" % [what, by_wall])
		check(land_s > sand.CATCH + 60 and land_w > 90, "%s: jumps land %d and %d from them" % [what, land_s, land_w])
		check(car > 150 and apart > 400, "%s: %d from the nearest car, %d from each other" % [what, car, apart])


# ---------------------------------------------------------------- the quicksand

## Somewhere `far` from the pool in one direction, facing it
func beside(d: Vector2, far: float):
	put(sand.at.x + d.x * far, sand.at.y + d.y * far * game.KY)
	game.yaw = (-d).angle()
	game.want_yaw = game.yaw
	sand.left = true
	sand.t = sand.GONE      # the last rescue's crane has gone home


const WAYS := {KEY_RIGHT: Vector2.RIGHT, KEY_LEFT: Vector2.LEFT, KEY_DOWN: Vector2.DOWN, KEY_UP: Vector2.UP}


func into(k: int, far := 290.0) -> bool:
	beside(-WAYS[k], far)
	await wait(0.15)
	hold([k])
	var ok_: bool = await until(func(): return sand.stuck, 2.5)
	hold([])
	return ok_


## Wait for the crane to set it down, and see that it's well placed. `least` and `most` are the seconds from now.
func out(what: String, least: float, most: float):
	var t0: float = game.clock
	var deepest := 0.0
	var ok_ := true
	while sand.stuck and ok_:
		await get_tree().process_frame
		deepest = minf(deepest, sand.lift)
		ok_ = game.clock - t0 < 12.0
	var secs: float = game.clock - t0
	check(ok_ and secs >= least and secs <= most, "%s: out after %.1f s" % [what, secs])
	check(deepest > -2.2, "never deeper than its hood: %.2f m" % deepest)
	check(game.truck.mud == 1.0, "muddy all over")
	var d: Vector2 = sand.DOWN[sand.which][0]
	check(sand.away() > 260 and not game.air and Vector2(game.sx, game.sy).distance_to(d) < 30.0 and absf(wrapf(game.yaw - sand.DOWN[sand.which][1], -PI, PI)) < 0.1,
		"set down clear of it, %d from the middle, facing away" % sand.away())


## Nothing may be where the crane drives, where it swings the truck, or where the truck starts again
func room():
	for l in 4:
		var at: Vector2 = sand.PLACES[l]
		var d: Vector2 = sand.DOWN[l][0]
		var solid := []          # [name, place, how far its edge is from its middle]
		for c in game.CARS:
			solid.append(["car", Vector2(c[0], c[1]), 75.0])
		for r in game.RAMPS:
			solid.append(["ramp", r, 100.0])
		if l < 3:
			for p in game.PLANS[l]:
				if p[0] == "ground":
					solid.append(["letter", p[1], 60.0])
		else:
			for p in Stunts.SPOTS:
				solid.append(["thing", p, 60.0])
		var w: Array = wall.PLACES[l]
		var along := Vector2.from_angle(deg_to_rad(float(w[1]))) * 175.0
		for i in 5:
			solid.append(["wall", Vector2(w[0].x, w[0].y) + along * (i / 2.0 - 1.0) * Vector2(1, game.KY), 60.0])
		var top := Vector2(at.x, game.BOX[2] - 300.0)
		var stop: Vector2 = at - Vector2(0, (sand.REACH - sand.Crane.FRONT) / game.U * game.KY)
		var close := 9999.0
		var what := ""
		for o in solid:
			var g: float = gap(top, stop, o[1], o[1]) - o[2] - sand.Crane.HALF / game.U
			if g < close:
				close = g
				what = o[0]
		check(close > 0.0, "layout %d: the crane's way is clear, by %.1f m from a %s" % [l + 1, close * game.U, what])
		close = 9999.0
		for o in solid:
			var g: float = flat(d).distance_to(flat(o[1])) - o[2]
			if g < close:
				close = g
				what = o[0]
		check(close > 70.0, "and the place it's set down, by %.1f m from a %s" % [close * game.U, what])


func quick():
	room()
	for l in [0, 2]:
		await round_(l)
		await wait(4.5)
		for k in WAYS:
			check(await into(k, 260.0 if l == 0 else 290.0), "layout %d: in going %s" % [l + 1, OS.get_keycode_string(k)])
			var got: int = game.got
			if k == KEY_UP:
				hold([k])       # held from before, and all through
			await until(func(): return sand.t > 2.3, 4.0)
			var roof: float = (game.truck.body.global_transform * Vector3(0, 2.6, 0)).y
			check(roof > 0.9 and sand.lift < -1.7, "sunk %.2f m, and the roof is %.2f m out of the sand" % [-sand.lift, roof])
			await out("nothing pressed" if k != KEY_UP else "an arrow held", LONG - 2.6, LONG - 2.1)
			hold([])
			check(game.got == got and game.letters.size() == 3, "no letter lost or taken")
			check(sand.crane.visible, "the crane is still there while the truck can drive")
			hold([KEY_RIGHT])
			var x: float = game.sx
			await wait(0.5)
			hold([])
			check(game.sx > x + 100 or l == 2 and game.air, "and it drives off at once, %d" % (game.sx - x))
			check(await until(func(): return not sand.crane.visible, 5.0), "the crane goes home")
	# OK, again and again, and on after it's out: no horn, and no word
	await into(KEY_LEFT)
	var heard: int = ear.heard.size()
	var t0: float = game.clock
	while sand.stuck and game.clock - t0 < 12:
		await tap(KEY_ENTER)
		await wait(0.2)
	check(game.clock - t0 < 4.2, "OK over and over: out after %.1f s" % (game.clock - t0))
	for i in 9:
		await tap(KEY_ENTER)
		await wait(0.2)
	check(not "mud." in ear.heard.slice(heard), "and no horn or word for pressing on: %s" % [ear.heard.slice(heard)])
	await wait(1.6)
	await tap(KEY_ENTER)
	await wait(1.0)
	check("mud." in ear.heard.slice(heard), "but OK is the horn again a moment later")
	# one long press
	await wait(1.0)
	await into(KEY_LEFT)
	key(KEY_ENTER, true)
	await out("OK held down", 3.0, 3.8)
	await wait(1.2)
	key(KEY_ENTER, false)
	# no reminder over it
	await into(KEY_LEFT)
	var n: int = ear.heard.size()
	game.nag_at = game.clock - 60.0
	await out("doing nothing", LONG - 0.3, LONG + 0.3)
	check(not "mud." in ear.heard.slice(n), "no reminder over it")
	for l in LINES:
		check(ear.heard.count(l) == 2, "after all that, twice: %s" % l)


func more():
	await round_(2)
	await wait(4.5)
	# a controller: every trick only makes it wobble
	await into(KEY_LEFT)
	await wait(0.5)
	for b in [JOY_BUTTON_B, JOY_BUTTON_Y, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_A, JOY_BUTTON_START]:
		await pad(b)
		await wait(0.1)
		check(sand.stuck and game.flip.is_empty() and game.spin.is_empty() and game.wheelie.is_empty() and game.scene == "play", "button %d only wobbles it" % b)
	await out("a controller", 2.0, 8.0)
	await pad(JOY_BUTTON_B)
	check(not game.spin.is_empty(), "and tricks work again")
	await wait(1.4)
	# a tap somewhere else
	await into(KEY_LEFT)
	await wait(0.8)
	await click(Vector2(1000, 600))
	await out("a tap far off", 4.0, 7.4)
	check(game.target.is_empty(), "and it doesn't drive off to where the tap was")
	# everything at once, all the way through, from every moment
	for start_ in 3:
		await into(KEY_LEFT)
		await wait(start_ * 1.7)
		var t0: float = game.clock
		var ks := [KEY_LEFT, KEY_ENTER, KEY_UP, KEY_SPACE, KEY_RIGHT, KEY_F, KEY_DOWN, KEY_C]
		var i := 0
		while sand.stuck and game.clock - t0 < 12:
			key(ks[i % 8], true)
			key(ks[(i + 5) % 8], false)
			if i % 7 == 0:
				await pad([JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_Y][i % 3])
			await wait(0.05)
			i += 1
		for k in ks:
			key(k, false)
		check(not sand.stuck and game.scene == "play" and game.truck.mud == 1.0 and not game.stunts.helping(), "everything pressed at once: out after %.1f s" % (game.clock - t0))
		await wait(1.5)
	# the mud stays for the word, and the next one starts clean
	put(1400, 1200)
	await wait(3.0)
	check(game.truck.mud == 1.0, "still muddy a good while later")
	await round_(1)
	check(game.truck.mud == 0.0, "clean for the next word")
	await wait(4.0)
	check(game.truck.mud == 0.0 and await into(KEY_LEFT), "in again")
	await until(func(): return sand.t > 2.2)
	check(game.truck.mud == 1.0, "and muddy again")
	await out("the second dip", 5.0, 6.0)
	# parked behind the crane as it wants to go home, and in the pool while it's there
	await round_(2)      # only here is there room behind it
	await wait(4.0)
	await into(KEY_LEFT)
	await until(func(): return not sand.stuck)
	put(sand.at.x, sand.at.y - 560)
	await wait(4.0)
	check(sand.crane.visible and not sand.stuck, "the crane waits for a truck behind it")
	hold([KEY_DOWN])
	await wait(1.0)
	hold([])
	var c: Vector3 = sand.crane.global_position
	check(not sand.stuck and game.here().z < c.z - sand.Crane.REAR, "and can't be driven through")
	put(1400, 1200)
	check(await until(func(): return not sand.crane.visible, 5.0), "then it goes")
	# Back, at each stage
	for m in [0.2, 1.5, 2.8, 4.4, 5.3, 6.0, 7.0, 7.8, 8.4, 10.0]:
		await round_(0 if m < 5 else 2)
		await wait(0.5)
		await into(KEY_LEFT)
		await until(func(): return sand.t >= m, 11.0)
		await tap(KEY_ESCAPE)
		await wait(0.5)
		check(game.scene == "title" and not sand.stuck and not sand.visible and game.truck.mud == 0.0 and absf(game.truck.position.y) < 0.05, "Back at %.1f s: the title, clean and on dry ground" % m)
		await tap(KEY_ENTER)
		await wait(0.8)
		check(game.scene == "play" and not sand.stuck and not sand.crane.visible and game.truck.mud == 0.0, "and playing again starts clear")
	# the last letter, right at the edge of the sand
	await round_(2)
	await wait(3.0)
	while game.got < game.word.length() - 1:
		game.take(game.letters[game.got])
	await wait(1.5)
	beside(Vector2.RIGHT, 190)
	game.take(game.letters[-1])
	hold([KEY_LEFT])
	await wait(0.7)
	check(not sand.stuck and game.got == game.word.length(), "with the word just finished, the sand leaves it alone")
	hold([])
	check(await until(func(): return game.scene == "ready", 6.0), "and the jump comes")
	# the other way about: out of the sand, and straight on to the end of the word, with the crane still there
	await round_(2)
	await wait(3.0)
	while game.got < game.word.length() - 1:
		game.take(game.letters[game.got])
	await wait(1.5)
	await into(KEY_LEFT)
	await until(func(): return not sand.stuck)
	game.take(game.letters[-1])
	check(await until(func(): return game.scene == "ready", 6.0) and game.truck.mud == 1.0, "a muddy truck at the big jump")
	await wait(3.0)
	await snap("a_muddy_jump")
	await tap(KEY_ENTER)
	check(await until(func(): return game.scene == "play", 15.0) and game.truck.mud == 0.0, "then a new word, with a clean truck")
	# over it, and down into it
	await round_(2)
	await wait(4.5)
	for low in [false, true]:
		beside(Vector2.RIGHT, 420 if not low else 180)
		game.air = true
		game.sz = 80.0 if not low else 230.0
		game.vz = 640.0 if not low else 0.0
		game.vx = -700.0 if not low else -300.0
		hold([KEY_LEFT])
		if not low:
			var caught: bool = await until(func(): return sand.stuck, 0.85)
			check(not caught and sand.away() > 150, "a jump goes over it")
			hold([])
			await until(func(): return not game.air)
		else:
			check(await until(func(): return sand.stuck, 1.5), "coming down in it, it's caught")
			hold([])
			await out("after a landing", LONG - 0.3, LONG + 0.3)
	# caught with the letter's sound still going: the line waits or is left out
	await round_(2)
	await wait(4.5)
	game.remarks[LINES[0]] = 1      # one more, to see that it waits its turn
	beside(Vector2.RIGHT, 160)
	ear.run([{text = "one."}, {letter = "a", gap = 0.1}, {text = "two.", gap = 0.1}])
	hold([KEY_LEFT])
	await until(func(): return sand.stuck)
	hold([])
	await wait(1.9)
	check(ear.cut.is_empty() and "two." in ear.heard, "it doesn't cut in on a word: %s" % [ear.heard.slice(-4)])
	await until(func(): return not sand.stuck, 9.0)


# ---------------------------------------------------------------- the wall

## Out from the wall's middle: `far` square on to it, `side` along it
func facing(far: float, side := 0.0):
	var p: Vector2 = Vector2(side, far).rotated(wall.ang)
	put(wall.at.x + p.x, wall.at.y + p.y * game.KY)


## Send the truck at a point of the wall at a speed, from an angle off square, and see it go through
func smash(what: String, speed: float, from := 1.0, side := 0.0, lean := 0.0, all := true) -> bool:
	wall.place(game.PLANS.size() if game.jobs else game.layout)
	var far := 230.0 if speed > 100 else 150.0
	var d: Vector2 = (Vector2(0, -from).rotated(lean)).rotated(wall.ang)
	var p: Vector2 = Vector2(side, 0).rotated(wall.ang) - d * far
	put(wall.at.x + p.x, wall.at.y + p.y * game.KY)
	game.yaw = d.angle()
	game.want_yaw = game.yaw
	var n: int = wall.smashed
	var t := 0.0
	while wall.smashed == n and t < 4.0:
		game.vx = d.x * speed
		game.vy = d.y * speed
		await get_tree().process_frame
		t += get_process_delta_time()
	var v := Vector2(game.vx, game.vy).length()
	var left: int = wall.standing()
	check(wall.smashed == n + 1 and (left == 0 if all else left > 0), "%s: bursts, with %d of 22 left standing" % [what, left])
	check(v > speed * 0.85 or speed < 60, "and the truck keeps going, at %d of %d" % [v, speed])
	return true


func thrown_far() -> float:
	await wait(1.6)
	return wall.blocks.reduce(func(m, b): return maxf(m, Vector2(b.p.x - b.home.x, b.p.z).length()), 0.0)


func bash():
	await round_(1)
	await wait(4.5)
	await smash("full speed", 690)
	await wait(0.10)
	await snap("a_smash1")
	await wait(0.22)
	await snap("a_smash2")
	var far := await thrown_far()
	await snap("a_rubble")
	await smash("a crawl", 45)
	var near := await thrown_far()
	check(far > near * 1.6, "a fast hit throws them %.1f m, a crawl %.1f m" % [far, near])
	await smash("from the other side", 500, -1.0)
	await wait(0.5)
	await smash("at an angle", 600, 1.0, 0.0, 0.7)
	await wait(0.5)
	await smash("at an angle, other side", 600, -1.0, 20.0, -0.8)
	await wait(0.5)
	await smash("one end", 600, 1.0, 165.0, 0.0, false)
	await wait(0.4)
	await snap("a_end")
	# the rest of it can go too
	var n: int = wall.smashed
	put(wall.at.x + cos(wall.ang) * -100 - 280, wall.at.y + sin(wall.ang) * -100 * game.KY)
	hold([KEY_RIGHT])
	check(await until(func(): return wall.smashed > n, 2.0), "then the other end, with an arrow")
	hold([])
	# end on
	await smash("end on", 600, 1.0, 175.0, PI / 2 - 0.02, true)
	# with real keys, from standing still
	await round_(1)
	await wait(4.5)
	n = wall.smashed
	put(wall.at.x - 420, wall.at.y)
	hold([KEY_RIGHT])
	check(await until(func(): return wall.smashed > n, 3.0), "an arrow from standing still")
	await wait(0.9)
	hold([])
	check(absf(wall.from().y) > 100, "and it's out the other side")
	# it comes back, but not on the truck
	facing(0)
	await wait(9.0)
	check(wall.standing() == 0 and not wall.whole, "it doesn't come back with the truck on it")
	facing(300)
	await wait(1.0)
	check(wall.standing() == 0, "or close by")
	put(1455, 970)
	await wait(1.0)
	var some: int = wall.standing()
	await snap("a_building")
	check(some > 3 and some < 22, "then block by block: %d" % some)
	# driving at a wall that's half built
	n = wall.smashed
	put(wall.at.x - 330, wall.at.y)
	await wait(0.4)
	some = wall.standing()
	hold([KEY_RIGHT])
	check(await until(func(): return wall.smashed > n, 2.0), "a half-built wall of %d goes over too" % some)
	hold([])
	put(1455, 970)
	check(await until(func(): return wall.whole, 14.0) and wall.standing() == 22, "and in the end it's whole again")
	await snap("a_whole")
	# down onto it from above, and over it
	n = wall.smashed
	facing(0)
	game.air = true
	game.sz = 260.0
	check(await until(func(): return wall.smashed > n, 1.5), "coming down on it")
	check(await until(func(): return not game.air, 2.0), "and it comes to rest")
	wall.place(1)
	n = wall.smashed
	facing(200)
	var d: Vector2 = Vector2(0, -1).rotated(wall.ang)
	game.air = true
	game.sz = 190.0
	game.vz = 420.0
	game.vx = d.x * 690
	game.vy = d.y * 690
	await wait(0.45)
	check(wall.smashed == n, "a high jump clears it")
	# Back while they're falling
	await smash("again", 690)
	await wait(0.2)
	await tap(KEY_ESCAPE)
	await wait(0.4)
	check(game.scene == "title" and not wall.visible, "Back while the blocks fall")
	await round_(0)
	await wait(1.0)
	check(wall.whole and wall.standing() == 22, "and it's whole in the next round")
	# the other places it stands
	for l in [0, 2]:
		await round_(l)
		await wait(4.0)
		await smash("layout %d" % (l + 1), 650)
		await wait(0.3)
		await snap("a_smash_l%d" % (l + 1))
	# the last letter just taken: the wall still goes, and the round still ends
	await round_(1)
	await wait(4.0)
	for i in 3:
		await visit(game.letters[i])
	var done: bool = await until(func(): return game.scene in ["cut", "ready"], 6.0)
	check(done, "every letter can be fetched, and the round ends")
	await until(func(): return game.scene == "ready", 3.0)
	await wait(0.2)
	check(not sand.visible and not wall.visible, "neither is at the big jump")


# ---------------------------------------------------------------- in the stunt jobs

func stunts_():
	game.home()
	await wait(0.5)
	game.start_jobs()
	await wait(1.0)
	game.stunts.open(1)
	await until(func(): return game.stunts.things.all(func(o): return o.away or game.stunts.clock > 1.2) and not ear.busy(), 9.0)
	await snap("a_jobs")
	var st = game.stunts
	# stuck before the job is done: OK never opens help
	await into(KEY_LEFT)
	await wait(0.4)
	await click(game.hud.sentence.board.position + game.hud.sentence.card.position + game.hud.sentence.words[1].rect.get_center())
	check(not st.helping() and sand.stuck, "a tap on a word only hurries the crane")
	game.target = {}
	var n: int = ear.heard.size()
	while sand.stuck:
		await tap(KEY_ENTER)
		await wait(0.2)
	for i in 8:
		await tap(KEY_ENTER)
		await wait(0.2)
	check(not st.helping() and st.phase == "do", "pressing OK on after it's out doesn't open help")
	await wait(1.4)
	await tap(KEY_ENTER)
	check(st.helping(), "but a moment later it does")
	await tap(KEY_UP)
	check(not st.helping(), "and an arrow drives on")
	await wait(0.6)
	# the reminder
	n = ear.heard.size()
	await into(KEY_LEFT)
	game.last_in = game.clock - 30.0
	await wait(6.0)
	check(not "Read the job, then do it!" in ear.heard.slice(n), "no reminder while it's stuck")
	await until(func(): return not sand.stuck)
	check(game.truck.mud == 1.0, "muddy")
	await wait(1.5)
	# fetch the ham, and take it through both
	for o in st.things:
		if o.right:
			var down: bool = o.y > 1250
			put(o.x, o.y + (-300.0 if down else 300.0))
			await wait(0.9)
			hold([KEY_DOWN if down else KEY_UP])
			await until(func(): return o.gone, 3.0)
			hold([])
	check(st.phase == "won" and is_instance_valid(st.riding), "the ham rides along")
	await until(func(): return not game.air, 4.0)
	await smash("carrying it", 650)
	await wait(0.3)
	await snap("a_carry_smash")
	await into(KEY_LEFT)
	await wait(1.2)
	await snap("a_carry_stuck")
	st.clock = 30.0
	await wait(1.0)
	check(st.phase == "won" and sand.stuck and is_instance_valid(st.riding) and st.riding.is_inside_tree(), "carrying it in: it still rides, and the next job waits")
	var paid: int = game.save.coins
	await until(func(): return not sand.stuck, 9.0)
	check(st.phase == "won" and st.at == 1 and game.save.coins == paid, "the job isn't counted again")
	check(is_instance_valid(st.riding), "and it's there when the truck comes out")
	await wait(2.5)
	check(st.phase == "won" and game.truck.mud == 1.0, "with a while to drive about muddy")
	check(await until(func(): return st.phase == "do" and st.at == 2, 8.0), "then the next job comes")
	await wait(1.0)
	check(game.truck.mud == 0.0, "and the truck is clean for it")
	# every job's things can be reached with both there
	for i in Jobs.JOBS.size():
		st.open(i)
		await wait(1.6)
		var s: int = wall.smashed
		for o in st.things.duplicate():
			var down: bool = o.y > 1250
			put(o.x, o.y + (-300.0 if down else 300.0))
			await wait(0.1)
			hold([KEY_DOWN if down else KEY_UP])
			var got_: bool = await until(func(): return o.gone or o.up >= 0.0, 2.5)
			hold([])
			if not got_ or sand.stuck or wall.smashed > s:
				check(false, "%s: %s has something in the way" % [Jobs.JOBS[i][0], o.id])
			await wait(0.3)
			if st.phase == "won":
				break
	check(true, "every job tried")
	await tap(KEY_ESCAPE)
	await wait(0.4)
	check(game.scene == "title", "Back")
