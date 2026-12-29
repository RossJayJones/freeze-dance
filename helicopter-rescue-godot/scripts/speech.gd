extends Node
## Everything spoken goes through here, one line at a time. A line that somebody has recorded is played. For one that isn't,
## a recording that says nearly the same will do (lines.gd), and failing that the machine's voice says it. If there's
## none of these the game carries on at once: nothing ever waits for silence.
## On the TV the machine's voice is the Android app's, as Godot's own asks for the whole list of voices before every line.

const Lines := preload("res://scripts/lines.gd")

## Made by tools/voice.sh. Its "lines" are recordings by what they say, as key() gives it.
const RECORDED := "res://baked/voice.res"

static var recorded := RECORDED          # tests point this at made-up recordings

var lines := {}
var voice := ""
var app: Object
var player := AudioStreamPlayer.new()
var now := ""                            # "line", which is a recording, "text", which is the machine's voice, or nothing
var clock := 0.0
var from := 0.0                          # when that started, and when it's over: for the machine's voice, roughly
var ends := 0.0
var queue := []                          # said once that one is done, so that they don't cut each other off: [words, still true?]
signal spoke(secs: float)
signal began(kind: String, what: String, secs: float)     # kind is as `now`


func _ready():
	add_child(player)
	if ResourceLoader.exists(recorded):
		lines = load(recorded).get_meta("lines", {})
	if app:
		return
	# Godot logs an error if Linux has no speech service, so hush it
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


## How a line is looked up: "Look out!" and "look out" are the same
static func key(text: String) -> String:
	var s := ""
	for c in text.to_lower():
		if c == " " or (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
			s += c
	return " ".join(s.split(" ", false))


## Say this now, in place of whatever is being said. Gives back what was really said, which may be a line that stands in.
func say(text: String) -> String:
	player.stop()
	if not lines.has(key(text)):
		for other in Lines.stand_ins(text):
			if lines.has(key(other)):
				text = other
				break
	from = clock
	var clip: AudioStream = lines.get(key(text))
	if clip:
		if now == "text":
			_stop_text()
		now = "line"
		player.stream = clip
		player.play()
		ends = clock + clip.get_length() + 0.1
		spoke.emit(clip.get_length() + 0.1)
		began.emit(now, text, clip.get_length())
	elif _talk(text):
		var secs := 0.7 + text.length() * 0.062
		now = "text"
		ends = clock + secs * 1.5 + 1.0      # in case nobody says that it has ended
		spoke.emit(minf(6.0, secs))
		began.emit(now, text, secs)
	else:
		now = ""
		ends = clock
		began.emit("", text, 0.0)
	return text


## Say this once the line being said is done. If another cuts in meanwhile, it waits for that one too. By then it may no
## longer be true, and `still` says whether it is.
func soon(text: String, still := Callable()):
	if busy():
		queue.append([text, still])
	else:
		say(text)


func _process(dt):
	clock += dt
	if now == "text" and clock > from + 0.4 and not _talking():
		ends = minf(ends, clock)
	if now and clock >= ends:
		now = ""
	while queue and not now:
		var q: Array = queue.pop_front()
		if q[1].is_null() or q[1].call():
			say(q[0])


func busy() -> bool:
	return clock < ends or not queue.is_empty()


## How long since the last line ended, in seconds
func quiet_for() -> float:
	return 0.0 if busy() else clock - ends


func hush():
	queue.clear()
	now = ""
	ends = minf(ends, clock)
	player.stop()
	_stop_text()


## The machine's voice, which stops anything it was saying. False if there isn't one.
func _talk(text: String) -> bool:
	if app:
		app.say(text)                    # gives nothing back
		return true
	if voice.is_empty():
		return false
	DisplayServer.tts_stop()
	DisplayServer.tts_speak(text, voice, 80, 1.05, 0.95)
	return true


func _talking() -> bool:
	return app.talking() if app else DisplayServer.tts_is_speaking()


func _stop_text():
	if app:
		app.hush()
	elif voice:
		DisplayServer.tts_stop()
