extends Node3D
## Helicopter rescue: fly over an animal that needs help, drop the line, carry it to the shelter. Five make a party, and
## then the next place comes round. There's no way to lose.
##
## The flying is counted in pixels, on a stage 1600 by 900 with y down the screen: 50 to a metre. The
## numbers were tuned with the family, so change them with care. Only drawing turns them into metres, on the plane z = 0.

const Actor := preload("res://scripts/actor.gd")
const Animals := preload("res://scripts/animal_facts.gd")
const Creature := preload("res://scripts/creature.gd")
const Helicopter := preload("res://scripts/helicopter.gd")
const Hazard := preload("res://scripts/hazard.gd")
const Hud := preload("res://scripts/hud.gd")
const Fx := preload("res://scripts/fx.gd")
const Lines := preload("res://scripts/lines.gd")
const Place := preload("res://scripts/place.gd")
const Quality := preload("res://scripts/quality.gd")
const Save := preload("res://scripts/save.gd")
const Scenery := preload("res://scripts/place_facts.gd")
const Shape := preload("res://scripts/screen.gd")
const Sound := preload("res://scripts/sound.gd")
const Speech := preload("res://scripts/speech.gd")

const U := 0.02
const HY := 170.0
const YMIN := 150.0
const YMAX := 370.0
const XMIN := 150.0
const XMAX := 1490.0
const GY := 770.0                        # the middle of an animal on the ground
const SHELTER := 1235.0                  # carry it this far and it's lowered by itself
const PADX := 1320.0
const NEAR := 140.0
const VMAX := 520.0
const VYMAX := 300.0
const ROUND := 5
const CARRY := 70.0
const WIDE := Vector3(0, 7.6, 18)        # what the camera sees of the stage: its middle, and how many metres, top to bottom
const SLOTS := [Vector2(1410, 796), Vector2(1500, 796), Vector2(1584, 796), Vector2(1454, 840), Vector2(1544, 840)]
const THEMES := {
	forest = {animals = ["bunny", "fox", "deer", "hedgehog", "duckling", "bear", "owl"], hazards = ["cloud", "eagle", "geese"], songs = ["Woodland stroll", "Hop along"]},
	winter = {animals = ["arcticFox", "polarBear", "seal", "penguin", "snowyOwl", "reindeer"], hazards = ["snowcloud", "flurry", "geese"], songs = ["Snowball skate"]},
	desert = {animals = ["fennec", "meerkat", "camel", "tortoise", "jackrabbit", "lizard"], hazards = ["dustdevil", "buzzard", "tumbleweed"], songs = ["Cactus trot"]},
	christmas = {animals = ["reindeerBell", "robin", "penguinScarf", "bunnyHat", "polarBearGift"], hazards = ["snowcloud", "flurry", "balloons", "santa"], songs = ["Jingle bells"]}}
const MOUSE := 99                        # it counts as a finger, with this number
const TAP := 0.5                         # a touch shorter than this, in seconds, and that doesn't slide, is a tap
const SLID := 6.0                        # how many mm a finger has to move to mean it
const ARROWS := {KEY_LEFT: "L", KEY_RIGHT: "R", KEY_UP: "U", KEY_DOWN: "D"}

var scene := "boot"                      # boot, title, play
var state := "fly"                       # while playing: fly, drop, carry, deliver, party, wait
var scene_at := 0.0
var clock := 0.0
var later := []                          # [when, what to do]: all forgotten when the scene changes
var app: Object                          # on the TV, the Android app itself (android-tv/GodotApp.java)

var order := []                          # the places, in turn
var turn := 0
var plays := {}                          # how often each has come round, for the songs
var places := {}
var place: Node3D
var theme := {}

var x := 300.0
var y := HY
var v := 0.0
var vy := 0.0
var lock = null                          # where it's being held along the sky, or null
var dizzy := 0.0                         # until when
var need := []                           # who's waiting: {id, who, x, c, next, cues, bubble}
var queue := []
var friends := []
var saved := 0
var round_n := 0
var prompts := 0
var press_next := false                  # say "Press OK!" over the next animal, however often it's been said
var near = null
var last_in := 0.0
var nags := 0
var amb_next := 0.0
var half := 0.0
var last_d := 0.0
var fast := false
var zip_at := -9.0
var blow_at := 0.0
var show_shelter := false

var hz: Node3D
var gone := []                           # flying things on their way out
var warn := {}                           # {k, dir, y, t}
var hz_next := 0.0
var hz_last := ""
var hz_n := 0
var rare_seen := false
var seen := {}
var force_hz := ""                       # tests ask for one by name
var hits := 0
var dodges := 0
var presents := []                       # Santa's: [node, from, to, t]

var held := {}                           # arrows and D-pad buttons that are down: way -> when
var until := {}                          # a quick tap still counts for a moment
var stick_dir := ""
var target_x = null                      # where a mouse or a finger wants it
var target_y = null
var fingers := {}                        # those on the screen: number -> {at, from, meant, t, slid, on}
var pilot := -1                          # the one that's flying, or -1
var screen: Node                         # its shape, and whether it's a TV or in the hand
var up := 0.0                            # how far the camera looks up on a squarer screen: more sky than ground. A share of look.z
var side := 0.0                          # how many pixels of the stage a wide screen shows beyond each side
var tapping := false                     # playing with a finger, so nothing should mention OK or the arrows
var sel := 0
var music_on := true

var heli: Node3D
var fx: Node3D
var hud: CanvasLayer
var sound: Node
var speech: Node
var quality: Node
var cam := Camera3D.new()
var eye := Vector3(0, 7.6, 30)           # where the camera is
var look := Vector3(0, 7.6, 18)          # the middle of what it sees at z = 0, and how many metres of it, top to bottom
var orbit := 0.0
var swoop := 1.0                         # 0..1: on the way from the title to the start
var signs := Node3D.new()                # the arrows and the "!"
var mark: Actor
var pointer: Actor
var way: Actor
var bang: Actor
var ring: MeshInstance3D
var mark_k := 0.0
var pointer_k := 0.0
var bang_k := 0.0
var way_until := 0.0
var way_dir := 1.0
var warming := false                     # everything is being drawn once: see warm()


func _ready():
	randomize()
	if OS.has_feature("android"):
		app = Engine.get_singleton("AndroidRuntime").getActivity()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	quality = Quality.new()
	quality.app = app
	quality.game = self
	screen = Shape.new()
	screen.app = app
	screen.opt = quality.opt
	add_child(screen)
	tapping = screen.hand
	music_on = Save.music()
	_plan()
	cam.projection = Camera3D.PROJECTION_FRUSTUM
	cam.near = 1.5
	cam.far = 260.0
	add_child(cam)
	cam.current = true
	for k in order:
		places[k] = Place.new(k)
		add_child(places[k])
	fx = Fx.new()
	add_child(fx)
	heli = Helicopter.new()
	heli.body.set_meta("mid", Vector3(130, -85, 0) * U)
	add_child(heli)
	add_child(signs)
	mark = _sign("arrow", 40, 98)
	pointer = _sign("arrow", 40, 98)
	way = _sign("arrow", 40, 52)
	bang = _sign("warning", 75, 75)
	ring = _ring()
	signs.add_child(ring)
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
	add_child(hud)
	add_child(quality)
	_shape()
	screen.changed.connect(_shape)
	put_up(order[turn])
	_camera(0.0)


## How much there is to see depends on the screen. The stage stays as it is, in the middle: a wider screen shows more to its
## sides, and a squarer one more above and below.
func _shape():
	side = maxf(0.0, (900.0 * screen.spread * screen.size.aspect() - 1600.0) / 2.0)
	if side < 4.0:
		side = 0.0
	up = 0.2 * (screen.spread - 1.0)
	Hazard.side = side
	fx.more = Vector2(side * U, 9.0 * (screen.spread - 1.0))
	for k in places:
		places[k].shape(side, screen.spread)
	hud.arrange()
	hud.using(hud.pad_key.visible, tapping)
	hud.choose(sel)
	hud.strike.visible = not music_on


## Which places there are, and in what order. In December Christmas joins in, and comes first.
func _plan():
	var ask: String = quality.option("theme")
	var month := int(quality.option("month"))
	if month < 1:
		month = Time.get_datetime_dict_from_system().month
	order = ["forest", "winter", "desert"]
	if month == 12 or ask == "christmas":
		order.push_front("christmas")
	turn = maxi(0, order.find(ask))


func _sign(id: String, px: float, py: float) -> Actor:
	var a := Actor.new(id, Actor.Store.maker("machines", id), U, false)
	a.body.position = Vector3(-px, py, 0) * U
	a.visible = false
	signs.add_child(a)
	return a


## The glow on the ground round an animal that's in reach
func _ring() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := [[0.55, 0.0], [0.86, 0.75], [1.0, 0.95], [1.12, 0.0]]
	for r in 3:
		for i in 28:
			var c := []
			for q in [[r, i], [r, i + 1], [r + 1, i + 1], [r + 1, i]]:
				c.append([Vector3(cos(TAU * q[1] / 28) * rows[q[0]][0], 0, sin(TAU * q[1] / 28) * rows[q[0]][0]), rows[q[0]][1]])
			for j in [0, 1, 2, 0, 2, 3]:
				st.set_color(Color(1.0, 0.89, 0.45, c[j][1]))
				st.set_uv(Vector2.ZERO)
				st.add_vertex(c[j][0])
	var o := MeshInstance3D.new()
	o.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/halo.gdshader")
	mat.set_shader_parameter("strength", 1.0)
	o.material_override = mat
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.visible = false
	return o


## The game's pixels as a place in the world, on the plane it's played on
static func spot(px: float, py: float) -> Vector3:
	return Vector3((px - 800.0) * U, (830.0 - py) * U, 0)


# ---------------------------------------------------------------- start-up

## Draw everything there is once, out of sight behind the intro, so that nothing has to be got ready in the middle of play
func warm():
	hud.warm(true)
	var all := []
	var i := 0
	for k in order:
		for id in THEMES[k].animals + THEMES[k].hazards:
			var a := Actor.new(id, Actor.Store.maker("animals", "make", [id]) if Animals.WHO.has(id) else Hazard.maker(id), 0.01)
			a.position = Vector3(-14 + (i % 12) * 2.4, 3 + (i / 12) * 2.5, 2)
			add_child(a)
			all.append(a)
			i += 1
	all.append(Actor.new("present", Actor.Store.maker("machines", "present"), U))
	add_child(all[-1])
	for s in [mark, pointer, way, bang, ring, heli.stars]:
		s.visible = true
	warming = true                       # or _signs would hide them again before they're drawn
	for s in [mark, pointer, way, bang]:
		s.position = spot(800, 625) + Vector3(0, 0, 0.6)
	ring.position = spot(800, 830) + Vector3(0, 0.12, 0)
	fx.puffs(Vector3(0, 3, 0), 2)
	fx.sparkles(Vector3(0, 3, 0), 2)
	fx.confetti()
	for k in order:
		put_up(k)
		plays[k] = -1
		for f in 2:
			await RenderingServer.frame_post_draw
	for a in all:
		a.queue_free()
	warming = false
	_signs(0.0)
	fx.clear()
	hud.warm(false)
	put_up(order[turn])
	home(false)
	scene = "boot"
	for f in 2:
		await RenderingServer.frame_post_draw


## The intro has finished
func start():
	scene = "title"
	scene_at = clock


# ---------------------------------------------------------------- time

func after(ms: float, what: Callable):
	later.append([clock + ms / 1000.0, what])


func _run_later():
	var i := 0
	while i < later.size():
		if clock >= later[i][0]:
			var f: Callable = later[i][1]
			later.remove_at(i)
			f.call()
			i = 0
		else:
			i += 1


# ---------------------------------------------------------------- the places

func put_up(k: String):
	theme = THEMES[k]
	plays[k] = plays.get(k, -1) + 1
	for p in places:
		places[p].visible = p == k
	place = places[k]
	place.open = 0.0
	place.open_to = 0.0
	place.light()
	fx.dust = Color(Place.DUST[k])


## A landing: snow crunches and sand shuffles
func land_sound():
	match place.key:
		"winter", "christmas": sound.play("crunch")
		"desert": sound.play("sand")


## Now and then, a sound of the place
func tick_sound():
	match place.key:
		"forest": sound.play("birds")
		"winter": sound.play("wind")
		"desert": sound.play("windsoft" if randf() < 0.5 else "coo")
		"christmas": sound.play("bells")


func start_music():
	if music_on:
		sound.start_music(theme.songs[maxi(0, plays[place.key]) % theme.songs.size()])


## A big word on the screen, and something said with it: the same, or what's given. Gives back what was really said.
func say(words: String, spoken := "") -> String:
	# not over the face of the animal on the line
	var low: bool = heli.cargo != null and absf(x - 800) < 420
	hud.say(words, clampf(y + 372, 433, 610) if low else 433.0)
	return speech.say(spoken if spoken else words)


# ---------------------------------------------------------------- the title

func home(pop := true):
	later.clear()
	speech.hush()
	sound.stop_music()
	sound.rev(0.0, false)
	_clear()
	scene = "title"
	state = "fly"
	scene_at = clock
	swoop = 0.0
	heli.reset()
	var c := Creature.new(theme.animals[0])
	add_child(c)
	c.smile()
	c.wave_ms = 500
	heli.take(c, Vector3.ZERO)
	heli.grabbing = {}
	heli.length = CARRY
	hud.show_title(true)
	choose(0, false)
	if pop:
		sound.play("pop")


func _clear():
	for n in need:
		n.c.queue_free()
	for f in friends:
		f.queue_free()
	for h in gone + ([hz] if hz else []):
		h.queue_free()
	for p in presents:
		p[0].queue_free()
	need = []
	friends = []
	gone = []
	presents = []
	hz = null
	warn = {}
	near = null
	lock = null
	show_shelter = false
	way_until = 0.0
	_let_go()
	fx.clear()
	hud.stop_flying()
	hud.fade.visible = false
	for b in hud.bubbles:
		b.visible = false


func choose(i: int, speak := true):
	sel = i
	hud.choose(i)
	if speak:
		sound.play("tick")
		speech.say(Lines.PLAY if i == 0 else (Lines.MUSIC_ON if music_on else Lines.MUSIC_OFF))
	hud.strike.visible = not music_on


func pressed():
	sound.play("pop")
	if sel == 0:
		begin()
		return
	music_on = not music_on
	Save.write(music_on)
	hud.strike.visible = not music_on
	speech.say(Lines.MUSIC_ON if music_on else Lines.MUSIC_OFF)


func back():
	if scene == "title":
		get_tree().quit()
	elif scene == "play":
		home()


# ---------------------------------------------------------------- a round

func begin():
	later.clear()
	speech.hush()
	_clear()
	scene = "play"
	scene_at = clock
	hud.show_title(false)
	x = 300.0
	y = HY
	v = 0.0
	vy = 0.0
	dizzy = 0.0
	hits = 0
	dodges = 0
	seen = {}
	prompts = 0
	press_next = false
	nags = 0
	round_n = 0
	last_in = clock
	amb_next = clock + 20.0
	last_d = 0.0
	fast = false
	hz_next = 0.0
	hz_last = ""
	heli.reset()
	sound.rev(0.0)
	new_round(true)


func new_round(first: bool):
	round_n += 1
	saved = 0
	hz_n = 0
	rare_seen = false
	queue = theme.animals.duplicate()
	queue.shuffle()
	queue = queue.slice(0, ROUND)
	hud.hearts(0)
	state = "fly"
	if not first:
		sound.stop_music()
	start_music()
	if first:
		say("Fly!", Lines.FLY_TAP if tapping else Lines.FLY)
	else:
		say("More animals!", Lines.MORE)
	after(2500, spawn)
	after(7000, spawn)


## Up to two animals need help at once; the round's others wait their turn
func spawn():
	if scene != "play" or queue.is_empty() or need.size() >= 2:
		return
	var id: String = queue.pop_front()
	var at := 0.0
	for k in 60:
		var c := 170 + randf() * 970
		if need.all(func(b): return absf(b.x - c) > 320) and absf(c - x) > 150:
			at = c
			break
	if at == 0.0:
		at = 170 + randf() * 970
	var c := Creature.new(id)
	c.position = spot(at, GY)
	c.pop_in()
	add_child(c)
	var used: Array = need.map(func(m): return m.bubble)
	need.append({id = id, who = c.who, x = at, c = c, next = clock + 9.0, cues = 0, top = _top(c), bubble = 1 if used.has(0) else 0, born = clock})
	after(330, func():
		fx.puffs(spot(at, 830), 4, 0.8)
		land_sound())
	sound.play("cry_" + c.who.cry)
	speech.soon(Lines.HELP % c.who.name, func(): return need.any(func(n): return is_same(n.c, c)))


## How high its head comes, for the "Help!" bubble
func _top(c: Node3D) -> float:
	var box: AABB = c.a.body.mesh.get_aabb()
	return minf(740.0, GY - (box.end.y * c.a.body.scale.y + c.a.body.position.y) / U)


## Every so often an animal that's still waiting cries out again: a sound, a hop, and sometimes its name
func cue(n: Dictionary):
	n.cues += 1
	n.next = clock + 9.0 + randf() * 3.0
	sound.play("cry_" + n.who.cry)
	n.c.hop(24, 380)
	if n.cues % 2 == 0 and state == "fly" and speech.quiet_for() > 3.0:
		speech.say(Lines.HELP % n.who.name)


func nearest():
	var best = null
	var bd := NEAR
	for n in need:
		var d := absf(n.x - x)
		if d <= bd:
			bd = d
			best = n
	return best


func flying() -> bool:
	return state == "fly" or state == "carry"


## OK: drop the rescue line
func drop():
	if state == "carry":
		if not speech.busy():
			say("Fly to the shelter!", Lines.SHELTER)
		show_shelter = true
		return
	if state != "fly":
		return
	var n = nearest()
	state = "drop"
	way_until = 0.0
	hud.unsay()
	if n == null:
		# too far: the line goes down and comes back up, and a friendly hint
		heli.dip(-6)
		sound.play("drop")
		heli.let_out(heli.reach() + 50, 650, [0.42, 0, 1, 1])
		after(680, func():
			sound.play("miss")
			fx.puffs(Vector3(heli.tip.x, 0, 0), 2, 0.6)
			heli.let_out(heli.REST, 550, [0, 0, 0.58, 1])
			after(560, _missed))
		return
	# close enough: slide right over the animal, lower the line, and it grabs on
	near = null
	lock = n.x
	n.c.look = Vector2(0, 1)
	after(300, func():
		heli.dip(-6)
		sound.play("drop")
		heli.let_out(heli.reach(n.id), 800)
		after(820, _grab.bind(n)))


func _missed():
	state = "fly"
	var c = null
	for n in need:
		if c == null or absf(n.x - x) < absf(c.x - x):
			c = n
	if c == null:
		say("Closer!", Lines.CLOSER)
		return
	way_dir = -1.0 if c.x < x else 1.0
	way_until = clock + 3.0              # an arrow by the helicopter shows which way, too
	say("Closer!", (Lines.LEFT if way_dir < 0 else Lines.RIGHT) % c.who.name)


func _grab(n: Dictionary):
	x = n.x
	sound.play("grab")
	heli.hook_t = 0.0
	n.c.smile()
	n.c.wave = false
	n.c.play([[0, 0, 0, 0, 1, 1], [0.35, 0, 0, 0, 1.22, 0.78], [1, 0, 0, 0, 0.86, 1.18]], 200)
	hud.bubbles[n.bubble].visible = false
	need.erase(n)
	friends.append(n.c)                  # so that Back takes it away wherever it is
	after(200, func():
		friends.erase(n.c)
		fx.puffs(spot(n.x, 830), 4, 0.8)
		land_sound()
		n.c.look = Vector2(0, -0.6)
		n.c.play([[0, 0, 0, 0, 0.86, 1.18], [0.45, 0, 0, 0, 1.12, 0.9], [1, 0, 0, 0, 1, 1]], 500, 0, n.who.hang[1])
		heli.take(n.c, n.c.position)
		heli.dip(9)
		sound.play("reel")
		heli.let_out(CARRY, 1100, [0.3, 1.3, 0.5, 1])
		after(1100, func():
			state = "carry"
			lock = null
			show_shelter = true
			say("Got it!", (Lines.GOT_FIRST if round_n == 1 and saved < 2 else Lines.GOT) % n.who.name)))


## Over the shelter with an animal: lower it onto the pad, and it hops off to join its friends
func deliver():
	state = "deliver"
	lock = PADX
	target_x = null                      # a tap beyond the shelter has done its work
	target_y = null
	show_shelter = false
	after(450, func():
		sound.play("drop")
		heli.let_out(heli.reach(heli.cargo.id), 900, [0.3, 1.1, 0.55, 1])
		after(920, _put_down))


func _put_down():
	var c: Creature = heli.give()
	var slot: Vector2 = SLOTS[saved % SLOTS.size()]
	saved += 1
	friends.append(c)
	c.hanging = 0.0
	c.a.lag = Vector2.ZERO
	c.basis = Basis.from_scale(Vector3.ONE * c.size)
	c.fall = Vector3(-0.35, 0, -0.2)
	c.wave = true
	c.wave_ms = 300
	c.look = Vector2.ZERO
	c.smile()
	c.set_meta("leap", {t = 0.0, from = c.position, home = _slot(slot)})
	sound.play("save")
	if place.key == "christmas":
		after(250, func(): sound.play("sleigh"))
	land_sound()
	heli.hook_t = 0.0
	fx.puffs(spot(PADX, 830), 5)
	fx.sparkles(spot(PADX, GY - 20))
	hud.send_heart(cam.unproject_position(spot(PADX, GY - 40)), saved)
	after(700, func():
		c.squash()
		fx.puffs(c.position - Vector3(0, 0.9, 0), 3, 0.6)
		fx.sparkles(c.position + Vector3(0, 0.6, 0), 8)
		land_sound())
	after(2600, func():
		if state != "party":
			c.wave = false)
	say("Hooray!", Lines.SAVED % c.who.name)
	after(250, func():
		sound.play("reel")
		heli.let_out(heli.REST, 800, [0.3, 1.3, 0.5, 1])
		after(820, func():
			lock = null
			if saved >= ROUND:
				party()
				return
			state = "fly"
			after(1500, spawn)))


## Where a friend stands by the shelter, and how big it is there, so that it looks as it did on the flat stage
func _slot(p: Vector2) -> Array:
	var size := 0.76 * (30.0 + Scenery.deep(p.y + 40)) / 30.0
	return [Scenery.ground(p.x, p.y + 40) + Vector3(0, 46 * Creature.S * size, 0), size]


## All five saved: a big party, then a new round in the next place
func party():
	state = "party"
	clear_sky()
	sound.play("jolly" if place.key == "christmas" else "big")
	fx.confetti()
	after(1200, fx.confetti)
	hud.say("Hooray!")
	speech.soon(Lines.PARTY, func(): return state == "party")     # after "You saved the ...!", which it would otherwise cut short
	for i in friends.size():
		var f: Creature = friends[i]
		f.wave = true
		f.wave_ms = 300
		f.play([[0, 0, 0, 0, 1, 1], [0.12, 0, 0, 0, 1.15, 0.85], [0.5, 0, 38, 0, 0.9, 1.12], [0.88, 0, 0, 0, 1.12, 0.88], [1, 0, 0, 0, 1, 1]], 520, i * 90, 46, 8)
	for i in 4:
		after(i * 900, func(): fx.sparkles(spot(1300 + randf() * 280, 700 + randf() * 120) + Vector3(0, 0, 1), 10))
	after(5300, func(): place.open_to = 1.0)
	# the friends go inside the shelter, ready for the next round
	after(6000, func():
		var door := Scenery.ground(Scenery.HOME.x, Scenery.HOME.y) + Vector3(0, 0.75, -1.0)
		for i in friends.size():
			friends[i].set_meta("leave", {t = -i * 0.12 / 0.6, from = friends[i].position, to = door, size = friends[i].size})
			friends[i].look = Vector2.ZERO
		sound.play("pop")
		after(500, func(): fx.puffs(Scenery.ground(Scenery.HOME.x, 764), 4, 0.9))
		after(1100, func(): place.open_to = 0.0)
		after(1400, _next_place))


## A quick fade, and the next place is up
func _next_place():
	hud.fade.visible = true
	hud.fade.modulate.a = 0.0
	hud.fade.set_meta("to", 1.0)
	after(320, func():
		for f in friends:
			f.queue_free()
		friends = []
		turn = (turn + 1) % order.size()
		put_up(order[turn])
		quality.rest()
		look = Vector3(0, 7.6, 18)
		state = "wait"                   # OK does nothing until the round starts
		hud.fade.modulate.a = 1.0
		hud.fade.set_meta("to", 0.0)
		after(180, new_round.bind(false)))


# ---------------------------------------------------------------- what flies past. Nothing is lost when one bumps the
# helicopter: it spins round, sees stars and carries on, and a carried animal just holds on tight.

## Which comes next: never the same twice running; a rare one less often, but at least once a round
func _pick() -> String:
	var all: Array = theme.hazards
	var k := force_hz if all.has(force_hz) else ""
	force_hz = ""
	if k.is_empty():
		var rare := ""
		for h in all:
			if Hazard.ALL[h].has("rare"):
				rare = h
		if rare and not rare_seen and hz_n >= 1 and hz_last != rare:
			k = rare
		else:
			var c := all.filter(func(h): return h != hz_last)
			var sum := 0.0
			for h in c:
				sum += 0.4 if h == rare else 1.0
			var r := randf() * sum
			k = c[0]
			for h in c:
				r -= 0.4 if h == rare else 1.0
				if r < 0:
					k = h
					break
	if Hazard.ALL[k].has("rare"):
		rare_seen = true
	hz_n += 1
	return k


## About two seconds before one flies in: a pulsing "!" at that edge and height, a warning toot, and a spoken "Look out!"
func _warn():
	var k := _pick()
	hz_last = k
	warn = {k = k, dir = 1.0 if randf() < 0.5 else -1.0, y = roundf(clampf(y + (randf() - 0.5) * 90, YMIN + 10, YMAX - 10)), t = 0.0}
	if k == "santa":
		sound.play("santawarn")
		say("Look out!", Lines.SANTA)
	else:
		sound.play("warn")
		say("Look out!", Lines.LOOK_OUT if seen.has(k) else Lines.LOOK_OUT_FOR % Hazard.ALL[k].name)
		seen[k] = 1
	var mine := warn
	after(2000, func():
		if warn and is_same(warn, mine):
			_enter(mine))


func _enter(w: Dictionary):
	warn = {}
	if not flying():
		hz_next = clock + 3.0
		return
	hz = Hazard.new(w.k, w.dir, w.y)
	hz.sound_at = clock + 1.5
	hz.a.set_meta("mid", Vector3(hz.h.box[0] / 2.0, -hz.h.box[1] / 2.0, 0) * hz.a.body.scale.x)
	add_child(hz)
	sound.play(w.k)
	if w.k == "santa":
		after(700, func():
			if not speech.busy():
				speech.say(Lines.HO))


## Clear the sky, for the party at the end of a round
func clear_sky():
	warn = {}
	if hz:
		hz.going = 0.0
		gone.append(hz)
		hz = null
		hz_next = clock + 8.0


## Every half second. None come during a round's first rescue, while the line is down, or while an animal is being lowered.
func _sky():
	if saved < 1 or state == "party":
		hz_next = maxf(hz_next, clock + 7.0)
		return
	if warn:
		if not flying():
			warn = {}
			hz_next = clock + 3.0
		return
	if hz:
		if clock > hz.sound_at:
			hz.sound_at = clock + 1.4 + randf() * 1.2
			sound.play(hz.kind)
		return
	if flying() and clock > hz_next and clock > dizzy + 1.5:
		_warn()


func _fly_past(dt: float):
	for g in gone.duplicate():
		g.step(dt)
		if g.going > 0.34:
			gone.erase(g)
			g.queue_free()
	if hz == null:
		return
	hz.step(dt)
	if hz.gone():
		hz.queue_free()
		hz = null
		hz_next = clock + 4.0 + randf() * 3.0
		return
	if hz.hit:
		return
	var at: Vector2 = hz.here()
	var c := at + Vector2(hz.h.ox * hz.dir, hz.h.oy)
	var me := Vector2(x + 15 * heli.face, y + 13)
	if flying() and absf(c.x - me.x) < hz.h.hw + 62 and absf(c.y - me.y) < hz.h.hh + 30:
		_bump(c.y)
		return
	# the animal hanging below: a near miss, never a bump
	if state == "carry" and heli.cargo and not hz.brushed and absf(c.x - x) < hz.h.hw + 36 and absf(c.y - (y + 213)) < hz.h.hh + 44:
		hz.brushed = true
		heli.cargo.whoa(false)
		heli.hang_v -= hz.dir * 2.5
		sound.play("miss")
	if not hz.passed and (at.x - x) * hz.dir > hz.h.size[0] / 2.0 + 130:
		hz.passed = true
		if flying() and not hz.brushed:
			_dodged()


## Slipped past it: sometimes a cheer
func _dodged():
	dodges += 1
	if dodges > 1 and randf() > 0.45 and hz.kind != "santa":
		return
	sound.play("twinkle", 0.8)
	fx.sparkles(heli.position, 8)
	if not speech.busy():
		say("Good dodging!", Lines.SANTA_DODGED if hz.kind == "santa" else Lines.DODGED.pick_random())


## Bumped: a dizzy twirl with stars, a bonk and a boing, and the controls go loose for a second
func _bump(cy: float):
	hz.hit = true
	hz.jolt = 0.0
	dizzy = clock + 1.0
	hits += 1
	target_x = null
	target_y = null
	v = hz.dir * 300.0
	vy = (-1.0 if y < cy else 1.0) * 200.0
	sound.play("bonk")
	heli.bump(hz.dir)
	fx.puffs(spot(x - 40 * hz.dir, y + 10), 4, 0.9)
	var k: String = hz.kind
	after(250, func(): sound.play(k))
	if k == "santa":
		after(300, _treat.bind(hz.here() + Vector2(-60 * hz.dir, 30), hz.dir))
	if heli.cargo:
		heli.cargo.whoa(true)
		say("Whoa!", Lines.HOLD_ON % heli.cargo.who.name)
	elif k == "santa":
		say("Whoops!", Lines.SANTA_BUMP)
	else:
		var l: String = Lines.BUMPS.pick_random()
		say("Whoops!", l % hz.h.sn if l.contains("%s") else l)


## Santa's treat: a present tumbles out of the sleigh, lands with a bounce and bursts into sparkles
func _treat(at: Vector2, dir: float):
	var a := Actor.new("present", Actor.Store.maker("machines", "present"), U * 1.4)
	a.wide = 0.6
	a.fall(Vector3(0, 0, -0.1))
	a.position = spot(at.x, at.y)
	add_child(a)
	presents.append([a, a.position, spot(clampf(at.x - dir * 140, 120, 1200), 812), 0.0])


func _presents(dt: float):
	for p in presents.duplicate():
		p[3] += dt / 1.3
		var u: float = p[3]
		if u >= 1.0:
			presents.erase(p)
			p[0].queue_free()
			fx.sparkles(p[2], 16)
			fx.puffs(p[2] - Vector3(0, 0.3, 0), 4, 0.8)
			sound.play("twinkle")
			sound.play("pop")
			land_sound()
			continue
		var at: Vector3 = p[1].lerp(p[2], u)
		var fall := minf(1.0, u / 0.85)
		at.y = lerpf(p[1].y, p[2].y, fall * fall) + sin(PI * minf(1.0, u / 0.4)) * 0.9 + (sin(PI * (u - 0.85) / 0.15) * 0.5 if u > 0.85 else 0.0)
		p[0].position = at + Vector3(0, 0, 0.8)
		p[0].rotation = Vector3(0.5 * sin(u * 9.0), 0.6 * sin(u * 7.0), -u * TAU * 1.5) * (1.0 - smoothstep(0.7, 0.85, u))


# ---------------------------------------------------------------- controls: the remote's arrows, OK and Back, a controller,
# and a mouse or a finger

func _press_way(w: String, on: bool):
	if on:
		if not held.has(w):
			held[w] = clock
	elif held.has(w):
		if clock - held[w] < 0.16:
			until[w] = held[w] + 0.2     # a quick tap still gives a little nudge
		held.erase(w)


func _input(e: InputEvent):
	if e is InputEventKey:
		if ARROWS.has(e.keycode) and not e.echo:
			_press_way(ARROWS[e.keycode], e.pressed)
		if scene == "boot" or e.echo or not e.pressed:
			return
		match e.keycode:
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_used(false)
				ok()
			KEY_ESCAPE, KEY_BACKSPACE:       # Android's Back comes as a notification, below, too
				_used(false)
				back()
			KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN:
				_used(false)
				_arrow()
	elif e is InputEventJoypadButton:
		var w: String = {JOY_BUTTON_DPAD_LEFT: "L", JOY_BUTTON_DPAD_RIGHT: "R", JOY_BUTTON_DPAD_UP: "U", JOY_BUTTON_DPAD_DOWN: "D"}.get(e.button_index, "")
		if w:
			_press_way(w, e.pressed)
		if scene == "boot" or not e.pressed:
			return
		_used(true)
		match e.button_index:
			JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_Y, JOY_BUTTON_START: ok()
			JOY_BUTTON_X: back()
		if w:
			_arrow()
	elif e is InputEventJoypadMotion:
		if e.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			_stick(e.device)
	elif scene == "boot":
		return
	elif e is InputEventScreenTouch:
		_touch(e.index, e.position, e.pressed and not e.canceled, e.canceled)
	elif e is InputEventScreenDrag:
		_slide(e.index, e.position)
	elif e is InputEventMouse and e.device != InputEvent.DEVICE_ID_EMULATION:      # Godot also makes a mouse of the first finger
		_mouse(e)


func _used(pad: bool, finger := false):
	tapping = finger
	hud.using(pad, finger)
	last_in = clock
	nags = 0
	target_x = null
	target_y = null


func _arrow():
	if scene == "title":
		choose(1 - sel)


## Pushing the stick one way works the buttons like an arrow, once a push. Flying with it is in _steer.
func _stick(device: int):
	var s := Vector2(Input.get_joy_axis(device, JOY_AXIS_LEFT_X), Input.get_joy_axis(device, JOY_AXIS_LEFT_Y))
	var w := ""
	if maxf(absf(s.x), absf(s.y)) > (0.35 if stick_dir else 0.45):
		w = ("R" if s.x > 0 else "L") if absf(s.x) > absf(s.y) else ("D" if s.y > 0 else "U")
	if w != stick_dir:
		stick_dir = w
		if w and scene != "boot":
			_used(true)
			_arrow()


func ok():
	# not just after the screen changes, so that an eager second press doesn't undo it
	if clock - scene_at < 0.4:
		return
	if scene == "title":
		pressed()
	elif scene == "play":
		drop()


func _mouse(e: InputEventMouse):
	if Input.mouse_mode == Input.MOUSE_MODE_HIDDEN and (e is InputEventMouseButton or e.relative.length() > 2.0):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if e is InputEventMouseMotion:
		_slide(MOUSE, e.position)
	elif e.button_index == MOUSE_BUTTON_LEFT:
		_touch(MOUSE, e.position, e.pressed)


## Buttons work as you'd expect. In play, hold a finger anywhere and the helicopter comes to it and follows it, until it's let
## go of. A quick tap sends it there. Tap an animal it's over, or the helicopter itself, and the line goes down.
## With several fingers down, the one that last did something flies: went down, or slid. So a resting palm does no harm,
## whether it came before or after the finger, and lifting one never leaves another in charge. A hand holding the device may
## touch the very edge too, and that never takes over from a finger that's flying.
func _touch(id: int, at: Vector2, down: bool, canceled := false):
	if not down:
		_lift(id, canceled)
		return
	var flying_it := pilot                # _used forgets where a tap sent it, but a finger that's still down goes on
	_used(false, id != MOUSE)
	var on: String = hud.hit(at)
	# not just after the screen changes, so that an eager second tap doesn't press what has just appeared
	if scene != "play" and clock - scene_at < 0.4:
		return
	# at the far left the helicopter flies under the way back, and then it's whichever is nearer that was meant
	var it := cam.unproject_position(heli.position)
	if on == "back" and not (scene == "play" and at.distance_to(it) < at.distance_to(hud.back.get_global_rect().get_center())):
		back()
		return
	if scene == "title":
		if on:
			choose(1 if on == "music" else 0, false)
			pressed()
		return
	var p := _under(at)
	var f := {at = at, from = at, meant = at, t = clock, slid = false, on = absf(p.x - x) < 130 and absf(p.y - y) < 100, off = Vector2.ZERO}
	fingers[id] = f
	if state == "fly" and not f.on:      # the helicopter may be flying low, right over its head
		for n in need:
			var b: Control = hud.bubbles[n.bubble]
			var called := b.visible and b.get_global_rect().has_point(at)      # its "Help!" will do for the animal
			if called:
				f.off.x = n.x - p.x
			if (called or absf(n.x - p.x) < 110 and p.y > n.top - 100) and absf(n.x - x) <= NEAR:
				f.slid = true                # it's done its work, though sliding it still flies
				drop()
				return
	if flying_it != -1 and not screen.safe.has_point(at):
		f.slid = true
		return
	if f.on:
		f.off = Vector2(x, y) - _aimed(at)   # it's been taken hold of, so it doesn't jump
	pilot = id


func _slide(id: int, at: Vector2):
	if not fingers.has(id):
		return
	var f: Dictionary = fingers[id]
	f.at = at
	if at.distance_to(f.meant) > SLID * screen.mm:
		f.meant = at
		f.slid = true
		last_in = clock
		if pilot != id:
			f.off = Vector2.ZERO
			pilot = id


func _lift(id: int, canceled := false):
	if not fingers.has(id):
		return
	var f: Dictionary = fingers[id]
	fingers.erase(id)
	if id != pilot:
		return
	pilot = -1
	if canceled or f.slid or clock - f.t > TAP or state in ["drop", "deliver"]:
		target_x = null
		target_y = null
	elif f.on:
		target_x = null
		target_y = null
		drop()
	else:
		_aim(_aimed(f.at) + f.off)


## Nothing is held any more, and it isn't on its way anywhere
func _let_go():
	fingers.clear()
	pilot = -1
	target_x = null
	target_y = null


func _aim(p: Vector2):
	target_x = clampf(p.x, XMIN, XMAX)
	target_y = clampf(p.y, YMIN, YMAX) if p.y < YMAX + 100 else null      # from lower down it only goes sideways


## What's under a point on the screen, in the game's pixels
func _under(at: Vector2) -> Vector2:
	return _stage(at, look)


## The same, for flying: as if the camera never came closer, or the place under a still finger would move as it does
func _aimed(at: Vector2) -> Vector2:
	return _stage(at, look if state == "party" else WIDE)


func _stage(at: Vector2, seen: Vector3) -> Vector2:
	var tall: float = seen.z * screen.spread
	var world := Vector2(seen.x + (at.x / screen.size.x - 0.5) * tall * screen.size.aspect(), seen.y + up * seen.z - (at.y / screen.size.y - 0.5) * tall)
	return Vector2(world.x / U + 800.0, 830.0 - world.y / U)


func _notification(what):
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if scene != "boot":
			back()
	elif what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		held.clear()                     # let go of everything, so it doesn't fly on by itself
		until.clear()
		stick_dir = ""
		_let_go()
		if what == NOTIFICATION_APPLICATION_PAUSED and sound:
			get_tree().paused = true     # a phone may keep drawing for a while after it's been put away
			sound.hush()
			speech.hush()
	elif what == NOTIFICATION_APPLICATION_RESUMED and sound:
		get_tree().paused = false
		if scene == "play":
			last_in = clock
			start_music()
			sound.rev(0.0)


func _steer() -> Vector2:
	var on := func(w: String) -> float: return 1.0 if held.has(w) or clock < until.get(w, -1.0) else 0.0
	var d := Vector2(on.call("R") - on.call("L"), on.call("D") - on.call("U"))
	for j in Input.get_connected_joypads():
		var s := Vector2(Input.get_joy_axis(j, JOY_AXIS_LEFT_X), Input.get_joy_axis(j, JOY_AXIS_LEFT_Y))
		if d.x == 0 and absf(s.x) > 0.45:
			d.x = signf(s.x)
		if d.y == 0 and absf(s.y) > 0.45:
			d.y = signf(s.y)
	if d.x or d.y:
		last_in = clock
	if pilot != -1:
		_aim(_aimed(fingers[pilot].at) + fingers[pilot].off)
	# to where a finger wants it, slowing down as it gets there
	if d.x == 0 and target_x != null:
		d.x = clampf((target_x - x) * 3.5 / VMAX, -1.0, 1.0) if absf(target_x - x) > 8 else 0.0
	if d.y == 0 and target_y != null:
		d.y = clampf((target_y - y) * 3.5 / VYMAX, -1.0, 1.0) if absf(target_y - y) > 6 else 0.0
	return d


# ---------------------------------------------------------------- every frame

func _process(real: float):
	clock += minf(real, 0.25)
	var dt := minf(real, 0.05)
	_run_later()
	place.step(dt)
	if scene == "play":
		_fly(dt)
		_fly_past(dt)
		_presents(dt)
		half += dt
		if half > 0.5:
			half = 0.0
			_now_and_then()
	else:
		var s := sin(clock * PI / 2.6)
		x = 800.0 + 30 * s
		y = 292.0 - 5 * s
		heli.at = Vector2(x, y)
		heli.speed = 0.10 * cos(clock * PI / 2.6)
		heli.deep = 5.0
		heli.extra_yaw = -0.35 + 0.08 * s
		heli.step(dt)
	_animals(dt)
	_signs(dt)
	_camera(dt)
	var h := clampf((830.0 - y - 85) * U, 0, 12)
	RenderingServer.global_shader_parameter_set("wash", Vector4(heli.position.x, clampf(1.25 - h / 14.0, 0.2, 1.0) * (1.0 if scene == "play" else 0.4), 0, 0))
	if hud.fade.visible:
		var to: float = hud.fade.get_meta("to", 0.0)
		hud.fade.modulate.a = move_toward(hud.fade.modulate.a, to, dt * 3.3)
		if to == 0.0 and hud.fade.modulate.a <= 0.0:
			hud.fade.visible = false


func _fly(dt: float):
	var d := _steer()
	var loose := clock < dizzy
	if loose:
		d = Vector2.ZERO
	if lock != null:
		v = 0.0
		x += (lock - x) * (1.0 - exp(-dt * 12.0))
	else:
		v += (d.x * VMAX - v) * (1.0 - exp(-dt * (3.5 if d.x and absf(d.x * VMAX) > absf(v) else (1.6 if loose else 7.0))))
		if d.x == 0 and absf(v) < 3:
			v = 0.0
		x += v * dt
		if x < XMIN or x > XMAX:
			x = clampf(x, XMIN, XMAX)
			v = 0.0
	# up and down with the same easing; it stays put while the line is down
	if lock == null and flying():
		vy += (d.y * VYMAX - vy) * (1.0 - exp(-dt * (4.0 if d.y and absf(d.y * VYMAX) > absf(vy) else (1.6 if loose else 7.0))))
		if d.y == 0 and absf(vy) < 3:
			vy = 0.0
		y += vy * dt
		if y < YMIN or y > YMAX:
			y = clampf(y, YMIN, YMAX)
			vy = 0.0
	else:
		vy = 0.0
		if state == "party":
			y += (300.0 - y) * (1.0 - exp(-dt * 1.6))
	if absf(d.x) > 0.25 and signf(d.x) != heli.face and lock == null:
		heli.face = signf(d.x)
	var sp := absf(v) / VMAX
	sound.rev(maxf(sp, absf(vy) / VYMAX))
	if d.x and last_d == 0.0 and lock == null and absf(v) < 60:
		heli.lean()
	last_d = d.x
	if sp > 0.75 and not fast and clock - zip_at > 1.2:
		fast = true
		zip_at = clock
		heli.smear_t = 0.0
		sound.play("zip")
	elif sp < 0.4:
		fast = false
	# the helicopter itself: where the game says, but swooping there from the title at first
	swoop = minf(1.0, swoop + dt / 0.9)
	var k := swoop * swoop * (3.0 - 2.0 * swoop)
	heli.at = Vector2(lerpf(800.0, x, k), lerpf(292.0, y, k))
	heli.deep = lerpf(5.0, 0.0, k)
	heli.extra_yaw = lerpf(-0.35, 0.0, k)
	heli.speed = v / VMAX
	heli.step(dt, state in ["drop", "deliver"])
	# flying low kicks up a little dust
	if y > 320 and clock > blow_at:
		blow_at = clock + 0.32
		fx.puffs(spot(x + randf_range(-60, 60), 830), 2, 0.55)
	if state == "fly" and not loose:
		var n = nearest()
		if not is_same(n, near):
			near = n
			if n:
				way_until = 0.0
				sound.play("tick")
				if prompts < 3 or press_next:
					prompts += 1
					press_next = false
					if tapping:
						say("Tap the animal!", Lines.PRESS_TAP)
					else:
						say("Press OK!", Lines.PRESS)
	elif state == "carry" and x >= SHELTER and not loose:
		deliver()


## Cries for help, and a gentle reminder if nobody flies for a while
func _now_and_then():
	_sky()
	if clock > amb_next:
		amb_next = clock + 16.0 + randf() * 12.0
		if not speech.busy() and flying():
			tick_sound()
	if state == "fly":
		for n in need:
			if clock > n.next:
				cue(n)
				break
	if flying() and nags < 3 and clock - last_in > 15.0 and not speech.busy():
		if state == "carry":
			nags += 1
			last_in = clock
			say("Fly to the shelter!", Lines.SHELTER_NAG)
			show_shelter = true
		elif need:
			nags += 1
			last_in = clock
			var line: String = Lines.FLY_NAG % need[0].who.name
			if tapping:
				say("Tap the animal!", Lines.PRESS_TAP if nearest() else Lines.FLY_NAG_TAP)
			elif say("Fly!", line) != line:
				press_next = true        # a recording stood in, without the "Then press OK!"


func _animals(dt: float):
	for n in need:
		if state != "drop":
			var to := Vector2(clampf((x - n.x) / 300.0, -1, 1), clampf((GY - 40 - y) / 420.0, 0, 1))
			n.c.look = n.c.look.lerp(to, 1.0 - exp(-dt * 6.0))
		n.c.step(dt)
		var b: Control = hud.bubbles[n.bubble]
		b.visible = clock - n.born > 0.25 and absf(n.c.position.x - look.x) < look.z * 0.889 - 1.0 + side * U
		b.position = cam.unproject_position(spot(n.x + 11, n.top - 74 + 4 * sin(clock * 4.5 + n.x)))
		b.rotation = 0.05 * sin(clock * 4.5 + n.x)
		if screen.hand and absf(mark.get_meta("x", -999.0) - n.x) < 1.0:
			b.position.x += mark_k * (26.0 + 41.0 * b.scale.x)     # aside from the arrow. A TV has them as they always were.
	for f in friends:
		if f.has_meta("leap"):
			var l: Dictionary = f.get_meta("leap")
			l.t += dt / 0.7
			var u: float = smoothstep(0.0, 1.0, l.t)
			f.position = l.from.lerp(l.home[0], u) + Vector3(0, 10.0 * u * (1.0 - u), 0)
			f.size = lerpf(1.0, l.home[1], u)
			f.scale = Vector3.ONE * f.size
			if l.t >= 1.0:
				f.remove_meta("leap")
		elif f.has_meta("leave"):
			var l: Dictionary = f.get_meta("leave")
			l.t += dt / 0.6
			var u := clampf(l.t, 0.0, 1.0)
			f.position = l.from.lerp(l.to, u) + Vector3(0, absf(sin(u * PI * 2.0)) * 0.5, 0)
			f.scale = Vector3.ONE * lerpf(l.size, l.size * 0.55, u)
			f.visible = u < 1.0
		f.step(dt)


## The arrows and the "!"
func _signs(dt: float):
	if warming:
		return
	var playing := scene == "play"
	var bob := sin(clock * PI / 0.42) * 0.5 + 0.5
	mark_k = move_toward(mark_k, 1.0 if near and state == "fly" and playing else 0.0, dt * 7.0)
	mark.visible = mark_k > 0.0
	ring.visible = mark_k > 0.0
	if near:
		mark.set_meta("x", near.x)
	if mark.visible:
		var mx: float = mark.get_meta("x", 0.0)
		mark.position = spot(mx, 625 + 18 * bob) + Vector3(0, 0, 0.6)
		mark.basis = Basis(Vector3.UP, 0.35 * sin(clock * 3.0)).scaled(Vector3.ONE * mark_k)
		ring.position = spot(mx, 830) + Vector3(0, 0.12, 0)
		ring.scale = Vector3(2.0, 1, 1.05) * mark_k * (1.0 + 0.07 * sin(clock * 5.2))
	pointer_k = move_toward(pointer_k, 1.0 if show_shelter and state == "carry" and playing else 0.0, dt * 4.0)
	pointer.visible = pointer_k > 0.0
	if pointer.visible:
		pointer.position = spot(PADX, 655 + 30 * bob) + Vector3(0, 0, 0.4)
		pointer.basis = Basis(Vector3.UP, 0.35 * sin(clock * 3.0)).scaled(Vector3.ONE * 1.35 * pointer_k)
	way.visible = playing and clock < way_until
	if way.visible:
		way.position = spot(clampf(x + way_dir * (205 + 22 * bob), 60, 1540), y + 12) + Vector3(0, 0, 0.8)
		way.basis = (Basis(Vector3.BACK, way_dir * PI / 2) * Basis(Vector3.UP, 0.3 * sin(clock * 3.0))).scaled(Vector3.ONE * minf(1.0, (way_until - clock) * 5.0))
	bang.visible = not warn.is_empty() or bang_k > 0.0
	if warn:
		warn.t += dt
		bang_k = 1.0
		var s := 1.06 + 0.14 * sin(clock * PI / 0.3)
		var tw := 0.07 * sin(clock * PI / 0.3)
		if warn.t < 0.34:
			s = lerpf(0.2, 1.25, sin(clampf(warn.t / 0.34, 0, 1) * PI * 0.62))
			tw = 0.0
		var edge: float = 85.0 - side + (screen.edge(0 if warn.dir > 0 else 2, 0.0) * 0.833 + 14.0 if screen.hand else 0.0)
		bang.position = spot(edge if warn.dir > 0 else 1600.0 - edge, maxf(warn.y, 265.0) if screen.small and warn.dir > 0 else warn.y)      # below the way back + Vector3(0, 0, 0.8)
		bang.basis = (Basis(Vector3.UP, 0.35 if warn.dir > 0 else -0.35) * Basis(Vector3.BACK, tw)).scaled(Vector3.ONE * s)
	elif bang_k > 0.0:
		bang_k = maxf(0.0, bang_k - dt * 5.0)
		bang.basis = Basis.IDENTITY.scaled(Vector3.ONE * maxf(0.01, bang_k))


## The camera sees exactly that stage at the depth the game is played, wherever it stands, so sliding it sideways only
## shows the depth. It comes closer just for the moments when the helicopter is held still, and is back before it isn't.
func _camera(dt: float):
	var want := WIDE
	if scene == "play":
		if state == "drop" and lock != null and not (heli.cargo and heli.length < 260):
			want = Vector3(clampf((x - 800) * U, -5.2, 5.2), 6.9, 14.6)
		elif state == "deliver" and (heli.cargo or heli.line.is_empty() or heli.line.to > 100):
			want = Vector3(5.6, 6.5, 13.8)
		elif state == "party":
			# the helicopter comes down to join in, and can still be flown: wider if it goes off to the left
			want = Vector3(6.2, 5.3, 13.4).lerp(WIDE, clampf((760.0 - x) / 420.0, 0, 1))
	look = look.lerp(want, 1.0 - exp(-dt * (4.5 if want == WIDE else 2.6)))
	var slide := (x - 800.0) / 700.0 * 2.6 if scene == "play" else 2.6 * sin(clock * 0.28)
	orbit = lerpf(orbit, slide, 1.0 - exp(-dt * 1.6))
	eye = Vector3(orbit + look.x * 0.7, 7.6 + (look.y - 7.6) * 0.5, 30.0 * lerpf(1.0, look.z / 18.0, 0.8))
	cam.position = eye
	cam.size = look.z * screen.spread * cam.near / eye.z
	cam.frustum_offset = Vector2(look.x - eye.x, look.y + up * look.z - eye.y) * cam.near / eye.z
