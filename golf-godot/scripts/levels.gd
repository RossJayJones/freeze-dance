extends RefCounted
## The rules of a shot, and levels.md: the courses as plain text, checked before use. test/rules.mjs checks the
## rules against another copy of them.

const CLUBS := {
	putter = {k = "putter", n = "Putter", lo = 1, hi = 3, roll = true},
	iron = {k = "iron", n = "Iron", lo = 3, hi = 6, roll = false},
	driver = {k = "driver", n = "Driver", lo = 6, hi = 10, roll = false},
	wedge = {k = "wedge", n = "Sand wedge", lo = 1, hi = 3, roll = false}}
const BAG := ["putter", "iron", "driver"]
const DIRS := {up = Vector2i(0, -1), down = Vector2i(0, 1), left = Vector2i(-1, 0), right = Vector2i(1, 0)}


## What's on a square: . ^ : ~ or "" outside the course
static func cell(g: Dictionary, p: Vector2i) -> String:
	if p.x < 0 or p.y < 0 or p.x >= g.w or p.y >= g.h:
		return ""
	return g.rows[p.y][p.x]


static func clubs_at(g: Dictionary, p: Vector2i) -> Array:
	return ["wedge"] if cell(g, p) == ":" else BAG


## Where a shot ends. k is how many squares the ball travels (and is counted); land is where it stops.
## Rolling: stops on reaching sand, in the square before a tree or the edge, and sinks in water.
## Flying: only the landing square matters. If it would leave the course it hits the hedge at the edge; if it lands on a
## tree it drops back to the square before.
static func shot(g: Dictionary, from: Vector2i, d: String, club: Dictionary, n: int) -> Dictionary:
	var way: Vector2i = DIRS[d]
	var k := 0
	var land := 0
	var why := ""
	if club.roll:
		for i in range(1, n + 1):
			var t := cell(g, from + way * i)
			if t == "" or t == "^":
				why = "tree" if t else "edge"
				break
			k = i
			if t == "~" or t == ":":
				break
		land = k
	else:
		k = n
		for i in range(1, n + 1):
			if cell(g, from + way * i) == "":
				k = i
				why = "edge"
				break
		land = k - 1 if why else k
		if not why and cell(g, from + way * land) == "^":
			why = "tree"
		while land > 0 and cell(g, from + way * land) == "^":
			land -= 1
	var p := from + way * land
	var t := cell(g, p)
	return {k = k, land = land, p = p, why = why, how = "water" if t == "~" else ("hole" if p == g.H else ("sand" if t == ":" else "grass"))}


## Fewest shots to finish, by trying every club, direction and number
static func solve(g: Dictionary) -> int:
	var seen := {g.S: true}
	var front := [g.S]
	for depth in range(1, 9):
		var next := []
		for p in front:
			for c in clubs_at(g, p):
				var club: Dictionary = CLUBS[c]
				for d in DIRS:
					for n in range(club.lo, club.hi + 1):
						var r := shot(g, p, d, club, n)
						if r.how == "hole":
							return depth
						if r.how != "water" and not seen.has(r.p):
							seen[r.p] = true
							next.append(r.p)
		if next.is_empty():
			return 0
		front = next
	return 0


static func _re(s: String) -> RegEx:
	return RegEx.create_from_string(s)


## solved: fewest shots already worked out, by hole key, to save doing it again on a slow TV
static func parse(text: String, solved := {}) -> Dictionary:
	var courses := []
	var problems := []
	var c = null
	var h = null
	var is_course := _re("(?i)^##\\s*Course:\\s*(.+)$")
	var is_hole := _re("(?i)^(?:#+\\s*)?Hole:\\s*(.+)$")
	var is_par := _re("(?i)^Par:\\s*(\\d+)\\s*$")
	var is_row := _re("^[.^:~SH]{2,}$")
	var lines := text.replace("\r", "").split("\n")
	for li in lines.size() + 1:
		var line := lines[li].strip_edges() if li < lines.size() else "## Course: end"
		var m := is_course.search(line)
		if m:
			if h:
				_end_hole(h, c, problems, solved)
				h = null
			if li < lines.size():
				c = {title = m.get_string(1).strip_edges().left(40), holes = []}
				courses.append(c)
			continue
		m = is_hole.search(line)
		if m:
			if h:
				_end_hole(h, c, problems, solved)
				h = null
			if c == null:
				problems.append("Line %d: a hole before any \"## Course:\"." % (li + 1))
				continue
			h = {title = m.get_string(1).strip_edges().left(40), rows = [], par = 0, line = li + 1}
			continue
		if h == null:
			continue
		m = is_par.search(line)
		if m:
			h.par = clampi(int(m.get_string(1)), 1, 9)
			continue
		if is_row.search(line):
			h.rows.append(line)
			continue
		if line and not line.begins_with("#"):
			problems.append("Line %d: \"%s\" isn't a map row (use only . S H ^ : ~)." % [li + 1, line.left(30)])
	var good := []
	for x in courses:
		if x.holes.is_empty():
			problems.append("Course \"%s\" has no holes that can be played." % x.title)
			continue
		if x.holes.size() < 3:
			problems.append("Course \"%s\" has %d hole(s); a round is 3." % [x.title, x.holes.size()])
		x.look = good.size() % 3
		for g in x.holes:
			g.look = x.look
		good.append(x)
	return {courses = good, problems = problems}


static func _end_hole(H: Dictionary, c: Dictionary, problems: Array, solved: Dictionary):
	var where := "\"%s\" (line %d)" % [H.title, H.line]
	if H.rows.is_empty():
		problems.append("%s has no map." % where)
		return
	var w := 0
	for r in H.rows:
		w = maxi(w, r.length())
	if w > 30 or H.rows.size() > 20:
		problems.append("%s is too big: at most 30 across and 20 down." % where)
		return
	var S := []
	var F := []
	var rows := []
	for y in H.rows.size():
		var r: String = H.rows[y].rpad(w, ".")
		for x in w:
			if r[x] == "S":
				S.append(Vector2i(x, y))
			elif r[x] == "H":
				F.append(Vector2i(x, y))
		rows.append(r.replace("S", ".").replace("H", "."))
	if S.size() != 1 or F.size() != 1:
		problems.append("%s needs exactly one S and one H." % where)
		return
	var g := {title = H.title, w = w, h = rows.size(), rows = rows, S = S[0], H = F[0], par = H.par}
	if absi(g.S.x - g.H.x) > 10 or absi(g.S.y - g.H.y) > 10:
		problems.append("%s: the tee is more than 10 squares from the hole, so a count could pass 10." % where)
	g.least = solved[key(g)] if solved.has(key(g)) else solve(g)
	if g.least == 0:
		problems.append("%s can't be finished, so it's left out." % where)
		return
	if g.par == 0:
		g.par = g.least + 1
		problems.append("%s has no \"Par:\", so it's %d." % [where, g.par])
	elif g.par < g.least:
		problems.append("%s: par %d is less than the %d shots it needs, so it's %d." % [where, g.par, g.least, g.least])
		g.par = g.least
	c.holes.append(g)


static func key(g: Dictionary) -> String:
	return ("\n".join(g.rows) + str(g.S) + str(g.H)).md5_text().left(16)
