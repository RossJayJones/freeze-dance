extends "res://test/kit.gd"
## Test only: listens to what really comes out of the siren's bus: when it stops, the join of the loop, and clicks. It needs
## real time, so never run it with --fixed-fps. Godot's pretend loudspeaker takes its sound in lumps of 93 ms, so this can't say
## how soon a siren is heard. It only shows that it's in the very next lump, with no more wait than that.   -- out=<folder> also keeps hear.wav

var ears: AudioEffectCapture
var all := PackedFloat32Array()
var rate := 0.0


func _listen():
	all.clear()
	ears.clear_buffer()


func _process(dt):
	super(dt)
	if ears and ears.get_frames_available():
		for v in ears.get_buffer(ears.get_frames_available()):
			all.append(v.x)


## The first and last moment it can be heard, in seconds
func _ends() -> Array:
	var a := -1
	var b := -1
	for i in all.size():
		if absf(all[i]) > 0.002:
			if a < 0:
				a = i
			b = i
	return [a / rate, b / rate]


func _sharpest(from: float, to: float) -> float:
	var m := 0.0
	for i in range(maxi(1, int(from * rate)), mini(all.size() - 1, int(to * rate))):
		m = maxf(m, absf(all[i + 1] - 2 * all[i] + all[i - 1]))
	return m


func _ready():
	await open()
	rate = AudioServer.get_mix_rate()
	ears = AudioEffectCapture.new()
	ears.buffer_length = 1.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Siren"), ears)
	await to_drive()
	await waiting()
	await wait(0.5)
	var k: float = game.town.truck.KINDS.fire.wide      # only to be sure it's the fire engine
	check(k == 440.0, "in the fire engine, %d samples a second" % rate)
	_listen()
	key(KEY_ENTER, true)
	await wait(3.6)
	var e := _ends()
	check(e[0] >= 0.0 and e[0] < 0.06, "it begins %.0f ms into the next lump of sound" % (e[0] * 1000))
	check(e[1] > 2.8 and e[1] < 3.1, "held on, it has faded out after %.2f s" % e[1])
	var loudest := 0.0
	for v in all:
		loudest = maxf(loudest, absf(v))
	check(loudest < 0.72 and loudest > 0.5, "at most %.2f of full, before the bus turns it down by %.0f dB" % [loudest, -game.siren.LEVEL])
	var usual := _sharpest(e[0] + 1.1, e[0] + 1.4)      # at the highest note
	var seam := _sharpest(e[0] + 2.3, e[0] + 2.5)
	check(seam < usual, "nothing clicks at the join: %.4f, and %.4f at the highest note" % [seam, usual])
	var ends_ := maxf(_sharpest(0.0, e[0] + 0.08), _sharpest(e[1] - 0.1, e[1] + 0.05))
	check(ends_ < usual, "nor as it starts and stops: %.4f" % ends_)
	if opt.has("out"):
		var w := AudioStreamWAV.new()
		var d := PackedByteArray()
		d.resize(all.size() * 2)
		for i in all.size():
			d.encode_s16(i * 2, int(clampf(all[i], -1, 1) * 32767))
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.mix_rate = int(rate)
		w.data = d
		w.save_to_wav(opt.out.path_join("hear.wav"))
	key(KEY_ENTER, false)
	await wait(0.3)
	var starts := []
	for i in 8:
		_listen()
		key(KEY_ENTER, true)
		await wait(0.12)
		key(KEY_ENTER, false)
		await wait(0.8 + i * 0.013)
		e = _ends()
		starts.append(roundi(e[0] * 1000))
		if i == 0:
			check(e[1] > 0.5 and e[1] < 0.75, "a tap sounds for %.2f s" % e[1])
	check(starts.max() < 30, "how far into the next lump, eight times: %s ms" % [starts])
	print("for comparison, a loop that's always running and is only turned up:")
	var p := AudioStreamPlayer.new()
	p.bus = "Siren"
	p.stream = game.sound.sfx.siren_wail
	p.volume_linear = 0.0
	add_child(p)
	p.play()
	await wait(0.3)
	starts.clear()
	for i in 8:
		_listen()
		p.volume_linear = 0.5
		await wait(0.1)
		p.volume_linear = 0.0
		await wait(0.2 + i * 0.013)
		starts.append(roundi(_ends()[0] * 1000))
	print("      %s ms" % [starts])
	finish()
