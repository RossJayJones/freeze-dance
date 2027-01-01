extends Node
## The sound effects, the dancers' tunes, and the clock that everybody dances to: which beat of the tune is coming out of the
## loudspeaker right now.
##
## The tunes are in music/, one for each dancer, with their tempo and good places to start in tunes.json. While one is
## missing there, the first Freeze Dance's takes its place (art/standin/, made by tools/sounds.mjs).

const Store := preload("res://scripts/store.gd")
const DIR := "res://art/sounds/"
const BAKED := "res://baked/tune_%s.res"
const TUNES := ["res://music/", "res://art/standin/"]
const LOUD := {ice = 1.0, giggle = 0.8, tick = 0.7, win = 0.9, thaw = 0.9, sleep = 1.0, press = 0.8, whoosh = 0.5, bump = 0.6}
const MUSIC := 0.62
const TALK := 0.40                       # how much of the music is left while somebody talks

var all: Dictionary
var tunes: Dictionary
var players := []
var turn := 0
var music := AudioStreamPlayer.new()
var tune := {}                           # what's playing: {file, bpm, beats, seconds, starts, from}
var streams := {}                        # the tunes, ready to play. Opened off to one side, as it takes a slow TV a moment
var opening := {}
var lock := Mutex.new()
var playing := false
var loud := 1.0
var duck := 0.0                          # seconds left to stay quieter for
var hushed := 1.0
var dip_t := -1.0                        # the trick: the music nearly stops, and comes back
var latency := 0.0                       # between a sound being mixed and being heard
var asked := 0.0
var app: Object
var late := 0.0                          # what Godot doesn't know about, in seconds, and what's been asked for on top (sync=)
var more := 0.0
var pos := 0.0                           # seconds into the tune as it's heard, smoothed, never wrapped
var rounds := 0                          # how often it has come round
var raw := 0.0
var left_at := {}                        # where each tune was stopped, in beats
var heard := []                          # for the tests
var lost := 0
var off := 0.0                           # how far the smoothed clock is from the sound card's, in seconds


static func load_all() -> Dictionary:
	return Store.thing("sounds", func():
		var out := {}
		for k in LOUD:
			out[k] = AudioStreamWAV.load_from_buffer(FileAccess.get_file_as_bytes(DIR + k + ".wav"))
		return out)


static func load_tunes() -> Dictionary:
	return Store.thing("tunes", func():
		var out := {}
		for id in ["biscuit", "stomper", "beep", "pip"]:
			for dir in TUNES:
				var t := _tune(dir, id)
				if t:
					out[id] = t
					break
		return out)


## One tune and what's known about it, or nothing if it isn't there or makes no sense
static func _tune(dir: String, id: String) -> Dictionary:
	if not FileAccess.file_exists(dir + "tunes.json"):
		return {}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(dir + "tunes.json")) != OK or not j.data is Dictionary or not j.data.get(id) is Dictionary:
		return {}
	var t: Dictionary = j.data[id]
	var file: String = dir + str(t.get("file", id + ".ogg"))
	if not FileAccess.file_exists(file) or float(t.get("bpm", 0)) < 40 or float(t.get("beats", 0)) < 8:
		return {}
	var f := FileAccess.open(file, FileAccess.READ)
	if f.get_buffer(4).get_string_from_ascii() != "OggS":
		return {}
	var starts := []
	for b in t.get("restart_beats", [0]):
		if float(b) >= 0.0 and float(b) < float(t.beats):
			starts.append(float(b))
	return {file = file, bpm = float(t.bpm), beats = float(t.beats), seconds = float(t.beats) * 60.0 / float(t.bpm), starts = starts if starts else [0.0], from = dir}


func _ready():
	if app:                              # Godot can't tell on Android: the device's own part, and Godot's two buffers of 1024
		late = app.soundDelay() / 1000.0 + 2048.0 / AudioServer.get_mix_rate()
		more = app.option("sync").to_float() / 1000.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("sync="):
			more = a.trim_prefix("sync=").to_float() / 1000.0
	all = load_all()
	tunes = load_tunes()
	for id in tunes:
		opening[id] = WorkerThreadPool.add_task(func(): _open(id))
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	add_child(music)
	latency = _latency()


func _open(id: String):
	var baked := BAKED % id
	var ogg: PackedByteArray = load(baked).get_meta("ogg") if Store.from_file and ResourceLoader.exists(baked) else FileAccess.get_file_as_bytes(tunes[id].file)
	var s := AudioStreamOggVorbis.load_from_buffer(ogg)
	s.loop = true
	lock.lock()                          # four of these run at once, and a dictionary can only take one at a time: it crashed
	streams[id] = s
	lock.unlock()


func stream(id: String) -> AudioStream:
	if opening.has(id):
		WorkerThreadPool.wait_for_task_completion(opening[id])
		opening.erase(id)
	return streams[id]


func _exit_tree():
	for id in opening.keys():
		stream(id)


## Asked only now and then, as it's slow on some machines
func _latency() -> float:
	return clampf(maxf(AudioServer.get_output_latency(), late) + more, 0.0, 0.5)


func play(id: String, k := 1.0, pitch := 1.0):
	heard.append(id)
	if heard.size() > 200:
		heard = heard.slice(100)
	var p: AudioStreamPlayer = players[turn]
	turn = (turn + 1) % players.size()
	p.stream = all[id]
	p.volume_db = linear_to_db(LOUD[id] * k)
	p.pitch_scale = pitch
	p.play()


# ---------------------------------------------------------------- the tune

## fresh: from its beginning. Otherwise from the next good place after where it was stopped, so that all of it gets heard
func start(id: String, k := 1.0, fresh := false):
	tune = tunes[id]
	loud = k
	var from: float = tune.starts[0]
	if not fresh and left_at.has(id):
		for b in tune.starts:
			if b > left_at[id] + 1.0:
				from = b
				break
	dip_t = -1.0
	hushed = 1.0
	rounds = 0
	raw = from * 60.0 / tune.bpm
	latency = _latency()
	pos = raw - latency
	lost = 3                             # it's right from the first look
	playing = true
	music.stream = stream(id)
	music.volume_db = linear_to_db(MUSIC * loud)
	music.play(raw)


## At once: whatever isn't mixed yet is never heard
func stop():
	if playing:
		for id in tunes:
			if tunes[id] == tune:
				left_at[id] = fposmod(beat(), tune.beats)
	playing = false
	music.stop()


## The beat that's being heard right now. It carries on counting as the tune comes round again.
func beat(ahead := 0.0) -> float:
	return (pos + ahead) * tune.bpm / 60.0 if tune else 0.0


## The trick on the dancers: nearly silent for a moment, then back
func dip():
	dip_t = 0.0


## The whole game stands still (away.gd), and the tune with it. Nothing else is worth finishing afterwards
func pause():
	for p in players:
		p.stop()


func carry_on():
	lost = 3                             # the clock is put right at the first look


func hush():
	stop()
	for p in players:
		p.stop()


func _process(dt: float):
	if not playing:
		return
	asked += dt
	if asked > 5.0:
		asked = 0.0
		latency = _latency()
	# where the sound card is
	var at := music.get_playback_position()
	if at < raw - tune.seconds * 0.5:
		rounds += 1
	raw = at
	var true_pos := at + rounds * float(tune.seconds) + minf(AudioServer.get_time_since_last_mix(), 0.2) - latency
	# follow it smoothly: it comes in lumps, one for each piece of sound that's mixed
	pos += dt
	off = true_pos - pos
	lost = lost + 1 if absf(off) > 0.050 else 0
	if lost > 3:                         # really out of step, as when the machine has been busy. Once alone is a misreading
		pos = true_pos
		lost = 0
	elif lost:
		pass
	else:
		pos += off * (1.0 - exp(-dt * 5.0))
	duck = maxf(0.0, duck - dt)
	hushed = move_toward(hushed, TALK if duck > 0.0 else 1.0, dt * (5.0 if duck > 0.0 else 1.6))
	music.volume_db = linear_to_db(maxf(0.0005, MUSIC * loud * hushed * trick(dt)))


## How much of the music the trick leaves: down in 0.12 s, and back after 0.75 s
func trick(dt: float) -> float:
	if dip_t < 0.0:
		return 1.0
	dip_t += dt
	if dip_t > 0.9:
		dip_t = -1.0
		return 1.0
	return clampf(maxf(1.0 - dip_t / 0.12, (dip_t - 0.75) / 0.15), 0.06, 1.0)
