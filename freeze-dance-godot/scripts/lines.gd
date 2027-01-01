extends RefCounted
## Every line the game speaks. A parent records these (see "Speech" in README.md), and a recording is found by its words, so
## changing one here means recording it again.

const Dancers := preload("res://scripts/who.gd")
const Moves := preload("res://scripts/moves.gd")

const WHAT := "What shall we play?"
const MODES := ["Freeze dance!", "I am the DJ!", "Exercise!"]
const PARTY := "Party tunes!"
const OURS := "Our music!"
const ADD := "Grown-ups: press OK to add music."
const ADD_TAP := "Grown-ups: tap again to add music."      # for a finger
const PRAISE := ["Great job!", "Well done!", "Super!", "Brilliant!"]
const NEXT := "Next: %s!"
const BOW := "You did it! Take a bow!"
const NIGHT := "Good night, %s!"
const PHEW := "Phew! Rest time, %s!"
const COUNT := ["One!", "Two!", "Three!", "Four!", "Five!", "Six!", "Seven!", "Eight!", "Nine!", "Ten!"]


static func who(id: String) -> String:
	return Dancers.WHO[id].name + "!"


static func exercise(e: Dictionary) -> String:
	return e.say + "!"


static func after_that(e: Dictionary) -> String:
	return NEXT % (e.say[0].to_lower() + e.say.substr(1))


## All of them, spelled out
static func every() -> Array:
	var out := [WHAT, PARTY, OURS, ADD, ADD_TAP, BOW] + MODES + PRAISE + COUNT
	for m in Moves.DANCES + Moves.STATUES:
		out.append(m.say)
	for i in Moves.EXERCISES.size():
		out.append(exercise(Moves.EXERCISES[i]))
		if i:
			out.append(after_that(Moves.EXERCISES[i]))
	for id in Dancers.ORDER:
		out.append(who(id))
		out.append(NIGHT % Dancers.WHO[id].name)
		out.append(PHEW % Dancers.WHO[id].name)
	return out


## The ones that must land on the beat, or the moment the music stops. The TV's voice is slow to start, so it says these
## into files ahead of time (speech.gd).
static func quick() -> Array:
	return Moves.STATUES.map(func(m): return m.say) + COUNT + Moves.DANCES.map(func(m): return m.say)
