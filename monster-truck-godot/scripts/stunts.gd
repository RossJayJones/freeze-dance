extends Node3D
## The stunt jobs: read a sentence, then do it with the truck. The sentence is never read out before it's done, and nothing
## points to the right thing: reading it is the game. A wrong thing flies up, turns over and comes back, and that's all.
## The list of jobs is in jobs.gd, and the things' shapes are in stuff.gd. Driving, tricks and the arena are game.gd's.

const Jobs := preload("res://scripts/jobs.gd")
const Stuff := preload("res://scripts/stuff.gd")
const Kit := preload("res://scripts/kit.gd")
# where things can stand: clear of the ramps, the old cars and the truck's starting place
const SPOTS := [Vector2(1105, 650), Vector2(1730, 650), Vector2(970, 1370), Vector2(1970, 1385)]
const FREE := 10.0                      # seconds of free driving after a job
const UP := 1.3                         # how long a wrong thing is in the air
const LITTLE := 0.56
# some are drawn a little larger or smaller than they were made, to be plain from up here without crowding the cars
const SIZE := {"drum": 1.2, "ham": 1.25, "hat": 1.1, "nut": 1.1, "red bus": 0.9, "green bus": 0.9, "pins": 1.15, "tins": 1.15, "tub": 1.15}
const TURN := {"red van": 0.45, "blue van": 0.45, "red bus": 0.35, "green bus": 0.35}

var game: Node3D
var things := []                        # {id, right, node, parts, x, y, rx, ry, away, up, gone}
var at := 0                             # which job
var phase := "idle"                     # idle, do (read it and do it), won (free driving), over
var clock := 0.0                        # seconds in this phase
var picked := -1                        # the word help is on, or -1
var last := 0                           # the word it was on before
var riding: Node3D
var idle_said := 0


func helping() -> bool:
	return picked >= 0


func job() -> Array:
	return Jobs.JOBS[at]


# ---------------------------------------------------------------- setting out

## Begin, or carry on from the job they'd reached
func open(from: int):
	clear()
	at = clampi(from, 0, Jobs.JOBS.size() - 1)
	idle_said = 0
	_next()


func clear():
	phase = "idle"
	picked = -1
	for t in things:
		if is_instance_valid(t.node):
			t.node.queue_free()
	things.clear()
	if is_instance_valid(riding):
		riding.queue_free()
	riding = null


func _next():
	var was := at
	clear()
	at = was
	phase = "do"
	clock = 0.0
	last = 0
	game.truck.wash()
	for c in game.cars:
		_mend(c)
	var j := job()
	var line: String = j[0]
	game.hud.sentence.write(line, at, Jobs.JOBS.size())
	game.hud.sentence.visible = true
	game.hud.slide(game.hud.sentence)
	# any place for any of them, so where it stands gives nothing away
	var spots := SPOTS.duplicate()
	spots.shuffle()
	var all: Array = [j[1]] + j[2]
	for i in all.size():
		_stand(all[i], i == 0, spots[i], i * 0.14)
	if game.quality:
		game.quality.dress()
	game.horn(-6)


## One thing drops in from above
func _stand(id: String, right: bool, p: Vector2, wait: float):
	var node := Node3D.new()
	add_child(node)
	var parts := build(id, node)
	var base := id.trim_prefix("little ").split(" in ")[-1].split(" on ")[-1]
	var size: Array = Stuff.ALL[{pins = "pin", tins = "tin"}.get(base, base)]
	var s: float = (LITTLE if id.begins_with("little ") else 1.0) * SIZE.get(id.trim_prefix("little "), 1.0)
	node.scale = Vector3.ONE * SIZE.get(id.trim_prefix("little "), 1.0)
	var m: Vector2 = game.metres(p.x, p.y)
	node.position = Vector3(m.x, 0, m.y)
	# in truck units, with room for the truck
	var t := {id = id, right = right, node = node, parts = parts, x = p.x, y = p.y, rx = size[0] * s / game.U + 62.0, ry = (size[1] * s / game.U + 58.0) * game.KY,
		away = false, up = -1.0, gone = false}
	things.append(t)
	for part in parts:
		part.node.position = part.home + Vector3(0, 26, 0)
		var tw: Tween = part.node.create_tween()
		tw.tween_interval(0.25 + wait)
		tw.tween_property(part.node, "position", part.home, 0.42).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(part.node, "scale", part.size * Vector3(1.15, 0.72, 1.15), 0.07)
		tw.tween_property(part.node, "scale", part.size, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var n := node.get_instance_id()
	var where := node.position
	game.after(0.67 + wait, func():
		if is_instance_id_valid(n):
			game.sound.play("thud", -8)
			game.fx.ring(where, 8, 4.5, 1.1, 1.6))


## Put a thing together from its shapes. Returns the parts that fly about: {node, home, size, base}
static func build(id: String, into: Node3D) -> Array:
	var parts := []
	var add := func(shape: String, home: Vector3, s := 1.0, base := false, spin := 0.0):
		var n := Stuff.model(shape, Kit.solid.duplicate())
		if n.has_node("Ink"):
			n.get_node("Ink").material_override = Kit.line.duplicate()
		n.position = home
		n.rotation.y = spin
		n.scale = Vector3.ONE * s
		into.add_child(n)
		parts.append({node = n, home = home, size = Vector3.ONE * s, base = base, yaw = spin})
	if id == "pins":
		for p in [[0, 1.1], [-0.65, 0.1], [0.65, 0.1], [-1.3, -0.9], [0, -0.9], [1.3, -0.9]]:
			add.call("pin", Vector3(p[0], 0, p[1]))
		return parts
	if id == "tins":
		for p in [[-1.3, 0], [0, 0], [1.3, 0], [-0.65, 1.2], [0.65, 1.2], [0, 2.4]]:
			add.call("tin", Vector3(p[0], p[1], 0))
		return parts
	var small := id.begins_with("little ")
	id = id.trim_prefix("little ")
	for word in [" in ", " on "]:
		if id.contains(word):
			var two := id.split(word)
			add.call(two[1], Vector3.ZERO, 1.0, true)
			add.call(two[0], Vector3(0, Stuff.ALL[two[1]][2], 0), 0.86 if word == " in " and two[1] == "tub" else 1.0)
			return parts
	add.call(id, Vector3.ZERO, LITTLE if small else 1.0, false, TURN.get(id, 0.0))
	return parts


## An old car that has been flattened is as good as new for the next job, unless the truck is on it
func _mend(c: Dictionary):
	if not c.crushed or absf(game.sx - c.x) < 210 and absf(game.sy - c.y) < 170:
		return
	c.crushed = false
	for m in [c.node.material_override, c.node.get_node("Ink").material_override]:
		m.set_shader_parameter("crush", 0.0)
	var tw: Tween = c.node.create_tween()
	c.node.scale = Vector3.ONE * 0.6
	tw.tween_property(c.node, "scale", Vector3.ONE * 1.12, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- running into things

func meet():
	for t in things:
		if t.gone or t.up >= 0.0:
			continue
		var ax := absf(game.sx - t.x)
		var ay := absf(game.sy - t.y)
		if not t.away:
			t.away = clock > 0.9 and (ax > t.rx + 40 or ay > t.ry + 40)
			continue
		if game.sz < 95 and ax < t.rx and ay < t.ry:
			if t.right and phase == "do":
				_right(t)
			else:
				_wrong(t)
			return


## Up it goes, over and over, and back to where it was. If the truck is still there it waits in the air.
func _wrong(t: Dictionary):
	t.away = false
	t.up = 0.0
	var p: Vector3 = t.node.position
	game.sound.play("boing", -3)
	game.sound.play("crunch" if not _alive(t) else "wobble", -9, 1.2)
	game.fx.ring(p, 9, 6.0, 1.2, 1.8)
	game.fx.stars(p + Vector3(0, 1.6, 0), 10)
	game.truck.kick(1.6)
	game.shake = maxf(game.shake, 0.35)
	game.roar(0.8, 0.7)
	for part in t.parts:
		part.throw = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * (2.2 if t.parts.size() > 2 else 0.0)
		part.turns = [1.0, 2.0][randi() % 2] * (1 if randf() < 0.5 else -1)


static func _alive(t: Dictionary) -> bool:
	for a in ["frog", "pig", "hen"]:
		if t.id.begins_with(a):
			return true
	return false


func _right(t: Dictionary):
	t.gone = true
	phase = "won"
	clock = 0.0
	var g := game
	var p: Vector3 = t.node.position
	var line: String = job()[0]
	g.speech.hush()
	if line.begins_with("Get"):
		_ride(t)
	elif t.id.ends_with("van") or t.id.ends_with("bus"):
		_flatten(t)
	else:
		_scatter(t)
	g.sound.play("crunch" if not line.begins_with("Get") else "good", -1)
	g.fx.ring(p, 12, 7.0, 1.5, 1.9)
	g.fx.stars(p + Vector3(0, 1.8, 0), 18, 10.0, 0.5)
	# saved straight away, as after a word
	g.job_done(at)
	g.hud.sentence.won()
	g.hud.sentence.light(at)
	# the big stunt: a high jump, right over backwards
	# back towards the middle, or it would go up behind the sentence
	g.vx = (1455.0 - g.sx) * 0.55
	g.vy = (1130.0 - g.sy) / g.KY * 1.1
	var up: float = 960.0
	g.air = true
	g.sz = maxf(g.sz, 14.0)
	g.vz = up
	g.wheelie = {}
	g.spin = {}
	g.start_flip(1.05, 0.06)
	g.shake = maxf(g.shake, 0.7)
	g.sound.play("fanfare", -4)
	g.sound.play("cheer", -4)
	g.roar(6.0)
	var id := at
	g.after(0.25, func(): g.fx.confetti(p + Vector3(0, 9, 0), Vector3(9, 2, 6), 46))
	for i in 4:
		g.after(0.5 + i * 0.55, func(): g.salute())
	g.after(1.35, func():
		if phase == "won" and at == id:
			g.speech.say(Jobs.praise(line)))


## Got it: it hops onto the truck and rides along until the next job
func _ride(t: Dictionary):
	var part: Dictionary = t.parts[-1]
	var n: Node3D = part.node
	riding = n
	var body: Node3D = game.truck.body
	var from: Transform3D = body.global_transform.affine_inverse() * n.global_transform
	n.get_parent().remove_child(n)
	body.add_child(n)
	n.transform = from
	var s := 0.62
	var tw := n.create_tween()
	tw.tween_property(n, "position", Vector3(-1.15, 4.6, 0), 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(n, "rotation", Vector3(0, 0.0, 0), 0.22)
	tw.parallel().tween_property(n, "scale", Vector3.ONE * s, 0.22)
	tw.tween_property(n, "position", Vector3(-1.15, 1.72, 0), 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(n, "scale", Vector3(1.2, 0.75, 1.2) * s, 0.08)
	tw.tween_property(n, "scale", Vector3.ONE * s, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A van or a bus folds up like the old cars
func _flatten(t: Dictionary):
	var n: Node3D = t.parts[0].node
	var v := Vector2(game.vx, game.vy)
	var dir := Vector2(1, 0) if v.length() < 1 else v.normalized().rotated(n.rotation.y)
	var ms := [n.material_override, n.get_node("Ink").material_override]
	for m in ms:
		m.set_shader_parameter("from", dir)
	var squash := func(k: float):
		for m in ms:
			m.set_shader_parameter("crush", k)
	var tw := n.create_tween()
	tw.tween_method(squash, 0.0, 1.16, 0.20).set_ease(Tween.EASE_OUT)
	tw.tween_method(squash, 1.16, 1.0, 0.16)
	game.fx.wreckage(t.node.position, 24, Color("d0392a"), Vector3(v.x, 0, v.y) * game.U)


## Everything goes flying, off into the stands
func _scatter(t: Dictionary):
	for part in t.parts:
		var n: Node3D = part.node
		part.v = Vector3(randf_range(-13, 13), randf_range(17, 24), randf_range(-17, -9))
		part.w = Vector3(randf_range(-9, 9), randf_range(-3, 3), randf_range(-9, 9))
		n.create_tween().tween_property(n, "scale", part.size * 0.8, 1.6)
	game.fx.wreckage(t.node.position, 10, Color("fbf0d6"), Vector3.ZERO)


func _process(dt: float):
	if phase == "idle":
		return
	dt = minf(dt, 0.05)
	if not helping():
		clock += dt
	for t in things:
		if t.up >= 0.0:
			var near: bool = absf(game.sx - t.x) < t.rx + 20 and absf(game.sy - t.y) < t.ry + 20
			var was: float = t.up
			t.up += dt
			if was <= UP / 2 and t.up > UP / 2 and near:
				t.up = UP / 2
			var u := minf(1.0, t.up / UP)
			var high := 4 * u * (1 - u)
			for part in t.parts:
				if part.base:
					continue
				part.node.position = part.home + Vector3(0, high * 6.5, 0) + part.throw * high
				part.node.rotation = Vector3(0, part.yaw, part.turns * TAU * u)
			if u >= 1.0:
				t.up = -1.0
				game.sound.play("thud", -7)
				game.fx.ring(t.node.position, 7, 4.0, 1.0, 1.5)
				for part in t.parts:
					part.node.rotation = Vector3(0, part.yaw, 0)
					if not part.base:
						var tw: Tween = part.node.create_tween()
						tw.tween_property(part.node, "scale", part.size * Vector3(1.15, 0.72, 1.15), 0.07)
						tw.tween_property(part.node, "scale", part.size, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		elif t.gone:
			for part in t.parts:
				if part.has("v") and part.node.visible:
					part.v.y -= 24.0 * dt
					part.node.position += part.v * dt
					part.node.rotation += part.w * dt
					if part.node.position.y < -3.0 or clock > 2.6:
						part.node.visible = false
	if helping() or game.scene != "job":
		return
	if phase == "do":
		# nobody has driven for a while: say what to do, but not which
		if game.clock - game.last_in > 20.0 and idle_said < 3 and not game.speech.busy():
			idle_said += 1
			game.last_in = game.clock
			game.speech.say("Read the job, then do it!")
			game.hud.sentence.nudge()
	elif phase == "won" and clock > FREE and not game.air and not game.sand.stuck and game.clock > game.sand.out_at + 3.5 and not game.speech.busy():
		onward()


## On to the next job, or the trophy after the last
func onward():
	if at + 1 < Jobs.JOBS.size():
		at += 1
		_next()
	else:
		phase = "over"
		game.curtain(game.trophy)


# ---------------------------------------------------------------- help: the sounds of one word at a time

## OK opens it, and sounds the word it's on again. After a job is done it goes on to the next one instead.
func ok():
	if phase == "won":
		if clock > 2.5:
			onward()
		return
	if phase == "do":
		help(picked if helping() else last)


func help(i: int):
	picked = clampi(i, 0, game.hud.sentence.words.size() - 1)
	last = picked
	game.halt()
	var s: Control = game.hud.sentence
	s.choose(picked)
	var w: String = Jobs.words(job()[0])[picked]
	var which := picked
	if w in Jobs.BY_SIGHT:
		game.speech.run([{text = w.capitalize() + ".", gap = 0.1, go = func(): s.sound(which, -1)}])
		return
	var items := []
	for k in w.length():
		items.append({letter = w[k], gap = 0.32 if k else 0.1, go = func(): s.sound(which, k)})
	game.speech.run(items)


func close():
	picked = -1
	game.speech.hush()
	game.hud.sentence.choose(-1)
	game.sound.play("tick", -8)
	game.last_in = game.clock


## In help, left and right move along the words, and up or down drives on
func arrow(d: Vector2):
	if not helping():
		return
	if d.x:
		var to := picked + int(d.x)
		if to >= 0 and to < game.hud.sentence.words.size():
			game.sound.play("tick", -8)
			help(to)
	else:
		close()
