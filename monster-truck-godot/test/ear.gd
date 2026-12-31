extends "res://scripts/speech.gd"
## Test only: writes down what is spoken and when. It stands in for the machine's voice, which this computer may not have,
## and takes as long as one would; recordings are really played. It complains if two things are ever heard at once.

var plain := false   # see kit.gd
var heard := []      # just what was said
var log_ := []       # [time, kind, what, seconds]
var clashes := []
var cut := []        # recorded lines that the next thing, or a change of scene, stopped before their end
var mouth := 0.0     # when the machine's voice will have finished


func _ready():
	super()
	if plain:
		lines = {}
	voice = "" if OS.get_cmdline_user_args().has("silent") else "test"
	began.connect(func(kind, what, secs):
		if kind != "text" and mouth > clock:
			clashes.append("%s %s over the machine's voice" % [kind, what])
		if log_ and log_[-1][1] == "line" and log_[-1][0] + log_[-1][3] > clock:
			cut.append("%s, %.2f s before its end, by %s" % [log_[-1][2], log_[-1][0] + log_[-1][3] - clock, what])
		if log_ and log_[-1][1] == "letter" and log_[-1][0] + log_[-1][3] > clock:
			clashes.append("%s %s over %s" % [kind, what, log_[-1][2]])
		heard.append(SOUNDS[what] if kind == "letter" else what)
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


func hush():
	if now == "line" and clock < until - 0.03:
		cut.append("%s, %.2f s before its end, by quiet" % [log_[-1][2], until - 0.03 - clock])
	super()
