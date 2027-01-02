extends RefCounted
## The calls, in the order they come in the first game. After that they're shuffled. This is the list to edit: see "Adding a call"
## in README.md. A game goes through all of them once.
##
## vehicle   who can help: a name from VEHICLES
## say       what's wrong, as the phone says it. A recording of these words is the parent's own clip for this call
## yes       said when the right vehicle is picked
## place     what's at the end of the road: a name from PLACES in plan.gd. The picture of the call is taken of it
## rescue    what happens there: a name from RESCUES in drive.gd
## done      the cheer

const CALLS := [
	{vehicle = "fire", say = "Oh no! The house is on fire!", yes = "Yes! Here comes the fire engine!",
		place = "burning_house", rescue = "hose", done = "Hooray! The fire is out! Well done!"},
	{vehicle = "ambulance", say = "Ouch! Somebody hurt their knee!", yes = "Yes! Here comes the ambulance!",
		place = "playground", rescue = "plaster", done = "Hooray! The knee is all better! Well done!"},
	{vehicle = "police", say = "Uh oh! A dog is running on the road!", yes = "Yes! Here comes the police car!",
		place = "loose_dog", rescue = "fetch", done = "Hooray! The dog is safe! Well done!"},
	{vehicle = "fire", say = "Oh no! A cat is stuck up a tree!", yes = "Yes! Here comes the fire engine!",
		place = "tall_tree", rescue = "ladder", done = "Hooray! The cat is down! Well done!"},
	{vehicle = "ambulance", say = "Oh dear! Grandpa feels sick!", yes = "Yes! Here comes the ambulance!",
		place = "cottage", rescue = "care", done = "Hooray! Grandpa feels better! Well done!"}]

## Who can be picked, from left to right. What they look like is in draw/vehicles.gd
const VEHICLES := ["fire", "ambulance", "police"]
## The two children. They take turns, a call each: see `turn` in game.gd
const CHILDREN := [{name = "duck", say = "Duck's turn!", sound = "quack"}, {name = "frog", say = "Frog's turn!", sound = "ribbit"}]


## The calls for a game. The first is as they're listed; later ones are shuffled, never with the same vehicle twice in a row
static func deal(first: bool, last := "") -> Array:
	var o := CALLS.duplicate()
	if first:
		return o
	for tries in 200:
		o.shuffle()
		if o[0].vehicle != last and range(1, o.size()).all(func(i): return o[i].vehicle != o[i - 1].vehicle):
			break
	return o
