extends RefCounted
## Everything in the game that isn't an animal or the ground: trees, the flag, the ball, the arrow, the prizes.
## One square of the course is 1 across.

const Vox := preload("res://scripts/vox.gd")
const Shape := preload("res://scripts/shape.gd")
const Store := preload("res://scripts/store.gd")
const CREAM := Color("fbf0d6")
const RED := Color("d2492e")
const MUST := Color("e8b33a")
const INK := Color("2b1d16")

static var solid: ShaderMaterial
static var flutter: ShaderMaterial

## Two kinds of tree for each of the three looks a course can have: a meadow, a pond, a wood
const WOODS := [["oak", "blossom"], ["willow", "oak"], ["pine", "fir"]]


static func mats():
	if solid:
		return
	solid = ShaderMaterial.new()
	solid.shader = load("res://shaders/vox.gdshader")
	flutter = solid.duplicate()
	flutter.set_shader_parameter("wave", 1.0)


static func mesh(id: String) -> Mesh:
	return Store.thing("thing_" + id, func(): return make(id))


static func node(id: String, mat: Material = null) -> MeshInstance3D:
	mats()
	var o := MeshInstance3D.new()
	o.mesh = mesh(id)
	o.material_override = mat if mat else solid
	return o


## Many copies of one shape in one draw call. Each place is [Transform3D, Color].
static func many(shape: Mesh, places: Array, mat: Material = null) -> MultiMeshInstance3D:
	mats()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = shape
	mm.instance_count = places.size()
	for i in places.size():
		mm.set_instance_transform(i, places[i][0])
		mm.set_instance_color(i, places[i][1])
	var o := MultiMeshInstance3D.new()
	o.multimesh = mm
	o.material_override = mat if mat else solid
	return o


const IDS := ["oak", "blossom", "willow", "pine", "fir", "bush", "hedge", "tuft", "flower", "lily", "ball0", "ball1", "pole", "cloth", "cup", "marker",
	"arrow", "tile", "cloud", "trophy", "medal", "bit", "plinth", "mole", "paw", "mound", "frog", "duck", "putter", "step", "star", "club_putter", "club_iron", "club_driver", "club_wedge"]


static func make(id: String) -> ArrayMesh:
	var Animals: GDScript = load("res://scripts/animals.gd")
	match id:
		"mole": return Animals.mole().mesh()
		"paw": return Animals.mole_paw().mesh()
		"mound": return Animals.mound().mesh()
		"frog": return Animals.frog().mesh()
		"duck": return Animals.duck().mesh()
	var s := Shape.new()
	if id in ["oak", "blossom", "willow", "pine", "fir"]:
		tree(id).into(s, 0.1, Vector3.ZERO, 0, [Vector3i.DOWN])
		return s.mesh()
	match id:
		"bush":
			var v := Vox.new(Vector3i(-4, 0, -4), Vector3i(3, 5, 3))
			v.lump(Vector3i(-4, -3, -4), Vector3i(3, 4, 3), Color("5f9a4c"), 3.6)
			v.lump(Vector3i(-3, 1, -3), Vector3i(1, 4, 2), Color("74ad58"), 3.6, true)
			v.into(s, 0.1, Vector3.ZERO, 0, [Vector3i.DOWN])
		"hedge":
			var v := Vox.new(Vector3i(-5, 0, -2), Vector3i(4, 4, 1))
			v.box(Vector3i(-5, 0, -2), Vector3i(4, 2, 1), Color("4d8746"))
			v.box(Vector3i(-5, 3, -2), Vector3i(4, 3, 1), Color("639c50"))
			for d in [[-4, 3, 1], [-1, 3, -2], [2, 3, 0], [3, 3, 1], [-3, 2, 1], [1, 1, 1]]:
				v._one(d[0], d[1], d[2], v.ink(Color("74ad58")))
			v.box(Vector3i(-5, 3, -2), Vector3i(-5, 3, -2), null)
			v.box(Vector3i(4, 3, 1), Vector3i(4, 3, 1), null)
			v.into(s, 0.1, Vector3.ZERO, 0, [Vector3i.DOWN])
		"tuft":
			for b in [[0.0, 0.0, 0.16], [0.07, 0.03, 0.10], [-0.06, 0.04, 0.12]]:
				s.box(Vector3(b[0] - 0.02, 0, b[1] - 0.02), Vector3(b[0] + 0.02, b[2], b[1] + 0.02), Color("5f9340"), 1.0, 0, ["bottom", "north"])
		"flower":
			s.box(Vector3(-0.015, 0, -0.015), Vector3(0.015, 0.10, 0.015), Color("5f9340"), 0.8, 0, ["bottom", "north", "top"])
			s.box(Vector3(-0.09, 0.10, -0.03), Vector3(0.09, 0.13, 0.03), Color.WHITE, 1.0, 0, ["bottom", "north"])
			s.box(Vector3(-0.03, 0.10, -0.09), Vector3(0.03, 0.13, 0.09), Color.WHITE, 1.0, 0, ["bottom", "north"])
			s.box(Vector3(-0.03, 0.13, -0.03), Vector3(0.03, 0.155, 0.03), MUST, 1.0, 0, ["bottom", "north"])
		"lily":
			var v := Vox.new(Vector3i(-3, 0, -3), Vector3i(2, 3, 2))
			v.lump(Vector3i(-3, 0, -3), Vector3i(2, 0, 2), Color("6fae5c"), 3.0)
			v.box(Vector3i(0, 0, 0), Vector3i(0, 0, 2), null)
			v.box(Vector3i(-2, 1, -2), Vector3i(-1, 1, -1), Color("f4c7bd"))
			v.box(Vector3i(-2, 2, -2), Vector3i(-2, 2, -2), CREAM)
			v.into(s, 0.07, Vector3.ZERO, 0, [Vector3i.DOWN])
		"ball0", "ball1":
			var c := Color("e0503f") if id == "ball0" else Color("4f8de0")
			var v := Vox.new(Vector3i(-3, -3, -3), Vector3i(2, 2, 2))
			v.lump(Vector3i(-3, -3, -3), Vector3i(2, 2, 2), c, 3.0)
			for d in [[-1, 2, 0], [0, -3, -1], [2, 0, 0], [-3, -1, -1], [0, 0, 2], [-1, -1, -3], [1, 1, 2], [-2, -1, 2]]:
				v._one(d[0], d[1], d[2], v.ink(c.darkened(0.28)))
			for d in [[-2, 1, 2], [-2, 2, 1]]:
				if v.at(d[0], d[1], d[2]):
					v._one(d[0], d[1], d[2], v.ink(CREAM))
			v.into(s, 0.055)
		"pole":
			s.box(Vector3(-0.03, 0, -0.03), Vector3(0.03, 1.62, 0.03), Color("f6efe0"), 1.0, 0, ["bottom"])
			s.box(Vector3(-0.045, 1.62, -0.045), Vector3(0.045, 1.71, 0.045), MUST)
			for y in [0.42, 0.84]:
				s.box(Vector3(-0.034, y, -0.034), Vector3(0.034, y + 0.16, 0.034), RED, 1.0, 0, ["bottom", "top"])
		"cloth":
			# in columns, so that it can ripple
			for i in 10:
				var x := 0.03 + i * 0.068
				var cut := 0.035 * maxi(0, i - 7)
				s.box(Vector3(x, 1.14 + cut, -0.022), Vector3(x + 0.068, 1.60 - cut, 0.022), RED.darkened(0.05 * (i % 2)))
		"cup":
			s.quad([Vector3(-0.18, 0.008, -0.18), Vector3(0.18, 0.008, -0.18), Vector3(0.18, 0.008, 0.18), Vector3(-0.18, 0.008, 0.18)], Vector3.UP, INK)
			for b in [[-0.23, -0.23, 0.23, -0.18], [-0.23, 0.18, 0.23, 0.23], [-0.23, -0.18, -0.18, 0.18], [0.18, -0.18, 0.23, 0.18]]:
				s.box(Vector3(b[0], 0, b[1]), Vector3(b[2], 0.03, b[3]), Color("f3ead0"), 1.0, 0, ["bottom"])
		"marker":
			s.box(Vector3(-0.07, 0, -0.07), Vector3(0.07, 0.13, 0.07), MUST, 1.0, 0, ["bottom"])
			s.box(Vector3(-0.04, 0.13, -0.04), Vector3(0.04, 0.17, 0.04), CREAM, 1.0, 0, ["bottom"])
		"arrow":
			var v := Vox.new(Vector3i(0, 0, -5), Vector3i(20, 1, 4))
			var e := Vox.new(Vector3i(-1, 0, -6), Vector3i(21, 0, 5))
			for z in range(-5, 5):
				var w := absi(z) if z >= 0 else -1 - z
				if w < 2:
					v.box(Vector3i(0, 0, z), Vector3i(19 - w, 1, z), CREAM)
				else:
					v.box(Vector3i(13, 0, z), Vector3i(19 - w, 1, z), CREAM)
			for x in range(0, 21):
				for z in range(-5, 5):
					if v.at(x, 0, z):
						e.box(Vector3i(x - 1, 0, z - 1), Vector3i(x + 1, 0, z + 1), INK)
			e.into(s, 0.1, Vector3(0, -0.05, 0))
			v.into(s, 0.1, Vector3(0, 0.0, 0))
		"tile":
			# a square of the trail: white, so each copy can be coloured
			s.box(Vector3(-0.43, 0, -0.43), Vector3(0.43, 0.10, 0.43), Color.WHITE, 1.0, 0, ["bottom", "north"])
			s.box(Vector3(-0.47, -0.02, -0.47), Vector3(0.47, 0.035, 0.47), Color(0.24, 0.17, 0.13), 1.0, 0, ["bottom", "north"])
		"step":
			s.box(Vector3(-0.5, 0, -0.5), Vector3(0.5, 1, 0.5), Color.WHITE, 1.0, 0, ["bottom", "north"])
		"cloud":
			var v := Vox.new(Vector3i(-8, 0, -4), Vector3i(8, 6, 4))
			v.lump(Vector3i(-8, 0, -3), Vector3i(8, 2, 3), Color("fffaf0"), 4.0)
			v.lump(Vector3i(-5, 1, -3), Vector3i(1, 5, 2), Color("fffaf0"), 4.0)
			v.lump(Vector3i(0, 1, -2), Vector3i(6, 4, 3), Color("fffaf0"), 4.0)
			v.into(s, 0.25, Vector3.ZERO, 0, [Vector3i.DOWN])
		"bit":
			s.box(Vector3(-0.5, -0.5, -0.5), Vector3(0.5, 0.5, 0.5), Color.WHITE)
		"plinth":
			# a block of course to stand on, for choosing a golfer
			s.box(Vector3(-0.75, -0.16, -0.6), Vector3(0.75, 0, 0.6), Color("9cc564"), 1.0, 0, ["bottom", "north"])
			s.box(Vector3(-0.72, -0.62, -0.57), Vector3(0.72, -0.16, 0.57), Color("9a673f"), 0.8, 0, ["bottom", "north", "top"])
			for b in [[-0.6, 0.10], [-0.3, 0.05], [0.05, 0.12], [0.45, 0.07]]:
				s.box(Vector3(b[0], -0.16 - b[1], 0.57), Vector3(b[0] + 0.2, -0.16, 0.6), Color("8db957"), 1.0, 0, ["top", "north"])
			for b in [[-0.45, -0.45], [0.25, -0.52], [0.0, -0.36]]:
				s.box(Vector3(b[0], b[1], 0.57), Vector3(b[0] + 0.12, b[1] + 0.07, 0.585), Color("c9a479"), 1.0, 0, ["north"])
		"trophy":
			var v := Vox.new(Vector3i(-13, 0, -8), Vector3i(12, 30, 8), true)
			v.box(Vector3i(0, 0, -5), Vector3i(5, 3, 4), Color("8b4a2e"))
			v.box(Vector3i(0, 4, -3), Vector3i(3, 5, 2), MUST)
			v.box(Vector3i(0, 6, -1), Vector3i(1, 10, 0), MUST)
			v.lump(Vector3i(-7, 9, -7), Vector3i(6, 32, 6), MUST, 3.0)
			v.box(Vector3i(0, 24, -8), Vector3i(12, 32, 8), null)
			v.box(Vector3i(0, 23, -7), Vector3i(6, 23, 6), Color("f4cd5e"))
			v.box(Vector3i(0, 22, -5), Vector3i(4, 23, 4), Color("a87a22"))
			v.box(Vector3i(8, 13, -1), Vector3i(10, 14, 0), Color("d79a28"))
			v.box(Vector3i(10, 14, -1), Vector3i(11, 20, 0), Color("d79a28"))
			v.box(Vector3i(7, 20, -1), Vector3i(10, 21, 0), Color("d79a28"))
			v.box(Vector3i(0, 13, 7), Vector3i(0, 19, 7), CREAM)
			v.box(Vector3i(0, 15, 7), Vector3i(2, 17, 7), CREAM)
			v.dot(1, 14, 7, CREAM)
			v.dot(3, 17, 7, CREAM)
			v.into(s, 0.05)
		"medal":
			var v := Vox.new(Vector3i(-9, 0, -3), Vector3i(8, 30, 3), true)
			for y in range(17, 30):
				v.box(Vector3i((y - 17) / 3, y, -1), Vector3i(3 + (y - 17) / 3, y, 0), RED)
			v.lump(Vector3i(-8, 1, -2), Vector3i(7, 17, 1), Color("d8dee4"), 2.6)
			v.lump(Vector3i(-6, 3, 1), Vector3i(5, 15, 2), Color("f0f3f5"), 2.6)
			v.box(Vector3i(0, 6, 3), Vector3i(0, 12, 3), Color("a9b3bd"))
			v.box(Vector3i(0, 8, 3), Vector3i(2, 10, 3), Color("a9b3bd"))
			v.into(s, 0.05)
		"star":
			var p := PackedVector2Array()
			for i in 10:
				p.append(Vector2.from_angle(PI / 2 + i * PI / 5) * (15.0 if i % 2 == 0 else 7.2))
			var v := Vox.new(Vector3i(-15, -14, -3), Vector3i(14, 15, 3))
			for y in range(-14, 16):
				for x in range(-15, 15):
					var at := Vector2(x + 0.5, y)
					if Geometry2D.is_point_in_polygon(at, p):
						v.box(Vector3i(x, y, -2), Vector3i(x, y, 1), MUST)
						if Geometry2D.is_point_in_polygon(at * 1.45, p):
							v.dot(x, y, 2, Color("f6d468"))
			v.into(s, 0.05)
		"club_putter", "club_iron", "club_driver", "club_wedge":        # big ones, only for the pictures on the cards
			var v := Vox.new(Vector3i(-14, -1, -5), Vector3i(16, 34, 5))
			var steel := Color("d3d9df")
			var dark := Color("8d98a3")
			var foot := Vector3(-3, 5, 0)
			var hand := Vector3(9, 32, 0)
			if id == "club_putter":
				foot = Vector3(4, 4, 0)
				hand = Vector3(4, 32, 0)
			v.line(foot, hand, 2, steel)
			v.line(foot.lerp(hand, 0.62), hand, 3, Color("3b2723"))
			v.line(foot.lerp(hand, 0.58), foot.lerp(hand, 0.62), 3, Color("cf4a2f"))
			match id:
				"club_putter":
					v.box(Vector3i(-12, 0, -3), Vector3i(7, 5, 2), steel)
					v.box(Vector3i(-12, 0, 3), Vector3i(7, 1, 3), dark)
					v.box(Vector3i(-5, 5, -3), Vector3i(-2, 6, 2), Color("cf4a2f"))
				"club_iron":
					for x in range(-13, 0):
						v.box(Vector3i(x, 0, -1), Vector3i(x, 11 - int((x + 13) * 0.45), 1), steel)
					for y in [2, 4, 6]:
						v.box(Vector3i(-11, y, 2), Vector3i(-3, y, 2), dark)
				"club_driver":
					v.lump(Vector3i(-14, -1, -5), Vector3i(3, 10, 5), Color("a4553a"), 3.4)      # the big wooden one
					v.lump(Vector3i(-13, 5, -4), Vector3i(1, 10, 4), Color("bf6a45"), 3.4, true)
					v.box(Vector3i(-14, 0, 2), Vector3i(3, 1, 5), null)
					v.lump(Vector3i(-13, 0, -4), Vector3i(2, 4, 4), Color("7c3d2a"), 3.4)
					v.box(Vector3i(-9, 3, 5), Vector3i(-3, 7, 5), MUST)
				"club_wedge":
					for y in range(0, 15):          # a wide, tall, golden blade
						v.box(Vector3i(-14 + maxi(0, y - 9), y, -1), Vector3i(mini(1, 5 - y / 2), y, 1), Color("dcae5a"))
					for y in [2, 5, 8]:
						v.box(Vector3i(-11, y, 2), Vector3i(-3, y, 2), Color("8f6a2c"))
			v.into(s, 0.05)
		"putter":
			s.box(Vector3(-0.03, 0, -0.03), Vector3(0.03, 1.0, 0.03), Color("c3cad2"))
			s.box(Vector3(-0.045, 0.74, -0.045), Vector3(0.045, 1.02, 0.045), Color("3b2723"))
			s.box(Vector3(-0.06, 0, -0.07), Vector3(0.32, 0.12, 0.07), Color("b7bec7"))
	return s.mesh()


## The trees, in voxels a tenth of a square across
static func tree(id: String) -> Vox:
	var v := Vox.new(Vector3i(-5, 0, -5), Vector3i(4, 13, 4))
	var bark := Color("7a5536")
	match id:
		"oak", "blossom":
			var c := [Color("5a9850"), Color("76b25e"), Color("467f45")] if id == "oak" else [Color("6ba355"), Color("89bd66"), Color("528a48")]
			v.box(Vector3i(-1, 0, -1), Vector3i(0, 3, 0), bark)
			v.lump(Vector3i(-4, 2, -4), Vector3i(3, 7, 3), c[0], 3.0)
			v.lump(Vector3i(-4, 5, -4), Vector3i(1, 10, 1), c[0], 3.0)
			v.lump(Vector3i(0, 4, 0), Vector3i(4, 8, 4), c[0], 3.0)
			# the tops of the clumps catch the light, and their undersides don't
			v.paint(func(x, y, z): return c[1] if not v.at(x, y + 1, z) else (c[2] if y <= 3 and not v.at(x, y - 1, z) else null))
			v.paint(func(x, y, z): return c[2] if y <= 2 or (y == 3 and x > -1) else null)
			if id == "blossom":
				for d in [[-4, 5, 0], [-1, 6, 3], [2, 4, 3], [-3, 4, 3], [0, 8, 1], [3, 6, 0], [-2, 10, -1], [2, 8, -1], [-3, 8, 2]]:
					if v.at(d[0], d[1], d[2]):
						v._one(d[0], d[1], d[2], v.ink(Color("f6d3c6")))
		"willow":
			var c := [Color("7aa84e"), Color("97c062"), Color("5d8c43")]
			v.box(Vector3i(-1, 0, -1), Vector3i(0, 5, 0), bark)
			v.lump(Vector3i(-4, 5, -4), Vector3i(3, 10, 3), c[0], 3.2)
			v.lump(Vector3i(-3, 8, -3), Vector3i(1, 10, 1), c[1], 4.0, true)
			for d in [[-4, -2, 3], [-4, 1, 2], [3, -2, 3], [3, 1, 2], [-2, 3, 2], [1, 3, 3], [-1, 3, 4], [-3, -4, 3], [0, -4, 2]]:
				v.box(Vector3i(d[0], d[2], d[1]), Vector3i(d[0], 6, d[1]), c[2] if (d[0] + d[1]) % 2 else c[0])
		"pine", "fir":
			var c := [Color("3f7d55"), Color("5a9a66"), Color("2f6547")] if id == "pine" else [Color("4a8657"), Color("68a36a"), Color("376c48")]
			v.box(Vector3i(-1, 0, -1), Vector3i(0, 2, 0), bark)
			var tiers := [[2, 4], [5, 3], [8, 2], [11, 1]] if id == "pine" else [[1, 4], [4, 4], [7, 3], [9, 2], [11, 1]]
			for k in tiers.size():
				var y: int = tiers[k][0]
				var r: int = tiers[k][1]
				var top: int = (tiers[k + 1][0] if k + 1 < tiers.size() else y + 2) - 1
				v.box(Vector3i(-r, y, -r), Vector3i(r - 1, y, r - 1), c[2])
				v.box(Vector3i(-r, y + 1, -r), Vector3i(r - 1, top, r - 1), c[0])
				if r > 1:
					v.box(Vector3i(-r, top, -r), Vector3i(r - 1, top, r - 1), c[1])
	return v
