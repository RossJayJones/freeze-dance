extends RefCounted
## The calls, in the order they come. This is the list to edit: see "Adding a call" in README.md.
##
## picture   the big picture of what's wrong: call_<picture>.svg in art/pics, 1000 x 600
## vehicle   who can help: a name from VEHICLES
## say       what's wrong, as the phone says it. A recording of these words is the parent's own clip for this call
## yes       said when the right vehicle is picked
## place     what stands at the end of the road: a name from PLACES in town.gd
## rescue    what the vehicle does there: a name from RESCUES in town.gd
## done      the cheer

const CALLS := [
	{picture = "house_fire", vehicle = "fire", say = "Oh no! The house is on fire!", yes = "Yes! Here comes the fire engine!",
		place = "burning_house", rescue = "hose", done = "Hooray! The fire is out! Well done!"}]

## Who can be picked, from left to right. What they look like is in truck.gd
const VEHICLES := ["fire", "ambulance", "police"]
