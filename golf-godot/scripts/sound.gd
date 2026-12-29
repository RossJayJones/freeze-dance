extends Node
## Every sound is worked out here from sums and noise, with the same recipes as golf/web/index.html. That normally
## happens ahead of time (see store.gd); if not, on a spare thread while the title shows.

const Store := preload("res://scripts/store.gd")
const RATE := 22050

var sfx := {}
var players := []
var turn := 0
var task := -1
var ready_ := false


func _ready():
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	if Store.has("sounds"):
		sfx = Store.things.sounds
		ready_ = true
	else:
		task = WorkerThreadPool.add_task(_make)


func _exit_tree():
	if task >= 0:
		WorkerThreadPool.wait_for_task_completion(task)


func _process(_dt):
	if task >= 0 and WorkerThreadPool.is_task_completed(task):
		WorkerThreadPool.wait_for_task_completion(task)
		task = -1
		ready_ = true


func play(id: String, pitch := 1.0, db := 0.0):
	if not ready_ or not sfx.has(id):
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


func _make() -> Dictionary:
	_buf(0.06); _note(900, 0, 0.05, "triangle", 0.08); _done("tick")
	_buf(0.14); _note(160, 0, 0.12, "sine", 0.18, 90); _done("bump")
	for i in range(1, 11):
		_buf(0.16); _note(420 + i * 70, 0, 0.14, "sine", 0.16, 760 + i * 90); _note(1600 + i * 80, 0, 0.05, "triangle", 0.05); _done("pop%d" % i)
		_buf(0.07); _note(560 + i * 55, 0, 0.06, "triangle", 0.08); _done("more%d" % i)
		_buf(0.07); _note(420 + i * 40, 0, 0.06, "triangle", 0.06); _done("less%d" % i)
	_buf(0.12); _noise(0, 0.05, 0.6, 7000, 1800); _note(1500, 0, 0.05, "triangle", 0.2, 700); _note(190, 0, 0.1, "sine", 0.25, 70); _done("thwack")
	_buf(0.36)
	for i in 3:
		_note([660, 880, 1175][i], i * 0.08, 0.16, "triangle", 0.13)
	_done("yay")
	_buf(0.09); _note(800, 0, 0.07, "triangle", 0.18, 500); _noise(0, 0.04, 0.2, 3000, 800); _done("putt")
	for i in 3:
		var len: float = [1.8, 3.2, 4.9][i]
		_buf(len); _noise(0, len, 0.06, 1400, 500); _done("whoosh%d" % i)
	_buf(0.16); _noise(0, 0.14, 0.3, 900, 200); _note(140, 0, 0.12, "sine", 0.15, 80); _done("land")
	_buf(0.37); _noise(0, 0.35, 0.35, 1800, 300); _done("sand")
	_buf(0.72); _noise(0, 0.7, 0.45, 3500, 250); _note(320, 0, 0.35, "sine", 0.12, 110); _done("splash")
	_buf(0.6)
	for i in 3:
		_note(1700 - i * 250, [0.0, 0.11, 0.2][i], 0.09, "sine", 0.18)
	_note(420, 0.32, 0.25, "sine", 0.2, 180); _done("cup")
	_buf(0.7)
	for i in 5:
		_note([523, 659, 784, 1047, 1319][i], i * 0.09, 0.3, "triangle", 0.14)
	_done("cheer")
	_buf(0.22); _note(240, 0, 0.16, "square", 0.1, 120); _noise(0, 0.2, 0.25, 2200, 600); _done("bonk")
	_buf(0.14); _note(320, 0, 0.12, "sine", 0.14, 700); _done("hop")
	_buf(0.4)
	for d in [0.0, 0.22]:
		_note(150, d, 0.16, "sawtooth", 0.08, 110); _noise(d, 0.12, 0.12, 700, 300)
	_done("croak")
	_buf(0.36)
	for d in [0.0, 0.2]:
		_note(520, d, 0.14, "sawtooth", 0.07, 380); _note(780, d, 0.12, "square", 0.03, 520)
	_done("quack")
	_buf(0.06); _note(320, 0, 0.05, "triangle", 0.04); _done("step")
	_buf(0.45); _note(520, 0, 0.18, "sine", 0.1, 380); _note(400, 0.2, 0.22, "sine", 0.1, 300); _done("shrug")
	# the course popping up, block by block
	_buf(1.3)
	for i in 13:
		_note(300 + i * 34, i * 0.075, 0.09, "sine", 0.07, 420 + i * 44)
	_done("build")
	return sfx
