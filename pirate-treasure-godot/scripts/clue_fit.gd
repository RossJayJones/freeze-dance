extends RefCounted
## Where each word of a clue goes, as the first version set them, which test/page.gd checks: in Andika, one line at 82 if it fits; otherwise a line for
## each sentence, from 80 down to 58; and if even that's too big, the map grows a little taller, so that the words never get
## any smaller. Everything is in the stage's pixels.

const WIDE := 1190.0
const HIGH := 204.0
const TOP := 11.0                        # keep this clear of the map's torn edges
const BOTTOM := 15.0
const EDGE := 5.0


## How wide some text is at a size of 100
static func wide(font: Font, t: String) -> float:
	return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100.0


## rows is levels.gd's words_of(). Gives {size, grow, two, words: [{at (Rect2 of its card), gs: [x of each group], punct (x), base (y of the letters' line)}]}
static func fit(rows: Array, font: Font) -> Dictionary:
	var all := []
	for r in rows.size():
		for w in rows[r]:
			var m := []
			var sum := 0.0
			for g in w.gs:
				m.append(sum)
				sum += wide(font, g)
			all.append({row = r, w = sum, gs = m, p = wide(font, w.punct) if w.punct else -1.0})
	var one := _lay(all, 82.0, false, 0.0)
	if one:
		return one
	for s in range(80, 57, -2):
		var o := _lay(all, s, true, 0.0)
		if o:
			return o
	for g in range(10, 81, 10):
		var o := _lay(all, 58.0, true, g)
		if o:
			return o
	return _lay(all, 58.0, true, 80.0, true)


static func _lay(all: Array, s: float, two: bool, grow: float, anyway := false) -> Dictionary:
	var lines := [[]]
	var x := 0.0
	var row := 0
	for w in all:
		var full: float = w.w * s + 0.38 * s + 2 * EDGE + (maxf(0.0, w.p * s - 0.3 * s) if w.p >= 0 else 0.0)
		if two and (w.row != row or (x + full > WIDE + 0.5 and lines[-1])):
			lines.append([])
			x = 0.0
		row = w.row
		if x + full > WIDE + 1 and not anyway:
			return {}
		lines[-1].append([w, x, full])
		x += full
	var h := (1.0 + (0.12 if two else 0.24)) * s + 2 * EDGE
	var space := HIGH + grow
	var top := (space - h * lines.size()) / 2
	# in whole pixels, as the browser measures
	if (roundf(top) < TOP or roundf(top + h * (lines.size() - 1)) + roundf(h) > space - BOTTOM) and not anyway:
		return {}
	var out := {size = s, grow = grow, two = two, words = []}
	for l in lines.size():
		var end: float = lines[l][-1][1] + lines[l][-1][2]
		var x0 := (WIDE - end) / 2
		for c in lines[l]:
			var w: Dictionary = c[0]
			var card := Rect2(x0 + c[1] + 0.04 * s, top + l * h, w.w * s + 0.3 * s + 2 * EDGE, h)
			var from := card.position.x + EDGE + 0.15 * s
			out.words.append({at = card, gs = w.gs.map(func(g): return from + g * s),
				punct = card.end.x + 0.04 * s - 0.3 * s if w.p >= 0 else 0.0, mid = card.position.y + EDGE + (0.0 if two else 0.07) * s + s / 2})
	return out
