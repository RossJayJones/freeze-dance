extends Node
## Everything spoken goes through here, one thing at a time. A letter or a line that somebody has recorded is played;
## anything else is said by the machine's voice. If there's neither, the game carries on in silence.
##
## A new line or letter stops the one before, except that a letter's recording, which is short, is always heard out.

## For the machine's voice. They're all written as little words: with no vowel, a voice may spell out the letters instead.
const SOUNDS := {a = "ah", b = "buh", c = "kuh", d = "duh", e = "eh", f = "fuh", g = "guh", h = "huh", i = "ih", j = "juh", k = "kuh", l = "luh", m = "muh",
	n = "nuh", o = "aw", p = "puh", q = "kwuh", r = "ruh", s = "suh", t = "tuh", u = "uh", v = "vuh", w = "wuh", x = "icks", y = "yuh", z = "zuh"}
## Made by tools/voice.sh. Its "letters" are recordings by letter, and its "lines" by what they say, as key() gives it.
const RECORDED := "res://baked/voice.res"

var letters := {}
var lines := {}
var voice := ""
var app: Object      # on the TV, speech goes to the Android app: Godot's own asks for the whole voice list again for every line
var player := AudioStreamPlayer.new()
var queue := []      # what's still to come: {letter, line or text; gap: seconds of quiet before it; go: called as it starts}
var now := ""        # "letter" or "line", which are recordings, "text", which is the machine's voice, or nothing
var clock := 0.0     # seconds
var from := 0.0      # when that started, and when it ends or, for the machine's voice, must have ended
var until := 0.0
var free_at := 0.0   # when the last thing ended
signal spoke(secs: float)
signal began(kind: String, what: String, secs: float)     # kind is as `now`


func _ready():
	add_child(player)
	if ResourceLoader.exists(RECORDED):
		var r: Resource = load(RECORDED)
		letters = r.get_meta("letters", {})
		lines = r.get_meta("lines", {})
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


## How a line is looked up: "Mud!", "mud." and "mud" are all the same
static func key(text: String) -> String:
	var s := ""
	for c in text.to_lower():
		if c == " " or (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
			s += c
	return " ".join(s.split(" ", false))


## The recordings that make up a line, or none if any part is missing: two voices are never mixed in one line. The garage's
## lines don't all have one of their own: "Red on!" is only "Red!", and "You got stars!" is "You got it!".
func parts(text: String) -> Array:
	var k := key(text)
	var tries := [[k]]
	if k.ends_with(" on"):
		tries.append([k.trim_suffix(" on")])
	if k.ends_with(" looking good"):
		tries.append([k.trim_suffix(" looking good"), "looking good"])
	if k.begins_with("you got "):
		tries.append(["you got it"])
	for t in tries:
		if t.all(func(p): return lines.has(p)):
			return t
	return []


## Whether a line can be heard at all
func can(text: String) -> bool:
	return app != null or voice != "" or not parts(text).is_empty()


func say(text: String):
	run([{text = text}])


## A letter's sound. Two picked up close together are both heard, one after the other.
func letter(ch: String):
	if now == "letter" and queue.size() < 2 and queue.all(func(q): return q.has("letter")):
		queue.append({letter = ch, gap = 0.03})
	else:
		run([{letter = ch}])


## Several things in a row, each starting when the one before has really ended. This takes the place of whatever was
## being said or still to come.
func run(items: Array):
	queue.clear()
	for item in items:
		var clips := parts(item.text) if item.has("text") else []
		for i in clips.size():
			queue.append({line = clips[i], gap = 0.12} if i else item.merged({line = clips[i]}))
		if clips.is_empty():
			queue.append(item)
	if now == "text" and _clip(queue[0]):
		_stop_text()
		free_at = clock + 0.06      # it takes a moment to go quiet
	if now == "line":
		player.stop()
		free_at = clock + 0.03
	if now != "letter":
		now = ""
	_next()


func _clip(item: Dictionary) -> AudioStream:
	return lines[item.line] if item.has("line") else letters.get(item.letter) if item.has("letter") else null


## How long a letter's sound lasts. The machine is given a short time, so that it starts just before it's wanted.
func length(ch: String) -> float:
	return letters[ch].get_length() if letters.has(ch) else 0.2


func _process(dt):
	clock += dt
	if now or queue:
		_next()


func _next():
	if now and (clock >= until or (now == "text" and clock > from + 0.3 and not _talking())):
		now = ""
		free_at = clock
	while now == "" and queue and clock >= free_at + queue[0].get("gap", 0.0):
		var item: Dictionary = queue.pop_front()
		if item.has("go"):
			item.go.call()
		var clip := _clip(item)
		from = clock
		if clip:
			now = "line" if item.has("line") else "letter"
			until = clock + clip.get_length() + 0.03
			player.stream = clip
			player.play()
			spoke.emit(clip.get_length() + 0.08)
			began.emit(now, item[now], clip.get_length())
		else:
			var text: String = SOUNDS[item.letter] if item.has("letter") else item.text
			var secs := 0.7 + text.length() * 0.062
			if _talk(text):
				now = "text"
				until = clock + secs * 2 + 1.5      # in case nobody says that it has ended
				spoke.emit(secs)
				began.emit(now, text, secs)
			else:
				free_at = clock


## The machine's voice, which stops anything it was saying. False if there isn't one.
func _talk(text: String) -> bool:
	if app:
		app.say(text)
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
	elif not voice.is_empty():
		DisplayServer.tts_stop()


func hush():
	queue.clear()
	now = ""
	free_at = 0.0
	player.stop()
	_stop_text()


func busy() -> bool:
	return now != "" or not queue.is_empty()
