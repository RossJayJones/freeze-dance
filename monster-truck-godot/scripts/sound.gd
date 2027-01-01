extends Node
## Every sound is worked out here from sums and noise. That normally happens ahead of time (see store.gd); if not, on a
## spare thread while the title shows.

const Store := preload("res://scripts/store.gd")

const RATE := 22050
var sfx := {}
var players := []
var engine := AudioStreamPlayer.new()
var turn := 0
var task := -1
var ready_ := false
var bus := 0
var duck := 0.0


func _ready():
	bus = AudioServer.bus_count
	AudioServer.add_bus(bus)
	AudioServer.set_bus_name(bus, "Game")
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "Game"
		add_child(p)
		players.append(p)
	engine.bus = "Game"
	add_child(engine)
	if Store.has("sounds"):
		sfx = Store.things.sounds
		ready_ = true
		engine.stream = sfx.engine
	else:
		task = WorkerThreadPool.add_task(_make)


func _exit_tree():
	if task >= 0:
		WorkerThreadPool.wait_for_task_completion(task)


func _process(dt):
	if task >= 0 and WorkerThreadPool.is_task_completed(task):
		WorkerThreadPool.wait_for_task_completion(task)
		task = -1
		ready_ = true
		engine.stream = sfx.engine
	duck = maxf(0.0, duck - dt)
	var want := -11.0 if duck > 0.0 else 0.0
	AudioServer.set_bus_volume_db(bus, move_toward(AudioServer.get_bus_volume_db(bus), want, dt * (220.0 if want < 0.0 else 45.0)))


func play(id: String, db := 0.0, pitch := 1.0):
	if not ready_:
		return
	var p: AudioStreamPlayer = players[turn]
	turn = (turn + 1) % players.size()
	p.stream = sfx[id]
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()


## Everything stops at once, as when the game is put away
func hush():
	engine.stop()
	for p in players:
		p.stop()


## The engine note: k is how hard it's working, 0..1
func rev(k: float, air: bool, on := true):
	if not ready_ or not on:
		engine.stop()
		return
	if not engine.playing:
		engine.play()
	engine.pitch_scale = lerpf(engine.pitch_scale, 0.75 + k * 1.05 + (0.45 if air else 0.0), 0.12)
	engine.volume_db = lerpf(engine.volume_db, -15.0 + k * 7.0, 0.1)


# ---- the workshop ----

func _buf(sec: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(sec * RATE))
	return b


## kind: 0 sine, 1 triangle, 2 saw, 3 square. The pitch slides from f0 to f1.
func _tone(b: PackedFloat32Array, at: float, len: float, f0: float, f1: float, kind: int, vol: float, att := 0.005, vib := 0.0, vhz := 6.0, cut := 0.0):
	var i0 := int(at * RATE)
	var m := int(len * RATE)
	var ph := 0.0
	var lp := 0.0
	var r := f1 / f0
	for i in m:
		if i0 + i >= b.size():
			break
		var t := float(i) / RATE
		var u := float(i) / m
		ph += (f0 * pow(r, u) + sin(t * TAU * vhz) * vib) / RATE
		var w := ph - floorf(ph)
		var s := 0.0
		match kind:
			0: s = sin(w * TAU)
			1: s = 4.0 * absf(w - 0.5) - 1.0
			2: s = 2.0 * w - 1.0
			3: s = 1.0 if w < 0.5 else -1.0
		if cut > 0.0:
			lp += (s - lp) * cut
			s = lp
		b[i0 + i] += s * vol * minf(1.0, t / att) * (1.0 - u) * (1.0 - u * 0.5)


## Noise through a sweeping filter; band takes out the lows as well
func _noise(b: PackedFloat32Array, at: float, len: float, vol: float, f0: float, f1: float, band := false, att := 0.002):
	var i0 := int(at * RATE)
	var m := int(len * RATE)
	var lp := 0.0
	var lp2 := 0.0
	var hp := 0.0
	for i in m:
		if i0 + i >= b.size():
			break
		var u := float(i) / m
		var a := 1.0 - exp(-TAU * lerpf(f0, f1, u) / RATE)
		lp += (randf() * 2.0 - 1.0 - lp) * a
		lp2 += (lp - lp2) * a
		hp += (lp2 - hp) * a * 0.35
		b[i0 + i] += (lp2 - hp if band else lp2) * vol * 2.2 * minf(1.0, float(i) / RATE / att) * (1.0 - u) * (1.0 - u)


func _done(id: String, b: PackedFloat32Array, loop := false):
	var d := PackedByteArray()
	d.resize(b.size() * 2)
	for i in b.size():
		d.encode_s16(i * 2, int(tanh(b[i]) * 30000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = d
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = b.size()
	sfx[id] = s


func _make() -> Dictionary:
	var b := _buf(1.0)
	# engine: 1 s loop of eight-cylinder lumps, every partial a whole number of cycles
	for i in b.size():
		var t := float(i) / RATE
		var chug := 0.62 + 0.38 * sin(TAU * 12.0 * t) * (0.8 + 0.2 * sin(TAU * 3.0 * t))
		var s := 0.0
		for h in [[48.0, 0.5], [72.0, 0.42], [96.0, 0.34], [144.0, 0.24], [192.0, 0.16], [241.0, 0.10], [336.0, 0.06]]:
			s += sin(TAU * h[0] * t + sin(TAU * 12.0 * t) * 0.8) * h[1]
		b[i] = tanh(s * chug * 1.7) * 0.62
	_done("engine", b, true)
	b = _buf(0.75)
	for h in [[0.0, 0.18], [0.21, 0.52]]:
		for f in [233.0, 294.0, 117.0]:
			_tone(b, h[0], h[1], f, f * 1.01, 2, 0.24, 0.012, 0.0, 6.0, 0.35)
	_done("horn", b)
	b = _buf(1.25)           # the siren: nee-naw, nee-naw
	for i in 4:
		for f in ([740.0, 1110.0] if i % 2 == 0 else [555.0, 832.0]):
			_tone(b, i * 0.28, 0.42, f, f, 3, 0.20, 0.012, 0.0, 6.0, 0.30)
	_done("siren", b)
	b = _buf(1.0)
	_tone(b, 0, 0.4, 96, 34, 0, 1.0)
	_noise(b, 0, 0.6, 0.9, 3200, 260)
	for d in [0.0, 0.05, 0.1, 0.17, 0.25, 0.34]:
		_noise(b, d, 0.09, 0.8, 2600 + randf() * 2500, 700, true)
		_tone(b, d, 0.06, 300 + randf() * 900, 140, 3, 0.10)
	for d in [0.12, 0.3, 0.47]:
		_tone(b, d, 0.3, 2300 + randf() * 1800, 2000, 1, 0.09)
	_done("crunch", b)
	b = _buf(0.4)
	_tone(b, 0, 0.32, 120, 42, 0, 0.9)
	_noise(b, 0, 0.2, 0.7, 800, 160)
	_done("thud", b)
	b = _buf(0.6)
	_tone(b, 0, 0.55, 100, 230, 1, 0.3, 0.005, 30.0, 15.0)
	_done("boing", b)
	b = _buf(0.9)
	_noise(b, 0, 0.85, 0.7, 500, 3200, true, 0.25)
	_done("whoosh", b)
	b = _buf(0.7)
	for i in 4:
		_tone(b, 0.05 + i * 0.06, 0.45, [1047, 1319, 1568, 2093][i], [1047, 1319, 1568, 2093][i], 0, 0.22)
	_tone(b, 0, 0.09, 1000, 300, 0, 0.5)
	_done("good", b)
	b = _buf(0.4)
	_tone(b, 0, 0.36, 430, 520, 1, 0.3, 0.02, 14.0, 8.0)
	_done("wobble", b)
	b = _buf(1.1)
	_noise(b, 0, 1.0, 0.55, 2300, 1200, true, 0.08)
	_tone(b, 0, 0.95, 940, 780, 2, 0.10, 0.04, 60.0, 21.0, 0.4)
	_done("skid", b)
	# a crowd: breathy noise, voices and whistles
	b = _buf(3.0)
	for f in [900.0, 1700.0, 520.0]:
		_noise(b, randf() * 0.05, 2.9, 0.9, f, f * 0.8, true, 0.35)
	for i in 26:
		var f := 260.0 + randf() * 420.0
		_tone(b, randf() * 1.5, 0.5 + randf() * 0.6, f, f * 1.18, 2, 0.045, 0.1, 9.0, 6.0, 0.22)
	for d in [0.3, 0.9, 1.4]:
		_tone(b, d, 0.4, 1700, 2500, 0, 0.06, 0.03)
	_done("cheer", b)
	b = _buf(2.7)
	for h in [[523, 0.0, 0.2], [523, 0.2, 0.14], [523, 0.33, 0.14], [659, 0.46, 0.36], [784, 0.8, 0.2], [659, 1.0, 0.16], [784, 1.14, 0.45], [1047, 1.56, 1.1]]:
		for m in [1.0, 1.006, 0.5, 0.75]:
			_tone(b, h[1], h[2] * 1.25, h[0] * m, h[0] * m, 2, 0.13, 0.03, 4.0, 5.5, 0.3)
	_done("fanfare", b)
	b = _buf(1.0)
	_noise(b, 0, 0.9, 1.0, 1500, 120)
	_tone(b, 0, 0.4, 90, 36, 0, 0.7)
	for i in 14:
		_noise(b, 0.18 + randf() * 0.6, 0.04, 0.5, 5000, 3000, true)
	_done("bang", b)
	for i in 4:
		b = _buf(0.7)
		var hz: int = [523, 659, 784, 1047][i]
		_tone(b, 0, 0.6, hz, hz, 1, 0.4)
		_tone(b, 0, 0.6, hz * 2, hz * 2, 0, 0.18)
		_done("note%d" % i, b)
	b = _buf(0.12)
	_tone(b, 0, 0.09, 1000, 240, 0, 0.6)
	_noise(b, 0, 0.03, 0.3, 6000, 2000)
	_done("pop", b)
	b = _buf(0.1)
	_tone(b, 0, 0.08, 640, 640, 0, 0.35)
	_done("tick", b)
	b = _buf(0.3)
	_tone(b, 0, 0.26, 1319, 1760, 1, 0.4)
	_tone(b, 0, 0.26, 2638, 3520, 0, 0.12)
	_done("coin", b)
	# the workshop: a spray can, and the rattle of an air wrench
	b = _buf(0.6)
	_noise(b, 0, 0.55, 0.8, 5200, 2600, true, 0.03)
	_done("spray", b)
	b = _buf(0.5)
	for i in 11:
		_noise(b, i * 0.036, 0.04, 0.6, 3800, 1500, true)
		_tone(b, i * 0.036, 0.035, 210, 150, 3, 0.10)
	_done("wrench", b)
	# quicksand: a deep gulp, a wet slurp, and the pop as the truck comes out
	b = _buf(0.8)
	for h in [[0.0, 210.0, 70.0], [0.16, 170.0, 60.0], [0.33, 240.0, 80.0], [0.5, 150.0, 55.0]]:
		_tone(b, h[0], 0.24, h[1], h[2], 0, 0.6, 0.02, 14.0, 22.0)
	_noise(b, 0, 0.6, 0.5, 700, 200)
	_done("glug", b)
	b = _buf(0.36)
	_tone(b, 0, 0.16, 130, 330, 0, 0.5, 0.02, 20.0, 30.0)
	_tone(b, 0.13, 0.18, 300, 110, 0, 0.45, 0.01, 20.0, 26.0)
	_noise(b, 0.02, 0.3, 0.45, 500, 1900, true, 0.05)
	_done("slurp", b)
	b = _buf(0.7)
	_tone(b, 0, 0.20, 130, 760, 0, 0.8, 0.004)
	_noise(b, 0.05, 0.6, 0.8, 2600, 350, false, 0.01)
	_tone(b, 0.05, 0.3, 90, 40, 0, 0.6)
	_done("burst", b)
	# the crane: beep beep, a cheerful toot, and its winch
	b = _buf(0.62)
	for at_ in [0.0, 0.30]:
		_tone(b, at_, 0.24, 880, 880, 3, 0.20, 0.008, 0.0, 6.0, 0.30)
		_tone(b, at_, 0.24, 1108, 1108, 1, 0.16, 0.008)
	_done("beep", b)
	b = _buf(0.66)
	for h in [[0.0, 0.13], [0.17, 0.46]]:
		for f in [392.0, 494.0, 587.0]:
			_tone(b, h[0], h[1], f, f * 1.01, 2, 0.20, 0.012, 0.0, 6.0, 0.35)
	_done("toot", b)
	b = _buf(0.95)
	_tone(b, 0, 0.9, 150, 260, 2, 0.28, 0.06, 8.0, 17.0, 0.25)
	for i in 11:
		_tone(b, i * 0.08, 0.05, 320 + i * 14, 300, 1, 0.12)
	_done("winch", b)
	# the wall: a deep crunch with blocks knocking together, and one block set down
	b = _buf(1.3)
	_tone(b, 0, 0.5, 84, 28, 0, 1.0)
	_noise(b, 0, 0.7, 1.0, 1900, 140)
	for i in 13:
		var from := 0.03 + i * 0.07 + randf() * 0.04
		_tone(b, from, 0.10, 190 + randf() * 170, 110, 1, 0.42)
		_noise(b, from, 0.05, 0.6, 1800, 600, true)
	_done("smash", b)
	b = _buf(0.12)
	_tone(b, 0, 0.09, 420, 260, 1, 0.5)
	_noise(b, 0, 0.03, 0.6, 2600, 900, true)
	_done("clack", b)
	return sfx
