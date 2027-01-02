extends "res://test/kit.gd"
## Test only: how often do the lights change? They must swell and fade in turn, under 2 changes a second, and be small.

var was := {}            # lamp pair: which one is brighter
var changes := {}
var steepest := 0.0      # the biggest change in one lamp's light from one frame to the next
var before := {}
var biggest := 0.0
var frames := 0
var watching := false


func _process(dt):
	super(dt)
	if not watching:
		return
	frames += 1
	for t in [game.town.truck] + game.show_.cards.map(func(c): return c.truck):
		if not t.is_visible_in_tree() or not t.lit:
			was.erase(t)
			before.erase(t)
			continue
		var g: float = t.glows[0].modulate.a
		var first: bool = g > t.glows[1].modulate.a
		if was.has(t) and was[t] != first:
			changes[t] = changes.get(t, 0) + 1
		was[t] = first
		if before.has(t):
			steepest = maxf(steepest, absf(g - before[t]))
		before[t] = g
		for s in t.glows:
			var size: Vector2 = s.texture.get_size() * s.global_scale.abs()
			biggest = maxf(biggest, size.x * size.y / (1600.0 * 900.0))


func _told(what: String):
	var secs := frames / 60.0
	var most: float = changes.values().max() / secs if changes else 0.0
	check(most > 1.0 and most < 2.0, "%s: %.2f changes a second, over %.0f s" % [what, most, secs])
	frames = 0
	changes.clear()


func _ready():
	await open()
	await to_choose()
	watching = true
	await wait(13.0)
	watching = false
	_told("picking a vehicle")
	await tap(KEY_LEFT)
	await wait(0.3)
	await tap(KEY_ENTER)
	await scene("drive")
	watching = true
	for i in 3:
		await wait(2.0)
		await tap(KEY_ENTER, 1.5)
	await scene("rescue")
	watching = false
	_told("in the drive")
	check(steepest < 0.1, "they swell and fade: %.2f at most from one frame to the next" % steepest)
	check(biggest < 0.02, "each light covers %.1f%% of the screen" % (biggest * 100))
	finish()
