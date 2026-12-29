extends "res://test/kit.gd"
## Not a test: takes the pictures for README.md.  -- out=screenshots

const Moves := preload("res://scripts/moves.gd")


func begin(who: int, m: int):
	game.home()
	game.choose(who, false)
	await wait(0.4)
	game.modes()
	game.set_mode(m, false)
	game.begin()


func dance(who: int, what: int, secs: float, name_: String):
	await begin(who, 0)
	game.later.clear()
	game.round_n = 3
	game.hud.light_stars(3)
	game.move = Moves.DANCES[what]
	game.hero.go(game.move.f, 0.1)
	game.hud.say(game.move.say)
	await wait(secs)
	await snap(name_)


func freeze(who: int, what: int, name_: String):
	await begin(who, 0)
	await wait(0.8)
	game.round_n = 4
	game.hud.light_stars(4)
	game.bags.statues = [Moves.STATUES[what]]
	game.freeze()
	await wait(1.1)
	await snap(name_)


func _ready():
	await open()
	game.choose(0, false)
	await wait(1.5)
	await snap("choose")
	await dance(0, 0, 1.85, "dance")
	await dance(1, 1, 1.75, "stomp")
	await freeze(3, 1, "flamingo")
	await freeze(2, 6, "teapot")
	await begin(1, 2)
	game.round_n = 1
	game.exercise()
	await until(func(): return game.counted == 5, 30)
	await wait(0.48)
	await snap("exercise")
	await begin(0, 1)
	game.round_n = 7
	game.finale()
	await wait(3.4)
	await snap("bow")
	await begin(3, 0)
	game.round_n = 7
	game.hud.light_stars(7)
	game.sleep()
	await wait(4.0)
	await snap("night")
	finish()
