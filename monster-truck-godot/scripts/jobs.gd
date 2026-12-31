extends RefCounted
## The stunt jobs, in the order they come. This is the list to edit: see "Adding a job" in README.md.
##
## Each job is the sentence, then the thing it means, then the wrong things that stand near it. A thing is a shape from
## stuff.gd, with "in" or "on" and a second shape if it sits in or on something: "frog in mud". "little" makes it small.
## How a sentence begins says what happens: "Hit" sends the thing flying or flattens it, and "Get" gives it a ride on the truck.
##
## Every letter in a word is sounded by itself, so leave out words with sh, ch, th, ck, ng and the like. "the" is the one
## exception. End with a full stop or an exclamation mark. Start short, and finish on an easy one.

const JOBS := [
	["Hit the drum.", "drum", ["tub"]],
	["Get the ham.", "ham", ["hat"]],
	["Get the nuts.", "nuts", ["nut"]],
	["Hit the red van.", "red van", ["blue van"]],
	["Hit the big red bus.", "red bus", ["green bus", "little red bus"]],
	["Get the frog in the mud.", "frog in mud", ["frog on box"]],
	["Get the pig in the tub.", "pig in tub", ["pig on box", "hen in tub"]],
	["Hit the pins!", "pins", ["tins"]]]

## Words with a sound that has no recording of its own. They're read by sight, so help says the whole word.
const BY_SIGHT := ["the"]


## A sentence's words without their full stops, in small letters
static func words(line: String) -> PackedStringArray:
	return line.to_lower().replace(".", "").replace("!", "").split(" ", false)


## The line that says it as praise
static func praise(line: String) -> String:
	return line + " You did it!"
