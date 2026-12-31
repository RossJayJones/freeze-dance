extends RefCounted
## What the game needs to know about the animals while it runs. The drawing is in animals.gd, which only the baking needs:
## compiling that much code is a good part of what the TV does at the start.

## the parts of an animal that move (its bones)
const BODY := 0
const PAW := 1
const EYES := 2
const PUPILS := 3
const WORRY := 4
const JOY := 5
const HEAD := 6
# and more, for those in REDRAWN
const TAIL := 7
const EAR_L := 8
const EAR_R := 9
const PAW_L := 10
const HAND := 11
const HAND_L := 12
const LEG_L := 13
const LEG_R := 14
const NECK := 15

## The animals drawn afresh in wild.gd, and how each moves; animals.gd still has the old ones, so taking one out of here
## brings its old drawing back. x, y as in the drawing, y down.
## neck, head: what the neck bends about and the head turns about.  turn: how the head is held, [nod, turn, tilt] in degrees.
## ears, legs: [left, right].  arms: right then left, [shoulder, tip].  wave: how far up the right one goes, and how far it
## swings, in degrees.  still: the same for the left one, which only birds move.  lean: how far it tips when it hangs, in
## degrees.  across: how far apart its hands are on the hook.  drop: how much longer its legs are then.  eye: how high the
## eyes are, how far the pupils move, and how high the mouth is.  mid: the middle of the face.
const REDRAWN := {
	fox = {neck = [0, 4], head = [0, -7], turn = [0, 0, 0], ears = [[-9, -27], [9, -27]], tail = [-12, 38], legs = [[-13, 30], [13, 30]],
		arms = [[Vector3(7.5, 16, 8), Vector3(7.2, 43, 12)], [Vector3(-7.5, 16, 8), Vector3(-7.2, 43, 12)]], wave = [138, 16], still = [0, 0], lean = 0, across = 5, drop = 1.25, eye = [-19.5, 0.7, -10]},
	owl = {neck = [0, 8], head = [0, 0], turn = [0, 0, 0], ears = [[-14, -28], [14, -28]], tail = [0, 38], legs = [[-8, 40], [8, 40]],
		arms = [[Vector3(19, 3, 1), Vector3(24, 36, 1)], [Vector3(-19, 3, 1), Vector3(-24, 36, 1)]], wave = [120, 22], still = [6, 4], lean = 0, across = 2, drop = 1.1, eye = [-12, 1.5, -6]},
	camel = {neck = [17, 6], head = [18, -16], turn = [0, 6, 0], ears = [[8, -33], [24, -33]], tail = [-28, 8], legs = [[-24, 17], [-15, 17]],
		arms = [[Vector3(14, 15, 4), Vector3(15, 41.5, 5)], [Vector3(2, 16, 8), Vector3(3, 42.5, 9)]], wave = [122, 13], still = [0, 0], lean = 34, across = 5, drop = 1.0, eye = [-28, 0.8, -18], mid = 16}}

## name: what it's called.  cry: its sound.  eye: [x, y, rx, ry] of the right eye.  my: the mouth.  neck: what the head
## turns round.  paw: the shoulder, and the paw's tip.  hang: where the hook is when it hangs from the line.
const WHO := {
	bunny = {name = "bunny", cry = "squeak", eye = [5, -18, 4.8, 6.6], my = -3, neck = [0, -4], paw = [12, 9, 21, -7], hang = [15, -58]},
	fox = {name = "fox cub", cry = "yip", eye = [5.2, -19, 5, 6.6], my = -3.5, neck = [0, -2], paw = [12, 9, 21, -7], hang = [15, -48]},
	deer = {name = "baby deer", cry = "bleat", eye = [4.8, -20, 4.6, 6.4], my = -5.5, neck = [0, -5], paw = [14, 13, 26, -4], hang = [16, -42]},
	hedgehog = {name = "hedgehog", cry = "snuffle", eye = [5, 6, 4.6, 6.2], my = 21, neck = [0, 30], paw = [13, 21, 23, 7], hang = [18, -34]},
	duckling = {name = "duckling", cry = "peep", eye = [5, -16, 4.6, 6.2], my = 3, neck = [0, 2], paw = [13, 13, 25, -5], hang = [17, -46]},
	bear = {name = "bear cub", cry = "growl", eye = [5.2, -18, 4.8, 6.4], my = -2.5, neck = [0, -1], paw = [12.5, 9, 22, -7], hang = [16, -44]},
	owl = {name = "baby owl", cry = "hoot", eye = [7.5, -7, 6.3, 7.8], my = 10.5, neck = [0, 20], paw = [18, 0, 31, -27], hang = [22, -54]},
	arcticFox = {name = "arctic fox cub", cry = "yip", eye = [5.2, -19, 5, 6.6], my = -3.5, neck = [0, -2], paw = [12, 9, 21, -7], hang = [15, -46]},
	polarBear = {name = "polar bear cub", cry = "grr", eye = [5.2, -18, 4.8, 6.4], my = -2.5, neck = [0, -1], paw = [12.5, 9, 22, -7], hang = [16, -44]},
	seal = {name = "seal pup", cry = "arf", eye = [6, -15, 4.8, 6.4], my = 1.5, neck = [0, 4], paw = [16, 12, 27, -7], hang = [19, -42]},
	penguin = {name = "penguin", cry = "squawk", eye = [5.5, -20, 4.6, 6.2], my = 0, neck = [0, 10], paw = [18, -1, 31, -27], hang = [22, -52]},
	snowyOwl = {name = "snowy owlet", cry = "hoot", eye = [7.5, -7, 6.3, 7.8], my = 10.5, neck = [0, 20], paw = [18, 0, 31, -27], hang = [22, -54]},
	reindeer = {name = "reindeer calf", cry = "grunt", eye = [4.8, -20, 4.6, 6.4], my = -5.5, neck = [0, -5], paw = [14, 13, 26, -4], hang = [22, -46]},
	fennec = {name = "fennec fox cub", cry = "yap", eye = [5.2, -19, 5, 6.6], my = -3.5, neck = [0, -2], paw = [12, 9, 21, -7], hang = [15, -54]},
	meerkat = {name = "meerkat", cry = "chirp", eye = [5, -22, 4.2, 5.8], my = -8.5, neck = [0, -5], paw = [10, 8, 20, -5], hang = [14, -48]},
	camel = {name = "baby camel", cry = "moan", eye = [4.8, -22, 4.6, 6.2], my = -2.5, neck = [0, -4], paw = [14, 13, 26, -4], hang = [16, -48]},
	tortoise = {name = "tortoise", cry = "hum", eye = [5, -17, 4.4, 5.8], my = -5.5, neck = [0, -3], paw = [21, 22, 33, 5], hang = [18, -38]},
	jackrabbit = {name = "jackrabbit", cry = "squeak", eye = [5, -18, 4.8, 6.6], my = -3, neck = [0, -4], paw = [12, 9, 21, -7], hang = [17, -58]},
	lizard = {name = "little lizard", cry = "click", eye = [7, -18, 5, 6.6], my = -6, neck = [0, -1], paw = [10, 8, 21, -10], hang = [17, -44]},
	reindeerBell = {name = "reindeer calf", cry = "grunt", eye = [4.8, -20, 4.6, 6.4], my = -5.5, neck = [0, -5], paw = [14, 13, 26, -4], hang = [22, -46]},
	robin = {name = "robin", cry = "tweet", eye = [6, -9, 4.6, 6.2], my = 6, neck = [0, 16], paw = [17, 0, 31, -22], hang = [20, -42]},
	penguinScarf = {name = "penguin", cry = "squawk", eye = [5.5, -20, 4.6, 6.2], my = 0, neck = [0, 10], paw = [18, -1, 31, -27], hang = [22, -52]},
	bunnyHat = {name = "bunny", cry = "squeak", eye = [5, -18, 4.8, 6.6], my = -3, neck = [0, -4], paw = [12, 9, 21, -7], hang = [16, -62]},
	polarBearGift = {name = "polar bear cub", cry = "grr", eye = [5.2, -18, 4.8, 6.4], my = -2.5, neck = [0, -1], paw = [12.5, 9, 22, -7], hang = [16, -44]}}
