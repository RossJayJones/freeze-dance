extends "res://test/kit.gd"
## Not part of the game: draws the launcher's pictures into this folder, from the game itself.
## godot --path . res://android-tv/art.tscn   With out=<folder> they go there instead.

const M := preload("res://scripts/moves.gd")
const Hud := preload("res://scripts/hud.gd")
const Props := preload("res://scripts/props.gd")
const Stage := preload("res://scripts/stage.gd")
const TITLE := ["Freeze", "dance"]      # the app's own name is in export_presets.cfg, package/name

var at := "res://android-tv/"
var over := Control.new()


## Biscuit, caught mid-kick on one leg: the foot and a paw come at us
func kick() -> Array:
	var p := M.rest()
	p[M.TURN] = 24.0
	p[M.ROLL] = -13.0
	p[M.X] = -0.03
	p[M.Y] = -0.05
	p[M.HYAW] = -14.0
	p[M.HROLL] = -8.0
	p[M.CYAW] = -16.0
	p[M.CROLL] = -10.0
	p[M.CPITCH] = -8.0
	p[M.NYAW] = 26.0
	p[M.NROLL] = 6.0
	p[M.LOOKX] = 0.2
	p[M.NPITCH] = 25.0
	M.arms(p, 100, 128, 104, 138, 10, 24, 10, 20)
	M.feet(p, 0.0, 0, 0, 0.13, 0.42, 0.50)
	p[M.LW] = 18.0
	p[M.RP] = -46.0
	p[M.RW] = 16.0
	p[M.MOUTH] = 1.0
	p[M.BROW] = 1.0
	return p


## Stand somebody in a pose, with whatever dangles still flying from the turn into it
func pose(d: Node3D, p: Array, spin := 60.0, fly := 1.0):
	d.visible = true
	d.dim = 0.0
	d.dim_to = 0.0
	d.settle("breathe")
	d.step(0.02, 0.0)
	var q := p.duplicate()
	for i in 14:
		var u := i / 13.0
		q[M.TURN] = p[M.TURN] - spin * (1.0 - u)
		q[M.Y] = p[M.Y] - 0.12 * (1.0 - u)
		d.pose = q
		d._build(q, 0.016)
	for s in d.swing:                    # ears up and out, scarf and tail streaming
		var i: int = s[0]
		var side := -1.0 if i == d.Dancers.EARL else 1.0
		if i in [d.Dancers.EARL, d.Dancers.EARR]:
			s[4] += Vector3(side * 0.34, 0.34 if side < 0.0 else 0.16, 0.0) * fly
		elif i == d.Dancers.EXTRA:
			s[4] += Vector3(0.25, 0.22, -0.1) * fly
		s[5] = Vector3.ZERO
	d._build(q, 0.0001)
	d._push()


## A lump of ice round somebody's foot
func lump(p: Vector3, size: Vector3, turn: float):
	var b := MeshInstance3D.new()
	b.mesh = game.block.mesh
	var m: ShaderMaterial = game.block_mat.duplicate()
	m.set_shader_parameter("shown", 1.7)
	b.material_override = m
	b.transform = Transform3D(Basis(Vector3.UP, turn).scaled_local(size), p)
	game.add_child(b)


func shot(size := Vector2i(1920, 1080)) -> Image:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	return im


func words(what: String, size: int, box: Rect2, col: Color, tilt: float) -> Label:
	var l: Label = game.hud.text(over, what, size, box, col, int(size * 0.24))
	l.rotation_degrees = tilt
	return l


func _ready():
	await open()
	at = opt.get("out", at) + ("/" if opt.has("out") else "")
	game.quality.use("full", "msaa=4,smooth=0,beams=5")
	game.hud.root.hide()
	game.set_process(false)
	game.fx.set_process(false)
	game.hud.add_child(over)
	for d in game.dancers:
		d.visible = false
	var stage: Node3D = game.stage
	stage.colour(Color("3b3f9e"), true)
	stage.night_to = 0.30
	stage.light(Vector3(-0.1, 0, 0.1), 1.15, 1.6)
	for i in 60:
		stage.step(0.03, 2.0, 0.0, 9.0)
	stage.moon.visible = false
	stage.ball.position = Vector3(1.75, 2.5, -1.4)
	var c: Camera3D = game.cam
	var hero: Node3D = game.dancers[0]
	hero.position = Vector3.ZERO
	var p := kick()
	p[M.RU] = 92.0                       # under the title
	p[M.RL] = 112.0
	pose(hero, p)
	var foot: Vector3 = hero.ends[3]
	lump(Vector3(foot.x, 0, foot.z - 0.03), Vector3(0.44, 0.40, 0.50), 0.5)
	for i in 22:
		var a := TAU * i / 22
		var b = game.fx._add("ice", Vector3(foot.x + cos(a) * (0.55 + 0.40 * fposmod(i * 0.37, 1.0)), 0.12 + 0.55 * fposmod(i * 0.61, 1.0), -0.1 + 0.4 * sin(a)), Vector3.ZERO, 9.0, 0.03 + 0.04 * fposmod(i * 0.77, 1.0), Color("d6f3ff"))
		b.turn = i * 1.3
		b.t = 1.0
	game.fx._process(0.001)
	# the banner
	var pal: Node3D = game.dancers[1]
	pal.position = Vector3(1.62, 0, -1.5)
	var q := M.rest()
	M.by_name("groove", 1.3, q)
	pose(pal, q, 20.0, 0.0)
	c.fov = 46
	c.position = Vector3(0.60, 0.34, 2.5)
	c.look_at(Vector3(0.30, 1.05, 0))
	words(TITLE[0], 272, Rect2(96, 0, 900, 280), Color("c9f1ff"), -3)
	words(TITLE[1], 272, Rect2(990, -14, 830, 280), Color("ffc83c"), -3)
	var im := await shot()
	im.save_png(at + "banner_big.png") if opt.has("out") else 0
	for s in [["banner", 320], ["banner_480", 480], ["banner_640", 640]]:
		var small := im.duplicate()
		small.resize(s[1], s[1] * 9 / 16, Image.INTERPOLATE_LANCZOS)
		small.save_png(at + s[0] + ".png")
	# the icon: launchers show only the middle two thirds of the wide one, in a circle or a square
	over.hide()
	pal.visible = false
	pose(hero, kick())
	c.fov = 48
	c.position = Vector3(0.62, 0.36, 2.95)
	c.look_at(Vector3(-0.03, 0.80, 0))
	im = await shot()
	im = im.get_region(Rect2i(420, 0, 1080, 1080))
	var icon := im.get_region(Rect2i(180, 180, 720, 720))
	icon.resize(192, 192, Image.INTERPOLATE_LANCZOS)
	icon.save_png(at + "icon.png")
	im.resize(432, 432, Image.INTERPOLATE_LANCZOS)
	im.save_png(at + "icon_wide.png")
	finish()
