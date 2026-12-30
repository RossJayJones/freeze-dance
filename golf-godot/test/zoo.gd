extends Node3D
## Test only: every character close up, and in every pose.   -- out=<folder>

const Rig := preload("res://scripts/rig.gd")
const Things := preload("res://scripts/things.gd")
const CAPS := [[Color("d9483b"), Color("8e2a22")], [Color("4a86d6"), Color("23508f")]]
const KINDS := ["fox", "bear", "rabbit", "penguin"]
var cam := Camera3D.new()
var out := "/tmp"


func golfer(k: int, at: Vector3, way: float, club := "iron", cap := -1) -> Node3D:
	var g := Rig.new(KINDS[k])
	add_child(g)
	g.set_process(false)
	g.floor_y = 0.001
	g.club = club
	g.life = 0.9
	g.stand(at, way, false)
	g.colours(CAPS[k % 2 if cap < 0 else cap][0], CAPS[k % 2 if cap < 0 else cap][1])
	return g


## Run it forward by so many seconds
func run(g: Node3D, secs: float):
	for i in int(secs * 60):
		g._process(1.0 / 60)


func mole(at: Vector3, mound := true) -> Node3D:
	var m := Node3D.new()
	m.add_child(Things.node("mole"))
	var paw := Things.node("paw")
	paw.position = Vector3(0.50, 0.32, 0.1)
	m.add_child(paw)
	if mound:
		m.add_child(Things.node("mound"))
	add_child(m)
	m.position = at
	return m


func snap(name_: String):
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(name_ + ".png"))


func clear():
	for c in get_children():
		if c != cam and not c.is_in_group("floor"):
			c.free()


func _ready():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	add_child(cam)
	Things.mats()
	var f := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(60, 60)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("8db957")
	p.material = m
	f.mesh = p
	f.add_to_group("floor")
	add_child(f)
	# all seven, close up
	cam.fov = 21
	cam.look_at_from_position(Vector3(0, 5.6, 16.5), Vector3(0, 0.62, 0))
	for k in 4:
		run(golfer(k, Vector3(k * 1.62 - 4.9, 0, 0), 0.35), 1.0)
	mole(Vector3(1.75, 0, 0)).rotation.y = 0.2
	for c in [["frog", 3.4, 0.35], ["duck", 4.9, 0.6]]:
		var o := Things.node(c[0])
		add_child(o)
		o.position.x = c[1]
		o.rotation.y = c[2]
	await snap("all")
	clear()
	# poses, a row for each golfer: from the front, the sides and behind, the four clubs, the swing, cheering, shrugging
	cam.fov = 27
	cam.look_at_from_position(Vector3(0, 18, 14.0), Vector3(0, 0.3, 0))
	for k in 4:
		for c in 10:
			var g := golfer(k, Vector3(c * 1.55 - 7.0, 0, k * 2.5 - 3.6), [0.0, 1.57, -1.57, 3.14, 0.5, 1.57, 1.57, 0.0, 0.0, 0.4][c], ["iron", "iron", "driver", "wedge", "putter", "iron", "iron", "iron", "iron", "driver"][c])
			match c:
				5, 6:
					g.swing("iron")
					run(g, 0.8 if c == 5 else 1.3)
				7:
					g.cheer()
					run(g, 0.25)
				8:
					g.shrug()
					run(g, 0.3)
				9:
					g.walk(g.position + Vector3(0.4, 0, 0.1), 0.4, false, 0.5, true)
					run(g, 0.12)
				_:
					run(g, 0.5)
		if k == 0:
			print(cam.get_child_count())
	await snap("poses")
	for k in 4:
		print(KINDS[k], " ", load("res://scripts/animals.gd").golfer(KINDS[k]).surface_get_array_index_len(0) / 3, " triangles")
	get_tree().quit()
