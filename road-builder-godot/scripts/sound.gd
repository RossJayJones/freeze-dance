extends Node
## Every sound and song. The effects are our own, worked out by tools/sounds.mjs into art/sounds/, and the songs
## are the web game's tunes, played by a band (music/README.md). All are packed into baked/things.res by bake/bake.gd.

const Store := preload("res://scripts/store.gd")
const DIR := "res://art/sounds/"
const SONGS := ["Bulldozer bounce", "Digger boogie", "Sunny stroll"]
const SONG_LOUD := 0.2                   # they're mastered much louder than the effects
const MUSIC := 0.5                       # how loud the music is, and how much of that is left while the game talks
const HUSH := 0.3

var all: Dictionary                      # name: [stream, how loud to play it]
var players := []
var turn := 0
var music := AudioStreamPlayer.new()
var engine := AudioStreamPlayer.new()
var bus := 0
var duck := 0.0                          # seconds left to stay quiet for
var song := ""
var loud := 1.0
var level := 0.0                         # the music's fade, 0..1
var hushed := 1.0
var hum := 0.0                           # the engine: how loud it is, and should be
var hum_to := 0.0
var speed := 1.0
var heard := []                          # for the tests


static func load_all() -> Dictionary:
	return Store.thing("sounds", func():
		var out := {}
		var loud: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "loud.json"))
		for k in SONGS:
			var o := AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes("res://music/song_%s.ogg" % k.to_lower().replace(" ", "_")))
			o.loop = true
			out[k] = [o, SONG_LOUD]
		for k in loud:
			var s := AudioStreamWAV.load_from_buffer(FileAccess.get_file_as_bytes(DIR + k + ".wav"))
			if k == "engine":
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
	for p in [music, engine]:
		p.bus = "Game"
		add_child(p)
	engine.stream = all.engine[0]


func play(id: String, k := 1.0, pitch := 1.0):
	heard.append(id)
	if heard.size() > 400:
		heard = heard.slice(200)
	var p: AudioStreamPlayer = players[turn]
	turn = (turn + 1) % players.size()
	p.stream = all[id][0]
	p.volume_db = linear_to_db(all[id][1] * k)
	p.pitch_scale = pitch
	p.play()


func start_music(n: int):
	var name_: String = SONGS[posmod(n, SONGS.size())]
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


## The engine ticks over quietly, and works harder while it drives
func rev(on: bool, driving := false):
	hum_to = (0.34 if driving else 0.13) if on else 0.0
	speed = 1.55 if driving else 0.92


## Everything stops at once, as when the game is put away
func hush():
	song = ""
	level = 0.0
	hum = 0.0
	hum_to = 0.0
	music.stop()
	engine.stop()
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
			music.volume_db = linear_to_db(maxf(0.0001, level * hushed * MUSIC * loud))
	hum = move_toward(hum, hum_to, dt * 1.6)
	if hum > 0.0:
		if not engine.playing:
			engine.play()
		engine.pitch_scale = lerpf(engine.pitch_scale, speed, 1.0 - exp(-dt * 9.0))
		engine.volume_db = linear_to_db(maxf(0.0001, hum * lerpf(0.6, 1.0, hushed) * all.engine[1]))
	elif engine.playing:
		engine.stop()
