extends RefCounted
## Soft shadows for whatever stands still: each shape pressed flat along the lamp's rays, drawn into a small picture and
## blurred. They're all on one sheet, so every shadow on the board is one draw. Worked out by bake/bake.gd.

const Store := preload("res://scripts/store.gd")
const SUN := Vector3(-0.50, 0.77, 0.40)  # as in shaders/sun.gdshaderinc
const WHO := ["rock_a", "rock_b", "hedge", "gate", "gate_open", "mound:0", "rabbit", "sheep", "dragon", "lion", "gem", "medal:key", "house", "fir", "oak",
	"bush", "fence", "cone", "sign_dig", "barrier", "bridge", "pot", "brush", "pencil", "rubble", "car", "boulder", "dozer"]
const CELL := 128
const ACROSS := 8
const PAD := 7


## {picture, where: {id: [where it is on the sheet, the middle and the size of the patch of ground it covers]}}
static func sheet() -> Dictionary:
	return Store.thing("shadows", func():
		var down := ceili((WHO.size() + 1) / float(ACROSS))
		var im := Image.create(ACROSS * CELL, down * CELL, false, Image.FORMAT_L8)
		var where := {}
		for i in WHO.size():
			var at := Vector2i(i % ACROSS, i / ACROSS) * CELL
			var up := 0.36 if WHO[i] == "boulder" else 0.0
			var got := _draw(Store.model(WHO[i])[1], up)
			im.blit_rect(got[0], Rect2i(0, 0, CELL, CELL), at)
			where[WHO[i]] = [_rect(at, im), got[1], got[2]]
		# and a plain round one, for things that move
		var at := Vector2i(WHO.size() % ACROSS, WHO.size() / ACROSS) * CELL
		for y in CELL:
			for x in CELL:
				var d := Vector2(x + 0.5, y + 0.5).distance_to(Vector2.ONE * CELL / 2) / (CELL / 2.0)
				im.set_pixel(at.x + x, at.y + y, Color.WHITE * smoothstep(0.96, 0.5, d))
		where.blob = [_rect(at, im), Vector2.ZERO, Vector2.ONE]
		return {picture = ImageTexture.create_from_image(im), where = where})


static func _rect(at: Vector2i, im: Image) -> Color:
	return Color(float(at.x) / im.get_width(), float(at.y) / im.get_height(), float(CELL) / im.get_width(), float(CELL) / im.get_height())


static func _draw(mesh: ArrayMesh, up: float) -> Array:
	var a := mesh.surface_get_arrays(0)
	var pts := PackedVector2Array()
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for p in a[Mesh.ARRAY_VERTEX]:
		var h: float = maxf(p.y * 0.01 + up, 0.0) * 0.8
		var q := Vector2(p.x * 0.01 - SUN.x / SUN.y * h, p.z * 0.01 - SUN.z / SUN.y * h)
		pts.append(q)
		lo = lo.min(q)
		hi = hi.max(q)
	var mid := (lo + hi) / 2
	var span := (hi - lo) * CELL / (CELL - 2.0 * PAD)
	var hit := PackedByteArray()
	hit.resize(CELL * CELL)
	for i in pts.size():
		pts[i] = (pts[i] - mid) / span * CELL + Vector2.ONE * CELL / 2
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in range(0, ix.size(), 3):
		var p := pts[ix[i]]
		var q := pts[ix[i + 1]]
		var r := pts[ix[i + 2]]
		var area := (q - p).cross(r - p)
		if absf(area) < 0.001:
			continue
		var s := signf(area)
		for y in range(maxi(0, floori(minf(p.y, minf(q.y, r.y)))), mini(CELL, ceili(maxf(p.y, maxf(q.y, r.y))) + 1)):
			for x in range(maxi(0, floori(minf(p.x, minf(q.x, r.x)))), mini(CELL, ceili(maxf(p.x, maxf(q.x, r.x))) + 1)):
				if hit[y * CELL + x]:
					continue
				var c := Vector2(x + 0.5, y + 0.5)
				if (q - p).cross(c - p) * s >= 0 and (r - q).cross(c - q) * s >= 0 and (p - r).cross(c - r) * s >= 0:
					hit[y * CELL + x] = 255
	for pass_ in 2:                      # a soft edge
		for way in [1, CELL]:
			var from := hit.duplicate()
			for i in range(3 * way, hit.size() - 3 * way):
				hit[i] = (from[i - 2 * way] + from[i - way] + from[i] + from[i + way] + from[i + 2 * way]) / 5
	return [Image.create_from_data(CELL, CELL, false, Image.FORMAT_L8, hit), mid, span]
