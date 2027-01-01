extends RefCounted
## Every line the game speaks. A parent records these (see "Speech" in README.md), and a
## recording is found by its words, so changing one here means recording it again.

const Board := preload("res://scripts/board.gd")
const Looks := preload("res://scripts/looks.gd")

# the start of a map: some of these, one after another
const NEXT := "Next builder!"
const DRIVE := "Drive the bulldozer to the house!"
const ROCKS := "Go around the rocks."
const FALL := "Don't fall in %s!"
const FALLS := ["the water", "the holes", "the water or the holes"]
const WAKE := "Don't wake the sleeping %s!"
const WAKES := ["dragon", "lion", "dragon or lion"]
const PUSH := "Push the round boulders!"
const SHEEP := "Honk the horn to shoo the sheep!"
const HOLES := "Try the rabbit holes!"
const BUBBLES := "Grab the golden bubbles to help you!"
const FIND := "Find %s"
const THEN := "Then find %s"
const FINDS := {Board.WATER: "the bridge to cross the river.", Board.ROCK: "the hammer to smash the rock wall.",
	Board.PIT: "the dirt to fill the ditch.", Board.GATE: "the key to open the gate."}
const NAG := "Use the arrows to drive the bulldozer to the house."
const NAG_TAP := "Tap the ground to drive the bulldozer to the house."      # the TAP ones are for a finger
# power-ups
const GOT := {bridge = "A bridge! Now you can cross the water.", dirt = "A pile of dirt! Now you can fill a hole.",
	hammer = "A big hammer! Now you can smash a rock.", hat = "An extra hard hat!", key = "A key! Now you can open the gate."}
# the end of a turn
const WIN := "Hooray! You did it!"
const HAVE := "You have %d %s."
const AGAIN := "Press OK for a new road."
const AGAIN_TAP := "Tap for a new road."
const TRY := ["Great try, builder!", "That's your turn.", "Next builder, press OK."]
const TRY_TAP := ["Great try, builder!", "That's your turn.", "Next builder, tap to play."]
# gems
const GIFT := "%d gems! You got %s!"
const WOW := "Wow! %d gems!"
const WOW_ANY := "Wow! So many gems!"    # only if recorded, for a total that isn't
const NEED := "Collect %d gems for %s."
# menus
const MODES := ["Easy", "Hard. You need the power-ups!"]
const MUSIC_ON := "Music on"
const MUSIC_OFF := "Music off"
const GARAGE := "Garage"
const WELCOME := "The garage! Choose how your bulldozer looks."
const HELLO := "Hello, builder! Let's build a road!"


static func have(n: int) -> String:
	return HAVE % [n, "gem" if n == 1 else "gems"]


## Numbers that make up a total, as separate recordings: 47 is "40" and "7"
static func count(n: int) -> Array:
	if n <= 0 or n > 199:
		return []
	var out := []
	if n >= 100:
		out.append("100")
		n -= 100
	if n > 20 and n % 10:
		return out + [str(n / 10 * 10), str(n % 10)]
	if n:
		out.append(str(n))
	return out


## What to record, the most heard first
static func every() -> Array:
	var out := [DRIVE, WIN, AGAIN, SHEEP, BUBBLES, PUSH, ROCKS, HOLES]
	for f in FALLS:
		out.append(FALL % f)
	for w in WAKES:
		out.append(WAKE % w)
	out.append_array(GOT.values())
	out.append_array(TRY + [NEXT, NAG])
	for f in FINDS.values():
		out.append(FIND % f)
	for f in FINDS.values():
		out.append(THEN % f)
	out.append_array([Board.SIZES[0].name, Board.SIZES[1].name] + MODES + [GARAGE, MUSIC_ON, MUSIC_OFF, WELCOME])
	for i in Looks.UNLOCK.size():
		out.append(GIFT % [(i + 1) * 10, Looks.ALL[Looks.UNLOCK[i][0]][Looks.UNLOCK[i][1]][1]])
	for r in Looks.ROWS:
		out.append(r[1] + ".")
	for r in Looks.ROWS:
		for one in Looks.ALL[r[0]]:
			if not out.has(one[0]) and not out.has(one[0] + "."):
				out.append(one[0])
	for i in Looks.UNLOCK.size():
		out.append(NEED % [(i + 1) * 10, Looks.ALL[Looks.UNLOCK[i][0]][Looks.UNLOCK[i][1]][1]])
	out.append_array([AGAIN_TAP, TRY_TAP[2], NAG_TAP])
	return out


## Only to say how many gems there are. Without them that's left out, as the number is on the screen.
static func optional() -> Array:
	var out := [WOW_ANY, "You have", "gems", "gem"]
	for i in 20:
		out.append(str(i + 1))
	for i in range(30, 101, 10):
		out.append(str(i))
	return out
