extends Node
## Every sound and tune. The sounds are the web version's own, worked out by tools/sounds.mjs into art/sounds/ and packed
## into baked/things.res by bake/bake.gd. Each of the three shanties is there twice: as the web version plays it (first_),
## and played by recorded instruments (band_, from music/).

const Store := preload("res://scripts/store.gd")
const DIR := "res://art/sounds/"
const TUNES := ["jolly_parrot", "sleepy_lagoon", "treasure_hop"]
const LOUD := {off = 0.0, quiet = 0.22, normal = 0.45}
const HUSH := 0.3                        # how much of the music is left while the game talks

var all: Dictionary                      # name: [stream, how loud it was on the web]
var players := []
var turn := 0
var music := AudioStreamPlayer.new()
var talking := false                     # the music goes quiet for this
var song := ""
var tunes := "band"
var volume := "normal"
var level := 0.0                         # the music's fade, 0..1
var hushed := 1.0
var heard := []                          # for the tests


static func load_all() -> Dictionary:
	return Store.thing("sounds", func():
		var out := {}
		var loud: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "loud.json"))
		for k in loud:
			var s: AudioStream
			if FileAccess.file_exists(DIR + k + ".ogg"):
				s = AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes(DIR + k + ".ogg"))
				s.loop = true
			else:
				s = AudioStreamWAV.load_from_buffer(FileAccess.get_file_as_bytes(DIR + k + ".wav"))
			out[k] = [s, loud[k] / 0.9]
		return out)


func _ready():
	all = load_all()
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	add_child(music)


func play(id: String, k := 1.0):
	heard.append(id)
	if heard.size() > 400:
		heard = heard.slice(200)
	var p: AudioStreamPlayer = players[turn]
	turn = (turn + 1) % players.size()
	p.stream = all[id][0]
	p.volume_db = linear_to_db(all[id][1] * k)
	p.play()


func start_music(i: int):
	if LOUD[volume] <= 0.0:
		stop_music()
		return
	var k: String = tunes + "_" + TUNES[i % 3]
	if not all.has(k):
		k = "first_" + TUNES[i % 3]
	song = k
	level = 0.0
	music.stream = all[k][0]
	music.volume_db = -80
	music.play()


func stop_music():
	song = ""


## Everything stops at once, as when the game is put away
func hush():
	song = ""
	level = 0.0
	music.stop()
	for p in players:
		p.stop()


func _process(dt):
	hushed = move_toward(hushed, HUSH if talking else 1.0, dt * (4.7 if talking else 1.4))
	level = move_toward(level, 1.0 if song else 0.0, dt / (0.3 if song else 0.25))
	if music.playing:
		if level <= 0.0 and song.is_empty():
			music.stop()
		elif song:
			music.volume_db = linear_to_db(maxf(0.0001, level * hushed * LOUD[volume] * all[song][1]))
		else:
			music.volume_db = minf(music.volume_db, linear_to_db(maxf(0.0001, level * hushed * 0.45)))
