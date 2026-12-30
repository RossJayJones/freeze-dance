extends RefCounted
## Small tools for the flat parts of the screen. Everything is placed on the first version's stage, 1600 x 900, and drawn 1.2
## times that size, on 1920 x 1080: always at the screen's own sharpness, however small the 3D is.

const Curves := preload("res://scripts/curves.gd")
const S := 1.2
const INK := Color("2b1d16")
const CREAM := Color("fbf0d6")
const MUST := Color("e8b33a")
const RED := Color("cf4a2f")
const PAPER := Color("ecd7a4")
const BROWN := Color("8b6a44")


static var faces := {}


static func _face(file: String) -> Font:
	if not faces.has(file):
		var f := FontFile.new()
		f.data = FileAccess.get_file_as_bytes("res://fonts/%s.woff2" % file)
		faces[file] = f
	return faces[file]


static func bold() -> Font:
	return _face("LilitaOne-Regular")


## The font for reading, with the letter shapes that children are taught
static func reading(heavy := true) -> Font:
	return _face("Andika-Bold" if heavy else "Andika-Regular")


static func rect(x: float, y: float, w: float, h: float) -> Rect2:
	return Rect2(x * S, y * S, w * S, h * S)


## A rounded box. halo is a soft ring of another colour round it; drop is how far its shadow falls.
static func plate(fill: Color, edge: Color, w: float, r: float, drop := 0.0, halo := 0.0, halo_c := CREAM) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(roundi(w * S))
	s.set_corner_radius_all(roundi(r * S))
	s.corner_detail = 10
	if halo > 0.0:
		s.shadow_color = halo_c
		s.shadow_size = roundi(halo * S)
	elif drop > 0.0:
		s.shadow_color = INK
		s.shadow_size = 1
		s.shadow_offset = Vector2(0, drop * S)
	return s


static func box(into: Node, at: Rect2, style: StyleBoxFlat) -> Panel:
	var p := Panel.new()
	p.position = at.position
	p.size = at.size
	p.pivot_offset = at.size / 2
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", style)
	into.add_child(p)
	return p


## size is on the stage. out: with the thick dark edge that headings have
static func text(into: Node, words: String, size: float, at: Rect2, colour := CREAM, out := false, font: Font = null, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	var px := roundi(size * S)
	l.add_theme_font_override("font", font if font else bold())
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", colour)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if out:
		l.add_theme_color_override("font_outline_color", INK)
		l.add_theme_constant_override("outline_size", int(px * 0.24))
		l.add_theme_color_override("font_shadow_color", INK)
		l.add_theme_constant_override("shadow_offset_x", int(px * 0.03))
		l.add_theme_constant_override("shadow_offset_y", int(px * 0.07))
		l.add_theme_constant_override("shadow_outline_size", int(px * 0.24))
	l.text = words
	l.position = at.position
	l.size = at.size
	l.pivot_offset = at.size / 2
	into.add_child(l)
	return l


static func image(into: Node, tex: Texture2D, at: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.position = at.position
	t.size = at.size
	t.pivot_offset = at.size / 2
	into.add_child(t)
	return t


## A new movement for something, in place of the last one it was given under this name
static func tween(o: Node, name_ := "tw") -> Tween:
	still(o, name_)
	var tw := o.create_tween()
	o.set_meta(name_, tw)
	return tw


static func still(o: Node, name_ := "tw"):
	if o.has_meta(name_):
		var old = o.get_meta(name_)
		if old is Tween and old.is_valid():
			old.kill()
		o.remove_meta(name_)


## Points along a curve, from an SVG path
static func path(d: String, at := Vector2.ZERO, k := 1.0, step := 5.0) -> Array:
	return Curves.outline(d, step).map(func(line): return PackedVector2Array(Array(line).map(func(p): return at + p * k)))


## A dashed line along some points. pattern is dash, gap, dash, gap...
static func dashes(c: CanvasItem, pts: PackedVector2Array, pattern: Array, colour: Color, w: float, closed := false):
	var runs := []
	var n := 0
	var left: float = pattern[0]
	var run := PackedVector2Array([pts[0]])
	var count := pts.size() if closed else pts.size() - 1
	for i in count:
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var d := a.distance_to(b)
		var done := 0.0
		while d - done > left:
			done += left
			var p := a.lerp(b, done / d)
			if n % 2 == 0:
				run.append(p)
				runs.append(run)
			run = PackedVector2Array([p])
			n += 1
			left = pattern[n % pattern.size()]
		left -= d - done
		if n % 2 == 0 and run[-1].distance_to(b) > 0.01:
			run.append(b)
	if n % 2 == 0 and run.size() > 1:
		runs.append(run)
	# all of them in one go, each with a soft edge: a draw call for each dash is a lot for a TV
	var at := PackedVector2Array()
	var col := PackedColorArray()
	var ix := PackedInt32Array()
	var clear := Color(colour, 0.0)
	for r in runs:
		var first := at.size()
		for i in r.size():
			var along: Vector2 = (r[mini(i + 1, r.size() - 1)] - r[maxi(i - 1, 0)]).normalized()
			var side := along.orthogonal()
			for q in [-w / 2 - 0.6, -w / 2 + 0.6, w / 2 - 0.6, w / 2 + 0.6]:
				at.append(r[i] + side * q)
				col.append(colour if absf(q) < w / 2 else clear)
			if i:
				var o: int = first + i * 4
				for k in 3:
					ix.append_array([o + k - 4, o + k - 3, o + k, o + k, o + k - 3, o + k + 1])
	if ix:
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), ix, at, col)


static func ellipse(at: Vector2, rx: float, ry: float, n := 40) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		out.append(at + Vector2(cos(TAU * i / n) * rx, sin(TAU * i / n) * ry))
	return out


## A filled shape with an inked edge
static func shape(c: CanvasItem, pts: PackedVector2Array, fill: Color, edge := INK, w := 0.0):
	if fill.a > 0:
		c.draw_colored_polygon(pts, fill)
	if w > 0.0:
		var ring := pts.duplicate()
		ring.append(pts[0])
		c.draw_polyline(ring, edge, w, true)
