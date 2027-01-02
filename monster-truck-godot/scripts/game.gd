extends Node3D
## Monster truck: spell a word by driving into its letters in order, jump over it, and after three words win the trophy.
##
## The driving is counted in "truck units" (50 to a metre), with y counted down the screen and foreshortened by KY. Only
## drawing turns them into metres. The numbers were tuned with the family, so change them with care.

const Models := preload("res://scripts/models.gd")
const Ground := preload("res://scripts/ground.gd")
const Fx := preload("res://scripts/fx.gd")
const Truck := preload("res://scripts/truck.gd")
const Shape := preload("res://scripts/screen.gd")
const Sound := preload("res://scripts/sound.gd")
const Speech := preload("res://scripts/speech.gd")
const Hud := preload("res://scripts/hud.gd")
const Quality := preload("res://scripts/quality.gd")
const Save := preload("res://scripts/save.gd")
const Looks := preload("res://scripts/looks.gd")
const Extras := preload("res://scripts/extras.gd")
const Stunts := preload("res://scripts/stunts.gd")
const Sand := preload("res://scripts/sand.gd")
const Wall := preload("res://scripts/wall.gd")

const KY := 0.78
const U := 0.02                        # metres in a truck unit
const MID := Vector2(1454.5, 977.0)    # the middle of the arena, in truck units
const BOX := [124.0, 2785.0, 415.0, 1539.0]
const VMAX := 700.0
const G := 1500.0
const RA := 104.0                      # ramps: half the base, half the top, and the height
const RB := 106.0
const RTA := 50.0
const RTB := 50.0
const RH := 66.0
const CARS := [[1400, 610, 0, 0.25], [480, 1290, 1, -0.4], [2400, 650, 3, 2.75], [1500, 1350, 4, 0.12], [520, 640, 2, 1.25], [2540, 1010, 1, 1.9], [370, 960, 0, -1.1]]
const RAMPS := [Vector2(930, 930), Vector2(1980, 970)]
const PLANS := [                       # the fourth place is only for words of four letters
	[["ground", Vector2(2390, 1340)], ["air", 0], ["car", 2], ["car", 1]],
	[["car", 1], ["ground", Vector2(1960, 1390)], ["air", 1], ["car", 0]],
	[["air", 1], ["car", 0], ["ground", Vector2(970, 1370)], ["car", 2]]]
const ORDERS := [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]
const FLIP_T := 0.8
const SPIN_T := 1.0
const PAY := 5                         # coins for a word, and as many again with the trophy
const MOUSE := 99                      # it counts as a finger, with this number
const TAP := 0.5                       # a touch shorter than this, in seconds, and that doesn't slide, is a tap
const SLID := 5.0                      # how many mm a finger has to move to mean it
const LOW := ["title", "play", "job", "cut"]  # scenes where the sun is at the side; in the others it comes round to the front

var scene := "boot"                    # boot, title, play, cut, ready, jump, party, trophy, done, garage, and job for the stunt jobs
var word := "mud"
var jobs := false                      # the stunt jobs are on, rather than spelling
var stunts: Node3D
var sand: Node3D                       # the quicksand, and the wall to bash through
var wall: Node3D
var remarks := {}                      # how often each of their lines has been said since the game started
var save: Save
var since := 0.0                       # seconds in this scene
var clock := 0.0
var turn_id := 0                       # goes up on every change of scene, so late timers know to give up

var sx := 0.0
var sy := 0.0
var sz := 0.0
var vx := 0.0
var vy := 0.0
var vz := 0.0
var air := false
var yaw := 0.0
var want_yaw := 0.0
var got := 0
var busy := false
var letters := []
var cars := []
var ramps := []
var ramp_off := [false, false]
var layout := -1
var order := -1
var flip := {}
var spin := {}
var wheelie := {}
var spin_at := -9.0
var tri_at := -9.0
var tri_held := false
var jumps := 0
var flips := 0
var flipped := false
var last_in := 0.0
var nag := 0
var nag_at := 0.0
var acc := Vector2.ZERO
var was_v := Vector2.ZERO
var dust_t := 0.0
var prints := [null, null, null, null]
var stick := ""                        # which way a controller's stick points, for the buttons
var pad_on := false                    # a controller was the last thing used
var tapping := false                   # or a finger, so nothing should mention OK or the arrows
var screen: Node                       # its shape, and whether it's a TV or in the hand
var fingers := {}                      # those on the screen: number -> see _take
var pilot := -1                        # the one that's driving, or -1
var shown := 0                         # which trick the button does next
var tile_k := 1.0                      # a phone has bigger letters in the arena
var told := false                      # how to drive with a finger has been said
var target := {}                       # where a mouse or a finger wants the truck to go
var brief := {}                        # arrows pressed for only a moment still count for a fifth of a second
var sel := 0                           # which of a screen's two buttons is in focus
var row := 0                           # the garage: which row, which thing
var col := 0
var came_from := "title"
var turn := 0.0                        # the turntable
var tall := 0.0                        # 1 when there's something high on the truck, and the garage's camera stands back
var close := 0.0                       # 0 the whole truck, 1 down by the wheels
var lick_t := 0.0
var trail_t := 0.0

var truck: Node3D
var ground: MeshInstance3D
var fx: Node3D
var sound: Node
var speech: Node
var hud: CanvasLayer
var quality: Node
var crowd := []
var app: Object                        # on the TV, the Android app itself (android-tv/GodotApp.java)
var props := Node3D.new()              # the ramps, wrecks and letters of a round
var stage := Node3D.new()              # the big jump at the end
var world := Node3D.new()              # the stadium
var prize := Node3D.new()              # the trophy on its stand
var cup: Node3D
var workshop := Node3D.new()           # the garage
var table: Node3D
var big := []
var arrow: Node3D
var cam := Camera3D.new()
var sun := DirectionalLight3D.new()
var crowd_mat: ShaderMaterial
var cheer := 0.0
var cheer_until := 0.0
var shake := 0.0
var cam_from := []
var cam_t := 1.0
var cam_len := 1.0
var jump := {}


func _ready():
	randomize()
	if OS.has_feature("android"):
		app = Engine.get_singleton("AndroidRuntime").getActivity()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	quality = Quality.new()
	quality.game = self
	quality.app = app
	screen = Shape.new()
	screen.app = app
	screen.opt = quality.opt
	add_child(screen)
	tapping = screen.hand
	save = Save.new()
	word = save.word()
	_light()
	add_child(world)
	ground = Ground.new()
	world.add_child(ground)
	world.add_child(Models.stadium())
	if screen.hand:
		world.add_child(Models.stadium("beyond"))
	var flat := ShaderMaterial.new()
	flat.shader = load("res://shaders/flat.gdshader")
	var sky := Models.made("sky", flat)
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(sky)
	crowd = Models.crowd(screen.hand)
	for c in crowd:
		world.add_child(c)
		crowd_mat = c.material_override
	fx = Fx.new()
	fx.cam = cam
	add_child(fx)
	add_child(props)
	add_child(stage)
	add_child(prize)
	add_child(workshop)
	stunts = Stunts.new()
	stunts.game = self
	add_child(stunts)
	sand = Sand.new()
	sand.game = self
	add_child(sand)
	wall = Wall.new()
	wall.game = self
	add_child(wall)
	truck = Truck.new()
	truck.ground_at = height_at
	add_child(truck)
	truck.washed.connect(func(): fx.stars(truck.position + Vector3(0, 2.0, 0), 16, 8.0, 0.4))
	truck.wear(save.look)
	sound = Sound.new()
	add_child(sound)
	speech = Speech.new()
	speech.app = app
	add_child(speech)
	speech.spoke.connect(func(s): sound.duck = s)
	var smooth := CanvasLayer.new()
	smooth.name = "Smooth"
	var pane := ColorRect.new()
	pane.set_anchors_preset(Control.PRESET_FULL_RECT)
	pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fxaa := ShaderMaterial.new()
	fxaa.shader = load("res://shaders/fxaa.gdshader")
	pane.material = fxaa
	smooth.add_child(pane)
	add_child(smooth)
	hud = Hud.new()
	hud.layer = 2
	hud.screen = screen
	hud.tapping = tapping
	add_child(hud)
	hud.shelf.save = save
	hud.landed.connect(func(i): sound.play("coin", -8, 1.0 + i * 0.083))
	add_child(cam)
	cam.current = true
	cam.near = 0.5
	cam.far = 260.0
	_furnish()
	add_child(quality)
	home()
	_shape()
	screen.changed.connect(_shape)
	scene = "boot"


## The screen is another shape, or has been turned the other way up
func _shape():
	tile_k = 1.35 if screen.small else 1.0
	hud.arrange()


## Draw one of everything, behind the intro. The first time a thing is drawn the TV stops to get it ready, which would
## otherwise happen in the middle of play.
func warm():
	hud.warm(true)
	lay_out(0, 0)
	world.visible = true
	stage.visible = true
	prize.visible = true
	workshop.visible = true
	arrow.visible = true
	hud.board.visible = true
	hud.pads.visible = true
	hud.trick.visible = screen.hand
	hud.shelf.visible = true
	hud.shelf.draw(0, 0)
	# the stunt jobs' things, made the same way as in play, and squashed as a van is
	var shelf_ := 0
	for id in Stunts.Stuff.ALL:
		for part in Stunts.build(id, workshop):
			part.node.position = Vector3(-7.5 + (shelf_ % 6) * 3.0, 0.4, 4.0 - (shelf_ / 6) * 3.4)
			part.node.add_to_group("warm")
			if id.ends_with("van"):
				part.node.material_override.set_shader_parameter("crush", 0.5)
			shelf_ += 1
	hud.sentence.write(Stunts.Jobs.JOBS[0][0], 1, 2)
	hud.sentence.visible = true
	# everything the garage sells, as it's worn
	var rack := []
	for p in Models.PATTERNS.slice(1):
		rack.append(Models.truck_body(p, truck.paint))
	for id in Models.WHEELS + ["wing_l", "wing_r"]:
		rack.append(Models.made(id, truck.paint))
	for h in Extras.HATS:
		rack.append(Models.made("hat_" + h))
	for i in rack.size():
		rack[i].position = Vector3(-8.0 + (i % 5) * 4.0, 0, -2.0 - (i / 5) * 3.0)
		rack[i].add_to_group("warm")
		workshop.add_child(rack[i])
	# out in their own places they'd be beside the picture: the camera shows the title's view meanwhile
	sand.position = Vector3(0, 0, 2)
	sand.show_off()
	wall.position = Vector3(3, 0, -3)
	var low := Vector3(0, 0, 0)
	cars[0].node.material_override.set_shader_parameter("crush", 0.5)
	for shot_ in [[Vector3(0, 52.2, 47.6), Vector3(0, 0, -2.05)], [Vector3(6, 4, 13), Vector3(0, 2, 0)]]:
		cam.look_at_from_position(shot_[0], shot_[1])
		fx.dust(low, Vector3.ZERO)
		fx.stars(low, 2)
		fx.confetti(low, Vector3.ONE, 2)
		fx.clods(low, Vector3.ZERO)
		fx.mud(low, Vector3.ZERO)
		fx.lick(low, Vector3.ZERO, true)
		fx.splash(low, 3, 1.0)
		fx.bubble(low, Vector3.ZERO)
		fx.twinkle(low, Vector3.ZERO)
		fx.smoke(low, Vector3.ZERO, 0.3)
		for i in 2:
			await RenderingServer.frame_post_draw
	hud.warm(false)
	get_tree().call_group("warm", "queue_free")
	hud.shelf.visible = false
	home()
	scene = "boot"
	for i in 2:
		await RenderingServer.frame_post_draw


## The intro has finished
func start():
	go("title")
	speech.say(ok_or("Monster truck! Press OK to play!", "Monster truck! Tap Play!"))


func ok_or(ok_: String, tap: String) -> String:
	return tap if tapping else ok_


func _light():
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("2a2220")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("b9c3dc")
	e.ambient_light_energy = 0.66
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)
	sun.light_color = Color("ffe6bd")
	sun.light_energy = 0.56
	sun.shadow_enabled = true
	sun.shadow_blur = 0.8
	sun.shadow_opacity = 0.92
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)


## Things made once and kept: the big ramps, the arrow, the trophy and the garage
func _furnish():
	for s in [-1.0, 1.0]:
		var r := Models.made("big_ramp")
		r.position = Vector3(s * (GAP + BIG_L / 2), 0, BIG_Z)
		r.rotation.y = 0.0 if s < 0 else PI
		stage.add_child(r)
		big.append(r)
	arrow = Models.made("arrow")
	arrow.visible = false
	add_child(arrow)
	prize.position = Vector3(0, 0, -7)
	prize.add_child(Models.made("plinth"))
	cup = Models.made("cup")
	prize.add_child(cup)
	workshop.add_child(Models.made("room"))
	table = Models.made("turntable")
	workshop.add_child(table)


# ---------------------------------------------------------------- little helpers

static func metres(x: float, y: float) -> Vector2:
	return Vector2((x - MID.x) * U, (y - MID.y) / KY * U)


func here() -> Vector3:
	var p := metres(sx, sy)
	return Vector3(p.x, sz * U, p.y)


## Run something later, unless the scene has changed by then
func after(secs: float, what: Callable):
	var id := turn_id
	get_tree().create_timer(secs).timeout.connect(func():
		if id == turn_id:
			what.call())


## Like after(), but lets whatever is being said finish first
func when_quiet(secs: float, what: Callable):
	after(secs, func():
		var id := turn_id
		var by := clock + 3.0
		while speech.busy() and clock < by:
			await get_tree().process_frame
			if id != turn_id:
				return
		what.call())


func go(s: String):
	scene = s
	since = 0.0
	turn_id += 1


func roar(secs: float, how := 1.0):
	cheer_until = maxf(cheer_until, clock + secs)
	cheer = maxf(cheer, how * 0.5)


## How high the floor is, in metres, under a point in metres: ramps, and a lump for each flattened wreck
func height_at(x: float, z: float) -> float:
	var h := 0.0
	if scene == "garage":
		return 0.32
	if sand.stuck and sand.lift <= 0.0:
		return sand.floor_at(x, z)
	if scene in ["trophy", "done"]:
		return 0.0
	if scene in ["ready", "jump", "party"]:
		if absf(z - BIG_Z) < 2.8:
			var t := (BIG_L - (absf(x) - GAP)) / BIG_L
			if absf(x) >= GAP and big[1 if x > 0 else 0].position.y > -0.1:
				h = clampf(t, 0.0, 1.0) * BIG_H + 0.08 * clampf(t * 20.0, 0.0, 1.0)
		return h
	for r in RAMPS:
		var p := metres(r.x, r.y)
		h = maxf(h, clampf(minf((RA * U - absf(x - p.x)) / ((RA - RTA) * U), (RB * U - absf(z - p.y)) / ((RB - RTB) * U)), 0.0, 1.0) * (RH * U + 0.05))
	for c in cars:
		if c.crushed:
			var p := metres(c.x, c.y)
			var q: Vector2 = Vector2(x - p.x, z - p.y).rotated(-c.yaw)
			h = maxf(h, 0.46 * clampf(1.7 - Vector2(q.x / 1.6, q.y / 0.85).length(), 0.0, 1.0))
	return h


## The height of the ground in truck units, which decides jumps and landings
func ground_h(x: float, y: float) -> float:
	var g := 0.0
	for r in RAMPS:
		g = maxf(g, RH * clampf(minf((RA + 14 - absf(x - r.x)) / (RA - RTA), (RB * KY + 12 - absf(y - r.y)) / ((RB - RTB) * KY)), 0.0, 1.0))
	for c in cars:
		if c.crushed:
			g = maxf(g, 24.0 * clampf(1.5 - Vector2((x - c.x) / 86.0, (y - c.y) / 60.0).length(), 0.0, 1.0))
	return g


# ---------------------------------------------------------------- setting out a round

func lay_out(which := -1, what_order := -1):
	for c in props.get_children():
		c.queue_free()
	_clear_stage()
	fx.clear()
	world.visible = true
	workshop.visible = false
	prize.visible = false
	ground.fresh()
	letters.clear()
	cars.clear()
	arrow.visible = false
	stage.visible = false
	props.visible = true
	# any layout, with the letters in any order, but neither the same twice running
	var l := which
	var o := what_order
	while l < 0 or (which < 0 and l == layout):
		l = randi() % PLANS.size()
	while o < 0 or (what_order < 0 and o == order):
		o = randi() % (ORDERS.size() * (4 if word.length() > 3 else 1))
	layout = l
	order = o
	for r in RAMPS:
		var n := Models.made("ramp")
		var p := metres(r.x, r.y)
		n.position = Vector3(p.x, 0, p.y)
		props.add_child(n)
	for c in CARS:
		var n := Models.wreck(c[2])
		var p := metres(c[0], c[1])
		n.position = Vector3(p.x, 0, p.y)
		n.rotation.y = -c[3]
		n.scale = Vector3.ONE * 1.12
		props.add_child(n)
		cars.append({x = float(c[0]), y = float(c[1]), yaw = c[3], node = n, colour = Color(Models.CAR_PAINT[c[2]]), crushed = false, letter = null})
	# which of the layout's places each letter has. Two letters have any two of the first three; a fourth can come anywhere.
	var places: Array = ORDERS[order % ORDERS.size()].duplicate()
	if word.length() > 3:
		places.insert(order / ORDERS.size(), 3)
	for i in (0 if jobs else word.length()):
		var plan: Array = PLANS[layout][places[i]]
		var t := Models.tile(word[i], plan[0] == "air")
		var let := {ch = word[i], i = i, mode = plan[0], gone = false, away = true, node = t, thin = false, back = 0.0, h = 0.0, y3 = 0.0, up = 0.0}
		match plan[0]:
			"ground":
				let.x = plan[1].x
				let.y = plan[1].y
				let.h = 1.42
			"air":
				let.x = RAMPS[plan[1]].x
				let.y = RAMPS[plan[1]].y
				let.h = 4.7
			"car":
				var c: Dictionary = cars[plan[1]]
				c.letter = let
				let.x = c.x
				let.y = c.y
				let.h = 2.92
		var p := metres(let.x, let.y)
		let.h += (tile_k - 1.0) * 1.5
		let.y3 = let.h
		t.position = Vector3(p.x, let.h, p.y)
		t.rotation.x = -0.42
		t.scale = Vector3.ONE * 1.16 * tile_k
		props.add_child(t)
		letters.append(let)
	got = 0
	nag = 0
	busy = false
	flip = {}
	spin = {}
	wheelie = {}
	air = false
	sz = 0.0
	vx = 0.0
	vy = 0.0
	vz = 0.0
	was_v = Vector2.ZERO
	acc = Vector2.ZERO
	prints = [null, null, null, null]
	sx = 1455.0
	sy = 970.0
	let_go()
	spin_at = -9.0
	tri_held = false
	hud.set_word(word)
	sand.place(PLANS.size() if jobs else layout)
	truck.muddy(0.0)
	wall.place(PLANS.size() if jobs else layout)
	truck.settle(here())
	if quality:
		quality.dress()


func need():
	return letters[got] if got < letters.size() else null


func home():
	jobs = false
	stunts.clear()
	hud.sentence.visible = false
	go("title")
	speech.hush()
	hud.unpop()
	hud.stop_flying()
	hud.fade.modulate.a = 0.0
	if save.n >= Save.PER:
		save.new_show()
	word = save.word()
	lay_out(0, 0)
	truck.wear(save.look)
	yaw = 0.62
	want_yaw = yaw
	for l in letters:
		l.node.visible = false
	letters.clear()
	sand.off()
	wall.off()
	cars[3].node.visible = false   # it would stand in front of the camera
	hud.board.visible = false
	hud.back_btn.visible = false
	hud.shelf.visible = false
	hud.cards.visible = false
	hud.count(save.coins)
	hud.lit(save.n)
	hud.menu("title")
	sel = 0
	show_pads()
	cam_t = 1.0


## A round: this show's next word, laid out afresh
func start_word(which := -1, what_order := -1):
	word = save.word()
	lay_out(which, what_order)
	go("play")
	for l in letters:
		var s: Vector3 = l.node.scale
		l.node.scale = Vector3.ONE * 0.01
		var tw: Tween = l.node.create_tween()
		tw.tween_interval(0.7 + l.i * 0.12)
		tw.tween_property(l.node, "scale", s, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	hud.menu("")
	hud.cards.visible = false
	hud.stop_flying()
	hud.count(save.coins)
	hud.lit(save.n)
	hud.back_btn.visible = true
	hud.board.visible = true
	hud.board.position.y = -260
	hud.create_tween().tween_property(hud.board, "position:y", hud.top, 0.7).set_delay(0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	show_pads()
	swoop(1.5)
	horn(-6)
	roar(2.0)
	last_in = clock
	nag_at = clock
	# the word is said, never spelled out: hearing it and spelling it is the game
	after(0.75, func():
		var line := "Let's spell %s!" % word
		speech.say(line if speech.can(line) else word + ".")
		hud.pop("Let's spell!", 1.6))
	after(3.2, func():
		if got == 0 and not speech.busy():
			speech.say(word + "."))
	if tapping and not told:
		after(5.5, func():
			if tapping and clock - last_in > 5.0 and not speech.busy():
				told = true
				speech.say("Tap where you want to drive!"))


# ---------------------------------------------------------------- the two buttons on the title and after the trophy

func choose(i: int, aloud := true):
	sel = i
	hud.choose(i)
	if aloud:
		sound.play("tick", -6)
		say_name(["Play again!" if scene == "done" else "Play!", "Garage!", "Stunt jobs!"][i])


## Names wait a moment, so that going past several quickly says only the last
var name_id := 0
func say_name(t: String):
	name_id += 1
	var id := name_id
	after(0.23, func():
		if id == name_id:
			speech.say(t))


func pressed():
	name_id += 1
	sound.play("pop", -3)
	if sel == 1:
		open_garage()
	elif sel == 2 or jobs:
		curtain(start_jobs)
	elif scene == "done":
		save.new_show()
		curtain(start_word)
	else:
		start_word()


# ---------------------------------------------------------------- the stunt jobs: see stunts.gd

func start_jobs():
	jobs = true
	lay_out(0, 0)
	go("job")
	hud.menu("")
	hud.board.visible = false
	hud.cards.visible = false
	hud.stop_flying()
	hud.count(save.coins)
	hud.back_btn.visible = true
	show_pads()
	swoop(1.5)
	roar(2.0)
	last_in = clock
	stunts.open(save.job)
	after(1.3, func():
		speech.run([{text = "Read the job, then do it!"}, {text = ok_or("Press OK to hear the sounds.", "Tap a word to hear its sounds."), gap = 0.4}]))


## One is done: the coins and the place are saved at once
func job_done(i: int):
	var end: bool = i + 1 >= Stunts.Jobs.JOBS.size()
	save.job = 0 if end else i + 1
	save.coins += PAY * (2 if end else 1)
	save.write()
	after(1.0, func(): hud.fly_coins(_on_page(truck.position + Vector3(0, 2.0, 0)), PAY))


## Stop the truck where it is, while somebody listens. In the air it comes down first.
func halt():
	vx = 0.0
	vy = 0.0
	let_go()
	brief.clear()
	tri_up()


## A firework over the far stand
func salute():
	fx.firework(Vector3(randf_range(-22, 22), randf_range(9, 13), -20), [Color("ffce3a"), Color("ff6a45"), Color("7fe0d0"), Color("f3a0d0")][randi() % 4])
	sound.play("bang", -12, randf_range(0.85, 1.2))


# ---------------------------------------------------------------- the garage

func open_garage():
	came_from = scene
	go("garage")
	speech.hush()
	fx.clear()
	hud.stop_flying()
	hud.count(save.coins)
	hud.menu("")
	hud.cards.visible = false
	hud.back_btn.visible = true
	hud.shelf.visible = true
	hud.shelf.first = 0
	show_pads()
	world.visible = false
	props.visible = false
	prize.visible = false
	workshop.visible = true
	truck.muddy(0.0)
	cars.clear()
	letters.clear()
	turn = -0.55
	close = 0.0
	truck.settle(Vector3(0, 0.32, 0))
	cam_t = 1.0
	row = 0
	look_at_item(0, worn(0), false)
	speech.say("The garage! Pick something for your truck!")


func worn(r: int) -> int:
	var part: Array = Looks.SHOP[r]
	for i in part[1].size():
		if part[1][i][0] == save.look[part[0]]:
			return i
	return 0


## Bring something into focus, and try it on the truck
func look_at_item(r: int, c: int, aloud := true):
	row = r
	col = c
	var it: Array = Looks.SHOP[r][1][c]
	hud.shelf.draw(r, c)
	truck.wear(save.trying(Looks.SHOP[r][0], it[0]))
	if aloud:
		sound.play("tick", -6, 1.0 + c * 0.065)
		say_name(it[1] + "!")


## OK: put it on if it's theirs, buy it if they have the coins, and otherwise say kindly how many more it takes
func buy():
	var part: String = Looks.SHOP[row][0]
	var it: Array = Looks.SHOP[row][1][col]
	var own: bool = save.own[part].has(it[0])
	name_id += 1
	speech.hush()
	if not own:
		var more: int = it[2] - save.coins
		if more > 0:
			hud.shelf.tell("%d more coin%s" % [more, "s" if more > 1 else ""])
			hud.pulse()
			sound.play("note0", -10)
			after(0.12, func(): sound.play("note1", -10))
			speech.say("Spell more words to get this one!")
			return
		save.coins -= it[2]
		save.own[part].append(it[0])
		hud.count(save.coins)
		hud.pulse()
		for i in 3:
			after(0.01 + i * 0.07, func(): sound.play("coin", -8, 1.3 - i * 0.17))
		sound.play("cheer", -10)
	var on: bool = save.look[part] == it[0]
	save.look = save.trying(part, it[0])
	save.write()
	hud.shelf.draw(row, col)
	sound.play("good", -5)
	sound.play("wrench" if part in ["rims", "top"] else "spray", -6)
	if it[0] == "siren" or it[0] == "dragon":
		horn(-9)
	# it hops on its springs in a ring of stars and dust
	truck.kick(4.6)
	truck.pitch[1] += 1.0
	fx.ring(Vector3(0, 0.35, 0), 14, 3.4, 0.9, 2.6)
	fx.stars(Vector3(0, 2.0, 1.6), 16, 9.0, 0.3)
	if own:
		speech.say("%s! Looking good!" % it[1] if on else ("%s!" if it[0] == "none" else "%s on!") % it[1])
	else:
		speech.say("You got %s!" % it[1].to_lower())


func close_garage():
	speech.hush()
	name_id += 1
	sound.play("pop", -3)
	if came_from == "done":
		stand_trophy()
		go("done")
		cup.position = Vector3(0, 0.88, 0)
		hud.cards.visible = true
		hud.menu("done")
		sel = 0
		cam_t = 1.0
	else:
		home()


# ---------------------------------------------------------------- the camera

## Where the camera wants to be in this scene: [position, looking at, field of view]
func shot() -> Array:
	match scene:
		"title", "boot":
			var a := 0.12 + sin(clock * 0.16) * 0.25
			return [Vector3(sin(a) * 13.0, 2.3, cos(a) * 13.0), Vector3(0.1, 2.15, 0), 36.0]
		"ready":
			return [Vector3(-16.0, 3.8, 11.0), Vector3(-17.4, 3.0, BIG_Z), 48.0]
		"jump":
			var p := here_jump()
			var k := smoothstep(0.0, 1.6, since)
			return [Vector3(p.x * 0.80 + 1.0, lerpf(3.4, 3.0, k), lerpf(9.0, 8.2, k)), Vector3(p.x + 0.8, 1.6 + p.y * 0.62, BIG_Z), 48.0]
		"party":
			var a := sin(clock * 0.35) * 0.05
			return [Vector3(12.8 + a * 20.0, 4.0, 10.5), Vector3(13.0, 4.3, BIG_Z), 50.0]
		"trophy", "done":
			var a := sin(clock * 0.22) * 0.09
			# close on the cup as it lands, then back to leave room for the cards
			var k := smoothstep(1.7, 2.6, since) if scene == "trophy" else 1.0
			var r := lerpf(12.0, 15.6, k)
			return [Vector3(sin(a) * r, 3.0, -7.0 + cos(a) * r), Vector3(0, lerpf(2.3, 0.0, k), -7), 40.0]
		"garage":
			var from := Vector3(0.7, 3.9, 12.2).lerp(Vector3(0.8, 4.6, 15.0), tall).lerp(Vector3(1.4, 2.2, 10.4), close)
			return [from, Vector3(0.5, lerpf(0.72, 1.24, tall), 0).lerp(Vector3(0.6, 0.72, 0), close), 38.0]
	return sand.view([Vector3(0, 52.2, 47.6), Vector3(0, 0, -2.05), 29.0])


## Ease from the shot we're in to the new scene's
func swoop(secs: float):
	cam_from = [cam.position, cam.position - cam.basis.z * 20.0, cam.fov]
	cam_t = 0.0
	cam_len = secs


var tilt := 0.0
func _aim(dt: float):
	var s := shot()
	if cam_t < 1.0:
		cam_t = minf(1.0, cam_t + dt / cam_len)
		var k := cam_t * cam_t * (3.0 - 2.0 * cam_t)
		s = [cam_from[0].lerp(s[0], k), cam_from[1].lerp(s[1], k), lerpf(cam_from[2], s[2], k)]
	shake = maxf(0.0, shake - dt * 1.8)
	var far: float = s[0].distance_to(s[1])
	var j := shake * shake * far * 0.012
	cam.look_at_from_position(s[0], s[1])
	cam.fov = s[2]
	if screen.spread > 1.0:
		# a squarer screen sees as much from side to side, and more above and below. In the arena that's nearly all above.
		cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(s[2]) / 2.0) * screen.spread))
		var up := 1.0 if scene in ["play", "job", "cut"] else 0.0
		tilt = up if cam_t >= 1.0 else move_toward(tilt, up, dt / cam_len)
		cam.rotate_object_local(Vector3.RIGHT, deg_to_rad(cam.fov - s[2]) / 2.0 * tilt)
	cam.h_offset = sin(clock * 71.0) * j
	cam.v_offset = sin(clock * 93.0) * j
	# for the low cameras the sun comes round to the front, so the letters' faces are lit
	sun.look_at_from_position(Vector3.ZERO, Vector3(0.66, -1.0, -0.20) if scene in LOW or scene == "boot" else Vector3(0.42, -1.0, -0.72))
	sun.light_energy = (0.56 if scene in LOW or scene == "boot" else 0.47) * quality.now.sun
	# shadows only as far as this shot needs, so they stay sharp
	sun.directional_shadow_max_distance = 110.0 if scene in ["play", "job", "cut"] else 46.0


# ---------------------------------------------------------------- keys and controllers

## Something short about the quicksand or the wall, only the first two times. Ask first whether anything is being said.
func remark(line: String):
	remarks[line] = remarks.get(line, 0) + 1
	if remarks[line] <= 2:
		speech.say(line)


## Which way they want to go, and whether that came from the arrows or a stick rather than a pointer
func steer() -> Array:
	var d := Vector2.ZERO
	for k in ARROWS:
		if Input.is_physical_key_pressed(k) or clock < brief.get(k, -1.0):
			d += ARROWS[k]
	for j in Input.get_connected_joypads():
		var s := Vector2(Input.get_joy_axis(j, JOY_AXIS_LEFT_X), Input.get_joy_axis(j, JOY_AXIS_LEFT_Y))
		s.x += int(Input.is_joy_button_pressed(j, JOY_BUTTON_DPAD_RIGHT)) - int(Input.is_joy_button_pressed(j, JOY_BUTTON_DPAD_LEFT))
		s.y += int(Input.is_joy_button_pressed(j, JOY_BUTTON_DPAD_DOWN)) - int(Input.is_joy_button_pressed(j, JOY_BUTTON_DPAD_UP))
		var m := maxf(absf(s.x), absf(s.y))
		if m > 0.45:
			# eight ways: the smaller part counts once it's a good half of the bigger one
			d += Vector2(signf(s.x) if absf(s.x) > m * 0.45 else 0.0, signf(s.y) if absf(s.y) > m * 0.45 else 0.0)
	d = d.sign().normalized()
	if d == Vector2.ZERO:
		_lead()
	if d == Vector2.ZERO and target:
		var to := Vector2(target.x - sx, (target.y - sy) / KY)
		if target.get("via") != null:
			# too near a ramp to jump it: back off first, for a run at it
			to = Vector2(target.via.x - sx, (target.via.y - sy) / KY)
			if to.length() < 70:
				target.via = null
			return [to.normalized(), false]
		if to.length() < 34:
			if not target.down:
				target = {}
			return [Vector2.ZERO, false]
		return [to.normalized() * minf(1.0, to.length() / 130.0 + 0.25), false]
	return [d, true]


const ARROWS := {KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT, KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN}


func using(controller: bool, finger := false):
	if pad_on != controller or tapping != finger:
		pad_on = controller
		tapping = finger
		show_pads()


func show_pads():
	if hud:
		hud.pads.visible = pad_on and scene == "play"   # the stunt jobs' sentence needs the room
		hud.trick.visible = tapping and scene in ["play", "job"]
		hud.using(tapping)


## The game isn't listening while it's getting ready or the intro is on: see start.gd
func _input(e: InputEvent):
	if scene == "boot":
		return
	if e is InputEventKey:
		if e.keycode == KEY_T and not e.pressed:
			tri_up()
		if ARROWS.has(e.physical_keycode) and not e.pressed:
			last_in = clock
			if clock - brief.get(-e.physical_keycode, -9.0) < 0.16:
				brief[e.physical_keycode] = brief[-e.physical_keycode] + 0.2
		if e.echo or not e.pressed:
			return
		using(false)
		match e.keycode:
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: ok()
			KEY_ESCAPE, KEY_BACKSPACE: back()   # Android's Back comes as a notification, below, as well as a key
			KEY_C: trick("donut")
			KEY_D: trick("donut", false)
			KEY_T: trick("tri")
			KEY_F: trick("flip", false)
			KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN:
				brief[-e.physical_keycode] = clock
				arrow_key(ARROWS[e.keycode])
	elif e is InputEventJoypadButton:
		if e.button_index == JOY_BUTTON_Y and not e.pressed:
			tri_up()
		if not e.pressed:
			return
		using(true)
		match e.button_index:
			JOY_BUTTON_A, JOY_BUTTON_START: ok()
			JOY_BUTTON_X: back()
			JOY_BUTTON_B: trick("donut")
			JOY_BUTTON_Y: trick("tri")
			JOY_BUTTON_LEFT_SHOULDER: trick("donut", false)
			JOY_BUTTON_RIGHT_SHOULDER: trick("flip", false)
			JOY_BUTTON_DPAD_LEFT: arrow_key(Vector2.LEFT)
			JOY_BUTTON_DPAD_RIGHT: arrow_key(Vector2.RIGHT)
			JOY_BUTTON_DPAD_UP: arrow_key(Vector2.UP)
			JOY_BUTTON_DPAD_DOWN: arrow_key(Vector2.DOWN)
	elif e is InputEventJoypadMotion:
		_stick(e)
	elif e is InputEventScreenTouch:
		_touch(e.index, e.position, e.pressed and not e.canceled, e.canceled)
	elif e is InputEventScreenDrag:
		_slide(e.index, e.position)
	elif e is InputEventMouse and e.device != InputEvent.DEVICE_ID_EMULATION:      # Godot also makes a mouse of the first finger
		_mouse(e)


## A stick pushed one way works the buttons like an arrow, once a push. The triggers, L2 and R2, do tricks like L1 and R1.
var trigger := [false, false]
func _stick(e: InputEventJoypadMotion):
	if e.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		var i := 0 if e.axis == JOY_AXIS_TRIGGER_LEFT else 1
		var on: bool = e.axis_value > (0.3 if trigger[i] else 0.5)
		if on and not trigger[i]:
			using(true)
			trick("donut" if i == 0 else "flip", false)
		trigger[i] = on
		return
	var s := Vector2(Input.get_joy_axis(e.device, JOY_AXIS_LEFT_X), Input.get_joy_axis(e.device, JOY_AXIS_LEFT_Y))
	var m := maxf(absf(s.x), absf(s.y))
	var d := Vector2.ZERO
	if m > (0.35 if stick else 0.45):
		d = Vector2(signf(s.x), 0) if absf(s.x) > absf(s.y) else Vector2(0, signf(s.y))
	var way := "" if d == Vector2.ZERO else str(d)
	if way != stick:
		stick = way
		if way:
			using(true)
			arrow_key(d)


func _mouse(e: InputEventMouse):
	if Input.mouse_mode == Input.MOUSE_MODE_HIDDEN and (e is InputEventMouseButton or e.relative.length() > 2.0):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if e is InputEventMouseMotion:
		_slide(MOUSE, e.position)
	elif e.button_index == MOUSE_BUTTON_LEFT:
		_touch(MOUSE, e.position, e.pressed)


## Buttons work as you'd expect. In the arena, hold a finger anywhere and the truck comes to it and follows it, until it's
## let go of. A quick tap sends it there. A tap on the truck, or up in the stands, is the horn.
## With several fingers down, the one that last did something drives: went down, or slid. So a resting palm does no harm,
## whether it came before or after the finger, and lifting one never leaves another in charge.
func _touch(id: int, at: Vector2, down: bool, canceled := false):
	if not down:
		_lift(id, canceled)
		return
	using(false, id != MOUSE)
	last_in = clock
	var what: String = hud.hit(at)
	# in the corners the truck can be under a button, and then it's whichever is nearer that was meant
	if what in ["back", "trick"] and scene in ["play", "job"] and not sand.stuck:
		var b: Control = hud.back_btn if what == "back" else hud.trick
		if at.distance_to(_on_truck()) < at.distance_to(b.get_global_rect().get_center()):
			what = ""
	if what == "back":
		back()
		return
	# not just after the screen changes, so that an eager second tap doesn't press what has just appeared
	if id != MOUSE and not scene in ["play", "job"] and since < 0.4:
		return
	match scene:
		"title", "done":
			if what:
				choose({garage = 1, jobs = 2}.get(what, 0), false)
				pressed()
		"garage":
			if screen.hand:      # when it's lifted, as the finger may be sliding the shelf
				fingers[id] = {at = at, from = at, meant = at, slid = false, what = what, shelf = hud.shelf.under(at), hurry = false}
			elif what:
				_shop(what)
		"ready", "party":
			ok()
		"play", "job":
			if sand.stuck:
				sand.push(true)
				fingers[id] = {at = at, from = at, meant = at, t = clock, slid = true, on = false, off = Vector2.ZERO, goal = null, loose = false, hurry = true}
			elif what == "trick":
				show_trick()
			elif scene == "job" and hud.sentence.on(at):
				var w: int = hud.sentence.hit(at)
				if w >= 0 and stunts.phase == "do":
					stunts.help(w)
				else:
					stunts.ok()
			else:
				if scene == "job" and stunts.helping():
					stunts.close()
				_take(id, at)


## A finger on the ground, or on the truck
func _take(id: int, at: Vector2):
	var was := pilot
	var it := _on_truck()
	var mm: float = screen.mm if screen.hand else 9.0
	# loose: just under the truck, where a finger can lead it without hiding it
	var f := {at = at, from = at, meant = at, t = clock, slid = false, on = at.distance_to(it) < 74.0 * (1.2 if screen.hand else 1.0), off = Vector2.ZERO, goal = null, loose = false, hurry = false}
	fingers[id] = f
	if was != -1 and not screen.safe.has_point(at):      # a hand holding the device
		f.slid = true
		return
	f.loose = screen.hand and not f.on and absf(at.x - it.x) < 5.0 * mm and at.y > it.y and at.y - it.y < 9.0 * mm
	f.goal = null if f.on or f.loose else _thing(at)
	if f.on or f.loose:
		f.off = Vector2(sx, sy) - _ground(at)   # it's been taken hold of, so it doesn't jump
	pilot = id


func _slide(id: int, at: Vector2):
	if not fingers.has(id):
		return
	var f: Dictionary = fingers[id]
	f.at = at
	var mm: float = screen.mm if screen.hand else 9.0
	if scene == "garage":
		if f.shelf and absf(at.y - f.meant.y) > maxf(SLID * mm, hud.shelf.pitch * 0.45):
			hud.shelf.scroll(-1 if at.y > f.meant.y else 1)
			f.meant = at
			f.slid = true
		elif at.distance_to(f.from) > SLID * mm:
			f.slid = true
		return
	if at.distance_to(f.meant) > SLID * mm:
		f.meant = at
		f.slid = true
		f.loose = false
		last_in = clock
		if pilot != id and not f.hurry:
			f.off = Vector2.ZERO
			pilot = id
		if f.off == Vector2.ZERO:
			f.goal = _thing(at)


func _lift(id: int, canceled := false):
	if not fingers.has(id):
		return
	var f: Dictionary = fingers[id]
	fingers.erase(id)
	if scene == "garage":
		if not canceled and not f.slid and f.what and hud.hit(f.at) == f.what:
			_shop(f.what)
		return
	if id != pilot:
		return
	pilot = -1
	target = {}
	if canceled or f.slid or clock - f.t > TAP or sand.stuck:
		return
	if f.on or (f.goal == null and _high(f.at)):
		honk()
	else:
		var p: Vector2 = f.goal if f.goal != null else _ground(f.at)
		target = _to(p)
		target.down = false


## Where the finger that's driving wants the truck to go, as the camera and the truck move under it
func _lead():
	if pilot == -1 or not fingers.has(pilot):
		return
	var f: Dictionary = fingers[pilot]
	if f.loose and clock - f.t > 0.6:
		f.loose = false                  # it's only being held there, so that's where to go
		f.off = Vector2.ZERO
	var via = target.get("via") if target and target.down else null
	var fresh: bool = target.is_empty() or not target.down or f.goal != target.get("goal")
	target = _to(f.goal if f.goal != null else _ground(f.at) + f.off)
	target.goal = f.goal
	if not fresh:
		target.via = via


func _to(p: Vector2) -> Dictionary:
	var t := {x = clampf(p.x, BOX[0], BOX[1]), y = clampf(p.y, BOX[2], BOX[3]), down = true, via = null}
	for r in RAMPS:
		if p == r and flat_to(r) < 190.0:
			var d := Vector2(sx - r.x, (sy - r.y) / KY)
			d = d.normalized() if d.length() > 20.0 else Vector2(-cos(yaw), -sin(yaw))
			t.via = Vector2(r.x + d.x * 330.0, clampf(r.y + d.y * 330.0 * KY, BOX[2] + 40, BOX[3] - 40))
	return t


func flat_to(p: Vector2) -> float:
	return Vector2(sx - p.x, (sy - p.y) / KY).length()


## Nothing is held any more, and the truck isn't on its way anywhere
func let_go():
	fingers.clear()
	pilot = -1
	target = {}


func _on_truck() -> Vector2:
	return cam.unproject_position(truck.position + Vector3(0, 1.6, 0))


## What's under a point on the screen, in truck units: far away if it's above the ground
func _ground(at: Vector2) -> Vector2:
	var from := cam.project_ray_origin(at)
	var way := cam.project_ray_normal(at)
	if way.y > -0.01:
		return Vector2(from.x / U + MID.x, -9999.0)
	var p := from - way * from.y / way.y
	return Vector2(p.x / U + MID.x, p.z / U * KY + MID.y)


## Up in the stands?
func _high(at: Vector2) -> bool:
	return _ground(at).y < -18.6 / U * KY + MID.y


## A letter, a stunt job's thing or a ramp near a finger, which needn't be exact: a letter in the air isn't where it looks.
## They're all treated alike, right or wrong. Returns a place in truck units, or null.
func _thing(at: Vector2):
	var best := INF
	var out = null
	var least: float = 5.0 * screen.mm if screen.hand else 40.0
	for l in letters:
		if l.gone or not is_instance_valid(l.node):
			continue
		var p: Vector3 = l.node.global_position
		var c := cam.unproject_position(p)
		var far := c.distance_to(at)
		if far < maxf(least, cam.unproject_position(p + Vector3(1.5 * tile_k, 0, 0)).distance_to(c)) and far < best:
			best = far
			out = Vector2(l.x, l.y)
	for o in stunts.things:
		if o.gone or not is_instance_valid(o.node):
			continue
		var far := cam.unproject_position(o.node.global_position + Vector3(0, 1.3, 0)).distance_to(at)
		if far < maxf(least, 70.0) and far < best:
			best = far
			out = Vector2(o.x, o.y)
	if out == null:
		var g := _ground(at)
		for r in RAMPS:
			if Vector2(g.x - r.x, (g.y - r.y) / KY).length() < 95.0:
				out = r
	return out


## The button: each time another trick, and always a flip in the air
func show_trick():
	if grounded(ground_h(sx, sy)):
		var k: int = shown % 3
		if busy or flip or spin or wheelie or stunts.helping():
			return
		shown += 1
		if k == 0:
			trick("donut", false)
		elif k == 1:
			trick("tri", false)
			tri_up()
		else:
			trick("flip", false)
	else:
		trick("flip", false)


## Something in the garage has been tapped. In the hand, a tap tries a thing on, or puts on one that's theirs, and only the
## button buys.
func _shop(what: String):
	var rc := what.split(" ")
	if rc[0] == "more":
		if screen.hand:
			if hud.shelf.scroll(int(rc[1])):
				sound.play("tick", -6)
		else:
			arrow_key(Vector2(0, int(rc[1])))
	elif what == "buy":
		hud.shelf.nudge()
		buy()
	elif rc[0] == "item":
		var r := int(rc[1])
		var c := int(rc[2])
		if screen.hand:
			look_at_item(r, c)
			if save.own[Looks.SHOP[r][0]].has(Looks.SHOP[r][1][c][0]):
				if worn(r) != c:
					buy()
			else:
				hud.shelf.nudge()
		elif r == row and c == col:
			buy()
		else:
			look_at_item(r, c)


func _notification(what):
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if scene != "boot":
			back()
	elif what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		# let go of everything, so the truck doesn't drive on by itself
		tri_up()
		let_go()
		brief.clear()
		if what != NOTIFICATION_WM_WINDOW_FOCUS_OUT and sound:
			sound.hush()
			speech.hush()
		if what == NOTIFICATION_APPLICATION_PAUSED and screen and screen.hand:
			get_tree().paused = true     # a phone may keep drawing for a while after it's been put away
	elif what == NOTIFICATION_APPLICATION_RESUMED and screen and screen.hand:
		get_tree().paused = false
		last_in = clock


func arrow_key(d: Vector2):
	sand.push()
	match scene:
		"title", "done":
			if d.x and sel + int(d.x) >= 0 and sel + int(d.x) < hud.focus.size():
				choose(sel + int(d.x))
		"garage":
			if d.x:
				var c := col + int(d.x)
				if c >= 0 and c < Looks.SHOP[row][1].size():
					look_at_item(row, c)
			elif row + int(d.y) >= 0 and row + int(d.y) < Looks.SHOP.size():
				look_at_item(row + int(d.y), worn(row + int(d.y)))
		"play":
			target = {}
		"job":
			target = {}
			stunts.arrow(d)
		"ready":
			if since > 0.7:
				launch()


func ok():
	if since < 0.4 or sand.takes_ok():
		return
	match scene:
		"title", "done": pressed()
		"garage": buy()
		"play": honk()
		"job": stunts.ok()
		"ready":
			if since > 0.7:
				launch()
		"party":
			if since > 1.2:
				onward()


var honk_id := 0
func honk():
	if busy:
		return
	last_in = clock
	horn(-4)
	truck.kick(1.6)
	roar(0.6, 0.6)
	honk_id += 1
	var id := honk_id
	after(0.62, func():
		if id == honk_id and scene == "play":
			speech.say(word + "."))


func back():
	match scene:
		"title": get_tree().quit()
		"garage": close_garage()
		"job" when stunts.helping(): stunts.close()
		_:
			sound.play("pop", -6)
			home()


# ---------------------------------------------------------------- tricks

func air_left(g: float) -> float:
	return (vz + sqrt(maxf(0.0, vz * vz + 2 * G * (sz - g)))) / G


func grounded(g: float) -> bool:
	return not air or (sz - g < 34 and absf(vz) < 210)


func tri_up():
	tri_held = false
	if wheelie:
		wheelie.held = false


## Circle and triangle are OK everywhere but in play. The shoulder buttons and triggers only ever do tricks.
func trick(k: String, or_ok := true):
	if not scene in ["play", "job"]:
		if or_ok:
			ok()
		return
	if sand.stuck:
		sand.push()
		return
	if busy or flip or spin or stunts.helping():
		return
	last_in = clock
	var g := ground_h(sx, sy)
	if k == "tri":
		tri_at = clock
		tri_held = true
		if grounded(g):
			if not wheelie:
				start_wheelie()
		else:
			air_flip(g)
		return
	wheelie = {}
	if k == "donut":
		if grounded(g):
			start_spin()
		else:
			spin_at = clock
		return
	if not grounded(g):
		air_flip(g)
		return
	air = true
	vz = 650.0
	sound.play("boing", -8)
	fx.ring(here(), 6, 3.0)
	start_flip(FLIP_T - 0.01, 0.02)


func start_flip(secs := FLIP_T, wait := 0.04):
	flips += 1
	flipped = true
	flip = {t = -wait, len = secs}
	sound.play("whoosh", -6)
	sound.play("cheer", -10)
	roar(1.6)


## A flip asked for in the air: only if there's time to finish it
func air_flip(g: float):
	var left := air_left(g) - 0.02
	var up := maxf(0.0, vz)
	if left >= 0.43 and sz - g + up * up / 2 / G > 90:
		start_flip(minf(FLIP_T, left), 0.0)


## Off a ramp: about one jump in three flips by itself, never two running
func take_off():
	wheelie = {}
	if spin:
		return
	if clock - tri_at <= 0.25:
		jumps += 1
		start_flip()
	elif not tri_held:
		jumps += 1
		if (jumps == 4 and flips == 0) or (not flipped and randf() < 0.5):
			start_flip()
		else:
			flipped = false


func start_spin():
	spin_at = -9.0
	spin = {t = 0.0, from = yaw, puff = 0.0}
	sound.play("skid", -7)
	roar(1.0)


func start_wheelie():
	wheelie = {t = 0.0, held = true, down = 0.0, a = 0.0}
	if Vector2(vx, vy).length() < 90:
		vx += cos(yaw) * 165
		vy += sin(yaw) * 165
	sound.play("whoosh", -12, 0.7)
	roar(0.9)


# ---------------------------------------------------------------- driving

## With one arrow held, the truck drifts a little to line up with something ahead
func assist(d: Vector2) -> float:
	var best := 480.0
	var off := 0.0
	var things := []
	for c in cars:
		if not c.crushed:
			things.append([c.x, c.y, 80.0])
	for r in RAMPS:
		things.append([r.x, r.y, 90.0])
	for o in stunts.things:            # all alike, so that it gives nothing away
		if not o.gone:
			things.append([o.x, o.y, 129.0])
	var l = need()
	if l:
		things.append([l.x, l.y, 129.0])
	for t in things:
		var ax: float = t[0] - sx
		var ay: float = (t[1] - sy) / KY
		var f := ax * d.x + ay * d.y
		var s := ay if d.x else ax
		if f > 20 and f < best and absf(s) < t[2]:
			best = f
			off = s
	return clampf(off * 3.2, -130.0, 130.0)


func drive(dt: float):
	if sand.stuck:
		sand.hold(dt)
		return
	var way := [Vector2.ZERO, false] if busy or stunts.helping() else steer()
	var d: Vector2 = way[0]
	var going := d != Vector2.ZERO
	if going:
		last_in = clock
	var one: bool = way[1] and going and (d.x == 0 or d.y == 0)
	var flying := air and sz > 30
	var t := d * VMAX * (0.45 if spin else 1.0)
	if one and not flying and not spin:
		var a := assist(d)
		if d.x:
			t.y += a
		else:
			t.x += a
	# along the way it's pointing it picks up speed quickly; sideways it slides a little before the tyres bite
	var k := 1.1 if flying else (4.6 if going else 3.6)
	var u := d.normalized() if going else Vector2.RIGHT
	var e := t - Vector2(vx, vy)
	var al := e.dot(u)
	var la := u.cross(e)
	var ka := 1.0 - exp(-dt * k)
	var kl := 1.0 - exp(-dt * (1.0 if flying else (3.4 if going else 3.6)))
	vx += al * ka * u.x - la * kl * u.y
	vy += al * ka * u.y + la * kl * u.x
	if not going and Vector2(vx, vy).length() < 8:
		vx = 0.0
		vy = 0.0
	sx += vx * dt
	sy += vy * KY * dt
	sand.bump()
	_walls()
	var speed := Vector2(vx, vy).length()
	if going:
		want_yaw = atan2(d.y, d.x)
	if not spin:
		var dy := wrapf(want_yaw - yaw, -PI, PI)
		yaw += clampf(dy, -1.0, 1.0) * minf(absf(dy), dt * minf(9.5, absf(dy) * 11.0 + 1.0))
	# up and down
	var g := ground_h(sx, sy)
	if not air and sand.waiting():
		sand.catch()
		return
	if not air:
		sz = g
		for i in 2:
			var r: Vector2 = RAMPS[i]
			var on := absf(sx - r.x) < RTA + 34 and absf(sy - r.y) < (RTB + 26) * KY
			if on and speed > 90 and not ramp_off[i]:
				ramp_off[i] = true
				var b := maxf(speed, 470.0)
				vx *= b / speed
				vy *= b / speed
				air = true
				vz = 670.0
				sz = maxf(sz, RH)
				sound.play("whoosh", -5)
				fx.ring(here(), 4, 2.0, 0.8)
				roar(0.9)
				take_off()
			elif not on:
				ramp_off[i] = false
	else:
		vz -= G * dt
		sz += vz * dt
		if sz <= g and vz < 0:
			if sand.waiting():
				sand.catch(-vz)
				return
			land(g)
	if flip:
		# it hurries if the ground is coming up sooner than it thought, as over a ramp
		var left: float = flip.len - flip.t
		flip.t += dt * (clampf(left / maxf(0.001, air_left(g) - 0.015), 1.0, 4.0) if air else 1.0)
		if flip.t >= flip.len or not air:
			flip = {}
	if wheelie:
		_wheelie(dt)
	if spin:
		_spin(dt)
	elif spin_at > 0 and grounded(g):
		if clock - spin_at < 0.45 and not busy:
			start_spin()
		spin_at = -9.0
	_dirt(dt, speed)
	wall.meet()
	if not busy:
		_meet(speed)


func _walls():
	var hit := 0.0
	if sx < BOX[0] or sx > BOX[1]:
		sx = clampf(sx, BOX[0], BOX[1])
		hit = absf(vx)
		vx = (-vx * 0.5) if hit > 170 else 0.0
	if sy < BOX[2] or sy > BOX[3]:
		sy = clampf(sy, BOX[2], BOX[3])
		hit = maxf(hit, absf(vy))
		vy = (-vy * 0.5) if absf(vy) > 170 else 0.0
	if hit > 170:
		if wheelie and not wheelie.down:
			wheelie.down = wheelie.t
		if target and not target.down:
			target = {}
		sound.play("thud", -6)
		sound.play("boing", -12)
		truck.kick(1.2)
		shake = maxf(shake, 0.4)
		fx.ring(here(), 5, 2.5)


func land(g: float):
	var v := -vz
	sz = g
	if v > 150:
		truck.kick(-minf(620.0, v) * 0.0088)
		sound.play("thud", linear_to_db(clampf(v / 900.0, 0.1, 1.0)))
		if v > 420:
			sound.play("boing", -14)
			fx.ring(here(), 11, 5.5, 1.3)
			shake = maxf(shake, 0.65)
			roar(0.7)
		else:
			fx.ring(here(), 4, 2.5, 0.8)
	if v > 300:
		vz = v * 0.24
	else:
		vz = 0.0
		air = false
		for i in 2:
			if Vector2(sx, sy).distance_to(RAMPS[i]) > 150:
				ramp_off[i] = false


func _spin(dt: float):
	spin.t += dt
	var u := minf(1.0, spin.t / SPIN_T)
	var e := u * 1.1 if u < 0.8 else 0.88 + 0.12 * (1.0 - pow(1.0 - (u - 0.8) / 0.2, 2))
	yaw = spin.from + e * 2 * TAU
	spin.puff += dt
	if spin.puff > 0.03 and not air:
		spin.puff = 0.0
		var back_ := Vector3(-cos(yaw), 0, -sin(yaw))
		fx.dust(here() + back_ * 2.0, back_ * 4.0 + Vector3(sin(yaw), 0, -cos(yaw)) * 3.0, 1.15, 0.95)
		if randf() < 0.5:
			fx.clods(here() + back_ * 1.6, back_ * 5.0, 1)
	if u >= 1:
		yaw = spin.from
		spin = {}


func _wheelie(dt: float):
	var w := wheelie
	w.t += dt
	if not w.down and (w.t > 2.84 or (not w.held and w.t > 0.84)):
		w.down = w.t
	if w.down:
		var u: float = (w.t - w.down) / 0.17
		w.a = minf(w.a, 0.62 * (1 - u * u))
		if u >= 1:
			wheelie = {}
			truck.kick(-3.0)
			truck.pitch[1] -= 1.6
			sound.play("thud", -5)
			fx.ring(here() + Vector3(cos(yaw), 0, sin(yaw)) * 1.4, 5, 2.5)
			shake = maxf(shake, 0.35)
	else:
		w.a = 0.62 * (1 - pow(1 - minf(1.0, w.t / 0.24), 2))


## Tyre prints, dust and flying dirt
func _dirt(dt: float, speed: float):
	var f := Vector2(cos(yaw), sin(yaw))
	var r := Vector2(-f.y, f.x)
	var c := metres(sx, sy)
	var sliding := absf(Vector2(vx, vy).cross(f)) / 700.0
	for i in 4:
		var p := c + f * (1.52 if i < 2 else -1.52) + r * (1.30 if i % 2 else -1.30)
		if air and sz > ground_h(sx, sy) + 6 or (i < 2 and wheelie) or height_at(p.x, p.y) > 0.03:
			prints[i] = null
			continue
		if prints[i] == null:
			prints[i] = p
		elif p.distance_to(prints[i]) > 0.22:
			if p.distance_to(prints[i]) < 1.8:
				ground.track(prints[i], p, 0.74, clampf(0.50 + sliding * 0.5, 0.0, 0.95) if i >= 2 else 0.34)
			prints[i] = p
	if air or spin:
		return
	dust_t += dt * (speed / 230.0 + sliding * 4.0)
	if speed > 150 and dust_t > 0.10:
		dust_t = 0.0
		for s in ([-1.0, 1.0] if truck.look.trail != "rainbow" else []):     # the smoke takes the dust's place
			var p: Vector2 = c - f * 1.9 + r * s * 1.3
			fx.dust(Vector3(p.x, height_at(p.x, p.y), p.y), Vector3(-f.x, 0.1, -f.y) * speed * 0.004, 0.55 + speed / 1100.0 + sliding * 0.5, 0.75, 0.85)
		if (absf(acc.x) > 9 or sliding > 0.35) and randf() < 0.7:
			fx.clods(Vector3(c.x - f.x * 1.9, 0.3, c.y - f.y * 1.9), Vector3(-f.x, 0, -f.y) * 5.0, 2)


# ---------------------------------------------------------------- things to run over and collect

func _meet(speed: float):
	if sz < 56:
		for c in cars:
			if not c.crushed and absf(sx - c.x) < 104 and absf(sy - c.y) < 72 and (speed > 40 or air):
				crush(c)
				break
	if scene == "job" and not stunts.helping():
		stunts.meet()
	for l in letters:
		if l.gone or l.mode == "car":
			continue
		var ax := absf(sx - l.x)
		var ay := absf(sy - l.y)
		if not l.away:
			if ax > 174 or ay > 149:
				l.away = true
			continue
		if (air and sz > 50 and ax < 149 and ay < 117) if l.mode == "air" else (sz < 95 and ax < 128 and ay < 99):
			touch(l)
			break


func crush(c: Dictionary):
	c.crushed = true
	sound.play("crunch", -2, randf_range(0.92, 1.08))
	var v := Vector2(vx, vy)
	var push := Vector3(v.x, 0, v.y) * U
	var dir := Vector2(1, 0) if v.length() < 1 else v.normalized().rotated(-c.yaw)
	for m in [c.node.material_override, c.node.get_node("Ink").material_override]:
		m.set_shader_parameter("from", dir)
	var squash := func(k: float):
		c.node.material_override.set_shader_parameter("crush", k)
		c.node.get_node("Ink").material_override.set_shader_parameter("crush", k)
	var tw: Tween = c.node.create_tween()
	tw.tween_method(squash, 0.0, 1.16, 0.20).set_ease(Tween.EASE_OUT)
	tw.tween_method(squash, 1.16, 0.95, 0.10)
	tw.tween_method(squash, 0.95, 1.0, 0.12)
	var at := Vector3(c.node.position)
	fx.wreckage(at, 20, c.colour, push)
	fx.ring(at, 11, 7.0, 1.5, 1.9)
	shake = maxf(shake, 0.6)
	roar(1.3)
	if sz <= 50 and not air:
		air = true
		sz = maxf(sz, 14.0)
		vz = 300.0
	else:
		vz = maxf(vz, 330.0)
	vx *= 0.8
	vy *= 0.8
	truck.kick(2.0)
	truck.pitch[1] += 1.3
	var l = c.letter
	if l:
		c.letter = null
		l.mode = "flat"
		if l.i != got:
			l.h = 1.95 + (tile_k - 1.0) * 1.5
		touch(l, 0.38)


## The next letter of the word flies to its slot. Any other hops, wobbles, says its sound, and stays.
func touch(l: Dictionary, wait := 0.0):
	if l.i == got:
		take(l, wait)
		return
	l.away = false
	after(wait + 0.01, func():
		sound.play("wobble", -4)
		speech.letter(l.ch))
	l.up = 0.35 + wait
	var n: Node3D = l.node
	var tw := n.create_tween()
	tw.tween_interval(wait + 0.05)
	for a in [-0.28, 0.28, -0.24, 0.2, -0.12, 0.0]:
		tw.tween_property(n, "rotation:z", a, 0.09)


func take(l: Dictionary, wait := 0.0):
	l.gone = true
	got += 1
	nag = 0
	nag_at = clock + 1.5
	arrow.visible = false
	sound.play("good", -4)
	after(wait + 0.01, func(): speech.letter(l.ch))
	fx.stars(l.node.global_position, 14)
	var from := _on_page(l.node.global_position)
	l.node.visible = false
	var last := got == word.length()
	if last:
		busy = true
		if wheelie:
			wheelie.held = false
	var id := turn_id
	hud.fly(l.ch, from, l.i, func():
		if id != turn_id:
			return
		hud.mark(l.i + 1)
		sound.play("note%d" % l.i, -5)
		roar(1.8 if last else 1.2)
		sound.play("cheer", -9 if last else -13)
		if last:
			after(0.9, func(): curtain(finale)))


# ---------------------------------------------------------------- help, if nobody drives for a while

func _hints():
	var l = need()
	if not l or busy:
		return
	var idle := clock - maxf(last_in, nag_at)
	if speech.busy() or not ((nag < 6 and idle > (9.0 if nag else 11.0)) or clock - nag_at > 24.0):
		return
	nag_at = clock
	nag += 1
	if nag == 1:
		speech.say(word + ".")
	elif nag == 2:
		var slowly := []
		for i in word.length():
			slowly.append({letter = word[i], gap = 0.3, go = func(): hud.nudge_slot(i)})
		speech.run(slowly + [{text = word + ".", gap = 0.45}])
	else:
		arrow.visible = true
		var id := nag_at
		after(6.0, func():
			if nag_at == id:
				arrow.visible = false)
		if l.mode == "air":
			hud.pop("Jump!")
			speech.say("Drive up the ramp, and jump!")
		else:
			speech.run([{text = "Listen."}, {letter = l.ch, gap = 0.2}, {text = "Can you find it?", gap = 0.35}])


# ---------------------------------------------------------------- the finish: one enormous jump over the word

const BIG_L := 7.0      # metres: the ramps' length and height, half the gap between them, and how far back they stand
const BIG_H := 3.0
const GAP := 9.0
const BIG_Z := -7.0
const JUMP_T := 2.5
const TOP := 4.6


## Where the finished word's letters stand, from the middle: closer together if there are four
func spot(i: int, apart := 4.6, four := 4.0) -> float:
	return (i - (word.length() - 1) / 2.0) * (four if word.length() > 3 else apart)


## Go dark, change the scene, light up again
func curtain(change: Callable):
	go("cut")
	var tw := hud.create_tween()
	tw.tween_property(hud.fade, "modulate:a", 1.0, 0.35)
	var id := turn_id
	tw.tween_callback(func():
		if id == turn_id:
			quality.rest()
			change.call())
	tw.tween_property(hud.fade, "modulate:a", 0.0, 0.4)


func finale():
	go("ready")
	show_pads()
	fx.clear()
	ground.fresh()
	props.visible = false
	stage.visible = true
	cars.clear()
	flip = {}
	spin = {}
	wheelie = {}
	busy = false
	for r in big:
		r.position.y = 0.0
	for l in letters:
		l.node.queue_free()
	letters.clear()
	_clear_stage()
	for i in word.length():
		var t := Models.tile(word[i])
		t.position = Vector3(spot(i), 1.55, BIG_Z)
		t.rotation.x = -0.08
		t.scale = Vector3.ONE * 1.3
		stage.add_child(t)
		letters.append({ch = word[i], i = i, node = t, gone = true})
	jump = {x = -24.5, h = 0.0, v = 0.0, phase = 0, t = 0.0, passed = 0, said = 0, when = []}
	yaw = 0.0
	want_yaw = 0.0
	was_v = Vector2.ZERO
	prints = [null, null, null, null]
	truck.settle(Vector3(jump.x, 0, BIG_Z))
	cam_t = 1.0
	roar(3.0)
	after(0.5, func():
		hud.pop(ok_or("Press OK to jump!", "Tap to jump!"), 0.0, 120)
		speech.say(ok_or("The big jump! Press OK!", "The big jump! Tap to go!")))
	after(9.0, launch)


func here_jump() -> Vector3:
	return Vector3(jump.x, jump.h, BIG_Z)


func launch():
	if scene != "ready":
		return
	go("jump")
	hud.unpop()
	hud.create_tween().tween_property(hud.board, "position:y", -260.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	speech.hush()
	horn(-4)
	fx.ring(here_jump() - Vector3(1.5, 0, 0), 7, 3.0, 1.2)


func _jump(dt: float):
	var j := jump
	match j.phase:
		0:
			j.v = minf(14.5, j.v + dt * 11.0)
			j.x += j.v * dt
			j.h = height_at(j.x, BIG_Z)
			dust_t += dt
			if dust_t > 0.05:
				dust_t = 0.0
				for s in [-1.0, 1.0]:
					fx.dust(Vector3(j.x - 2.0, height_at(j.x - 2.0, BIG_Z), BIG_Z + s * 1.3), Vector3(-2, 0.3, 0), 0.95, 0.9)
				fx.clods(Vector3(j.x - 1.8, 0.4, BIG_Z), Vector3(-6, 0, 0), 1)
			if j.x >= -GAP - 0.4:
				j.phase = 1
				j.x0 = j.x
				_time_letters()
				sound.play("whoosh", 0, 0.8)
				sound.play("cheer", -5)
				roar(6.0)
				fx.ring(here_jump(), 8, 3.0)
		1:
			j.t += dt
			var u := minf(1.0, j.t / JUMP_T)
			if j.said < word.length() and j.t >= j.when[j.said]:
				speech.letter(word[j.said])
				j.said += 1
			j.x = lerpf(j.x0, GAP + 1.6, u)
			j.h = lerpf(BIG_H, BIG_H * (1 - 1.6 / BIG_L), u) + 4 * TOP * u * (1 - u)
			j.v = 9.0
			if j.passed < word.length() and j.x > spot(j.passed) - 0.8:
				var l: Dictionary = letters[j.passed]
				j.passed += 1
				sound.play("note%d" % l.i, -1)
				fx.stars(l.node.global_position + Vector3(0, 1.0, 0.6), 10, 6.0, 0.36)
				_hop(l.node, 1.55, 1.5)
			if u >= 1:
				j.phase = 2
				j.v = 13.0
				truck.kick(-5.2)
				shake = 0.9
				sound.play("thud", 2)
				sound.play("boing", -10)
				fx.ring(here_jump(), 14, 5.0, 1.4)
		2:
			j.v = maxf(0.0, j.v - dt * (17.0 if j.x > 17.0 else 3.0))
			j.x = minf(23.0, j.x + j.v * dt)
			j.h = height_at(j.x, BIG_Z)
			dust_t += dt
			if j.x > 16.0:
				# it swings round to face the crowd's cameras as it stops
				want_yaw = 1.12
				if dust_t > 0.035:
					dust_t = 0.0
					fx.dust(Vector3(j.x - 1.0, 0.1, BIG_Z + randf_range(-1.5, 1.5)), Vector3(3.5, 0.5, 1.0), 1.3, 1.1)
			if j.v < 0.6 or j.x >= 22.9:
				j.v = 0.0
				j.phase = 3
				party()
	var dy := wrapf(want_yaw - yaw, -PI, PI)
	yaw += dy * (1.0 - exp(-dt * 6.0))


## When to say each letter during the big jump: so that the middle of its sound comes as the truck is right over it,
## moved a little if a long one would run into the next
func _time_letters():
	var when := []
	for i in word.length():
		when.append(JUMP_T * (spot(i) - jump.x0) / (GAP + 1.6 - jump.x0) - speech.length(word[i]) / 2.0)
	for go_ in 4:
		for i in when.size() - 1:
			var over: float = when[i] + speech.length(word[i]) + 0.05 - when[i + 1]
			if over > 0:
				when[i] -= over / 2.0
				when[i + 1] += over / 2.0
	jump.when = when


func _hop(n: Node3D, y: float, up: float):
	var s := n.scale.x
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3(1.15, 0.8, 1.15) * s, 0.08)
	tw.tween_property(n, "scale", Vector3(0.94, 1.1, 0.94) * s, 0.10)
	tw.parallel().tween_property(n, "position:y", y + up, 0.24).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(n, "scale", Vector3.ONE * s, 0.1)
	tw.tween_property(n, "position:y", y, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BOUNCE)


func party():
	go("party")
	swoop(1.1)
	sound.play("fanfare", -2)
	sound.play("cheer", -3)
	roar(60.0)
	truck.kick(1.5)
	# the landing ramp drops away and the word hops up beside the truck
	big[1].create_tween().tween_property(big[1], "position:y", -4.0, 0.6).set_ease(Tween.EASE_IN)
	for i in letters.size():
		var n: Node3D = letters[i].node
		var tw := n.create_tween()
		tw.tween_interval(0.35 + i * 0.16)
		tw.tween_property(n, "position:x", (8.5 if letters.size() > 3 else 9.5) + spot(i, 4.3, 4.1), 0.55).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(n, "scale", Vector3.ONE * 1.55, 0.55)
		tw.parallel().tween_property(n, "position:y", 5.0, 0.27).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(n, "position:y", 1.85, 0.27).set_delay(0.28).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	speech.hush()
	# saved straight away, so the coins and the place in the show are safe even if the TV goes off now
	save.n += 1
	save.coins += PAY * (2 if save.n == Save.PER else 1)
	save.write()
	hud.create_tween().tween_property(hud.board, "position:y", hud.top, 0.6).set_delay(0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	after(0.35, func(): speech.say(word + "!"))
	after(1.15, func():
		hud.light(save.n - 1)
		hud.fly_coins(_on_page(Vector3(9.5, 3.0, BIG_Z)), PAY))
	when_quiet(5.0, onward)
	when_quiet(2.1, func():
		hud.pop("You spelled %s!" % word, 0.0, 130)
		speech.say("You spelled %s! Hooray!" % word))
	_paper(5)
	_rockets(9)


## Where something in the world is on the page
func _on_page(at: Vector3) -> Vector2:
	return cam.unproject_position(at)


## After a word: the next one, or the trophy after the third
func onward():
	if scene != "party":
		return
	if save.n < Save.PER:
		curtain(start_word)
	else:
		curtain(trophy)


## Take the finished word off the stage
func _clear_stage():
	for c in stage.get_children():
		if not c in big:
			c.queue_free()


## Set the stage for the trophy: the truck parked beside an empty stand
func stand_trophy():
	_clear_stage()
	fx.clear()
	ground.fresh()
	world.visible = true
	workshop.visible = false
	hud.shelf.visible = false
	props.visible = false
	stage.visible = false
	prize.visible = true
	stunts.clear()
	hud.sentence.visible = false
	cars.clear()
	letters.clear()
	truck.wear(save.look)
	truck.settle(Vector3(-6.6, 0, -8.4))
	yaw = 0.66
	want_yaw = yaw
	hud.board.visible = false
	hud.unpop()


## The trophy drops in, then the three words on cards
func trophy():
	go("trophy")
	stand_trophy()
	speech.hush()
	hud.deal_cards([] if jobs else save.words)
	hud.cards.visible = true
	cam_t = 1.0
	sound.play("fanfare", -2)
	sound.play("cheer", -3)
	roar(12.0)
	cup.position = Vector3(0, 13, 0)
	cup.scale = Vector3.ONE
	var tw := cup.create_tween()
	tw.tween_interval(0.35)
	tw.tween_property(cup, "position:y", 0.88, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func():
		sound.play("thud", 0)
		shake = 0.5
		truck.kick(2.6)
		fx.ring(prize.position + Vector3(0, 0.9, 0), 12, 4.5, 1.1, 1.4)
		fx.stars(prize.position + Vector3(0, 2.8, 1.6), 18, 9.0, 0.4))
	tw.tween_property(cup, "scale", Vector3(1.18, 0.80, 1.18), 0.09)
	tw.tween_property(cup, "scale", Vector3(0.94, 1.08, 0.94), 0.14)
	tw.tween_property(cup, "scale", Vector3.ONE, 0.16)
	fx.confetti(Vector3(0, 9, -6), Vector3(12, 2, 4), 60)
	after(1.9, func(): fx.confetti(Vector3(0, 9, -6), Vector3(12, 2, 4), 50))
	after(0.7, func(): speech.say("You won the trophy!"))
	for i in (0 if jobs else Save.PER):
		when_quiet(2.6 + i * 1.1, func():
			hud.show_card(i)
			sound.play("note%d" % i, -3)
			roar(1.5)
			speech.say(save.words[i] + "."))
	after(3.0 if jobs else 5.7, func(): hud.fly_coins(_on_page(prize.position + Vector3(0, 3.0, 0)), PAY))
	when_quiet(4.5 if jobs else 7.0, func():
		go("done")
		hud.menu("done")
		sel = 0
		roar(4.0)
		speech.say(ok_or("Press OK to play again!", "Tap to play again!")))


func _paper(n: int):
	fx.confetti(Vector3(12, 12, -4), Vector3(13, 2, 5), 34)
	if n > 1:
		after(0.8, func(): _paper(n - 1))


func _rockets(n: int):
	var cols := [Color("ffce3a"), Color("ff6a45"), Color("7fe0d0"), Color("ffffff"), Color("f3a0d0")]
	fx.firework(Vector3(randf_range(-6, 32), randf_range(12, 18), -26), cols[randi() % 5])
	sound.play("bang", -12, randf_range(0.85, 1.2))
	if n > 1:
		after(randf_range(0.45, 0.8), func(): _rockets(n - 1))


## Flames or sparks from the exhausts, for a truck painted that way, whenever it's showing off
func _exhaust(dt: float, flying: bool):
	lick_t += dt
	var hot := flip or spin or wheelie or (scene in ["play", "job"] and air and sz > 60) or (scene == "jump" and flying)
	if lick_t < 0.14 or not hot or not save.look.pattern in ["flames", "lightning", "dragon"]:
		return
	lick_t = 0.0
	var b: Transform3D = truck.body.global_transform
	for s in [-1.0, 1.0]:
		fx.lick(b * Vector3(0.72, 2.42, s * 0.80), b.basis * Vector3(-1.6, 2.6, s * 0.8) + Vector3(vx, 0, vy) * U * 0.6, save.look.pattern == "lightning")


## The horn: a siren has its own, and a dragon breathes fire as well
func horn(db: float):
	sound.play("siren" if save.look.top == "siren" else "horn", db)
	if truck.look.pattern == "dragon":
		var b: Transform3D = truck.body.global_transform
		for i in 6:
			fx.lick(b * Vector3(2.7 + i * 0.22, 1.45, 0), b.basis * Vector3(3.0 + i * 1.6, 0.5, randf_range(-0.8, 0.8)), false)


## Bubbles, stars or coloured smoke from behind the truck, if it has any. In the garage they show at a standstill.
func _trail(dt: float, v: Vector2, f: Vector2):
	var kind: String = truck.look.trail
	trail_t += dt
	var still := scene == "garage"
	if kind == "none" or sand.stuck or trail_t < {bubbles = 0.09, stars = 0.06, rainbow = 0.055}[kind]:
		return
	if not still and not (scene in ["play", "job", "cut", "jump", "party"] and v.length() > 3.0):
		return
	trail_t = 0.0
	var at: Vector3 = truck.body.global_transform * Vector3(-2.5, 0.9, randf_range(-0.8, 0.8))
	var back_ := Vector3(-f.x, 0, -f.y) * (4.5 if still else 1.5)
	match kind:
		"bubbles": fx.bubble(at, back_)
		"stars": fx.twinkle(at, back_)
		"rainbow":
			for s in [-0.7, 0.7]:
				fx.smoke(truck.body.global_transform * Vector3(-2.5, 0.9, s), back_, clock * 0.55)


# ---------------------------------------------------------------- every frame

func _process(dt: float):
	dt = minf(dt, 0.05)
	clock += dt
	since += dt
	var at := here()
	var v := Vector2(vx, vy) * U
	var flying := air
	var nose := 0.0
	match scene:
		"play", "job", "cut":
			drive(dt)
			at = here()
			v = Vector2(vx, vy) * U
			flying = air
			nose = clampf(vz * 0.0006, -0.28, 0.34)
			if scene == "play" and not sand.stuck:
				_hints()
		"ready", "jump", "party":
			if scene == "jump":
				_jump(dt)
			at = here_jump()
			v = Vector2(jump.v, 0)
			flying = jump.phase == 1
			nose = lerpf(0.40, -0.42, clampf(jump.t / JUMP_T, 0.0, 1.0))
		"trophy", "done":
			at = Vector3(-6.6, 0, -8.4)
			v = Vector2.ZERO
		"garage":
			at = Vector3(0, 0.32, 0)
			v = Vector2.ZERO
			turn += dt * 0.8
			yaw = -turn
			want_yaw = yaw
			table.rotation.y = turn
			tall = lerpf(tall, 1.0 if truck.hat or truck.pattern in Extras.CREATURES else 0.0, 1.0 - exp(-dt * 4.0))
			close = lerpf(close, 1.0 if Looks.SHOP[row][0] == "rims" else 0.0, 1.0 - exp(-dt * 4.0))
	var f := Vector2(cos(yaw), sin(yaw))
	var a := (v - was_v) / dt
	was_v = v
	acc = acc.lerp(Vector2(a.dot(f), f.cross(a)), 1.0 - exp(-dt * 12.0))
	if flying:
		acc *= exp(-dt * 10.0)
	# tricks: how far over it is
	truck.on_rear = not wheelie.is_empty()
	if flip:
		var u := clampf(flip.t / flip.len, 0.0, 1.0)
		truck.trick = (u - 0.3 * sin(TAU * u) / TAU) * TAU
	elif wheelie:
		truck.trick = wheelie.a
	else:
		truck.trick = 0.0
	var speed := v.dot(f) if not spin else 16.0
	if flying:
		speed = maxf(speed, 9.0)
	if sand.stuck:
		speed = sand.wheels
	var turning := 0.5 if spin else wrapf(want_yaw - yaw, -PI, PI)
	truck.pose(dt, at, yaw, flying, speed, clampf(acc.x, -40, 40), clampf(acc.y, -30, 30), nose, turning, v.length() < 0.5 and not flying)
	sound.rev(0.95 if spin or wheelie else 0.4 + absf(sand.wheels) / 25.0 if sand.stuck else clampf(v.length() / 14.0, 0.0, 1.0), flying, scene in ["play", "job", "cut", "ready", "jump", "party"])
	_exhaust(dt, flying)
	_trail(dt, v, f)
	# letters bob, and shrink out of the way when the truck goes behind one
	if scene == "play":
		for l in letters:
			if l.gone:
				continue
			var p := metres(l.x, l.y)
			# a letter the truck runs into hops up and hangs over it until it has gone by, so neither hides the other
			l.up = maxf(0.0, l.up - dt)
			var near: bool = l.mode in ["ground", "flat"] and not (air and sz > 60) and since > 1.5 and (l.up > 0 or Vector2(at.x - p.x, (at.z - p.y) * 0.8).length() < 3.6)
			var want: float = maxf(l.h + 1.6, at.y + 5.6) if near else l.h
			l.y3 = lerpf(l.y3, want, 1.0 - exp(-dt * (16.0 if near else 9.0)))
			l.node.position.y = l.y3
			if l.mode == "air":
				l.node.position.y += sin(clock * 2.8) * 0.22 + minf(1.0, l.up * 4.0) * 1.2
				if l.up <= 0:
					l.node.rotation.z = sin(clock * 1.9) * 0.06
			var behind: bool = since > 2.0 and l.mode != "ground" and not (air and sz > 50) and absf(at.x - p.x) < 3.2 and at.z < p.y - 0.4 and at.z > p.y - l.h - 3.0
			# while the truck is up in the air, a letter near it stands back along the line of sight: it looks the same, but
			# the truck is always in front, so a flip is never hidden
			var off := Vector2(at.x - p.x, (at.z - at.y * 0.9) - (p.y - l.y3 * 0.9)).length()
			l.back = move_toward(l.back, 1.0 if air and sz > 55 and off < 7.0 else 0.0, dt * 9.0)
			l.node.position.x = p.x
			l.node.position.z = p.y
			if l.back > 0.0:
				var sight: Vector3 = l.node.position - cam.position
				var far: float = minf(5.5, (l.node.position.y - 0.7) / maxf(0.1, -sight.normalized().y))
				l.node.position += sight.normalized() * far * l.back
			if behind != l.thin:
				l.thin = behind
				l.node.create_tween().tween_property(l.node, "scale", Vector3.ONE * (0.55 if behind else 1.16) * tile_k, 0.15)
		var nx = need()
		if arrow.visible and nx:
			var p := metres(nx.x, nx.y)
			arrow.position = Vector3(p.x, nx.h + 1.9 + (tile_k - 1.0) * 1.3 + absf(sin(clock * 5.0)) * 0.7, p.y)
			arrow.rotation.x = -0.4
	cheer = move_toward(cheer, 1.0 if clock < cheer_until else 0.08, dt * (3.0 if clock < cheer_until else 0.9))
	crowd_mat.set_shader_parameter("cheer", cheer)
	_aim(dt)
