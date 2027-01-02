extends Node
## Everything spoken goes through here, one line at a time: a new line stops the one before. A line somebody has recorded
## is played. Anything else is said by the machine's voice. If there's neither, the game carries on in silence.
##
## Long lines are made of short recordings: "Fox's turn! Point the arrow. Then press OK." is two. If any of them is
## missing, the machine says the whole line, so two voices are never mixed in one. bake/lines.txt lists the recordings.

## Made by tools/voice.sh: the recordings, by what they say, as key() gives it
static var recorded := "res://baked/voice.res"

var lines := {}
var voice := ""
var app: Object      # on the TV, speech goes to the Android app: Godot's own asks for the whole voice list again for every line
var players := [AudioStreamPlayer.new(), AudioStreamPlayer.new()]
var queue := []      # the recordings still to come: [clip, when it starts in ms]
var until := 0       # when this line ends, in ms. For recordings it's exact; for the machine's voice it's a guess.
var clips := false   # is this line recorded?
var _text := false   # the machine's voice may be speaking
signal spoke(secs: float)


func _ready():
	for p in players:
		add_child(p)
	if ResourceLoader.exists(recorded):
		lines = load(recorded).get_meta("lines", {})
	if app:
		return
	# asked once only: the list is slow to fetch on the TV. Godot logs an error if Linux has no speech service, so hush it.
	var loud := Engine.print_error_messages
	Engine.print_error_messages = false
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		var v := DisplayServer.tts_get_voices_for_language("en")
		if v.is_empty():
			for any in DisplayServer.tts_get_voices():
				v.append(any.id)
				break
		if not v.is_empty():
			voice = v[0]
	Engine.print_error_messages = loud


## How a line is looked up: "Iron!", "iron." and "Iron" are all the same
static func key(text: String) -> String:
	var s := ""
	for c in text.to_lower():
		if c == " " or (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
			s += c
	return " ".join(s.split(" ", false))


## The recordings that make up a line, as few as possible, or none if any part is missing. A line can be cut after a
## full stop, a comma and so on, and on either side of a number.
static func parts(text: String, have: Dictionary) -> Array:
	var bits := []
	for m in RegEx.create_from_string("[0-9]+|[^.,!?0-9]+").search_all(text):
		var k := key(m.get_string())
		if k:
			bits.append(k)
	return _join(bits, have)


static func _join(bits: Array, have: Dictionary) -> Array:
	for n in range(bits.size(), 0, -1):
		var k := " ".join(bits.slice(0, n))
		if have.has(k):
			if n == bits.size():
				return [k]
			var rest := _join(bits.slice(n), have)
			if rest:
				return [k] + rest
	return []


func say(text: String):
	var now := Time.get_ticks_msec()
	var found := parts(text, lines) if lines else []
	clips = not found.is_empty()
	queue.clear()
	_quiet()
	if clips:
		var at := now
		if _text:
			_stop_text()
			at += 60             # it takes a moment to go quiet
		for i in found.size():
			queue.append([lines[found[i]], at])
			at += int(lines[found[i]].get_length() * 1000.0) + (30 if found[i].is_valid_int() or (i + 1 < found.size() and found[i + 1].is_valid_int()) else 110)
		until = at - 30
		_process(0.0)
	else:
		# how long it should take. The game waits this long even where there's no voice, so its timing is the same
		until = now + 700 + text.length() * 62
		_talk(text)
	spoke.emit((until - now) / 1000.0)


func _process(_dt):
	if queue and Time.get_ticks_msec() >= queue[0][1]:
		players[0].stream = queue.pop_front()[0]
		players[0].volume_db = 0.0
		players[0].play()


## Fade out whatever recording is playing, quickly, but without a click
func _quiet():
	if not players[0].playing:
		return
	players.reverse()
	create_tween().tween_property(players[1], "volume_db", -50.0, 0.05).finished.connect(players[1].stop)
	players[0].stop()


func _talk(text: String):
	_text = true
	if app:
		app.say(text)
	elif not voice.is_empty():
		DisplayServer.tts_stop()
		DisplayServer.tts_speak(text, voice, 80, 1.05, 0.95)


func _stop_text():
	_text = false
	if app:
		app.hush()
	elif not voice.is_empty():
		DisplayServer.tts_stop()


func hush():
	until = 0
	queue.clear()
	for p in players:
		p.stop()
	_stop_text()


func busy() -> bool:
	return Time.get_ticks_msec() < until


## How much longer a recording needs. Nothing for the machine's voice, whose end is only a guess.
func left() -> float:
	return maxf(0.0, (until - Time.get_ticks_msec()) / 1000.0) if clips else 0.0
