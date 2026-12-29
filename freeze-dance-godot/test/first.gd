extends "res://test/kit.gd"
## Test only: does anything get made ready in the middle of a game? Run it with empty caches, as after an install:
##   XDG_DATA_HOME=<empty folder> MESA_SHADER_CACHE_DISABLE=true godot --path . res://test/first.tscn
## It goes through every screen twice and says which shaders were compiled where, and the longest frame. After the intro
## there should be none.

var known := {}
var longest := 0.0
var last := 0
var late := 0


func _process(_dt):
	var t := Time.get_ticks_usec()
	if last:
		longest = maxf(longest, (t - last) / 1000.0)
	last = t


## Godot keeps every shader it compiles in a file of its own
func _made(dir := "user://shader_cache") -> Array:
	var out := []
	var d := DirAccess.open(dir)
	if d:
		for f in (d.get_files() if not dir.ends_with("EGL") else []):
			if not known.has(dir + f):
				known[dir + f] = 1
				out.append(dir.trim_prefix("user://shader_cache/"))
		for s in d.get_directories():
			out += _made(dir + "/" + s)
	return out


func tell(what: String):
	var m := _made()
	late += m.size()
	print("%-22s %2d shaders compiled, longest frame %6.1f ms  %s" % [what, m.size(), longest, m if m and what != "start-up" else ""])
	longest = 0.0


func _ready():
	await open()
	await wait(0.5)
	tell("start-up")
	late = 0
	for turn in 2:
		await wait(0.6)
		tell("choosing")
		await tap(KEY_ENTER)
		await wait(0.8)
		tell("what to play")
		await tap(KEY_ENTER)
		await wait(1.2)
		tell("dancing")
		game.freeze()
		await wait(1.0)
		tell("freeze %d" % (turn + 1))
		await tap(KEY_ENTER)
		await wait(3.0)
		tell("wobble")
		game.round_n = 6
		game.thaw()
		await wait(1.5)
		tell("bow")
		game.sleep()
		await wait(2.5)
		tell("sleep")
		await tap(KEY_ENTER)
	await wait(0.6)
	for s in load("res://scripts/moves.gd").STATUES + load("res://scripts/moves.gd").DANCES:
		game.modes()
		game.begin()
		game.hud.say(s.say, s.say.begins_with("Freeze"))
		await wait(0.25)
	tell("every other line")
	check(late == 0, "nothing was compiled after the intro")
	finish()
