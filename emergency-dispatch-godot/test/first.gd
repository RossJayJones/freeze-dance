extends "res://test/kit.gd"
## Test only: does anything get made ready in the middle of a game? A new shader stops the TV for half a second. Run it
## with empty caches, as after an install:
##   XDG_DATA_HOME=<empty folder> MESA_SHADER_CACHE_DISABLE=true godot --path . res://test/first.tscn -- level=medium
## It goes through every screen, and says which shaders were compiled where, the longest frame and the most draw calls.

var known := {}
var longest := 0.0
var all_longest := 0.0
var most := 0
var all_most := 0
var last := 0
var late := 0


func _process(dt):
	super(dt)
	var t := Time.get_ticks_usec()
	if last:
		longest = maxf(longest, (t - last) / 1000.0)
	last = t
	if is_instance_valid(game) and game.quality:
		most = maxi(most, game.quality.draws())


## Godot keeps every shader it compiles in a file of its own
func _made(dir := "user://shader_cache") -> Array:
	var out := []
	var d := DirAccess.open(dir)
	if d:
		for f in (d.get_files() if not dir.ends_with("EGL") else []):
			if not known.has(dir + f):
				known[dir + f] = 1
				out.append(dir.trim_prefix("user://shader_cache/").left(60) + "/" + f)
		for s in d.get_directories():
			out += _made(dir + "/" + s)
	return out


func tell(what: String):
	var m := _made()
	late += m.size()
	print("%-22s %2d shaders compiled, longest frame %6.1f ms, %d draw calls at most  %s" % [what, m.size(), longest, most, m if m and what != "start-up" else ""])
	if what != "start-up":
		all_longest = maxf(all_longest, longest)
		all_most = maxi(all_most, most)
	longest = 0.0
	most = 0


func _ready():
	await open()
	await wait(0.5)
	tell("start-up")
	check(late > 0, "the caches were empty")
	late = 0
	await wait(1.0)
	tell("title")
	for n in 5:
		skip_to = n
		await tap(KEY_ENTER)
		game.deck = game.Calls.CALLS.duplicate()
		game.nth = n
		await wait(1.0)
		tell("whose turn")
		await tap(KEY_ENTER)
		await wait(1.5)
		tell("the phone")
		await tap(KEY_ENTER)
		await wait(1.5)
		tell("the %s" % the_call().place)
		await tap(KEY_ENTER)
		await wait(0.6)
		await choose((game.Calls.VEHICLES.find(the_call().vehicle) + 1) % 3)
		await tap(KEY_ENTER)
		await wait(2.0)
		tell("a banana")
		await choose()
		await tap(KEY_ENTER)
		await scene("drive")
		await waiting()
		if n == 0:
			await wait(3.5)
			tell("waiting, the reminder")
		while await waiting():
			await tap(KEY_ENTER, 1.0)
		tell("the siren and traffic")
		await scene("end")
		tell("the %s" % the_call().rescue)
		await wait(3.0)
		tell("the cheer")
		if n < 4:
			await tap(KEY_ESCAPE)
			await wait(0.6)
	await scene("party", 20)
	await wait(4.5)
	tell("the celebration")
	await tap(KEY_ESCAPE)
	await wait(1.0)
	tell("title again")
	check(late == 0, "nothing was compiled after the intro")
	print("longest frame after the start: %.1f ms. Most draw calls: %d" % [all_longest, all_most])
	finish()
