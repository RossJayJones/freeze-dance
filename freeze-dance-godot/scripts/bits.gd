extends RefCounted
## The shapes of the small things that fly about. fx.gd moves them.


static func _build(add: Callable) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	add.call(func(p: Vector3, n: Vector3, ink: bool):
		st.set_color(Color(1, 1, 1, 0.0 if ink else 1.0))
		st.set_normal(n)
		st.add_vertex(p))
	return st.commit()


## A four-pointed star, inked. One unit from its middle to a point.
static func star() -> ArrayMesh:
	return _build(func(put: Callable):
		for layer in 2:
			var r := 1.0 if layer else 1.32
			for i in 8:
				var a := TAU * i / 8
				var b := TAU * (i + 1) / 8
				var ra := r if i % 2 == 0 else (0.30 if layer else 0.42)
				var rb := r if i % 2 else (0.30 if layer else 0.42)
				var z := 0.03 * layer
				put.call(Vector3(0, 0, z), Vector3.UP, not layer)
				put.call(Vector3(cos(b) * rb, sin(b) * rb, z), Vector3.UP, not layer)
				put.call(Vector3(cos(a) * ra, sin(a) * ra, z), Vector3.UP, not layer))


static func puff() -> ArrayMesh:
	return _build(func(put: Callable):
		for b in [[Vector3(-0.55, -0.1, 0), 0.6], [Vector3(0.1, 0.12, 0.1), 0.78], [Vector3(0.72, -0.12, 0), 0.52]]:
			var rows := []
			for i in 5:
				var t := PI * i / 4
				var row := []
				for s in 8:
					var u := TAU * s / 8
					row.append(Vector3(sin(t) * cos(u), cos(t), sin(t) * sin(u)))
				rows.append(row)
			for i in 4:
				for s in 8:
					for q in [[0, 0], [1, 1], [0, 1], [0, 0], [1, 0], [1, 1]]:
						var n: Vector3 = rows[i + q[0]][(s + q[1]) % 8]
						put.call(b[0] + n * b[1], n, false))


## A chip of ice: a lopsided diamond, with ink behind it
static func ice() -> ArrayMesh:
	return _build(func(put: Callable):
		var c := [Vector3(1, 0.1, 0), Vector3(0.1, 0.7, 0), Vector3(-0.8, -0.1, 0), Vector3(-0.1, -0.9, 0)]
		for i in 4:
			var a: Vector3 = c[i]
			var b: Vector3 = c[(i + 1) % 4]
			for z in [Vector3(0, 0, 0.4), Vector3(0, 0, -0.4)]:
				var n := (b - a).cross(z - a).normalized() * signf(z.z)
				for p in [a, b, z]:
					put.call(p, n, false)
			for p in [a * 1.3, b * 1.3, Vector3.ZERO]:
				put.call(p + Vector3(0, 0, -0.02), Vector3.UP, true))


static func paper() -> ArrayMesh:
	return _build(func(put: Callable):
		for p in [[-1, -1.5], [1, 1.5], [1, -1.5], [-1, -1.5], [-1, 1.5], [1, 1.5]]:
			put.call(Vector3(p[0], p[1], 0), Vector3.UP, false))
