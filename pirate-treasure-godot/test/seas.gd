extends "res://test/kit.gd"
## Test only: a picture of each voyage as its first clue is read
func _ready():
	await open({coins = 3, done = [], owned = [], look = {}})
	for v in game.LV.voyages.size():
		await play(v)
		await ready_()
		await wait(0.6)
		await snap("tray-%d" % v)
	finish()
