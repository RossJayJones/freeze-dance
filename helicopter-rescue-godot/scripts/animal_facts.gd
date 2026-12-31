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
const TAIL := 7
const EAR_L := 8
const EAR_R := 9
const PAW_L := 10
const HAND := 11
const HAND_L := 12
const LEG_L := 13
const LEG_R := 14
const NECK := 15

## How each animal moves. x, y as in the drawing, y down.
## neck, head: what the neck bends about and the head turns about.  turn: how the head is held, [nod, turn, tilt] in degrees.
## ears, legs: [left, right].  arms: right then left, [shoulder, tip].  wave: how far up the right one goes, and how far it
## swings, in degrees.  still: the same for the left one, which only birds move.  lean: how far it tips when it hangs, in
## degrees.  grip: how far out its arms start when it holds on, so that they pass either side of its
## face, how much lower it hangs, how far in front they start, and how far from the middle of the hook each hand is, and
## how much longer its arm is than from shoulder to tip: more for a round end that's to stay inside a paw, less for a wing that
## reaches over the hook.  drop: how much longer its legs are then.  eye: how high the
## eyes are, how far the pupils move, and how high the mouth is.  mid: the middle of the face.
const MOVES := {
	fox = {neck = [0, 4], head = [0, -7], turn = [0, 0, 0], ears = [[-9, -27], [9, -27]], tail = [-12, 38], legs = [[-13, 30], [13, 30]],
		arms = [[Vector3(7.5, 16, 8), Vector3(7.2, 43, 12)], [Vector3(-7.5, 16, 8), Vector3(-7.2, 43, 12)]], wave = [130, 14], still = [0, 0], lean = 0, grip = [14, 7, 4, 5.5, 2.8], drop = 1.25, eye = [-19.5, 0.7, -10]},
	owl = {neck = [0, 8], head = [0, 0], turn = [0, 0, 0], ears = [[-14, -28], [14, -28]], tail = [0, 38], legs = [[-8, 40], [8, 40]],
		arms = [[Vector3(19, 3, 1), Vector3(24, 36, 1)], [Vector3(-19, 3, 1), Vector3(-24, 36, 1)]], wave = [120, 22], still = [6, 4], lean = 0, grip = [20, 4, 5, 5.5, -5], drop = 1.1, eye = [-12, 1.5, -6]},
	camel = {neck = [17, 6], head = [18, -16], turn = [0, 6, 0], ears = [[8, -33], [24, -33]], tail = [-28, 8], legs = [[-24, 17], [-15, 17]],
		arms = [[Vector3(14, 15, 4), Vector3(15, 41.5, 5)], [Vector3(2, 16, 8), Vector3(3, 42.5, 9)]], wave = [122, 13], still = [0, 0], lean = 34, grip = [7, 8, 6, 5.5, 2.8], drop = 1.0, eye = [-28, 0.8, -18], mid = 16},
	arcticFox = {neck = [0, 4], head = [0, -7], turn = [0, 0, 0], ears = [[-9, -27], [9, -27]], tail = [-12, 38], legs = [[-13, 30], [13, 30]],
		arms = [[Vector3(7.5, 16, 8), Vector3(7.2, 43, 12)], [Vector3(-7.5, 16, 8), Vector3(-7.2, 43, 12)]], wave = [134, 16], still = [0, 0], lean = 0, grip = [14, 8, 4, 5.5, 2.8], drop = 1.25, eye = [-19.5, 0.7, -10]},
	fennec = {neck = [0, 4], head = [0, -7], turn = [0, 0, 0], ears = [[-9, -27], [9, -27]], tail = [-12, 38], legs = [[-13, 30], [13, 30]],
		arms = [[Vector3(7.5, 16, 8), Vector3(7.2, 43, 12)], [Vector3(-7.5, 16, 8), Vector3(-7.2, 43, 12)]], wave = [134, 16], still = [0, 0], lean = 0, grip = [14, 4, 4, 5.5, 2.8], drop = 1.25, eye = [-19.5, 0.7, -10]},
	snowyOwl = {neck = [0, 8], head = [0, 0], turn = [0, 0, 0], ears = [[-14, -28], [14, -28]], tail = [0, 38], legs = [[-8, 40], [8, 40]],
		arms = [[Vector3(19, 3, 1), Vector3(24, 36, 1)], [Vector3(-19, 3, 1), Vector3(-24, 36, 1)]], wave = [120, 22], still = [6, 4], lean = 0, grip = [20, 4, 5, 5.5, -5], drop = 1.1, eye = [-12, 1.5, -6]},
	deer = {neck = [14, 6], head = [16, -12], turn = [0, 5, 0], ears = [[8, -27], [24, -27]], tail = [-26, 7], legs = [[-21, 16], [-13, 17]],
		arms = [[Vector3(12.5, 14, 5), Vector3(13.5, 41.8, 6)], [Vector3(2, 15, 8), Vector3(3, 42.8, 9)]], wave = [122, 13], still = [0, 0], lean = 30, grip = [6, 14, 6, 5.5, 2.8], drop = 1.0, eye = [-23.5, 0.8, -13], mid = 16},
	reindeer = {neck = [14, 6], head = [16, -12], turn = [0, 5, 0], ears = [[8, -27], [24, -27]], tail = [-26, 7], legs = [[-21, 16], [-13, 17]],
		arms = [[Vector3(12.5, 14, 5), Vector3(13.5, 41.8, 6)], [Vector3(2, 15, 8), Vector3(3, 42.8, 9)]], wave = [122, 13], still = [0, 0], lean = 30, grip = [6, 14, 6, 5.5, 2.8], drop = 1.0, eye = [-23.5, 0.8, -13], mid = 16},
	reindeerBell = {neck = [14, 6], head = [16, -12], turn = [0, 5, 0], ears = [[8, -27], [24, -27]], tail = [-26, 7], legs = [[-21, 16], [-13, 17]],
		arms = [[Vector3(12.5, 14, 5), Vector3(13.5, 41.8, 6)], [Vector3(2, 15, 8), Vector3(3, 42.8, 9)]], wave = [122, 13], still = [0, 0], lean = 30, grip = [6, 14, 6, 5.5, 2.8], drop = 1.0, eye = [-23.5, 0.8, -13], mid = 16},
	bear = {neck = [0, 4], head = [0, -7], turn = [0, 0, 0], ears = [[-12, -24], [12, -24]], tail = [0, 40], legs = [[-15, 32], [15, 32]],
		arms = [[Vector3(10.5, 14, 7), Vector3(9, 42.4, 13)], [Vector3(-10.5, 14, 7), Vector3(-9, 42.4, 13)]], wave = [134, 16], still = [0, 0], lean = 0, grip = [18, 8, 4, 6.5, 2.8], drop = 1.2, eye = [-19.6, 0.6, -9]},
	polarBear = {neck = [0, 4], head = [0, -7], turn = [0, 0, 0], ears = [[-12, -24], [12, -24]], tail = [0, 40], legs = [[-15, 32], [15, 32]],
		arms = [[Vector3(10.5, 14, 7), Vector3(9, 42.4, 13)], [Vector3(-10.5, 14, 7), Vector3(-9, 42.4, 13)]], wave = [134, 16], still = [0, 0], lean = 0, grip = [18, 8, 4, 6.5, 2.8], drop = 1.2, eye = [-19.6, 0.6, -9]},
	polarBearGift = {neck = [0, 4], head = [0, -7], turn = [0, 0, 0], ears = [[-12, -24], [12, -24]], tail = [0, 40], legs = [[-15, 32], [15, 32]],
		arms = [[Vector3(10.5, 14, 7), Vector3(9, 42.4, 13)], [Vector3(-10.5, 14, 7), Vector3(-9, 42.4, 13)]], wave = [134, 16], still = [0, 0], lean = 0, grip = [18, 8, 4, 6.5, 2.8], drop = 1.2, eye = [-19.6, 0.6, -9]},
	bunny = {neck = [0, 3], head = [0, -6], turn = [0, 0, 0], ears = [[-6, -23], [6, -23]], tail = [-14, 34], legs = [[-13, 28], [13, 28]],
		arms = [[Vector3(6.2, 15, 7), Vector3(5.4, 43, 13)], [Vector3(-6.2, 15, 7), Vector3(-5.4, 43, 13)]], wave = [138, 16], still = [0, 0], lean = 0, grip = [13, 2, 5, 5.5, 2.8], drop = 1.2, eye = [-17, 0.7, -10]},
	jackrabbit = {neck = [0, 3], head = [0, -6], turn = [0, 0, 0], ears = [[-6, -23], [6, -23]], tail = [-14, 34], legs = [[-13, 28], [13, 28]],
		arms = [[Vector3(6.2, 15, 7), Vector3(5.4, 43, 13)], [Vector3(-6.2, 15, 7), Vector3(-5.4, 43, 13)]], wave = [138, 16], still = [0, 0], lean = 0, grip = [13, 2, 5, 5.5, 2.8], drop = 1.2, eye = [-17, 0.7, -10]},
	bunnyHat = {neck = [0, 3], head = [0, -6], turn = [0, 0, 0], ears = [[-11, -21], [11, -21]], tail = [-14, 34], legs = [[-13, 28], [13, 28]],
		arms = [[Vector3(6.2, 15, 7), Vector3(5.4, 43, 13)], [Vector3(-6.2, 15, 7), Vector3(-5.4, 43, 13)]], wave = [138, 16], still = [0, 0], lean = 0, grip = [13, 2, 5, 5.5, 2.8], drop = 1.2, eye = [-14.4, 0.7, -10]},
	meerkat = {neck = [0, 0], head = [0, -12], turn = [0, 0, 0], ears = [[-11, -23], [11, -23]], tail = [-10, 39], legs = [[-8, 34], [8, 34]],
		arms = [[Vector3(8.4, 7, 4), Vector3(4.6, 24, 11.6)], [Vector3(-8.4, 7, 4), Vector3(-4.6, 24, 11.6)]], wave = [150, 18], still = [0, 0], lean = 0, grip = [12, 6, 4, 5.5, 2.8], drop = 1.15, eye = [-22.6, 0.6, -14]},
	penguin = {neck = [0, 4], head = [0, -6], turn = [0, 0, 0], ears = [[0, 0], [0, 0]], tail = [0, 38], legs = [[-8, 40], [8, 40]],
		arms = [[Vector3(17.5, 4, 1), Vector3(26.5, 34, 3)], [Vector3(-17.5, 4, 1), Vector3(-26.5, 34, 3)]], wave = [112, 20], still = [8, 5], lean = 0, grip = [19, 4, 6, 5.5, -3], drop = 1.0, eye = [-19.8, 0.7, -12]},
	penguinScarf = {neck = [0, 4], head = [0, -6], turn = [0, 0, 0], ears = [[0, 0], [0, 0]], tail = [0, 38], legs = [[-8, 40], [8, 40]],
		arms = [[Vector3(17.5, 4, 1), Vector3(26.5, 34, 3)], [Vector3(-17.5, 4, 1), Vector3(-26.5, 34, 3)]], wave = [112, 20], still = [8, 5], lean = 0, grip = [19, 4, 6, 5.5, -3], drop = 1.0, eye = [-19.8, 0.7, -12]},
	duckling = {neck = [0, 4], head = [0, -4], turn = [0, 0, 0], ears = [[0, 0], [0, 0]], tail = [-10, 24], legs = [[-7, 34], [7, 34]],
		arms = [[Vector3(15, 12, 2), Vector3(18.1, 32.5, 2)], [Vector3(-15, 12, 2), Vector3(-18.1, 32.5, 2)]], wave = [115, 24], still = [10, 8], lean = 0, grip = [16, 8, 5, 5.5, -4], drop = 1.1, eye = [-17, 0.7, -8]},
	seal = {neck = [4, 10], head = [5, -3], turn = [0, 0, 0], ears = [[0, 0], [0, 0]], tail = [-28, 35], legs = [[0, 0], [0, 0]],
		arms = [[Vector3(18, 17, 6), Vector3(27, 41, 14)], [Vector3(-9, 19, 10), Vector3(-15, 43, 19)]], wave = [112, 16], still = [0, 0], lean = 18, grip = [17, 10, 6, 5.5, -2], drop = 1.0, eye = [-16.4, 0.8, -6], mid = 5},
	hedgehog = {neck = [0, 15], head = [0, 9], turn = [0, 0, 0], ears = [[-12, -3], [12, -3]], tail = [0, 40], legs = [[-9, 41], [9, 41]],
		arms = [[Vector3(11, 20, 9), Vector3(7.5, 33, 16)], [Vector3(-11, 20, 9), Vector3(-7.5, 33, 16)]], wave = [140, 18], still = [0, 0], lean = 0, grip = [17, 10, 8, 5.5, 2.8], drop = 1.0, eye = [1.4, 0.6, 10]},
	tortoise = {neck = [17, 17], head = [20, -4], turn = [0, 0, 0], ears = [[0, 0], [0, 0]], tail = [-37, 37], legs = [[-28, 34], [-14, 34]],
		arms = [[Vector3(18, 22, 8), Vector3(20, 41.5, 11.5)], [Vector3(1, 27, 9), Vector3(-1, 43, 18)]], wave = [118, 14], still = [0, 0], lean = 22, grip = [9, 6, 8, 6.5, 4.2], drop = 1.0, eye = [-16, 0.7, -10], mid = 20},
	lizard = {neck = [13, 10], head = [15, -3], turn = [0, 0, 0], ears = [[0, 0], [0, 0]], tail = [-30, 38], legs = [[-16, 32], [-8, 34]],
		arms = [[Vector3(14, 16, 7), Vector3(20, 42.4, 12)], [Vector3(3, 22, 9), Vector3(1, 43, 16)]], wave = [128, 14], still = [0, 0], lean = 32, grip = [14, 10, 6, 5.5, 2.8], drop = 1.0, eye = [-16.8, 0.8, -10], mid = 15},
	robin = {neck = [0, 8], head = [0, 0], turn = [0, 0, 0], ears = [[0, 0], [0, 0]], tail = [-16, 24], legs = [[-7, 34], [7, 34]],
		arms = [[Vector3(18, 6, 1), Vector3(22.1, 33, 1)], [Vector3(-18, 6, 1), Vector3(-22.1, 33, 1)]], wave = [115, 24], still = [8, 6], lean = 0, grip = [19, 8, 5, 5.5, -5], drop = 1.0, eye = [-13.4, 0.7, -7]}}

## name: what it's called.  cry: its sound.  hang: where the hook is when it hangs from the line.
const WHO := {
	bunny = {name = "bunny", cry = "squeak", hang = [15, -58]},
	fox = {name = "fox cub", cry = "yip", hang = [15, -48]},
	deer = {name = "baby deer", cry = "bleat", hang = [16, -42]},
	hedgehog = {name = "hedgehog", cry = "snuffle", hang = [18, -34]},
	duckling = {name = "duckling", cry = "peep", hang = [17, -46]},
	bear = {name = "bear cub", cry = "growl", hang = [16, -44]},
	owl = {name = "baby owl", cry = "hoot", hang = [22, -54]},
	arcticFox = {name = "arctic fox cub", cry = "yip", hang = [15, -46]},
	polarBear = {name = "polar bear cub", cry = "grr", hang = [16, -44]},
	seal = {name = "seal pup", cry = "arf", hang = [19, -42]},
	penguin = {name = "penguin", cry = "squawk", hang = [22, -52]},
	snowyOwl = {name = "snowy owlet", cry = "hoot", hang = [22, -54]},
	reindeer = {name = "reindeer calf", cry = "grunt", hang = [22, -46]},
	fennec = {name = "fennec fox cub", cry = "yap", hang = [15, -54]},
	meerkat = {name = "meerkat", cry = "chirp", hang = [14, -48]},
	camel = {name = "baby camel", cry = "moan", hang = [16, -48]},
	tortoise = {name = "tortoise", cry = "hum", hang = [18, -38]},
	jackrabbit = {name = "jackrabbit", cry = "squeak", hang = [17, -58]},
	lizard = {name = "little lizard", cry = "click", hang = [17, -44]},
	reindeerBell = {name = "reindeer calf", cry = "grunt", hang = [22, -46]},
	robin = {name = "robin", cry = "tweet", hang = [20, -42]},
	penguinScarf = {name = "penguin", cry = "squawk", hang = [22, -52]},
	bunnyHat = {name = "bunny", cry = "squeak", hang = [16, -62]},
	polarBearGift = {name = "polar bear cub", cry = "grr", hang = [16, -44]}}
