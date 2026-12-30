extends RefCounted
## levels.md: the voyages as plain text, checked before use, and where everything goes on each one's sea. The same rules,
## words and layouts as test/reference.mjs, down to the random numbers: test/levels.mjs compares the two.

const COLS := 18
const ROWS := 8
const T := 83                            # a square, on the 1600 x 900 stage
const OX := 53
const OY := 16
const START := Vector2i(0, 3)
const TUNES := ["Jolly Parrot", "Sleepy Lagoon", "Treasure Hop"]
const ANIMALS := ["pig", "dog", "cat", "hen", "frog", "crab"]
const PLACES := ["tub", "mud", "hut", "rock", "sand", "palm"]
const PREP := {tub = "in", mud = "in", hut = "on", rock = "on", sand = "on"}
const ITEMS := ["pot", "cup", "bag", "box"]
const SEA0 := "Open Sea"                 # for voyages above the first "## Sea:"
const SEA_MAX := 18
const N4 := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
# what JavaScript counts as a space
const W := "\\s\\x{A0}\\x{FEFF}\\x{1680}\\x{2000}-\\x{200A}\\x{2028}\\x{2029}\\x{202F}\\x{205F}\\x{3000}"
## If even the file in the app can't be read, this one voyage keeps the game going
const EMBED := """## Special words
the, is, was, has, and, are
## Words
pot, cup, bag, box, pig, cat, frog, hill, in, on, X
## Voyage: Pig in the tub
Islands: pig in tub, cat on hut, frog on rock, dog in mud, hen, crab
- The pot is in the tub. → pig
- The cup is on the cat. → cat
- The bag is on the frog. → frog
- The box is on the hill! → X"""

static var _made := {}
static var _lock := Mutex.new()


static func re(s: String) -> RegEx:
	_lock.lock()                         # the voyages are read on a thread of their own
	if not _made.has(s):
		_made[s] = RegEx.create_from_string(s.replace("~s", "[" + W + "]"))
	var r: RegEx = _made[s]
	_lock.unlock()
	return r


static func trim(s: String) -> String:
	return re("^~s+|~s+$").sub(s, "", true)


static func squash(s: String) -> String:
	return trim(re("~s+").sub(s, " ", true))


static func plain(s: String) -> String:
	return s.replace("*", "").replace("_", "").replace("`", "")


## How long JavaScript says it is
static func size(s: String) -> int:
	var n := s.length()
	for i in s.length():
		n += int(s.unicode_at(i) > 0xFFFF)
	return n


static func clip(s: String) -> String:
	return s.left(57) + "…" if size(s) > 60 else s


static func q(s: String) -> String:
	return '"%s"' % s


static func bits(s: String) -> Array:
	return Array(squash(re("[^a-z" + W + "]").sub(s.to_lower(), " ", true)).split(" ", false)).filter(func(w): return w != "the" and w != "a")


static func tune_index(s: String) -> int:
	var k := func(t: String) -> String: return re("[^a-z0-9]").sub(t.to_lower(), "", true)
	for i in TUNES.size():
		if k.call(TUNES[i]) == k.call(s):
			return i
	var n := trim(s)
	if n.is_valid_float() and n.to_float() == floorf(n.to_float()) and n.to_float() >= 1 and n.to_float() <= TUNES.size():
		return int(n.to_float()) - 1
	return -1


## One island from the Islands line: [big] [animal] [in|on] [place]
static func parse_island(item: String) -> Dictionary:
	var t := bits(item)
	var bad := "%s isn't an island the game can draw (animals: %s; places: %s)" % [q(item), ", ".join(ANIMALS), ", ".join(PLACES)]
	var big := false
	var animal := ""
	var prep := ""
	var place := ""
	if t and t[0] == "big":
		big = true
		t.pop_front()
	if t.size() == 1 and t[0] in ["x", "hill"]:
		return {x = true}
	if t and t[0] in ANIMALS:
		animal = t.pop_front()
	if t and t[0] in ["in", "on"]:
		prep = t.pop_front()
	if t and (t[0] in PLACES or t[0] == "hill"):
		place = t.pop_front()
	if t or (not animal and not place) or (prep and not place) or (not animal and prep):
		return {err = bad}
	if place == "hill":
		return {err = "%s: the hill is kept for the X" % q(item)}
	if animal and place == "palm":
		return {err = "%s: an animal can't go on a palm" % q(item)}
	if animal and place == "sand":
		place = ""                       # every island is sand, so "crab on sand" is just the crab
	if animal and place and prep and prep != PREP[place]:
		return {err = '%s can\'t be drawn; write "%s %s %s"' % [q(item), animal, PREP[place], place]}
	var label := " ".join(["big" if big else "", animal, PREP[place] if animal and place else "", place].filter(func(w): return w != ""))
	return {x = false, animal = animal, place = place, big = big, label = label,
		say = "That is a palm tree." if place == "palm" and not animal else "That is the %s%s." % ["big " if big else "", animal if animal else place]}


## Which island an answer names: its whole name ("pig in tub"), or its animal or its place, "big" telling two apart. -1 if none
static func resolve(ans: String, isl: Array, at: String, errs: Array) -> int:
	var a := bits(ans)
	var s := " ".join(a)
	if s in ["x", "hill", "x on hill"]:
		return isl.size() - 1
	for i in isl.size():
		if not isl[i].x and isl[i].label == s:
			return i
	var big := "big" in a
	var nouns := a.filter(func(w): return not w in ["big", "in", "on"])
	var c := range(isl.size()).filter(func(i): return not isl[i].x and nouns.size() > 0 and nouns.all(func(w): return w == isl[i].animal or w == isl[i].place))
	if c.size() > 1:
		c = c.filter(func(i): return isl[i].big == big)
	if c.size() == 1 and (not big or isl[c[0]].big):
		return c[0]
	if c.size() > 1:
		errs.append("%s goes to %s, which could be %s: write one of those" % [at, q(ans), " or ".join(c.map(func(i): return q(isl[i].label)))])
	else:
		errs.append("%s goes to %s, but no island is like that" % [at, q(ans)])
	return -1


static func check_text(text: String, at: String, errs: Array, special: Dictionary, known: Dictionary):
	if not re("[.!]$").search(text):
		errs.append("%s should end with . or !" % at)
	var odd := []
	for ch in re("[A-Za-z0-9.!" + W + "]").sub(text, "", true):
		if not ch in odd:
			odd.append(ch)
	if odd:
		errs.append("%s uses %s: only . and ! are allowed" % [at, " ".join(odd.map(q))])
	if re("[.!][A-Za-z0-9]").search(text):
		errs.append("%s needs a space after . or !" % at)
	var unknown := []
	for tok in text.split(" "):
		var c := re("[^A-Za-z0-9]").sub(tok, "", true).to_lower()
		if c.is_empty() or re("^\\d+$").search(c):
			continue
		if not known.has(c) and not special.has(c) and not c in unknown:
			unknown.append(c)
	if unknown:
		errs.append("%s uses %s, not in the Words list" % [at, ", ".join(unknown.map(q))])
	if size(text) > 60:
		errs.append("%s is too long to fit (%d letters, 60 at most)" % [at, size(text)])


## Read the file. An empty dictionary if it has no voyages at all; otherwise the voyages that can be played and a list of
## what's wrong with it. solved: layouts already worked out, by lay_key(), to save doing it again on a slow TV.
static func parse(text: String, solved := {}) -> Dictionary:
	if not re("(?im)^~s*##+~s*voyage").search(text.replace("\r", "\n")):
		return {}
	var sp := []
	var wd := []
	var vs := []
	var problems := []
	var seas := []
	var sec := ""
	var cur = null
	var sea := ""
	var words := func(s: String) -> Array:
		return Array(re("[,;" + W + "]+").sub(s, " ", true).split(" ", false)).map(func(w): return re("[^a-z0-9]").sub(w.to_lower(), "", true)).filter(func(w): return w != "")
	for raw in re("(?s)<!--.*?-->").sub(text.replace("\r", ""), "", true).split("\n"):
		var line := trim(raw)
		if line.is_empty():
			continue
		var m := re("^##+~s*(.*)$").search(line)
		if m:
			var h := trim(plain(m.get_string(1)))
			cur = null
			if re("(?i)^special~s*words?\\b").search(h):
				sec = "special"
				continue
			if re("(?i)^words?\\b").search(h):
				sec = "words"
				continue
			m = re("(?i)^voyage\\b~s*[:\\-–—]?~s*(.*)$").search(h)
			if m:
				sec = "voyage"
				var title := trim(m.get_string(1))
				cur = {title = title if title else "Voyage %d" % (vs.size() + 1), n = vs.size(), islands = null, clues = [], tune = "", hazards = null, warn = [], sea = sea}
				vs.append(cur)
				continue
			sec = ""
			# "## Sea: name" starts a sea on the chart: every voyage below it is in that sea, until the next one
			m = re("(?i)^seas?\\b~s*[:\\-–—]?~s*(.*)$").search(h)
			if m:
				var n := squash(m.get_string(1))
				if n.is_empty():
					n = "Sea %d" % (seas.size() + 1)
					problems.append('A "## Sea:" line has no name, so its voyages are in %s.' % q(n))
				if size(n) > SEA_MAX:
					problems.append("The sea name %s is too long to fit on the chart (%d letters at most), so it is cut short." % [q(n), SEA_MAX])
					var c := n.left(SEA_MAX + 1)
					var gap := c.rfind(" ")
					n = trim(c.left(gap) if gap > 3 else c.left(SEA_MAX))
				var old := ""
				for o in seas:
					if o.to_lower() == n.to_lower():
						old = o
						break
				if n.to_lower() == SEA0.to_lower():
					n = SEA0
				elif old:
					problems.append("The sea %s is named twice, so its voyages are put together." % q(n))
					n = old
				else:
					seas.append(n)
				sea = n
			continue
		if re("^#(~s|$)").search(line) or sec.is_empty():
			continue
		if sec == "special":
			sp.append_array(words.call(line))
			continue
		if sec == "words":
			wd.append_array(words.call(line))
			continue
		m = re("(?i)^\\**tunes?\\**~s*:~s*(.*)$").search(line)
		if m:
			cur.tune = trim(plain(m.get_string(1)))
			continue
		m = re("(?i)^\\**hazards?\\**~s*:~s*(.*)$").search(line)
		if m:
			cur.hazards = (cur.hazards + "," if cur.hazards else "") + plain(m.get_string(1))
			continue
		if re("(?i)^\\**seas?\\**~s*:").search(line):
			cur.warn.append('the line %s was left out (a sea goes on its own line above its voyages, as "## Sea: name")' % q(clip(line)))
			continue
		m = re("(?i)^\\**islands?\\**~s*:~s*(.*)$").search(line)
		if m:
			cur.islands = (cur.islands + "," if cur.islands else "") + plain(m.get_string(1))
			continue
		m = re("^(?:[-*+•]|\\d+[.)])~s*(.+)$").search(line)
		if m:
			cur.clues.append(trim(plain(m.get_string(1))))
			continue
		cur.warn.append('the line %s was left out (start each clue with "- ")' % q(clip(line)))
	var special := {}
	for w in (sp if sp else ["the", "is", "was", "has", "and", "are"]):
		special[w] = true
	var known := {}
	for w in wd:
		known[w] = true
	if wd.is_empty():
		problems.append('There is no "## Words" list, so every word in the clues is unknown.')
	var out := []
	var seen := {}
	for v in vs:
		var errs := []
		var name := q(v.title)
		if seen.has(v.title.to_lower()):
			errs.append("another voyage has the same name")
		seen[v.title.to_lower()] = true
		var isl := []
		if v.islands == null or trim(v.islands).is_empty():
			errs.append('it has no "Islands:" line')
		else:
			for item in v.islands.replace(";", ",").split(","):
				item = trim(item)
				if item.is_empty():
					continue
				var r := parse_island(item)
				if r.has("err"):
					errs.append(r.err)
				elif not r.x:
					if isl.any(func(o): return o.label == r.label):
						errs.append("the island %s is listed twice" % q(r.label))
					else:
						isl.append(r)
		if isl.size() > 7:
			errs.append("it has %d islands, and 7 is the most that fit" % isl.size())
		isl.append({x = true, animal = "", place = "hill", big = false, label = "X", say = "That is the X on the hill."})
		var X := isl.size() - 1
		if v.clues.is_empty():
			errs.append("it has no clues")
		if v.clues.size() > 5:
			errs.append("it has %d clues, and 5 is the most" % v.clues.size())
		var clues := []
		for ci in v.clues.size():
			var at := "clue %d" % (ci + 1)
			var parts: PackedStringArray = re("~s*(?:→|->|=>|⇒)~s*").sub(v.clues[ci], "\u0001", true).split("\u0001")
			if parts.size() != 2 or parts[1].is_empty() or parts[0].is_empty():
				errs.append('%s needs "→" and then an island' % at)
				continue
			var said := squash(parts[0])
			check_text(said, at, errs, special, known)
			var to := resolve(trim(parts[1]), isl, at, errs)
			var item := "coins"
			for w in said.split(" "):
				w = re("[^a-z]").sub(w.to_lower(), "", true)
				if w in ITEMS:
					item = w
					break
			clues.append({text = said, to = to, item = item, last = ci == v.clues.size() - 1, n = ci})
		for c in clues:
			if c.to < 0:
				continue
			if c.last and c.to != X:
				errs.append("the last clue must go to the X (→ X)")
			if not c.last and c.to == X:
				errs.append("only the last clue can go to the X, not clue %d" % (c.n + 1))
		var tune := -1
		if v.tune:
			tune = tune_index(v.tune)
			if tune < 0:
				v.warn.append("the tune %s isn't one of %s, so the tunes take turns" % [q(v.tune), ", ".join(TUNES)])
		# shark (up to 3), croc (1), kraken (1), or none. Without the line, they build up voyage by voyage.
		var haz = null
		if v.hazards != null:
			haz = [0, 0, 0]
			for s in v.hazards.split(","):
				s = trim(s.to_lower())
				if s in ["", "none", "no hazards"]:
					continue
				var k: int = {shark = 0, sharks = 0, croc = 1, crocs = 1, crocodile = 1, kraken = 2, krakens = 2}.get(s, -1)
				if k < 0:
					v.warn.append("the hazard %s isn't one the game knows (shark, croc, kraken), so it's left out" % q(s))
				elif haz[k] >= [3, 1, 1][k]:
					v.warn.append("only %s on one sea, so the extra one is left out" % ["3 sharks fit", "1 croc fits", "1 kraken fits"][k])
				else:
					haz[k] += 1
		for w in v.warn:
			problems.append("%s: %s." % [name, w])
		if errs:
			problems.append("%s is left out: %s." % [name, "; ".join(errs)])
			continue
		var V := {title = v.title, n = v.n, islands = isl, clues = clues, tune = tune, haz = haz, sea = v.sea if v.sea else SEA0}
		var id := lay_key(V)
		V.L = solved[id] if solved.has(id) else layout(V)
		if V.L.is_empty():
			problems.append("%s is left out: its islands don't fit on the sea. Use fewer or smaller islands." % name)
			continue
		out.append(V)
	# the seas on the chart, in order: voyages before any "## Sea:" line go in the first one
	var on_chart := []
	for s in [SEA0] + seas:
		var ks := range(out.size()).filter(func(k): return out[k].sea == s)
		if ks:
			on_chart.append({name = s, ks = ks})
		elif s != SEA0:
			problems.append("The sea %s has no voyages that can be played, so it isn't on the chart." % q(s))
	return {voyages = out, problems = problems, special = special, words = known, total = vs.size(), seas = on_chart}


# ---------------------------------------------------------------- where everything goes: the same every time for a voyage's name

static func hash_of(s: String) -> int:
	var h := 2166136261
	for i in s.length():
		var c := s.unicode_at(i)
		for u in ([c] if c < 0x10000 else [0xD800 + ((c - 0x10000) >> 10), 0xDC00 + ((c - 0x10000) & 1023)]):
			h = ((h ^ u) * 16777619) & 0xFFFFFFFF
	return h


## The random numbers, 0 to 1. The same voyage must always give the same sea, so these can't be Godot's own
class Dice:
	var x: int

	func _init(s: int):
		x = s % 2147483646 + 1

	func roll() -> float:
		x = x * 16807 % 2147483647
		return x / 2147483647.0

	func pick(a: Array):
		return a[int(roll() * a.size())]


static func tray_left(n: int) -> int:
	return 1590 - (n * 80 + (n - 1) * 10 + 24)


static func width(o: Dictionary) -> int:
	if o.x or o.get("decoy", false):
		return 2
	return mini(3, (2 if o.place in ["tub", "mud", "hut"] else 1) + int(o.big))


static func lay_key(v: Dictionary) -> String:
	return JSON.stringify([v.title, v.haz if v.haz else v.n, v.islands.map(func(o): return o.label), v.clues.map(func(c): return c.to)]).md5_text()


## Later voyages get more company. If it doesn't all fit, a shark goes first, then the kraken, then the rest.
static func layout(v: Dictionary) -> Dictionary:
	var want: Array = v.haz if v.haz != null else ([1, 0, 0] if v.n == 0 else ([1, 1, 0] if v.n == 1 else ([2, 1, 0] if v.n < 5 else [2, 1, 1])))
	var tries := []
	for t in [want, [mini(want[0], 1), want[1], want[2]], [want[0], want[1], 0], [mini(want[0], 1), want[1], 0], [mini(want[0], 1), 0, 0], [0, 0, 0]]:
		if not t in tries:
			tries.append(t)
	var from := hash_of(v.title)
	for h in tries:
		for gap in [2, 1]:           # two squares of sea between islands when they fit, one otherwise
			for t in (60 if gap == 2 else 150):
				var L := _try(v, Dice.new(from + t * 7919), h[0], h[1], h[2], gap)
				if L:
					return L
	return {}


static func _try(v: Dictionary, r: Dice, sharks_n: int, crocs: int, krakens: int, gap: int) -> Dictionary:
	var edge := tray_left(v.clues.size()) - 8
	# what's under the tray, and what's near the start: 1, 2 and 3 squares off
	var tray := PackedByteArray()
	tray.resize(COLS * ROWS)
	var near := PackedByteArray()
	near.resize(COLS * ROWS)
	near.fill(9)
	for i in COLS:
		tray[i] = int(OX + (i + 1) * T > edge)
		for j in ROWS:
			for d in [3, 2, 1]:
				if absi(i - START.x) <= d + 1 and absi(j - START.y) <= d:
					near[j * COLS + i] = d
	var isl := []
	for o in v.islands:
		isl.append(o.merged({t = [], cloud = o.x}))
	# two decoys: plain islands under the same clouds, so the clouds don't give the X away
	for d in 2:
		var pl := "palm" if r.roll() < 0.5 else "rocks"
		isl.append({x = false, decoy = true, cloud = true, animal = "", place = pl, big = false, label = "decoy", t = [], say = "That is a palm tree." if pl == "palm" else "That is a rock."})
	var order := _shuffle(range(isl.size()).filter(func(k): return isl[k].cloud), r)
	for w in [3, 2, 1]:
		for k in isl.size():
			if not isl[k].cloud and width(isl[k]) == w:
				order.append(k)
	var land := PackedByteArray()        # what has an island on it
	land.resize(COLS * ROWS)
	var full := PackedByteArray()        # what's too close to one for another
	full.resize(COLS * ROWS)
	var clouds := []
	for k in order:
		var o: Dictionary = isl[k]
		var w := width(o)
		var c := []
		for j in ROWS:
			for i in COLS - w + 1:
				if o.cloud:
					# a cloud reaches up into the square above, so it keeps off the edges and out from under the tray
					if j < 1 or j > ROWS - 2 or i < 1 or i + w > COLS - 1 or (j <= 1 and OX + (i + w) * T > edge):
						continue
					if clouds.any(func(p): return absi(p.x - i) + absi(p.y - j) < 6):
						continue
				var ok := true
				for a in w:
					var at := j * COLS + i + a
					if full[at] or near[at] <= 1 or tray[at]:
						ok = false
						break
				if ok:
					c.append(Vector2i(i, j))
		if c.is_empty():
			return {}
		var p: Vector2i = r.pick(c)
		if o.cloud:
			clouds.append(p)
		for a in w:
			o.t.append(p + Vector2i(a, 0))
			land[p.y * COLS + p.x + a] = 1
		_mark(full, p, w, gap)
	var shoal := []
	var clear := PackedByteArray()       # 1 where there's no land or shoal within a square
	var again := func():
		clear.resize(COLS * ROWS)
		clear.fill(1)
		for j in ROWS:
			for i in COLS:
				if land[j * COLS + i]:
					for b in range(maxi(0, j - 1), mini(ROWS, j + 2)):
						for a in range(maxi(0, i - 1), mini(COLS, i + 2)):
							clear[b * COLS + a] = 0
	again.call()
	if r.roll() < 0.6:
		var c := []
		for j in ROWS:
			for i in COLS:
				var at := j * COLS + i
				if clear[at] and near[at] > 2 and not tray[at]:
					c.append(Vector2i(i, j))
		if c:
			var s: Vector2i = r.pick(c)
			shoal.append(s)
			land[s.y * COLS + s.x] = 1
			again.call()
	# hazards stay off every square next to a clue's island
	var good := PackedByteArray()
	good.resize(COLS * ROWS)
	for at in COLS * ROWS:
		good[at] = int(not land[at] and near[at] > 1 and not tray[at])
	for c in v.clues:
		for p in isl[c.to].t:
			for d in N4:
				var n: Vector2i = p + d
				if n.x >= 0 and n.y >= 0 and n.x < COLS and n.y < ROWS:
					good[n.y * COLS + n.x] = 0
	for go in 60:
		var hz := PackedByteArray()
		hz.resize(COLS * ROWS)
		var ring := PackedByteArray()
		ring.resize(COLS * ROWS)
		var sharks := []
		var croc = null
		var kraken = null
		if krakens:                      # a 2 x 2 patch of open sea, with nothing else right beside it
			var c := []
			for j in range(1, ROWS - 1):
				for i in COLS - 1:
					var ok := true
					for q in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i, j + 1), Vector2i(i + 1, j + 1)]:
						var at: int = q.y * COLS + q.x
						if not good[at] or not clear[at] or tray[at - COLS]:
							ok = false
							break
					if ok:
						c.append(Vector2i(i, j))
			if c.is_empty():
				continue
			kraken = r.pick(c)
			_mark(ring, kraken, 2, 1, 2)
			for q in [0, 1, COLS, COLS + 1]:
				hz[kraken.y * COLS + kraken.x + q] = 1
				ring[kraken.y * COLS + kraken.x + q] = 0
		var fail := false
		for s in sharks_n:               # the longest lane that fits, 6 squares down to 3, running across the sea
			var lane := []
			for try_ in 80:
				var long := 6 - try_ / 20
				var i0 := int(r.roll() * (COLS - long + 1))
				var j0 := int(r.roll() * ROWS)
				if sharks.any(func(o): return o[0].y == j0):
					continue
				var l := []
				for a in long:
					var at := j0 * COLS + i0 + a
					if not good[at] or hz[at] or ring[at]:
						break
					l.append(Vector2i(i0 + a, j0))
				if l.size() == long:
					lane = l
					break
			if lane.is_empty():
				fail = true
				break
			for p in lane:
				hz[p.y * COLS + p.x] = 1
			sharks.append(lane)
		if fail:
			continue
		if crocs:
			var c := []
			for j in ROWS:
				for i in COLS:
					var at := j * COLS + i
					if good[at] and clear[at] and not ring[at] and not hz[at] and not (i > 0 and hz[at - 1]) and not (i < COLS - 1 and hz[at + 1]) \
							and not (j > 0 and hz[at - COLS]) and not (j < ROWS - 1 and hz[at + COLS]):
						c.append(Vector2i(i, j))
			if c.is_empty():
				continue
			croc = r.pick(c)
			hz[croc.y * COLS + croc.x] = 1
		# every island must still be reachable by sea, going round the hazards
		var seen := PackedByteArray()
		seen.resize(COLS * ROWS)
		seen[START.y * COLS + START.x] = 1
		var todo := [START]
		while todo:
			var p: Vector2i = todo.pop_back()
			for d in N4:
				var n: Vector2i = p + d
				if n.x < 0 or n.y < 0 or n.x >= COLS or n.y >= ROWS:
					continue
				var at := n.y * COLS + n.x
				if not land[at] and not hz[at] and not seen[at]:
					seen[at] = 1
					todo.append(n)
		if isl.all(func(o): return o.t.any(func(p): return N4.any(func(d):
				var n: Vector2i = p + d
				return n.x >= 0 and n.y >= 0 and n.x < COLS and n.y < ROWS and seen[n.y * COLS + n.x]))):
			return {isl = isl, shoal = shoal, start = START, sharks = sharks, croc = croc, kraken = kraken}
	return {}


## Marks a block w wide and h high at p, and everything within gap of it
static func _mark(on: PackedByteArray, p: Vector2i, w: int, gap: int, h := 1):
	for b in range(maxi(0, p.y - gap), mini(ROWS, p.y + h + gap)):
		for a in range(maxi(0, p.x - gap), mini(COLS, p.x + w + gap)):
			on[b * COLS + a] = 1


## The three clouded islands in the order JavaScript's sort leaves them in when it's told to compare at random: each is put
## in its place among those before it by halving
static func _shuffle(a: Array, r: Dice) -> Array:
	for i in range(1, a.size()):
		var lo := 0
		var hi := i
		while lo < hi:
			var mid := lo + ((hi - lo) >> 1)
			if r.roll() - 0.5 < 0.0:
				hi = mid
			else:
				lo = mid + 1
		a.insert(lo, a.pop_at(i))
	return a


# ---------------------------------------------------------------- the sounds in a word

const PAIRS := ["sh", "ch", "th", "ck", "sm", "ng"]


## Pairs like "ck" and double letters such as "ll" stay together
static func groups(w: String) -> Array:
	var o := []
	var i := 0
	while i < w.length():
		var two := w.substr(i, 2).to_lower()
		if two.length() == 2 and (two in PAIRS or two[0] == two[1]):
			o.append(w.substr(i, 2))
			i += 2
		else:
			o.append(w[i])
			i += 1
	return o


## A clue as its sentences, each a list of words: {word, punct, low, kind, gs}. kind is sound, whole or special.
static func words_of(text: String, special: Dictionary) -> Array:
	var out := []
	var sents := re("[^.!]+[.!]*").search_all(trim(text)).map(func(m): return m.get_string())
	for s in (sents if sents else [text]):
		var row := []
		for raw in squash(s).split(" ", false):
			var m := re("^(.*?)([.!]*)$").search(raw)
			var word := m.get_string(1)
			var low := word.to_lower()
			var kind := "special" if special.has(low) else ("whole" if low == "x" else ("sound" if re("(?i)^[a-z]+$").search(word) else "whole"))
			row.append({word = word, punct = m.get_string(2), low = low, kind = kind, gs = groups(word) if kind == "sound" else [word]})
		out.append(row)
	return out
