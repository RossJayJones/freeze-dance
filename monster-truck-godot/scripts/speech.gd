extends Node
## One helper for everything spoken. If the machine has no voice it does nothing, and the game carries on in silence.

const SOUNDS := {a = "ah", b = "buh", c = "kuh", d = "duh", e = "eh", f = "fff", g = "guh", h = "huh", i = "ih", j = "juh", k = "kuh", l = "lll", m = "mmm",
	n = "nnn", o = "aw", p = "puh", q = "kwuh", r = "rrr", s = "sss", t = "tuh", u = "uh", v = "vvv", w = "wuh", x = "ks", y = "yuh", z = "zzz"}

var voice := ""
var app: Object      # on the TV, speech goes to the Android app: Godot's own asks for the whole voice list again for every line
var until := 0
signal spoke(secs: float)


func _ready():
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


func say(text: String):
	if voice.is_empty() and app == null:
		return
	var ms := 700 + text.length() * 62
	until = Time.get_ticks_msec() + ms
	if app:
		app.say(text)
	else:
		DisplayServer.tts_stop()
		DisplayServer.tts_speak(text, voice, 80, 1.05, 0.95)
	spoke.emit(ms / 1000.0)


func letter(ch: String):
	say(SOUNDS[ch])


func hush():
	until = 0
	if app:
		app.hush()
	elif not voice.is_empty():
		DisplayServer.tts_stop()


func busy() -> bool:
	return Time.get_ticks_msec() < until
