extends "res://test/kit.gd"
## Test only: how often do the lights change? They must swell and fade in turn, under 2 changes a second, and be small.

var was := {}            # lamp pair: which one is brighter
var changes := {}
var steepest := 0.0      # the biggest change in one lamp's light from one frame to the next
var before := {}
var frames := 0
var watching := false


func _process(dt):
	super(dt)
	if not watching:
		return
	if game.clock - game.scene_at < 0.1:     # a cut to another scene isn't the lights changing
		was.clear()
		before.clear()
		return
	frames += 1
	for k in game.stage.vehicles:
		var t: Node3D = game.stage.vehicles[k]
		if not t.is_visible_in_tree() or not t.lit:
			was.erase(t)
			before.erase(t)
			continue
		var g: float = t.beat[0]
		var first: bool = g > t.beat[1]
		if was.has(t) and was[t] != first:
			changes[t] = changes.get(t, 0) + 1
		was[t] = first
		if before.has(t):
			if absf(g - before[t]) >= 0.1:
				print("a jump of %.2f on the %s, %.2f s into %s" % [absf(g - before[t]), k, game.clock - game.scene_at, game.scr])
			steepest = maxf(steepest, absf(g - before[t]))
		before[t] = g


## How much of the whole picture looks different, by more than a tenth, between one lamp at its brightest and the other
func _spread(what: String):
	var v: Node3D = game.stage.vehicles[game.stage.WHO[game.stage.picked] if game.scr == "choose" else game.stage.kind]
	var three := []
	await until(func(): return v.beat[0] > 0.985)
	for i in 3:                              # the second shows what else is moving: the camera, and people. Then straight to the other lamp
		if i == 2:
			game.stage.clock += v.LIGHTS / 2
		if i:
			await get_tree().process_frame
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im: Image = (page if page else get_viewport()).get_texture().get_image()
		im.resize(320, 180, Image.INTERPOLATE_BILINEAR)
		three.append(im)
	var n := [0, 0]
	for i in 2:
		for y in 180:
			for x in 320:
				if absf(three[i].get_pixel(x, y).get_luminance() - three[i + 1].get_pixel(x, y).get_luminance()) > 0.1:
					n[i] += 1
	check((n[1] - n[0]) / 57600.0 < 0.10, "%s: the lights change %.1f%% of the picture, and what moves %.1f%%" % [what, (n[1] - n[0]) / 576.0, n[0] / 576.0])


func _told(what: String):
	var secs := frames / 60.0
	var most: float = changes.values().max() / secs if changes else 0.0
	check(most > 1.0 and most < 2.0, "%s: %.2f changes a second, over %.0f s" % [what, most, secs])
	frames = 0
	changes.clear()
	was.clear()
	before.clear()


func _ready():
	await open()
	await to_choose()
	watching = true
	await wait(13.0)
	watching = false
	_told("picking a vehicle")
	for i in 3:
		await _spread("picking the " + game.Calls.VEHICLES[game.stage.picked])
		await tap(KEY_RIGHT)
		await wait(1.5)
	for n in 5:
		await tap(KEY_ESCAPE)
		skip_to = n
		await to_drive()
		await waiting()
		await wait(0.5)
		await _spread("%s, waiting" % game.stage.kind)
		watching = true
		while await waiting():
			await wait(1.5)
			await tap(KEY_ENTER, 1.5)
		await scene("rescue")
		await wait(3.0)
		watching = false
		_told("%s, in the drive" % game.stage.kind)
		await _spread("at the %s" % game.stage.place)
	await scene("party", 30)
	watching = true
	await wait(13.0)
	watching = false
	_told("all three at the celebration")
	check(steepest < 0.1, "they swell and fade: %.2f at most from one frame to the next" % steepest)
	finish()
