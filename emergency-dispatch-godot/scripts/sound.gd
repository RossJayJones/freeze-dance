extends Node
## Every short sound is worked out here from sums and noise, which normally happens ahead of time (see store.gd). The
## sirens are played by siren.gd.

const Store := preload("res://scripts/store.gd")
const RATE := 22050
const SOFT := 0.04                       # seconds for a siren to swell up

var sfx := {}
var players := []
var turn := 0


func _ready():
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	if Store.has("sounds"):
		sfx = Store.things.sounds
	else:
		_make()


func play(id: String, pitch := 1.0, db := 0.0):
	if not sfx.has(id):
		return
	var p: AudioStreamPlayer = players[turn]
	turn = (turn + 1) % players.size()
	p.stream = sfx[id]
	p.pitch_scale = pitch
	p.volume_db = db
	p.play()


func hush():
	for p in players:
		p.stop()


# ---- the workshop ----

var b: PackedFloat32Array


func _buf(sec: float):
	b = PackedFloat32Array()
	b.resize(int(sec * RATE))


## A note that slides from f to slide (0: stays) and dies away. kind: sine, triangle, sawtooth, square
func _note(f: float, d: float, len: float, kind := "sine", v := 0.2, slide := 0.0):
	var ph := 0.0
	var r := slide / f if slide > 0.0 else 1.0
	var i0 := int(d * RATE)
	var m := int(len * RATE)
	for i in mini(m, b.size() - i0):
		var u := float(i) / m
		ph += f * pow(r, u) / RATE
		var w := ph - floorf(ph)
		var s := 0.0
		match kind:
			"sine": s = sin(w * TAU)
			"triangle": s = 4.0 * absf(w - 0.5) - 1.0
			"sawtooth": s = 2.0 * w - 1.0
			_: s = 1.0 if w < 0.5 else -1.0
		b[i0 + i] += s * v * pow(0.001 / v, u) * minf(1.0, i / 40.0)


## Something like a voice: a buzz whose pitch goes through three notes, heard through a mouth that rings at `mouth`. growl: how many times
## a second it flutters
func _voice(d: float, len: float, f: Array, v: float, mouth: float, growl: float):
	var i0 := int(d * RATE)
	var m := int(len * RATE)
	var ph := 0.0
	var y1 := 0.0
	var y2 := 0.0
	var r := exp(-PI * mouth * 0.35 / RATE)
	var c := 2.0 * r * cos(TAU * mouth / RATE)
	for i in mini(m, b.size() - i0):
		var u := float(i) / m
		ph += (lerpf(f[0], f[1], u * 2.0) if u < 0.5 else lerpf(f[1], f[2], u * 2.0 - 1.0)) / RATE
		var x := 1.0 - 2.0 * (ph - floorf(ph))
		var y := x * (1.0 - r) * 2.2 + c * y1 - r * r * y2
		y2 = y1
		y1 = y
		var env := minf(1.0, u * 12.0) * minf(1.0, (1.0 - u) * 5.0)
		if growl:
			env *= 0.55 + 0.45 * sin(TAU * growl * i / RATE)
		b[i0 + i] += (y * 0.8 + x * 0.12) * v * env


## Noise through a filter that sweeps from freq to sweep
func _noise(d: float, len: float, v: float, freq: float, sweep: float):
	var i0 := int(d * RATE)
	var m := int(len * RATE)
	var a1 := 0.0
	var a2 := 0.0
	for i in mini(m, b.size() - i0):
		var u := float(i) / m
		var k := 1.0 - exp(-TAU * freq * pow(sweep / freq, u) / RATE)
		a1 += (randf() * 2.0 - 1.0 - a1) * k
		a2 += (a1 - a2) * k
		b[i0 + i] += a2 * v * 1.5 * pow(0.001 / v, u)


func _done(id: String, loud := 2.3):
	var d := PackedByteArray()
	d.resize(b.size() * 2)
	for i in b.size():
		d.encode_s16(i * 2, int(tanh(b[i] * loud) * 30000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = d
	sfx[id] = s


## A siren from its file: once round with a soft start, and then round and round. Godot starts a sound at full volume, which
## would click, and a fade made frame by frame would depend on how fast the TV draws. The first few samples are put again after
## the end, for a TV that runs at another rate and so looks a little past the join.
static func loop(file: String) -> AudioStreamWAV:
	var s := AudioStreamWAV.load_from_file("res://sirens/%s.wav" % file)
	var n := s.data.size() / 2
	var first := s.data
	var soft := int(SOFT * s.mix_rate)
	for i in soft:
		first.encode_s16(i * 2, roundi(first.decode_s16(i * 2) * smoothstep(0.0, 1.0, float(i) / soft)))
	s.data = first + s.data + s.data.slice(0, 64)
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = n
	s.loop_end = n * 2
	return s


func _make() -> Dictionary:
	_buf(0.06); _note(900, 0, 0.05, "triangle", 0.08); _done("tick")
	_buf(0.16); _note(520, 0, 0.14, "sine", 0.18, 1040); _done("pick")
	# the phone: two little bells, turn and turn about
	_buf(1.0)
	for i in 20:
		_note([1180, 1480][i % 2], i * 0.045, 0.11, "sine", 0.13); _note([2360, 2960][i % 2], i * 0.045, 0.06, "sine", 0.04)
	_done("ring")
	_buf(0.2); _noise(0, 0.05, 0.4, 3000, 900); _note(300, 0, 0.1, "sine", 0.15, 180); _done("answer")
	# slipping on a banana: a whistle up, and a boing
	_buf(0.75); _note(500, 0, 0.7, "sine", 0.16, 1700); _done("whee")
	_buf(0.6)
	for i in 5:
		_note(190 + i * 26, i * 0.085, 0.12, "triangle", 0.26 - i * 0.04, 330 + i * 30)
	_done("boing")
	_buf(0.3)
	for d in [0.0, 0.15]:
		_note(620, d, 0.11, "triangle", 0.12); _note(780, d, 0.11, "triangle", 0.08)
	_done("beep")
	_buf(0.2); _noise(0, 0.18, 0.25, 900, 250); _done("halt")
	_buf(0.9); _noise(0, 0.9, 0.3, 2600, 1500); _done("water")
	_buf(0.8); _noise(0, 0.75, 0.4, 5000, 1200); _done("psss")
	_buf(0.9)
	for i in 5:
		_note([523, 659, 784, 1047, 1319][i], i * 0.1, 0.35, "triangle", 0.14)
	_done("cheer")
	# the two children's animals, and the one in the tree and the one on the road
	_buf(0.75)
	for d in [0.0, 0.22, 0.44]:
		_voice(d, 0.17, [330.0, 400.0, 290.0], 0.24, 1150.0, 0.0)
	_done("quack")
	_buf(0.9)
	_voice(0.0, 0.26, [120.0, 135.0, 190.0], 0.30, 620.0, 32.0); _voice(0.36, 0.42, [130.0, 150.0, 245.0], 0.30, 760.0, 32.0)
	_done("ribbit")
	_buf(0.8); _voice(0.0, 0.72, [520.0, 800.0, 470.0], 0.22, 1700.0, 0.0); _done("meow")
	_buf(0.9); _voice(0.0, 0.85, [58.0, 62.0, 56.0], 0.34, 300.0, 24.0); _done("purr")
	_buf(0.5); _voice(0.0, 0.15, [210.0, 340.0, 170.0], 0.34, 700.0, 0.0); _voice(0.24, 0.16, [220.0, 360.0, 170.0], 0.34, 760.0, 0.0); _done("woof")
	_buf(0.7); _note(1500, 0, 0.22, "sine", 0.14, 2100); _note(2100, 0.24, 0.42, "sine", 0.14, 1350); _done("whistle")
	_buf(1.3)                                # the ladder's motor
	for i in 13:
		_note(150 + i * 7, i * 0.095, 0.12, "triangle", 0.10)
	_done("motor")
	_buf(0.4); _noise(0, 0.05, 0.3, 4000, 1500); _note(420, 0.02, 0.2, "sine", 0.22, 900); _note(1260, 0.14, 0.24, "sine", 0.08); _done("stick")
	_buf(0.6); _noise(0, 0.35, 0.25, 900, 300); _note(523, 0.10, 0.4, "sine", 0.10); _note(784, 0.22, 0.36, "sine", 0.10); _done("puff")
	_buf(0.8)
	for i in 5:
		_voice(i * 0.13, 0.10, [430.0 - i * 14, 560.0 - i * 18, 400.0 - i * 14], 0.17, 1250.0, 0.0)
	_done("giggle")
	_buf(0.05); _note(1000, 0, 0.045, "sine", 0.3); _done("blip")     # for the lag test
	for k in ["wail", "hilo", "yelp"]:
		sfx["siren_" + k] = loop(k)
	return sfx
