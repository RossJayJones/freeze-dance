extends "res://test/kit.gd"
## Test only: every stunt job's things, close up and as they're seen in play.  -- out=<folder> level=medium


func _ready():
	await open({show = {words = ["mud", "hat", "box"], n = 1.0, left = []}})
	var st = game.stunts
	await wait(0.5)
	game.start_jobs()
	for i in st.Jobs.JOBS.size():
		st.open(i)
		await wait(2.2)
		await snap("k_%d" % (i + 1))
	# the same shapes near to
	st.clear()
	game.set_process(false)
	var x := 0
	var n := 0
	for id in ["drum", "tub", "ham", "hat", "nut", "nuts", "red van", "blue van", "red bus", "little red bus", "frog in mud", "frog on box", "pig in tub", "pig on box", "hen in tub", "pins", "tins"]:
		var o := Node3D.new()
		game.add_child(o)
		st.build(id, o)
		o.position = Vector3(x * 6.5 - 13.0, 0, -8.0 + (n / 5) * 6.0)
		x = (x + 1) % 5
		n += 1
	game.props.visible = false
	game.truck.visible = false
	game.hud.visible = false
	game.cam.look_at_from_position(Vector3(0, 27, 24), Vector3(0, 0, 0.5))
	game.cam.fov = 38
	await wait(0.3)
	await snap("k_all")
	await finish()
