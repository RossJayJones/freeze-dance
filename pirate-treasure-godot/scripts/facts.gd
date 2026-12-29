extends RefCounted
## What the game has to know about the drawings while it runs: which part of each moves, about which point, how far and how
## fast. The drawings themselves are in art.gd and sea_art.gd, which a baked game never loads: they're long, and slow for a
## TV to compile. So don't preload those two (or kit.gd, or paper.gd) from the game. Use Store.maker.

const BODY := 0
const HEAD := 1
const EYES := 2
const TAIL := 3
const LEFT := 4
const RIGHT := 5
const BOB := 6

const NAIL := 7                          # the part that the foam is in
const FLAG := 3
const SAIL := 4
const WING := 4
const CARRY := 5

## How each part of an animal moves: [part, x, y of what it turns about, how far (radians), how fast (radians a second)].
## EYES is where the middle of the eyes is, for blinking.
const LIFE := {
	pig = [[HEAD, -22, -36, 0.06, 1.7], [EYES, -38, -54, 0, 0], [TAIL, 42, -36, 0.25, 5.0]],
	pig_bath = [[HEAD, 0, -28, 0.07, 1.5], [EYES, 0, -60, 0, 0]],
	dog = [[HEAD, -34, -48, 0.07, 1.9], [EYES, -54, -70, 0, 0], [TAIL, 46, -44, 0.28, 7.0]],
	dog_mud = [[HEAD, -34, -48, 0.07, 1.9], [EYES, -54, -70, 0, 0], [TAIL, 46, -44, 0.28, 7.0]],
	cat = [[HEAD, 0, -26, 0.09, 1.3], [EYES, 0, -39, 0, 0], [TAIL, 12, -4, 0.16, 1.9]],
	hen = [[HEAD, -10, -22, 0.10, 2.3], [EYES, -15, -34, 0, 0], [TAIL, 20, -10, 0.10, 3.1]],
	frog = [[HEAD, 0, -14, 0.04, 1.6], [EYES, 0, -28, 0, 0]],
	crab = [[HEAD, 0, -18, 0.05, 1.8], [EYES, 0, -32, 0, 0], [LEFT, -14, -16, 0.22, 2.6], [RIGHT, 14, -16, 0.22, 3.0]]}

## How big each is: by itself, sitting in a tub or a puddle, and up on a roof or a rock
const SIZE := {pig = [1.0, 0.9, 0.72], dog = [0.95, 0.8, 0.68], cat = [1.5, 1.45, 1.12], hen = [1.7, 1.55, 1.2], frog = [1.6, 1.6, 1.25], crab = [1.45, 1.4, 1.1]}


## How it moves, for the shader: where each part turns, how far and how fast
static func life(id: String) -> Array:
	var at := PackedVector4Array()
	var how := PackedVector4Array()
	at.resize(8)
	how.resize(8)
	for l in LIFE.get(id, []):
		at[l[0]] = Vector4(l[1], -l[2], 0, l[3])
		how[l[0]] = Vector4(0, 0, 1, l[4])
	if id == "palm":
		at[HEAD] = Vector4(0, 60, 0, 0.025)
		how[HEAD] = Vector4(0, 0, 1, 1.3)
	return [at, how]


static func water_life() -> Array:
	var at := PackedVector4Array()
	var how := PackedVector4Array()
	at.resize(8)
	how.resize(8)
	at[NAIL] = Vector4(0.05, 0.07, 0, 0)
	how[NAIL] = Vector4(1.6, 1.6, 0, 1.5)
	at[BOB] = Vector4(0, 0, 0, 0)
	return [at, how]


static func ship_life() -> Array:
	var at := PackedVector4Array()
	var how := PackedVector4Array()
	at.resize(8)
	how.resize(8)
	at[FLAG] = Vector4(0.12, 0, 0, 0)
	how[FLAG] = Vector4(0, 1.5, 7, 6.0)
	at[SAIL] = Vector4(0.01, 0.02, 0, 0)
	how[SAIL] = Vector4(0, 0, 4, 1.7)
	return [at, how]


static func parrot_life(flying: bool) -> Array:
	var at := PackedVector4Array()
	var how := PackedVector4Array()
	var rest := PackedFloat32Array()
	at.resize(8)
	how.resize(8)
	rest.resize(8)
	at[1] = Vector4(4, 12, 0, 0.05)
	how[1] = Vector4(0, 0, 1, 2.1)
	at[2] = Vector4(13.6, 28.4, 0, 0)
	at[3] = Vector4(-10, -16, 0, 0.05)
	how[3] = Vector4(0, 0, 1, 1.4)
	at[WING] = Vector4(-6, 6, 14, 0.75 if flying else 0.03)
	how[WING] = Vector4(0, 0, 1, 15.0 if flying else 1.3)
	rest[WING] = -0.45 if flying else 0.0
	at[CARRY] = Vector4(0, -48, 0, 0)
	return [at, how, rest]


static func beast_life(id: String) -> Array:
	var at := PackedVector4Array()
	var how := PackedVector4Array()
	var rest := PackedFloat32Array()
	at.resize(8)
	how.resize(8)
	rest.resize(8)
	at[NAIL] = Vector4(0.05, 0.07, 0, 0)
	how[NAIL] = Vector4(1.6, 1.6, 0, 1.7)
	match id:
		"fin":
			at[3] = Vector4(0, -8, 0, 0.05)
			how[3] = Vector4(0, 0, 1, 2.8)
		"shark":
			at[3] = Vector4(-37, 0, 4, 0.26)
			how[3] = Vector4(0, 0, 1, 4.5)
		"croc":
			at[4] = Vector4(14, 6, 6, 0.0)
	return [at, how, rest]


static func gull_life() -> Array:
	var at := PackedVector4Array()
	var how := PackedVector4Array()
	at.resize(8)
	how.resize(8)
	at[4] = Vector4(-5, 0, 0, 0.62)
	how[4] = Vector4(0, 1, 0, 6.8)
	at[5] = Vector4(5, 0, 0, -0.62)
	how[5] = Vector4(0, 1, 0, 6.8)
	return [at, how]
