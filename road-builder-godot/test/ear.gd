extends "res://scripts/speech.gd"
## Test only: writes down what is spoken and when, instead of a machine's voice, which this computer may not have. Recordings are
## really played. With "silent" there's no machine's voice at all.

var heard := []                          # just what was said
var log_ := []                           # [ms, kind, what, seconds]


func _ready():
	super()
	voices = ["one", "two", "three"]
	voice = "" if OS.get_cmdline_user_args().has("silent") else "one"
	began.connect(func(kind, what):
		heard.append(what)
		log_.append([Time.get_ticks_msec(), kind, what, left()]))


func machine(text: String):
	if app:
		return super(text)
	var was := voice
	voice = ""                           # don't really speak
	super(text)
	voice = was
	if was:
		until = Time.get_ticks_msec() + 500 + text.length() * 62


func _stop_text():
	_text = false
	if app:
		app.hush()
