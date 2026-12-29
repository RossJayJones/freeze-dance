extends Node
## Everything spoken goes through here, one line at a time: a new line stops the one before. A line somebody has recorded is
## played. Anything else is said by the machine's voice. If there's neither, the game carries on in silence.
##
## Some lines are several sentences, and each is a recording of its own: "Drive the bulldozer to the house! Go around the
## rocks." If one is missing the machine says the whole line, so two voices are never mixed. The one exception is how many gems
## there are: that sentence is made up of numbers if they're recorded, and left out if they aren't, as it's on the screen too.

const Lines := preload("res://scripts/lines.gd")

## Made by tools/voice.sh. Its "lines" are recordings by what they say, as key() gives it.
static var recorded := "res://baked/voice.res"      # tests point this at made-up recordings

var lines := {}
var app: Object                          # on the TV, the Android app: Godot's own asks for the list of voices before every line
var voices := []                         # the machine's English voices, eight at most: their names
var voice := ""
var players := [AudioStreamPlayer.new(), AudioStreamPlayer.new()]
var queue := []                          # recordings still to come: [clip, when it starts in ms]
var until := 0                           # when this line ends, in ms: exact for recordings, a guess for the machine
var clips := false                       # is this line recorded?
var _text := false                       # the machine may be speaking
signal spoke(secs: float)
signal began(kind: String, what: String)


func _ready():
	for p in players:
		add_child(p)
	if ResourceLoader.exists(recorded):
		lines = load(recorded).get_meta("lines", {})
	if app:
		return
	# asked once only: the list is slow to fetch. Godot logs an error if Linux has no speech service, so hush it.
	var loud := Engine.print_error_messages
	Engine.print_error_messages = false
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		var v := DisplayServer.tts_get_voices_for_language("en")
		voices = Array(v).slice(0, 8)
		if not voices.is_empty():
			voice = voices[0]
	Engine.print_error_messages = loud


## The voices to choose from. The app has to ask the TV for its list, which can take a while, so it's fetched when needed.
func choices() -> Array:
	if app and voices.is_empty():
		var got = JSON.parse_string(app.voices())
		if got is Array:
			voices = got.slice(0, 8)
	return voices


func current() -> int:
	return maxi(0, voices.find(app.voice() if app else voice))


func choose(i: int):
	if i < 0 or i >= choices().size():
		return
	voice = voices[i]
	if app:
		app.setVoice(voice)


## How a line is looked up: "Rainbow road." and "rainbow road" are the same
static func key(text: String) -> String:
	var s := ""
	for c in text.to_lower():
		if c == " " or (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
			s += c
	return " ".join(s.split(" ", false))


static func sentences(text: String) -> Array:
	var out := []
	for m in RegEx.create_from_string("[^.!?]+[.!?]*").search_all(text):
		var s := m.get_string().strip_edges()
		if key(s):
			out.append(s)
	return out


## The recordings that make up a line, by key, or none if it isn't all there
static func parts(text: String, have: Dictionary) -> Array:
	if have.has(key(text)):
		return [key(text)]
	var out := []
	var real := false
	var all := sentences(text)
	var i := 0
	while i < all.size():
		var n := all.size() - i          # some recordings are two sentences: "Hooray! You did it!"
		while n > 0 and not have.has(key(" ".join(all.slice(i, i + n)))):
			n -= 1
		if n:
			out.append(key(" ".join(all.slice(i, i + n))))
			real = true
			i += n
			continue
		var k := key(all[i])
		if not k.begins_with("you have "):
			return []
		var w := k.split(" ")
		var bits := ["you have"] + Lines.count(int(w[2])) + [w[3]]
		if bits.size() > 2 and bits.all(func(b): return have.has(b)):
			out.append_array(bits)
		i += 1
	return out if real else []


## Say this now, in place of whatever is being said
func say(text: String):
	if text.begins_with("Wow!") and not lines.has(key(text)) and lines.has(key(Lines.WOW_ANY)):
		text = Lines.WOW_ANY
	var found := parts(text, lines) if lines else []
	if found.is_empty():
		return machine(text)
	var now := Time.get_ticks_msec()
	clips = true
	queue.clear()
	_quiet()
	var at := now
	if _text:
		_stop_text()
		at += 60                         # it takes a moment to go quiet
	for k in found:
		queue.append([lines[k], at])
		at += int(lines[k].get_length() * 1000.0) + (20 if k.is_valid_int() or k == "you have" else 130)
	until = at
	_process(0.0)
	began.emit("line", text)
	spoke.emit((until - now) / 1000.0)


## Say this in the machine's voice even if it's recorded, as when choosing one
func machine(text: String):
	var now := Time.get_ticks_msec()
	clips = false
	queue.clear()
	_quiet()
	_text = true
	if app:
		app.say(text)                    # gives nothing back
	elif voice:
		DisplayServer.tts_stop()
		DisplayServer.tts_speak(text, voice, 80, 1.05, 0.95)
	until = now + 500 + text.length() * 62 if app or voice else now
	began.emit("text" if app or voice else "", text)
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


func _stop_text():
	_text = false
	if app:
		app.hush()
	elif voice:
		DisplayServer.tts_stop()


func hush():
	until = 0
	queue.clear()
	for p in players:
		p.stop()
	_stop_text()


## How much longer this line needs, in seconds
func left() -> float:
	return maxf(0.0, (until - Time.get_ticks_msec()) / 1000.0)
