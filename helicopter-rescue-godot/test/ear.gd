extends "res://scripts/speech.gd"
## Test only: writes down what is spoken and when. It stands in for the machine's voice, which this computer may not have,
## and takes as long as one would; recordings are really played. With "silent" there's no machine's voice at all.

var heard := []      # just what was said
var log_ := []       # [time, kind, what, seconds]
var cut := []        # lines that the next one, or a change of scene, stopped before their end
var clashes := []
var mouth := 0.0     # when the machine's voice will have finished


func _ready():
	super()
	voice = "" if OS.get_cmdline_user_args().has("silent") else "test"
	began.connect(func(kind, what, secs):
		if kind == "line" and mouth > clock:
			clashes.append("%s over the machine's voice" % what)
		if log_ and log_[-1][1] == "line" and log_[-1][0] + log_[-1][3] > clock + 0.03:
			cut.append("%s | by %s" % [log_[-1][2], what])
		heard.append(what)
		log_.append([clock, kind, what, secs]))


func _talk(text: String) -> bool:
	if voice == "":
		return false
	mouth = clock + 0.35 + text.length() * 0.055
	return true


func _talking() -> bool:
	return clock < mouth


func _stop_text():
	mouth = 0.0
