extends Node
## The music, on a bus of its own. tools/music.py makes the tunes. It goes down while somebody speaks.

const Store := preload("res://scripts/store.gd")
## How loud it is, in dB. The sirens stay below it: test/music.py checks that against LEVEL in siren.gd
const LEVEL := -2.0
const UNDER := -9.0                      # and how much less while there's a voice
const BUS := "Music"

var tunes := {}
var player := AudioStreamPlayer.new()
var playing := ""
var low := 0.0                           # how far it has gone down, 0 to 1
var out := 0.0                           # the same, for when it stops


static func tune(name_: String) -> AudioStreamWAV:
	return Store.thing("tune_" + name_, func():
		var s := AudioStreamWAV.load_from_file("res://music/%s.wav" % name_)
		var n := s.data.size() / 2
		s.data = s.data + s.data.slice(0, 64)          # for a TV that looks a little past the join
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = n
		return s)


func _ready():
	if AudioServer.get_bus_index(BUS) < 0:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, BUS)
		AudioServer.set_bus_send(i, "Master")
		AudioServer.set_bus_volume_db(i, LEVEL)
	for k in ["town", "party"]:
		tunes[k] = tune(k)
	player.bus = BUS
	add_child(player)


## Carries on if it's already this one. "" is silence
func play(name_: String):
	if name_ == playing:
		return
	playing = name_
	if name_ == "":
		return                               # it fades out in _process
	out = 0.0
	player.stream = tunes[name_]
	player.play()


func hold(still: bool):
	player.stream_paused = still


func speak(voice: bool, dt: float):
	low = move_toward(low, 1.0 if voice else 0.0, dt * (6.0 if voice else 1.8))
	out = move_toward(out, 0.0 if playing else 1.0, dt * 3.0)
	player.volume_db = UNDER * low + linear_to_db(maxf(0.0001, 1.0 - out))
	if out >= 1.0 and player.playing:
		player.stop()
