extends "res://test/kit.gd"
## Whole games, start to finish, with real key presses: every mode with every dancer, until every dance, statue and
## exercise has been seen.  -- who=0,1,2,3 mode=0,1,2 level=medium speed=4

const Lines := preload("res://scripts/lines.gd")
const Moves := preload("res://scripts/moves.gd")
const Speech := preload("res://scripts/speech.gd")
var seen := {}


func _ready():
	await open()
	game.sound.music.pitch_scale = Engine.time_scale       # the tune has to keep up with a game that's played fast
	await wait(1.0)
	for w in opt.get("who", "0,1,2,3").split(","):
		for m in opt.get("mode", "0,1,2").split(","):
			await play(int(w), int(m))
	print("seen: ", seen.keys())
	var all := {}
	for l in Lines.every():
		all[Speech.key(l)] = 1
	var odd: Array = ear.heard.filter(func(l): return not all.has(Speech.key(l)))
	check(odd.is_empty(), "every line spoken is in lines.gd %s" % [odd])
	var modes: String = opt.get("mode", "0,1,2")
	if modes.contains("0") or modes.contains("1"):
		if opt.get("who", "0,1,2,3").length() > 3:
			for d in Moves.DANCES + Moves.STATUES:
				check(seen.has(d.f), "%s was danced" % d.f)
	if modes.contains("2"):
		for d in Moves.EXERCISES:
			check(seen.has(d.f), "%s was done" % d.f)
	finish()


func _process(_dt):
	if game and game.scene in ["dance", "freeze", "ex"]:
		seen[game.hero.doing] = 1


func play(who: int, m: int):
	check(game.scene == "pick", "on the first screen")
	while game.sel != who:
		await tap(KEY_RIGHT, 0.2)
	await wait(0.6)
	await tap(KEY_ENTER, 0.2)
	await wait(0.6)
	check(game.scene == "mode" and game.mode == 0, "choosing what to play")
	for i in m:
		await tap(KEY_RIGHT, 0.2)
	await wait(0.5)
	await tap(KEY_ENTER, 0.2)
	var freezes := 0
	var falls := 0
	var t := 0.0
	var was := ""
	while game.scene != "sleep" and t < 400:
		await get_tree().process_frame
		t += get_process_delta_time()
		if game.scene != was:
			was = game.scene
			if was == "freeze":
				freezes += 1
				if game.sound.playing or game.sound.music.playing:
					check(false, "music stopped for the freeze")
				if m == 0 and freezes in [2, 5]:
					await wait(1.0)
					await tap(KEY_ENTER, 0.2)
					falls += int(game.hero.wobble > 0.0)
			elif was in ["dance", "ex"] and not (game.sound.playing and game.sound.music.playing):
				check(false, "music playing")
		if m == 1 and game.scene in ["dance", "freeze"] and game.clock - game.scene_at > 2.0:
			await tap(KEY_ENTER, 0.2)
	check(game.scene == "sleep", "%s, mode %d: to the end in %d s, %d freezes, %d wobbles, %d stars" % [game.hero.id, m, t, freezes, falls, game.round_n])
	check(game.round_n == (10 if m == 2 else 7) and freezes == (0 if m == 2 else 7), "all the rounds")
	check(not game.sound.playing, "quiet at night")
	await wait(2.0)
	await tap(KEY_ENTER, 0.2)
	await wait(0.8)
