extends RefCounted
## Reads the outlines out of SVG paths

## The outlines in an SVG path, as lists of points. flip mirrors it left to right. step is the rough gap between points.
static func outline(d: String, step := 3.0, flip := false) -> Array:
	var tok := []
	var re := RegEx.create_from_string("[A-Za-z]|-?(?:\\d+\\.?\\d*|\\.\\d+)")
	for m in re.search_all(d):
		tok.append(m.get_string())
	var all := []
	var cur := []
	var at := Vector2.ZERO
	var cmd := ""
	var bow := Vector2.ZERO
	var i := 0
	while i < tok.size():
		if not tok[i].is_valid_float():
			cmd = tok[i]
			i += 1
		var up := cmd.to_upper()
		var o := at if cmd != up else Vector2.ZERO
		var want: int = {"M": 2, "L": 2, "H": 1, "V": 1, "C": 6, "Q": 4, "T": 2, "Z": 0}[up]
		var a := []
		for k in want:
			a.append(float(tok[i + k]))
		i += want
		match up:
			"M":
				if cur.size() > 1:
					all.append(cur)
				at = o + Vector2(a[0], a[1])
				cur = [at]
				cmd = "l" if cmd == "m" else "L"
			"L":
				at = o + Vector2(a[0], a[1])
				cur.append(at)
			"H":
				at.x = o.x + a[0]
				cur.append(at)
			"V":
				at.y = o.y + a[0]
				cur.append(at)
			"C", "Q", "T":
				var p1 := o + Vector2(a[0], a[1])
				if up == "T":                # carries on smoothly from the last Q
					a = [0, 0, a[0], a[1]]
					p1 = at * 2.0 - bow
				var p2 := o + Vector2(a[2], a[3])
				bow = p1
				var e := p2
				if up != "C":
					p2 = e + (p1 - e) * 2.0 / 3.0
					p1 = at + (p1 - at) * 2.0 / 3.0
				else:
					e = o + Vector2(a[4], a[5])
				var steps := clampi(ceili((at.distance_to(p1) + p1.distance_to(p2) + p2.distance_to(e)) / step), 2, 24)
				for s in range(1, steps + 1):
					cur.append(at.bezier_interpolate(p1, p2, e, float(s) / steps))
				at = e
			"Z":
				if cur.size() > 2 and cur[0].distance_to(cur[-1]) < 0.05:
					cur.pop_back()
	if cur.size() > 1:
		all.append(cur)
	if flip:
		for l in all:
			for k in l.size():
				l[k].x = -l[k].x
			l.reverse()
	return all
