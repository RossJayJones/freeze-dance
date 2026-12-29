extends "res://test/kit.gd"
## Test only: a picture of every screen.  godot --path . res://test/look.tscn -- out=/tmp level=medium

func _ready():
	var s := {show = {words = ["mud", "hat", "box"], n = 0.0, left = ["pig", "tub", "cat", "dog", "hen", "bag", "cup", "bus", "sun"]},
		garage = {coins = 23.0, own = {pattern = ["flames"], paint = ["blue"], rims = []}, look = {pattern = "flames", paint = "blue", rims = "yellow"}}}
	await open(s, false)
	if opt.has("intro"):
		await main.playing
	else:
		while not main.intro.going:
			await get_tree().process_frame
		for i in [50, 560, 1080, 1420, 1960]:
			main.intro.set_process(false)
			main.intro.t = i - 16.0
			main.intro._process(0.016)
			await snap("00_intro_%d" % i)
		main.intro.set_process(true)
		main.intro.skip()
		await main.playing
	await wait(0.6)
	await snap("01_title")
	await tap(KEY_RIGHT)
	await tap(KEY_ENTER)
	game.turn = -0.6
	await wait(0.4)
	await snap("02_garage")
	await tap(KEY_RIGHT)
	game.turn = 0.0
	await wait(0.4)
	await snap("03_garage_lightning")
	await tap(KEY_RIGHT)
	game.turn = 0.35 - 1.2
	await wait(0.4)
	await snap("04_garage_stripes")
	await tap(KEY_RIGHT)
	await wait(1.8)
	await snap("05_garage_stars")
	await tap(KEY_DOWN)
	await tap(KEY_RIGHT)
	await tap(KEY_RIGHT)
	await tap(KEY_RIGHT)
	await tap(KEY_ENTER)
	await wait(0.25)
	await snap("06_garage_bought")
	await tap(KEY_DOWN)
	await tap(KEY_RIGHT)
	await wait(1.6)
	await snap("07_garage_rims")
	await tap(KEY_ESCAPE)
	await wait(0.8)
	await tap(KEY_ENTER)
	game.start_word(1, 2)
	await wait(2.6)
	await pad(JOY_BUTTON_Y)
	await wait(1.5)
	await snap("08_play")
	game.hud.pop("", 0.01)
	await finish()
