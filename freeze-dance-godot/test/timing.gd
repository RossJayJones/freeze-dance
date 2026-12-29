extends "res://test/kit.gd"
## How closely the dancing keeps to the music, and how quickly the music stops. It listens to what the game really sends
## to the sound card.  -- secs=20 who=0

var tap_ := AudioEffectCapture.new()
var mixed := 0                           # samples sent to the sound card since the music started
var loud_until := 0


func _ready():
	await open()
	tap_.buffer_length = 2.0
	AudioServer.add_bus_effect(0, tap_)
	AudioServer.add_bus(1)               # everything but the music goes somewhere silent
	AudioServer.set_bus_mute(1, true)
	for p in game.sound.players:
		p.bus = AudioServer.get_bus_name(1)
	var rate := AudioServer.get_mix_rate()
	for i in int(opt.get("who", "0")):
		await tap(KEY_RIGHT)
	await wait(0.5)
	await tap(KEY_ENTER)
	await wait(0.5)
	await tap(KEY_RIGHT)
	await tap(KEY_ENTER)                 # DJ: it dances until it's told to stop
	game.hero.go("stomp", 0.2)
	await wait(1.0)
	# against the samples themselves
	var offs := []
	var smooth := []
	var lands := []
	var up := 0.0
	var base := 9.0
	var last: float = game.sound.pos
	var secs := float(opt.get("secs", "20"))
	var t := 0.0
	while t < secs:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		offs.append(game.sound.off * 1000.0)
		smooth.append((game.sound.pos - last - dt) * 1000.0)
		last = game.sound.pos
		var b: float = game.sound.beat()
		var foot: float = maxf(game.hero.ends[3].y, game.hero.ends[4].y)
		base = minf(base, foot)
		foot -= base
		if up > 0.08 and foot < 0.012 and t > 1.5:      # a stamp lands
			lands.append((b - roundf(b)) * 60000.0 / game.sound.tune.bpm)
			up = 0.0
		up = maxf(up, foot)
	say_("clock against the sound card", offs)
	say_("unevenness from frame to frame", smooth)
	say_("stamps against the beat", lands)
	# the stop
	var gaps := []
	var react := []
	for i in 6:
		await until(func(): return game.scene == "dance" and game.clock - game.scene_at > 1.2)
		tap_.clear_buffer()
		var from := Time.get_ticks_usec()
		key(KEY_ENTER, true)
		await until(func(): return game.scene == "freeze")
		react.append((Time.get_ticks_usec() - from) / 1000.0)
		key(KEY_ENTER, false)
		await wait(0.3)
		var n := tap_.get_frames_available()
		var got := tap_.get_buffer(n)
		var end := 0
		for k in n:
			if absf(got[k].x) > 0.002:
				end = k
		gaps.append(end * 1000.0 / rate)
		await wait(0.6)
		await tap(KEY_ENTER)
	say_("press to freeze", react)
	print(gaps)
	say_("sound still mixed after the press", gaps)
	print("mix rate %d, output latency %.1f ms" % [rate, AudioServer.get_output_latency() * 1000])
	finish()


func say_(what: String, a: Array):
	var s := a.duplicate()
	s.sort()
	var sum := 0.0
	for x in a:
		sum += absf(x)
	print("%s: %d, average size %.1f ms, middle %.1f, from %.1f to %.1f" % [what, a.size(), sum / maxi(1, a.size()), s[s.size() / 2] if s else 0.0, s[0] if s else 0.0, s[-1] if s else 0.0])
