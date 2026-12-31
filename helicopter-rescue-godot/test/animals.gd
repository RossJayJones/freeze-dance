extends "res://test/kit.gd"
## Test only: every animal in the game's own picture, three times over: waiting, on the line and at the shelter. For each
## there's the whole screen as it's played (animal-<id>.png), and each of the three close up (-wait, -line, -home).
## godot --path . res://test/animals.tscn -- theme=forest level=medium out=/tmp [only=bunny,owl]

const Creature := preload("res://scripts/creature.gd")


func _ready():
	seed(5)
	await open()
	await wait(1.0)
	await tap(KEY_ENTER)
	await wait(4.0)
	check(game.scene == "play", "playing")
	game.set_process(false)
	game._clear()
	game.hud.visible = false
	game.x = 800.0
	game.y = 250.0
	game.v = 0.0
	game.state = "carry"
	game.heli.at = Vector2(game.x, game.y)
	for id: String in opt.get("only", ",".join(game.theme.animals)).split(","):
		await _show(id)
	finish()


func _show(id: String):
	var heli: Node3D = game.heli
	heli.reset()
	heli.length = game.CARRY
	heli.rope.body.extra_cull_margin = 2000.0         # or the line goes when the camera's close to the animal
	var all := []
	for i in 3:
		var c: Node3D = Creature.new(id)
		game.add_child(c)
		all.append(c)
	all[0].position = game.spot(420, game.GY)
	all[0].look = Vector2(0.9, 0.9)
	all[1].smile()
	all[1].wave = false
	all[1].look = Vector2(0, -0.6)
	heli.take(all[1], Vector3.ZERO)
	heli.grabbing = {}
	heli.swing_v = 0.8
	var home: Array = game._slot(game.SLOTS[0])
	all[2].position = home[0]
	all[2].size = home[1]
	all[2].scale = Vector3.ONE * home[1]
	all[2].smile()
	for i in 40:
		for c in [all[0], all[2]]:
			c.blink = 2.0
			c.step(1.0 / 60.0)
		all[1].blink = 2.0
		heli.step(1.0 / 60.0)
		game._camera(1.0 / 60.0)
	await get_tree().process_frame
	await snap("animal-" + id)
	for k in 3:
		var at: Vector3 = heli.tip + Vector3(-0.1, -0.95, 0) if k == 1 else all[k].global_position + Vector3(0, 0.15, 0)
		var eye: Vector3 = at + (game.eye - at).normalized() * 9.0
		game.cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		game.cam.near = 1.0
		game.cam.fov = 22.0
		game.cam.look_at_from_position(eye, at)
		await get_tree().process_frame
		await snap("animal-%s-%s" % [id, ["wait", "line", "home"][k]])
	game.cam.rotation = Vector3.ZERO
	game.cam.projection = Camera3D.PROJECTION_FRUSTUM
	game.cam.near = 1.5
	all[0].queue_free()
	all[2].queue_free()
	heli.drop_cargo()
