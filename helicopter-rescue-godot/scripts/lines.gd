extends RefCounted
## Every line the game speaks. A parent records these (see "Speech" in
## README.md), and a recording is found by its words, so changing one here means recording it again.
## %s is an animal's name, or what's flying.

const Animals := preload("res://scripts/animal_facts.gd")
const Hazard := preload("res://scripts/hazard.gd")

const PLAY := "Play"
const MUSIC_ON := "Music on"
const MUSIC_OFF := "Music off"
const FLY := "Fly the helicopter with the arrows: left and right, up and down. Find the animals that need help!"
const FLY_TAP := "Tap where you want to fly! Find the animals that need help!"      # the TAP ones are for a finger
const MORE := "More animals need help! Off we go!"
const HELP := "The %s needs help!"
const PRESS := "Press OK!"
const PRESS_TAP := "Tap the animal!"
const LEFT := "Get a bit closer! The %s is that way, to the left."
const RIGHT := "Get a bit closer! The %s is that way, to the right."
const CLOSER := "Get a bit closer!"
const GOT_FIRST := "You've got the %s! Now fly to the shelter!"
const GOT := "Got the %s! Fly to the shelter!"
const SHELTER := "Fly to the shelter!"
const SHELTER_NAG := "Fly right, to the shelter!"
const FLY_NAG := "Use the arrows to fly to the %s. Then press OK!"
const FLY_NAG_TAP := "Tap the animal to fly there. Then tap it again!"
const LOOK_OUT := "Look out!"
const LOOK_OUT_FOR := "Look out! %s!"
const SANTA := "Look out! Here comes Santa!"
const HO := "Ho ho ho!"
const SANTA_DODGED := "Ho ho ho! Good dodging!"
const SANTA_BUMP := "Whoops! Ho ho ho! Santa dropped a present!"
const HOLD_ON := "Whoa! Hold on tight, %s!"
const BUMPS := ["Whoops! Dizzy helicopter!", "Whoopsie! Round and round!", "Bonk! Silly old %s!"]
const DODGED := ["Good dodging!", "Good dodging! Whoosh!", "Nice flying!"]
const SAVED := "You saved the %s! Hooray!"
const PARTY := "You saved all the animals! Hooray! You are a super pilot!"

static var _instead := {}


## All of them, spelled out
static func every() -> Array:
	var out := [PLAY, MUSIC_ON, MUSIC_OFF, FLY, MORE, PRESS, CLOSER, SHELTER, SHELTER_NAG, LOOK_OUT, SANTA, HO, SANTA_DODGED, SANTA_BUMP, BUMPS[0], BUMPS[1], PARTY, FLY_TAP, PRESS_TAP, FLY_NAG_TAP] + DODGED
	var names := {}
	for id in Animals.WHO:
		names[Animals.WHO[id].name] = 1
	for t in [HELP, LEFT, RIGHT, GOT_FIRST, GOT, FLY_NAG, HOLD_ON, SAVED]:
		for n in names:
			out.append(t % n)
	for k in Hazard.ALL:
		if k != "santa":
			out.append(LOOK_OUT_FOR % Hazard.ALL[k].name)
			out.append(BUMPS[2] % Hazard.ALL[k].sn)
	return out


## A line that says nearly the same, for when this one isn't recorded but others are: better that than another voice.
## Some of the longer lines are listed for the recorder as optional, and these take their place.
static func stand_ins(text: String) -> Array:
	if _instead.is_empty():
		var names := {}
		for id in Animals.WHO:
			names[Animals.WHO[id].name] = 1
		for n in names:
			_instead[GOT_FIRST % n] = [GOT % n]
			_instead[LEFT % n] = [CLOSER]
			_instead[RIGHT % n] = [CLOSER]
			_instead[FLY_NAG % n] = [HELP % n]       # and "Press OK!" once it's over the animal: see game.gd
		for k in Hazard.ALL:
			_instead[BUMPS[2] % Hazard.ALL[k].sn] = [BUMPS[0], BUMPS[1]]
	var l: Array = _instead.get(text, []).duplicate()
	l.shuffle()
	return l
