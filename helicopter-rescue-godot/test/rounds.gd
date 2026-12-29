extends "res://test/kit.gd"
## Test only: plays with real keys through every place, party after party, until every animal has been rescued. Flies as a
## child might: straight there, whatever is in the way. Options: level=, speed=, laps=<at most this often round>


func _ready():
	await open()
	await wait(0.5)
	await tap(KEY_ENTER)
	var want := {}
	for k in game.order:
		for a in game.THEMES[k].animals:
			want[a] = 1
	var hits := 0
	var most := 0.0
	var slow := 0
	for lap in int(opt.get("laps", "4")):
		for i in game.order.size():
			var k: String = game.place.key
			var who := []
			for j in 5:
				if not await until(func(): return game.need.size() > 0 and game.state == "fly", 15):
					check(false, "somebody to rescue in " + k)
					return finish()
				who.append(game.need[0].id)
				if not await rescue():
					check(false, "rescue %d in %s: %s" % [j + 1, k, game.state])
					return finish()
				want.erase(who[-1])
			check(game.state == "party" and game.saved == 5 and game.friends.size() == 5, "lap %d, %s: party after %s" % [lap + 1, k, ", ".join(who)])
			check(await until(func(): return game.place.key != k and game.state == "fly", 20), "  then %s, music: %s" % [game.place.key, game.sound.song if game.sound.get("song") != null else ""])
			check(game.friends.is_empty() and game.saved == 0, "  with a clean start")
		if want.is_empty():
			break
	check(want.is_empty() or opt.has("laps"), "every animal rescued, except: " + str(want.keys()))
	print("      bumps %d, slipped past %d, things on the tree %d" % [game.hits, game.dodges, get_tree().get_node_count()])
	var all := {}
	for l in game.Lines.every():
		all[l] = 1
	var said := {}
	for l in ear.heard:
		said[l] = 1
	check(ear.heard.all(func(l): return all.has(l)), "%d different lines said, all of them in lines.gd" % said.size())
	finish()
