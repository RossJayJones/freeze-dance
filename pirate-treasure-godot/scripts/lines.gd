extends RefCounted
## Every line the game speaks. A parent records these (see "Speech" in README.md), and a recording is found by its words,
## so changing one here means recording it again. Where the first version said two sentences in one go, they're two lines
## here, said one after the other, so that there are fewer to record.
##
## The clues themselves are never read out, and aren't in here.

const Shop := preload("res://scripts/shop_list.gd")

const READ := "Read the clue!"
const FOLLOW := "Follow the clues to find the treasure!"
const GOOD := "Good reading!"
const FOUND := {pot = "A pot!", cup = "A cup!", bag = "A bag!", box = "A box!", coins = "Gold coins!"}
const LOOK := "Look! The treasure island!"
const HOORAY := "You found the treasure! Hooray!"
const AGAIN := "Read the clue again!"
const WHOA := "Whoa! Watch out for the %s!"
const FLAG := "Hooray! A flag for your island!"
const NEXT := "Press OK to sail to the next island!"
const NEXT_TAP := "Tap the island to sail to it!"
const PICK := "Pick an island! Press OK to sail!"
const PICK_TAP := "Tap an island to sail!"
const SAIL := "Press OK to sail!"
const SAIL_TAP := "Tap Play to sail!"
const SHIP := "My ship!"
const SHOP := "Your ship! Pick a sail, a flag and paint."
const ROWS := {sail = "Sails!", flag = "Flags!", hull = "Paint!"}
const NICE := "Looking good!"
const HAS := "Your ship has it on!"
const PRICE := "%s. %d coins."
const GOT := "You got the %s!"
const NEEDS := "That needs %d coins."
const HAVE := "You have %d."
const MORE := "Find more treasure!"

## How a letter sound is written for the machine's voice, for when there's no recording of it. Pairs and double letters
## are one sound.
const SOUNDS := {a = "ah", b = "buh", c = "kuh", d = "duh", e = "eh", f = "fff", g = "guh", h = "huh", i = "ih", j = "juh", k = "kuh", l = "lll", m = "mmm", n = "nnn", o = "aw", p = "puh", q = "kwuh", r = "rrr", s = "sss", t = "tuh", u = "uh", v = "vvv", w = "wuh", x = "ks", y = "yuh", z = "zzz",
	sh = "shh", ch = "chuh", th = "thh", ck = "kuh", sm = "smm", ng = "ng", ll = "lll", ss = "sss", ff = "fff", zz = "zzz"}
## Letters that are known by name
const WHOLE := {x = "ex"}


## Which of the 26 recorded letter sounds make up a group, or nothing if they can't
static func letters(group: String) -> Array:
	var g := group.to_lower()
	if g == "ck":
		return ["k"]
	if g == "sm":
		return ["s", "m"]
	if g.length() == 1 and g >= "a" and g <= "z":
		return [g]
	if g.length() == 2 and g[0] == g[1]:
		return [g[0]]
	return []


## Whether a line may simply be left out when other lines are recorded and it isn't
static func spare(text: String) -> bool:
	return text.begins_with("You have ")


## All the lines for the voyages in L (levels.gd's parse), the most heard first
static func every(L: Dictionary) -> Array:
	var out := [READ, GOOD, FOUND.pot, FOUND.cup, FOUND.bag, FOLLOW, LOOK, HOORAY, AGAIN, FLAG, NEXT, PICK, SAIL]
	for k in ["shark", "crocodile", "kraken"]:
		out.append(WHOA % k)
	# the words of the clues, by how often they're there
	var count := {}
	var say := {}
	for v in L.voyages:
		for c in v.clues:
			for row in load("res://scripts/levels.gd").words_of(c.text, L.special):
				for w in row:
					if w.word:
						var s: String = WHOLE.get(w.low, w.low)
						count[s] = count.get(s, 0) + 1
		for i in v.L.isl:                  # with the ones that turn up from under the clouds
			say[i.say] = 1
	var words := count.keys()
	words.sort_custom(func(a, b): return count[a] > count[b] or (count[a] == count[b] and a < b))
	out += words
	for w in L.words.keys() + L.special.keys():
		var s: String = WHOLE.get(w, w)
		if not s in out:
			out.append(s)
	out += say.keys()
	if L.seas.size() > 1:
		for s in L.seas:
			out.append(s.name + "!")
	out += [SHIP, SHOP, ROWS.flag, ROWS.hull, ROWS.sail, NICE]
	for r in Shop.ROWS:
		for id in Shop.ITEMS[r]:
			var it: Array = Shop.ITEMS[r][id]
			if it[1]:
				out.append(PRICE % it)
	for r in Shop.ROWS:
		for id in Shop.ITEMS[r]:
			out.append(Shop.ITEMS[r][id][0] + "!")
	var costs := {}
	for r in Shop.ROWS:
		for id in Shop.ITEMS[r]:
			var it: Array = Shop.ITEMS[r][id]
			if it[1]:
				out.append(GOT % it[0].to_lower())
				costs[it[1]] = 1
	out.append(MORE)
	var c := costs.keys()
	c.sort()
	for n in c:
		out.append(NEEDS % n)
	out += [HAS, FOUND.box, FOUND.coins, SAIL_TAP, PICK_TAP, NEXT_TAP]
	for n in 20:
		out.append(HAVE % n)
	for g in ["sh", "ch", "th", "ng"]:
		out.append(SOUNDS[g])
	return out
