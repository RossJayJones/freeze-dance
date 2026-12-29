extends Node
## Every sound and song. They're the first Helicopter Rescue's own, worked out by tools/sounds.mjs into art/sounds/ and
## packed into baked/things.res by bake/bake.gd.

const Store := preload("res://scripts/store.gd")
const DIR := "res://art/sounds/"
const MUSIC := 0.32                      # how loud the music is, and how much of that is left while the game talks
const HUSH := 0.3

var all: Dictionary                      # name: [stream, how loud it was on the web]
var players := []
var turn := 0
var music := AudioStreamPlayer.new()
var rotor := AudioStreamPlayer.new()
var bus := 0
var duck := 0.0                          # seconds left to stay quiet for
var song := ""
var loud := 1.0
var level := 0.0                         # the music's fade, 0..1
var hushed := 1.0
var hum := 0.0
var hum_on := false
var heard := []                          # for the tests


static func load_all() -> Dictionary:
	return Store.thing("sounds", func():
		var out := {}
		var loud: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "loud.json"))
		for k in loud:
			var file: String = DIR + ("song_%s.ogg" % k.to_lower().replace(" ", "_") if k[0] != k[0].to_lower() else k + ".wav")
			var s: AudioStream
			if file.ends_with(".ogg"):
				s = AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes(file))
				s.loop = true
			else:
				s = AudioStreamWAV.load_from_buffer(FileAccess.get_file_as_bytes(file))
				if k == "rotor":
					s.loop_mode = AudioStreamWAV.LOOP_FORWARD
					s.loop_end = s.data.size() / 2
			out[k] = [s, loud[k] / 0.9]
		return out)


func _ready():
	all = load_all()
	bus = AudioServer.bus_count
	AudioServer.add_bus(bus)
	AudioServer.set_bus_name(bus, "Game")
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.bus = "Game"
		add_child(p)
		players.append(p)
	for p in [music, rotor]:
		p.bus = "Game"
		add_child(p)
	rotor.stream = all.rotor[0]


func play(id: String, k := 1.0, pitch := 1.0):
	heard.append(id)
	if heard.size() > 400:
		heard = heard.slice(200)
	var p: AudioStreamPlayer = players[turn]
	turn = (turn + 1) % players.size()
	p.stream = all[id][0]
	p.volume_db = linear_to_db(all[id][1] * k * 1.6)
	p.pitch_scale = pitch
	p.play()


func start_music(name_: String):
	if song == name_ and music.playing:
		return
	song = name_
	level = 0.0
	music.stream = all[name_][0]
	loud = all[name_][1]
	music.volume_db = -80
	music.play()


func stop_music():
	song = ""


## The rotor's hum: k is how fast it's flying, 0..1
func rev(k: float, on := true):
	hum_on = on
	if on:
		rotor.pitch_scale = lerpf(rotor.pitch_scale, 1.0 + 0.5 * k, 0.06)


## Everything stops at once, as when the game is put away
func hush():
	song = ""
	level = 0.0
	hum = 0.0
	hum_on = false
	music.stop()
	rotor.stop()
	for p in players:
		p.stop()


func _process(dt):
	duck = maxf(0.0, duck - dt)
	hushed = move_toward(hushed, HUSH if duck > 0.0 else 1.0, dt * (4.7 if duck > 0.0 else 1.2))
	level = move_toward(level, 1.0 if song else 0.0, dt / (1.5 if song else 0.3))
	if music.playing:
		if level <= 0.0 and song.is_empty():
			music.stop()
		else:
			music.volume_db = linear_to_db(maxf(0.0001, level * hushed * MUSIC * loud * 1.6))
	hum = move_toward(hum, 1.0 if hum_on else 0.0, dt / (0.8 if hum_on else 0.4))
	if hum > 0.0:
		if not rotor.playing:
			rotor.play()
		rotor.volume_db = linear_to_db(maxf(0.0001, hum * all.rotor[1] * 1.6))
	elif rotor.playing:
		rotor.stop()
