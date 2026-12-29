extends "res://test/kit.gd"
## Test only: the Funny Monkey intro by itself, and skipped with OK, Back and a click


func _ready():
	for how in ["alone", "ok", "back", "remote", "pad"]:
		await open({}, false)
		check(game.scene == "boot", "%s: the game waits behind the intro" % how)
		var t := Time.get_ticks_msec()
		await wait(0.7)
		match how:
			"ok": await tap(KEY_ENTER)
			"back": await tap(KEY_ESCAPE)
			"remote": get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
			"pad": await pad(JOY_BUTTON_A)
		await until(func(): return game.scene == "title", 6.0)
		var took := (Time.get_ticks_msec() - t) / 1000.0
		check(game.scene == "title" and (took > 2.0 if how == "alone" else took < 1.6), "%s: on the title after %.1f s, and nothing was pressed there" % [how, took])
		await wait(0.6)
		check(game.scene == "title", "%s: still there" % how)
		await close()
	await finish()
