extends RefCounted
## Every dance move, statue and exercise, as whole-body poses. A pose is a list of numbers (the names below), and a move is a
## function that fills one in for a time counted in beats. Each repeats within 8 beats, so it always fits the music, and
## what matters in it lands on a beat.
##
## Lengths are in metres on long legs, and scaled to shorter ones. Angles are in degrees. x is to the right of the screen.

enum {
	X, Y, Z,                             # the hips, from standing straight
	HYAW, HPITCH, HROLL,                 # the hips turned; leaning forward; leaning to the right
	CYAW, CPITCH, CROLL,                 # the chest, on top of that
	NYAW, NPITCH, NROLL,                 # the head, on top of that. NPITCH looks down
	LU, LUF, LL, LLF,                    # left arm: how far the upper arm is raised, 0 down, 90 out, 180 up, and how far it's brought forward; then the lower arm
	RU, RUF, RL, RLF,
	LX, LY, LZ, LP, LW,                  # left foot: outwards, up, forward, toes down, toes out
	RX, RY, RZ, RP, RW,
	AIR, TURN, ROLL, SQ,                 # the whole body: off the floor, turned round, tipped over to the right, stretched
	MOUTH, LID, LOOKX, LOOKY, BROW,      # -1 "oh", 0 smile, 1 grin; eyes 0 open, 1 shut; where they look; brows up
	COUNT}

const ANGLES := [HYAW, HPITCH, HROLL, CYAW, CPITCH, CROLL, NYAW, NPITCH, NROLL, LU, LUF, LL, LLF, RU, RUF, RL, RLF, TURN, ROLL]


static func rest() -> Array:
	var p := []
	p.resize(COUNT)
	p.fill(0.0)
	p[LU] = 14.0
	p[RU] = 14.0
	p[LL] = 6.0
	p[RL] = 6.0
	p[LLF] = 14.0
	p[RLF] = 14.0
	p[LW] = 12.0
	p[RW] = 12.0
	p[MOUTH] = 0.0
	return p


# ---------------------------------------------------------------- shapes of movement

## 1 on every beat, 0 halfway between
static func dip(b: float) -> float:
	return pow(0.5 + 0.5 * cos(TAU * b), 1.4)


## -1 on even beats and 1 on odd ones. It holds, then swings across just in time to land on the next beat, a little too far.
static func land(b: float, k := 0.62) -> float:
	var i := floorf(b)
	var a := -1.0 if fposmod(i, 2.0) < 0.5 else 1.0
	var u := clampf((b - i - (1.0 - k)) / k, 0.0, 1.0)
	u = u * u * (3.0 - 2.0 * u)
	var settle := 0.14 * exp(-6.0 * (b - i)) * sin((b - i) * 9.0)
	return a * (1.0 - 2.0 * u + settle)


## How high a foot is that goes up slowly and comes down hard on the next beat
static func stamp(u: float) -> float:
	return sin(PI / 2 * clampf(u / 0.62, 0.0, 1.0)) if u < 0.72 else 1.0 - pow((u - 0.72) / 0.28, 2.0)


static func arms(p: Array, lu: float, ll: float, ru: float, rl: float, lf := 0.0, llf := 0.0, rf := 0.0, rlf := 0.0):
	p[LU] = lu
	p[LUF] = lf
	p[LL] = ll
	p[LLF] = llf
	p[RU] = ru
	p[RUF] = rf
	p[RL] = rl
	p[RLF] = rlf


static func feet(p: Array, lx: float, ly: float, lz: float, rx: float, ry: float, rz: float):
	p[LX] = lx
	p[LY] = ly
	p[LZ] = lz
	p[RX] = rx
	p[RY] = ry
	p[RZ] = rz


# ---------------------------------------------------------------- the dances

const DANCES := [
	{say = "Dance!", f = "groove"},
	{say = "Stomp, stomp!", f = "stomp"},
	{say = "Spin around!", f = "spin"},
	{say = "Wiggle, wiggle!", f = "wiggle"},
	{say = "Jump up high!", f = "jump"},
	{say = "Tiptoe, shhh!", f = "tiptoe"},
	{say = "Slow motion!", f = "slow"},
	{say = "Wave your arms!", f = "wave"}]

const STATUES := [
	{say = "Freeze!", f = "halt"},
	{say = "Freeze like a flamingo!", f = "flamingo"},
	{say = "Freeze like a goalkeeper!", f = "goalkeeper"},
	{say = "Freeze like a star!", f = "star"},
	{say = "Freeze like a tree!", f = "tree"},
	{say = "Freeze like an aeroplane!", f = "aeroplane"},
	{say = "Freeze like a teapot!", f = "teapot"}]

## In order: warm up, get moving, cool down. per: beats in one go. The count lands at the end of each.
const EXERCISES := [
	{say = "March on the spot", reps = 10, per = 2, f = "march"},
	{say = "Jumping jacks", reps = 10, per = 2, f = "jacks"},
	{say = "Windmill arms", reps = 8, per = 2, f = "windmill"},
	{say = "Squats", reps = 8, per = 4, f = "squats"},
	{say = "Side stretch", reps = 6, per = 4, f = "side"},
	{say = "Hop on one foot", reps = 6, per = 2, f = "hop_left"},
	{say = "Now the other foot", reps = 6, per = 2, f = "hop_right"},
	{say = "Run on the spot", reps = 10, per = 2, f = "run"},
	{say = "Reach up and touch your toes", reps = 6, per = 4, f = "toes"},
	{say = "Big breath in, and out", reps = 4, per = 8, f = "breath"}]


## Step from side to side, and punch the air on the side you step to
static func groove(b: float, p: Array):
	var s := land(b)
	var d := dip(b)
	var l := maxf(0.0, -s)
	var r := maxf(0.0, s)
	p[X] = 0.115 * s
	p[Y] = -0.045 - 0.085 * d
	p[HROLL] = 7.0 * s
	p[HYAW] = 12.0 * s
	p[CROLL] = -13.0 * s
	p[CYAW] = -20.0 * s
	p[NROLL] = 11.0 * s
	p[NPITCH] = 6.0 * d - 4.0
	arms(p, lerpf(38, 126, l), lerpf(102, 160, l), lerpf(38, 126, r), lerpf(102, 160, r), lerpf(-18, 14, l), lerpf(62, 10, l), lerpf(-18, 14, r), lerpf(62, 10, r))
	var step := absf(sin(PI * b))        # the free foot comes in and taps
	feet(p, lerpf(0.11, -0.01, r), 0.045 * step * r, 0.05 * r, lerpf(0.11, -0.01, l), 0.045 * step * l, 0.05 * l)
	p[LP] = 34.0 * r
	p[RP] = 34.0 * l
	p[SQ] = 0.05 * (0.5 - d)
	p[MOUTH] = 1.0
	p[LOOKX] = 0.35 * s


## Knees up, and down hard on the beat
static func stomp(b: float, p: Array):
	var i := floorf(b)
	var u := b - i
	var left := fposmod(i, 2.0) < 0.5
	var h := stamp(u)
	var hit := exp(-7.0 * u) * cos(u * 11.0)
	var s := -1.0 if left else 1.0       # the side of the foot that's up
	p[X] = -0.075 * s * h
	p[Y] = -0.075 - 0.085 * hit + 0.03 * h
	p[HROLL] = -9.0 * s * h
	p[CROLL] = -5.0 * s * h
	p[HPITCH] = 6.0
	p[CPITCH] = 8.0 + 9.0 * hit
	p[NPITCH] = -8.0 + 9.0 * hit
	p[NROLL] = 6.0 * s * h
	var up := 0.30 * h
	feet(p, 0.10 + 0.06 * h * float(left), up * float(left), 0.13 * h * float(left), 0.10 + 0.06 * h * float(not left), up * float(not left), 0.13 * h * float(not left))
	p[LP] = -8.0 * h * float(left)
	p[RP] = -8.0 * h * float(not left)
	p[LW] = 24.0
	p[RW] = 24.0
	var a := lerpf(0.0, 1.0, h)
	arms(p, 58 - 14 * hit, lerpf(46, 118, a if not left else 0.15), 58 - 14 * hit, lerpf(46, 118, a if left else 0.15), 16, 44, 16, 44)
	p[SQ] = -0.07 * hit
	p[MOUTH] = 1.0 if h > 0.3 or hit > 0.1 else 0.4
	p[BROW] = -0.7


## Round and round with arms out, on quick little steps: a whole turn in four beats
static func spin(b: float, p: Array):
	var t := sin(TAU * b)
	p[TURN] = fposmod(b * 90.0 - 7.0 * t, 360.0)
	p[Y] = -0.03 - 0.045 * dip(b)
	p[HROLL] = 4.0 * sin(PI * b)
	p[CYAW] = 8.0 * t
	p[NYAW] = 14.0
	p[NROLL] = 7.0 * sin(PI * b)
	arms(p, 96 + 7 * t, 98 + 13 * t, 96 - 7 * t, 98 - 13 * t, 5, -12, 5, 16)
	var s := sin(TAU * b)
	feet(p, 0.03, maxf(0.0, s) * 0.095, 0.02 * s, 0.03, maxf(0.0, -s) * 0.095, -0.02 * s)
	p[LP] = maxf(0.0, s) * 24.0
	p[RP] = maxf(0.0, -s) * 24.0
	p[SQ] = 0.03 * sin(TAU * b)
	p[MOUTH] = 1.0
	p[BROW] = 0.8


## Bottom from side to side, twice a beat, turning to show it off
static func wiggle(b: float, p: Array):
	var s := sin(TAU * b)
	var late := sin(TAU * b - 1.1)
	p[TURN] = 34.0 * sin(PI * b / 4.0)
	p[X] = 0.125 * s
	p[Y] = -0.125 - 0.03 * absf(s)
	p[HROLL] = 21.0 * s
	p[HYAW] = 13.0 * late
	p[HPITCH] = 9.0
	p[CROLL] = -25.0 * s
	p[CPITCH] = 4.0
	p[NROLL] = 11.0 * late
	p[NPITCH] = -8.0
	arms(p, 66 + 10 * s, 150 + 16 * late, 66 - 10 * s, 150 - 16 * late, 10, 18, 10, 18)
	feet(p, 0.07, 0.012 * maxf(0.0, s), 0, 0.07, 0.012 * maxf(0.0, -s), 0)
	p[LP] = 10.0 * maxf(0.0, s)
	p[RP] = 10.0 * maxf(0.0, -s)
	p[MOUTH] = 1.0
	p[LID] = 1.0 if fposmod(b, 8.0) > 5.0 else 0.0


## Down, and up! A jump every two beats, landing on the beat
static func jump(b: float, p: Array):
	var u := fposmod(b, 2.0)
	if u < 0.62:                         # land, sink and gather
		var k := u / 0.62
		var sink := sin(PI * minf(1.0, 0.24 + k * 0.76))
		p[Y] = -0.10 - 0.17 * sink
		p[HPITCH] = 20.0 * sink
		p[CPITCH] = 15.0 * sink
		p[NPITCH] = -20.0 * sink
		var back := smoothstep(0.0, 0.8, k)
		arms(p, lerpf(105, 28, back), lerpf(120, 22, back), lerpf(105, 28, back), lerpf(120, 22, back), lerpf(10, -48, back), lerpf(20, -12, back), lerpf(10, -48, back), lerpf(20, -12, back))
		feet(p, 0.06, 0, 0, 0.06, 0, 0)
		p[SQ] = -0.10 * sink
		p[MOUTH] = 0.3
		p[BROW] = -0.4
		return
	var t := (u - 0.62) / 1.38
	var h := 4.0 * t * (1.0 - t)
	p[AIR] = 0.44 * h
	var tuck := smoothstep(0.1, 0.45, t) * smoothstep(1.0, 0.75, t)
	p[Y] = lerpf(0.0, -0.06, tuck) - 0.05 * smoothstep(0.85, 1.0, t)
	var arm := smoothstep(0.0, 0.22, t) * lerpf(1.0, 0.72, smoothstep(0.7, 1.0, t))
	arms(p, lerpf(28, 138, arm), lerpf(22, 168, arm), lerpf(28, 138, arm), lerpf(22, 168, arm), lerpf(-48, 8, arm), 0, lerpf(-48, 8, arm), 0)
	feet(p, 0.06 + 0.17 * tuck, 0.15 * tuck, -0.03 * tuck, 0.06 + 0.17 * tuck, 0.15 * tuck, -0.03 * tuck)
	p[LP] = lerpf(48.0 * smoothstep(0.35, 0.0, t), 18.0, tuck) * smoothstep(1.0, 0.8, t)
	p[RP] = p[LP]
	p[NPITCH] = -14.0 * h
	p[SQ] = 0.09 * smoothstep(0.35, 0.0, t) + 0.05 * smoothstep(0.7, 1.0, t)
	p[MOUTH] = 1.0
	p[BROW] = 1.0
	p[LOOKY] = 0.5


## Creeping on the spot, paws up, with a look over each shoulder
static func tiptoe(b: float, p: Array):
	var i := floorf(b)
	var u := b - i
	var left := fposmod(i, 2.0) < 0.5
	var h := sin(PI * smoothstep(0.0, 1.0, u))
	var s := -1.0 if left else 1.0
	p[X] = -0.05 * s * h
	p[Y] = -0.045 - 0.02 * dip(b)
	p[HPITCH] = 13.0
	p[CPITCH] = 20.0
	p[NPITCH] = -20.0
	p[HROLL] = -4.0 * s * h
	p[CROLL] = 5.0 * s * h
	var look := sin(PI * b / 4.0)
	look = signf(look) * smoothstep(0.25, 0.75, absf(look))
	p[NYAW] = 34.0 * look
	p[NROLL] = 6.0 * look
	p[LOOKX] = 0.9 * look
	arms(p, 34 + 6 * h * float(left), 164, 34 + 6 * h * float(not left), 164, 40, 26, 40, 26)
	feet(p, 0.0, 0.055 + 0.17 * h * float(left), 0.06 + 0.09 * h * float(left), 0.0, 0.055 + 0.17 * h * float(not left), 0.06 + 0.09 * h * float(not left))
	p[LP] = 42.0
	p[RP] = 42.0
	p[LW] = 4.0
	p[RW] = 4.0
	p[MOUTH] = -1.0
	p[BROW] = 0.9


## Running through treacle: eight beats for one pair of strides
static func slow(b: float, p: Array):
	var a := PI * b / 4.0
	var s := sin(a)
	var c := cos(a)
	var l := maxf(0.0, s)
	var r := maxf(0.0, -s)
	p[TURN] = 30.0
	p[AIR] = 0.05 * absf(s)
	p[X] = 0.04 * s
	p[Y] = -0.05 - 0.05 * absf(c)
	p[HPITCH] = 11.0
	p[HYAW] = 15.0 * s
	p[CYAW] = -34.0 * s
	p[CPITCH] = 6.0
	p[NPITCH] = -12.0 + 5.0 * c
	p[NYAW] = -10.0 + 12.0 * s
	arms(p, 34, lerpf(42, 116, r), 34, lerpf(42, 116, l), lerpf(-46, 62, r), lerpf(-12, 58, r), lerpf(-46, 62, l), lerpf(-12, 58, l))
	feet(p, 0.0, 0.26 * l + 0.05 * r, 0.20 * l - 0.17 * r, 0.0, 0.26 * r + 0.05 * l, 0.20 * r - 0.17 * l)
	p[LP] = -6.0 * l + 38.0 * r
	p[RP] = -6.0 * r + 38.0 * l
	p[MOUTH] = -1.0
	p[LID] = 0.35
	p[BROW] = 0.7
	p[SQ] = 0.03 * absf(s)


## Both arms high, swaying together
static func wave(b: float, p: Array):
	var s := sin(PI * b)
	var late := sin(PI * b - 0.65)
	p[X] = 0.095 * s
	p[Y] = -0.04 - 0.045 * dip(b)
	p[HROLL] = 6.0 * s
	p[CROLL] = 9.0 * s
	p[NROLL] = 9.0 * late
	p[NPITCH] = -9.0
	arms(p, 128 - 15 * s, 146 - 34 * late, 128 + 15 * s, 146 + 34 * late, 16, 20, 16, 20)
	feet(p, 0.075, 0.03 * maxf(0.0, s), 0, 0.075, 0.03 * maxf(0.0, -s), 0)
	p[LP] = 24.0 * maxf(0.0, s)
	p[RP] = 24.0 * maxf(0.0, -s)
	p[MOUTH] = 1.0
	p[LOOKY] = 0.5
	p[BROW] = 0.7


# ---------------------------------------------------------------- the statues

## Caught in the middle of a dance
static func halt(_b: float, p: Array):
	p[Y] = -0.07
	p[X] = -0.045
	p[HROLL] = -5.0
	p[CROLL] = 9.0
	p[CPITCH] = -7.0
	p[NROLL] = -9.0
	arms(p, 84, 168, 84, 14, 8, 10, 0, 8)
	feet(p, 0.03, 0, 0, 0.13, 0.19, 0.08)
	p[RP] = 16.0
	p[MOUTH] = -1.0
	p[BROW] = 1.0
	p[LOOKX] = 0.7


static func flamingo(_b: float, p: Array):
	p[X] = -0.105
	p[Y] = 0.012
	p[HROLL] = -4.0
	p[CROLL] = -5.0
	p[CPITCH] = -5.0
	p[NYAW] = 20.0
	p[NROLL] = 13.0
	p[NPITCH] = -6.0
	arms(p, 100, 64, 100, 64, -10, 0, -10, 0)
	feet(p, 0.0, 0, 0, -0.085, 0.27, 0.05)
	p[RP] = 52.0
	p[RW] = 46.0
	p[MOUTH] = 0.0
	p[LID] = 1.0


static func goalkeeper(_b: float, p: Array):
	p[Y] = -0.20
	p[HPITCH] = 16.0
	p[CPITCH] = 9.0
	p[NPITCH] = -18.0
	arms(p, 88, 152, 88, 152, 20, 24, 20, 24)
	feet(p, 0.21, 0, 0, 0.21, 0, 0)
	p[LW] = 34.0
	p[RW] = 34.0
	p[MOUTH] = 1.0
	p[BROW] = -0.9


static func star(_b: float, p: Array):
	p[Y] = -0.045
	arms(p, 122, 124, 122, 124, 0, 0, 0, 0)
	feet(p, 0.25, 0, 0, 0.25, 0, 0)
	p[LW] = 40.0
	p[RW] = 40.0
	p[NPITCH] = -9.0
	p[MOUTH] = 1.0
	p[BROW] = 0.8


static func tree(_b: float, p: Array):
	p[Y] = 0.0
	p[CROLL] = 5.0
	p[NROLL] = -7.0
	arms(p, 124, 176, 136, 158, 4, 6, 0, 8)
	feet(p, -0.055, 0, 0, -0.055, 0, 0)
	p[LW] = 4.0
	p[RW] = 4.0
	p[MOUTH] = 0.0
	p[LOOKY] = 0.9
	p[BROW] = 0.6


static func aeroplane(_b: float, p: Array):
	p[TURN] = -34.0
	p[Y] = -0.03
	p[Z] = -0.03
	p[X] = -0.075
	p[HPITCH] = 50.0
	p[CPITCH] = 10.0
	p[CROLL] = 7.0
	p[NPITCH] = -46.0
	arms(p, 92, 92, 92, 92, 0, 0, 0, 0)
	feet(p, 0.0, 0, 0, -0.02, 0.60, -0.52)
	p[RP] = 72.0
	p[MOUTH] = 1.0


static func teapot(_b: float, p: Array):
	p[X] = 0.055
	p[Y] = -0.03
	p[HROLL] = 9.0
	p[CROLL] = 13.0
	p[NROLL] = -4.0
	arms(p, 62, -58, 78, 152, -14, 16, 0, 0)
	feet(p, 0.02, 0.03, 0, 0.02, 0, 0)
	p[LP] = 26.0
	p[MOUTH] = -1.0
	p[LOOKX] = 0.8
	p[LOOKY] = 0.3
	p[BROW] = 0.5


# ---------------------------------------------------------------- the exercises

static func march(b: float, p: Array):
	var i := floorf(b)
	var u := b - i
	var left := fposmod(i, 2.0) < 0.5
	var h := sin(PI * pow(u, 0.85))
	var s := -1.0 if left else 1.0
	p[X] = -0.045 * s * h
	p[Y] = -0.02 - 0.035 * dip(b)
	p[HROLL] = -5.0 * s * h
	p[CYAW] = 13.0 * s * h
	var l := h * float(left)
	var r := h * float(not left)
	feet(p, 0.0, 0.29 * l, 0.17 * l, 0.0, 0.29 * r, 0.17 * r)
	p[LP] = 22.0 * l
	p[RP] = 22.0 * r
	arms(p, 16, lerpf(10, 128, r), 16, lerpf(10, 128, l), lerpf(-32, 42, r), lerpf(8, 62, r), lerpf(-32, 42, l), lerpf(8, 62, l))
	p[MOUTH] = 1.0


static func jacks(b: float, p: Array):
	var j := 0.5 - 0.5 * cos(PI * b)     # together on even beats, wide on odd ones
	j = lerpf(j, smoothstep(0.0, 1.0, j), 0.8)
	p[AIR] = 0.115 * pow(absf(sin(PI * b)), 0.9)
	p[Y] = -0.02 - 0.09 * dip(b)
	arms(p, lerpf(14, 138, j), lerpf(8, 186, j), lerpf(14, 138, j), lerpf(8, 186, j), 4, 4, 4, 4)
	feet(p, 0.21 * j - 0.03, 0, 0, 0.21 * j - 0.03, 0, 0)
	p[LP] = 26.0 * absf(sin(PI * b))
	p[RP] = p[LP]
	p[SQ] = 0.05 * (0.5 - dip(b))
	p[MOUTH] = 1.0
	p[BROW] = 0.5


static func windmill(b: float, p: Array):
	var u := fposmod(b, 2.0)             # up at the sides, then over and down in front
	var a := 14.0 + 144.0 * (u if u < 1.0 else 2.0 - u)
	var in_ := 92.0 * sin(PI * (u - 1.0)) if u > 1.0 else 0.0
	p[CROLL] = 4.0 * sin(PI * b)
	p[CYAW] = 6.0 * sin(PI * b)
	p[Y] = -0.03 - 0.03 * dip(b)
	arms(p, a, a, a, a, in_, in_, in_, in_)
	feet(p, 0.07, 0, 0, 0.07, 0, 0)
	p[MOUTH] = 1.0
	p[BROW] = 0.6


static func squats(b: float, p: Array):
	var d := (1.0 - cos(PI * b / 2.0)) / 2.0
	p[TURN] = -24.0
	p[Y] = -0.27 * d
	p[Z] = -0.12 * d
	p[HPITCH] = 26.0 * d
	p[CPITCH] = 10.0 * d
	p[NPITCH] = -26.0 * d
	arms(p, lerpf(16, 24, d), lerpf(10, 24, d), lerpf(16, 24, d), lerpf(10, 24, d), 92 * d, 14 + 84 * d, 92 * d, 14 + 84 * d)
	feet(p, 0.095, 0, 0.02, 0.095, 0, 0.02)
	p[LW] = 26.0
	p[RW] = 26.0
	p[SQ] = -0.03 * d
	p[MOUTH] = lerpf(0.2, 1.0, smoothstep(0.6, 0.2, d))
	p[BROW] = -0.5 * d


static func side(b: float, p: Array):
	var s := sin(PI * b / 2.0)
	var l := maxf(0.0, s)
	var r := maxf(0.0, -s)
	p[X] = -0.05 * s
	p[HROLL] = 9.0 * s
	p[CROLL] = 25.0 * s
	p[NROLL] = -7.0 * s
	arms(p, lerpf(18, 172, l), lerpf(10, 214, l), lerpf(18, 172, r), lerpf(10, 214, r), 0, 6, 0, 6)
	feet(p, 0.13, 0, 0, 0.13, 0, 0)
	p[LW] = 24.0
	p[RW] = 24.0
	p[MOUTH] = 0.0 if absf(s) < 0.5 else 1.0
	p[LID] = 1.0 if absf(s) > 0.8 else 0.0


static func hop_left(b: float, p: Array):
	_hop(b, p, false)


static func hop_right(b: float, p: Array):
	_hop(b, p, true)


## On one foot: down on even beats, up between them
static func _hop(b: float, p: Array, other: bool):
	var h := absf(sin(PI * b / 2.0))
	var d := pow(1.0 - h, 1.5)
	var s := 1.0 if other else -1.0
	p[AIR] = 0.20 * h
	p[X] = 0.10 * s
	p[Y] = 0.0 - 0.13 * d
	p[HROLL] = 5.0 * s
	p[CROLL] = -6.0 * s + 3.0 * sin(PI * b)
	p[CPITCH] = 7.0 * d
	var f := lerpf(108, 82, h)
	arms(p, f, f + 14, f, f + 14, 0, 0, 0, 0)
	if other:
		feet(p, 0.02, 0.27, -0.13, 0, 0, 0)
		p[LP] = 62.0
		p[RP] = 32.0 * h
	else:
		feet(p, 0, 0, 0, 0.02, 0.27, -0.13)
		p[RP] = 62.0
		p[LP] = 32.0 * h
	p[SQ] = 0.05 * h - 0.05 * d
	p[MOUTH] = 1.0
	p[BROW] = 0.7


static func run(b: float, p: Array):
	var a := TAU * b
	var s := sin(a)
	var l := maxf(0.0, s)
	var r := maxf(0.0, -s)
	p[AIR] = 0.035 * absf(s)
	p[Y] = -0.055
	p[HPITCH] = 9.0
	p[CPITCH] = 5.0
	p[NPITCH] = -11.0
	p[HYAW] = 9.0 * s
	p[CYAW] = -20.0 * s
	feet(p, 0.0, 0.25 * l, 0.13 * l - 0.06 * r, 0.0, 0.25 * r, 0.13 * r - 0.06 * l)
	p[LP] = 30.0 * l
	p[RP] = 30.0 * r
	arms(p, 22, lerpf(40, 118, (1.0 - s) / 2), 22, lerpf(40, 118, (1.0 + s) / 2), -44 * s, 52 - 16 * s, 44 * s, 52 + 16 * s)
	p[MOUTH] = 1.0
	p[BROW] = -0.3


static func toes(b: float, p: Array):
	var d := (1.0 - cos(PI * b / 2.0)) / 2.0
	var up := 1.0 - smoothstep(0.0, 0.4, d)
	p[TURN] = -52.0                      # seen from the side, or it's only the top of a head
	p[Y] = -0.075 * d + 0.03 * up
	p[Z] = -0.13 * d
	p[HPITCH] = 74.0 * d - 4.0 * up
	p[CPITCH] = 40.0 * d - 6.0 * up
	p[NPITCH] = -16.0 * d - 12.0 * up
	p[NYAW] = 26.0 * d
	var a := lerpf(150, 8, smoothstep(0.0, 0.75, d))
	var f := lerpf(0, 62, d)
	arms(p, a, a, a, a, f, f, f, f)
	feet(p, 0.035, 0.03 * up, 0, 0.035, 0.03 * up, 0)
	p[LP] = 28.0 * up
	p[RP] = 28.0 * up
	p[SQ] = 0.05 * up
	p[MOUTH] = 1.0 if d < 0.5 else 0.0
	p[LID] = 1.0 if d > 0.8 else 0.0
	p[LOOKY] = 0.8 * up


static func breath(b: float, p: Array):
	var d := (1.0 - cos(PI * b / 4.0)) / 2.0
	var out := 1.0 if fposmod(b, 8.0) > 4.0 else 0.0
	p[Y] = -0.035 + 0.045 * d
	p[CPITCH] = 6.0 - 12.0 * d
	p[NPITCH] = 8.0 - 20.0 * d
	arms(p, lerpf(16, 136, d), lerpf(12, 172, d), lerpf(16, 136, d), lerpf(12, 172, d), 2, 8, 2, 8)
	feet(p, 0.04, 0, 0, 0.04, 0, 0)
	p[SQ] = 0.055 * d
	p[LID] = 1.0
	p[MOUTH] = -1.0 if out > 0.5 and d > 0.05 else 0.0


# ---------------------------------------------------------------- in between. Here the time is in seconds.

static func breathe(t: float, p: Array):
	p[X] = 0.018 * sin(t * 1.1)
	p[Y] = -0.018 - 0.012 * sin(t * 2.2)
	p[HROLL] = 1.6 * sin(t * 1.1)
	p[CROLL] = -2.2 * sin(t * 1.1)
	p[NROLL] = 3.0 * sin(t * 1.1 - 0.6)
	arms(p, 20 + 2 * sin(t * 2.2), 9, 20 + 2 * sin(t * 2.2), 9, 0, 16, 0, 16)
	p[SQ] = 0.012 * sin(t * 2.2)


## Hands on knees, puffing, between two exercises
static func puffed(t: float, p: Array):
	var s := sin(t * 4.2)
	p[Y] = -0.10 + 0.012 * s
	p[Z] = -0.05
	p[HPITCH] = 27.0 - 2.0 * s
	p[CPITCH] = 14.0 - 4.0 * s
	p[NPITCH] = -34.0 + 3.0 * s
	arms(p, 34, -6, 34, -6, 12, 34, 12, 34)
	feet(p, 0.09, 0, 0, 0.09, 0, 0)
	p[SQ] = 0.03 * s
	p[MOUTH] = 1.0


static func cheer(t: float, p: Array):
	var h := absf(sin(t * 5.0))
	p[AIR] = 0.17 * h
	p[Y] = -0.07 * (1.0 - h)
	arms(p, 130 + 8 * sin(t * 10), 158, 130 - 8 * sin(t * 10), 158, 8, 8, 8, 8)
	feet(p, 0.07, 0, 0, 0.07, 0, 0)
	p[LP] = 30.0 * h
	p[RP] = p[LP]
	p[MOUTH] = 1.0
	p[LID] = 1.0


static func bow(_t: float, p: Array):
	p[Z] = -0.09
	p[Y] = -0.03
	p[HPITCH] = 44.0
	p[CPITCH] = 22.0
	p[NPITCH] = -4.0
	arms(p, 100, 104, 30, -70, -24, -18, 30, 46)
	feet(p, 0.02, 0, 0.12, 0.02, 0, -0.06)
	p[MOUTH] = 0.0
	p[LID] = 1.0


## Curled up on one side, cheek on both hands
static func asleep(t: float, p: Array):
	var s := sin(t * 1.6)
	p[ROLL] = -84.0
	p[HPITCH] = 12.0
	p[CPITCH] = 10.0 + 1.5 * s
	p[NPITCH] = 14.0
	p[NROLL] = -10.0
	arms(p, 58, 150, 26, 150, 52, 32, 62, 46)
	feet(p, 0.0, 0.17, 0.22, -0.04, 0.24, 0.17)
	p[LP] = 26.0
	p[RP] = 30.0
	p[SQ] = 0.022 * s
	p[MOUTH] = 0.0
	p[LID] = 1.0


static func toppled(p: Array):
	p[ROLL] = 80.0
	p[AIR] = 0.0
	arms(p, 112, 130, 110, 96, 6, 10, 30, 30)
	feet(p, 0.16, 0.10, 0.04, 0.10, 0.0, 0.05)
	p[MOUTH] = 1.0
	p[LID] = 1.0


static func by_name(id: String, t: float, p: Array):
	match id:
		"groove": groove(t, p)
		"stomp": stomp(t, p)
		"spin": spin(t, p)
		"wiggle": wiggle(t, p)
		"jump": jump(t, p)
		"tiptoe": tiptoe(t, p)
		"slow": slow(t, p)
		"wave": wave(t, p)
		"halt": halt(t, p)
		"flamingo": flamingo(t, p)
		"goalkeeper": goalkeeper(t, p)
		"star": star(t, p)
		"tree": tree(t, p)
		"aeroplane": aeroplane(t, p)
		"teapot": teapot(t, p)
		"march": march(t, p)
		"jacks": jacks(t, p)
		"windmill": windmill(t, p)
		"squats": squats(t, p)
		"side": side(t, p)
		"hop_left": hop_left(t, p)
		"hop_right": hop_right(t, p)
		"run": run(t, p)
		"toes": toes(t, p)
		"breath": breath(t, p)
		"breathe": breathe(t, p)
		"puffed": puffed(t, p)
		"cheer": cheer(t, p)
		"bow": bow(t, p)
		"asleep": asleep(t, p)
		"toppled": toppled(p)
