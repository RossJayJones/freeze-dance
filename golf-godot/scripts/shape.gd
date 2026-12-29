extends RefCounted
## Collects faces into one mesh. Every point has a colour, a facing, how open it is to the sky (UV.x, the baked ambient
## shading) and which moving part it belongs to (UV.y). COLOR.a below 1 picks one of the player's colours instead:
## 0.75 the cap, 0.5 the cap's darker parts. See shaders/vox.gdshader and rig.gdshader.

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var ix := PackedInt32Array()


## A four-sided face, corners in order round it. open: how much sky each corner sees, 0 to 1
func quad(p: Array, face: Vector3, col: Color, open := [1.0, 1.0, 1.0, 1.0], part := 0):
	var at := v.size()
	for i in 4:
		v.append(p[i])
		n.append(face)
		c.append(col)
		uv.append(Vector2(open[i], part))
	# Godot's front faces run clockwise
	var cw: bool = (p[1] - p[0]).cross(p[2] - p[0]).dot(face) < 0.0
	# split along the diagonal that shades more evenly
	var t := [0, 1, 2, 0, 2, 3] if open[0] + open[2] >= open[1] + open[3] else [1, 2, 3, 1, 3, 0]
	for k in 2:
		var a: int = t[k * 3]
		var b: int = t[k * 3 + 1]
		var d: int = t[k * 3 + 2]
		ix.append_array([at + a, at + b, at + d] if cw else [at + a, at + d, at + b])


## A plain block, without the faces named in skip ("top", "bottom", "north" ...)
func box(a: Vector3, b: Vector3, col: Color, open := 1.0, part := 0, skip := []):
	var o := [open, open, open, open]
	if not "top" in skip:
		quad([Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, a.z), b, Vector3(a.x, b.y, b.z)], Vector3.UP, col, o, part)
	if not "bottom" in skip:
		quad([a, Vector3(b.x, a.y, a.z), Vector3(b.x, a.y, b.z), Vector3(a.x, a.y, b.z)], Vector3.DOWN, col, o, part)
	if not "south" in skip:
		quad([Vector3(a.x, a.y, b.z), Vector3(b.x, a.y, b.z), b, Vector3(a.x, b.y, b.z)], Vector3.BACK, col, o, part)
	if not "north" in skip:
		quad([a, Vector3(b.x, a.y, a.z), Vector3(b.x, b.y, a.z), Vector3(a.x, b.y, a.z)], Vector3.FORWARD, col, o, part)
	if not "west" in skip:
		quad([a, Vector3(a.x, a.y, b.z), Vector3(a.x, b.y, b.z), Vector3(a.x, b.y, a.z)], Vector3.LEFT, col, o, part)
	if not "east" in skip:
		quad([Vector3(b.x, a.y, a.z), Vector3(b.x, a.y, b.z), b, Vector3(b.x, b.y, a.z)], Vector3.RIGHT, col, o, part)


func mesh(extra := []) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = ix
	if extra.size():
		a[Mesh.ARRAY_TEX_UV2] = extra[0]
	var m := ArrayMesh.new()
	if v.size():
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
