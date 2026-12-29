extends Node
## Everything spoken goes through here, one line at a time, and a new line takes the place of the one before. A line that
## somebody has recorded is played. Anything else is said by the machine's voice, and with neither the game carries on in
## silence.
##
## On the TV the machine's voice is the Android app's, as Godot's own asks for the whole list of voices before every line. It
## takes a moment to start speaking, so the lines that mustn't be late (lines.gd, quick) are said into files ahead of time.

const Lines := preload("res://scripts/lines.gd")

## Made by tools/voice.sh. Its "lines" are recordings by what they say, as key() gives it.
const RECORDED := "res://baked/voice.res"

static var recorded := RECORDED          # tests point this at made-up recordings

var lines := {}
var made := {}                           # the machine's voice, said ahead of time
var voice := ""
var app: Object
var player := AudioStreamPlayer.new()
var now := ""                            # "line", which is a recording, "made", "text", which is the machine's voice, or nothing
var clock := 0.0
var from := 0.0
var ends := 0.0
var asked := 0.0
var reading := -1
signal spoke(secs: float)
signal began(kind: String, what: String, secs: float)


func _ready():
	add_child(player)
	if ResourceLoader.exists(recorded):
		lines = load(recorded).get_meta("lines", {})
	if app:
		var want := Lines.quick().filter(func(l): return not lines.has(key(l)))
		app.prepare("\n".join(PackedStringArray(want)))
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


## How a line is looked up: "Freeze!" and "freeze" are the same
static func key(text: String) -> String:
	var s := ""
	for c in text.to_lower():
		if c == " " or (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
			s += c
	return " ".join(s.split(" ", false))


## Cut the silence off the front of a recording, down to a few thousandths of a second, so that it starts when it's asked to
static func trim(clip: AudioStreamWAV) -> AudioStreamWAV:
	if clip == null or clip.format != AudioStreamWAV.FORMAT_16_BITS:
		return clip
	var d := clip.data
	var step := 4 if clip.stereo else 2
	var loudest := 1
	for i in range(0, d.size() - 1, step * 24):
		loudest = maxi(loudest, absi(d.decode_s16(i)))
	var first := 0
	for i in range(0, d.size() - 1, step):
		if absi(d.decode_s16(i)) > loudest * 0.03:
			first = i
			break
	first = maxi(0, first - int(clip.mix_rate * 0.004) * step)
	if first > 0:
		clip.data = d.slice(first)
	return clip


## Say this now, in place of whatever is being said
func say(text: String):
	player.stop()
	from = clock
	var k := key(text)
	var clip: AudioStream = lines.get(k, made.get(k))
	if clip:
		if now == "text":
			_stop_text()
		now = "line" if lines.has(k) else "made"
		player.stream = clip
		player.play()
		ends = clock + clip.get_length() + 0.05
		spoke.emit(clip.get_length() + 0.05)
		began.emit(now, text, clip.get_length())
	elif _talk(text):
		var secs := 0.6 + text.length() * 0.062
		now = "text"
		ends = clock + secs * 1.5 + 1.0      # in case nobody says that it has ended
		spoke.emit(secs)
		began.emit(now, text, secs)
	else:
		now = ""
		ends = clock
		began.emit("", text, 0.0)


func _process(dt):
	clock += dt
	if now == "text" and clock > from + 0.4 and not _talking():
		ends = minf(ends, clock)
	if now and clock >= ends:
		now = ""
	asked += dt
	if reading >= 0 and WorkerThreadPool.is_task_completed(reading):
		WorkerThreadPool.wait_for_task_completion(reading)
		reading = -1
	if app and asked > 0.4 and reading < 0:              # is another of the lines said ahead of time ready? One at a time, so nothing stutters
		asked = 0.0
		var got: String = app.prepared()
		if got:
			var t := got.split("\t")
			reading = WorkerThreadPool.add_task(func():      # off to one side, or the dancing stumbles
				var clip := AudioStreamWAV.load_from_file(t[1])
				if clip and clip.get_length() > 0.1:
					trim(clip)
					(func(): made[key(t[0])] = clip).call_deferred())


func _exit_tree():
	if reading >= 0:
		WorkerThreadPool.wait_for_task_completion(reading)


func busy() -> bool:
	return clock < ends


func hush():
	now = ""
	ends = minf(ends, clock)
	player.stop()
	_stop_text()


## The machine's voice, which stops anything it was saying. False if there isn't one.
func _talk(text: String) -> bool:
	if app:
		app.say(text)                    # it doesn't answer, so don't return what it returns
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
