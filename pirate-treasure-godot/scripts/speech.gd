extends Node
## Everything spoken goes through here. A line that somebody has recorded is played. For one that isn't, the machine's voice
## says it, and any lines that go with it, so that one voice says them all. If there's neither, the game carries on at once: nothing ever waits for silence.
## On the TV the machine's voice is the Android app's, as Godot's own asks for the whole list of voices before every line.

const Lines := preload("res://scripts/lines.gd")
const GAP := 0.14                        # between two lines that are said one after the other
const LETTER := 0.24                     # and between the sounds of a word

## Made by tools/voice.sh. Its "lines" are recordings by what they say, as key() gives it, and "letters" the 26 sounds.
const RECORDED := "res://baked/voice.res"

static var recorded := RECORDED          # tests point this at made-up recordings

var lines := {}
var letters := {}
var voice := ""
var app: Object
var player := AudioStreamPlayer.new()
var now := ""                            # "line", which is a recording, "text", which is the machine's voice, or nothing
var clock := 0.0
var from := 0.0                          # when that started, and when it's over: for the machine's voice, roughly
var ends := 0.0
var queue := []                          # what comes after it: texts and recordings
signal began(kind: String, what: String, secs: float)     # kind is as `now`


func _ready():
	add_child(player)
	if ResourceLoader.exists(recorded):
		var r: Resource = load(recorded)
		lines = r.get_meta("lines", {})
		letters = r.get_meta("letters", {})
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


## Say this now, in place of whatever is being said: one line, or a list of them to say one after the other
func say(what):
	var all: Array = what.duplicate() if what is Array else [what]
	var clips := all.filter(func(l): return lines.has(key(l)))
	var must := all.filter(func(l): return not Lines.spare(l))
	# all in one voice: the recordings if every line has one, apart from those that can be left out, or else the machine
	# for the lot. If there's no machine's voice, whatever is recorded is better than nothing.
	if clips and (must.all(func(l): return lines.has(key(l))) or not (app or voice)):
		all = clips
	elif all.size() > 1:
		all = [" ".join(all)]             # the machine says it best in one go
	if now == "text":
		_stop_text()
	now = ""
	player.stop()
	queue = all
	_next()


## One sound of a word. Gives back how long it takes, or 0 if nobody can tell because the machine says it.
func sound_out(group: String) -> float:
	var ls: Array = Lines.letters(group)
	if ls and ls.all(func(l): return letters.has(l)):
		if now == "text":
			_stop_text()
		now = ""
		player.stop()
		queue = ls.map(func(l): return letters[l])
		var secs := 0.0
		for s in queue:
			secs += s.get_length()
		_next(group)
		return secs
	var t: String = Lines.SOUNDS.get(group.to_lower(), group)
	say(t)
	return lines[key(t)].get_length() if lines.has(key(t)) else 0.0


func _next(name_ := ""):
	while queue:
		var it = queue.pop_front()
		from = clock
		var clip: AudioStream = it if it is AudioStream else lines.get(key(it))
		if clip:
			now = "line"
			player.stream = clip
			player.play()
			ends = clock + clip.get_length() + (GAP if queue and not it is AudioStream else 0.0)
			began.emit(now, name_ if it is AudioStream else it, clip.get_length())
			return
		if _talk(it):
			var secs: float = 0.7 + it.length() * 0.062
			now = "text"
			ends = clock + secs * 1.5 + 1.0      # in case nobody says that it has ended
			began.emit(now, it, secs)
			return
		began.emit("", it, 0.0)
	now = ""
	ends = clock


func _process(dt):
	clock += dt
	if now == "text" and clock > from + 0.4 and not _talking():
		ends = minf(ends, clock)
	if now and clock >= ends:
		now = ""
		_next()


func busy() -> bool:
	return now != ""


func hush():
	queue = []
	if now == "text":
		_stop_text()
	now = ""
	ends = minf(ends, clock)
	player.stop()


## The machine's voice, which stops anything it was saying. False if there isn't one.
func _talk(text: String) -> bool:
	if app:
		app.say(text)                    # the Android side gives nothing back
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
