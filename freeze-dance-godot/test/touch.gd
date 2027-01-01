extends "res://test/kit.gd"
## Test only: a phone or tablet. Are the buttons big enough, apart, and clear of the camera and the corners? Then whole games with
## fingers that slide off, rest or come two at a time, what's shown and said, the back gesture, and being put away or called up in
## the middle of a song.
## Give it a screen:  --windowed --resolution 2400x1080 ... -- phone=450 cut=90,0,0,0

const Lines := preload("res://scripts/lines.gd")
var mm := 1.0                            # units to a mm
var seen := ""                           # every word shown


func _ready():
	await open()
	if not game.screen.hand:
		print("give it phone=<dots to an inch>")
		get_tree().quit(1)
		return
	mm = opt.phone.to_float() / 25.4 / get_viewport().get_screen_transform().get_scale().x
	print("      %s, %.0f x %.0f mm, small=%s, safe %s" % [game.screen.size, game.screen.size.x / mm, game.screen.size.y / mm, game.screen.small, game.screen.safe])
	check(DisplayServer.screen_is_kept_on(), "the screen stays on")
	await wait(0.6)
	check(game.tapping, "touch is expected from the start")
	await _sizes()
	await _music()
	await _round()
	await _dj()
	await _exercise()
	await _away()
	await _shapes()
	await _slow()
	var bad_words := RegEx.create_from_string("\\bOK\\b|[Aa]rrow|[Rr]emote|[Pp]ress")
	var all: String = seen + " ".join(ear.heard)
	check(bad_words.search(all) == null, "nothing shown or said about OK, arrows or a remote")
	finish()


func _process(_dt):
	if game and game.screen and game.screen.hand and game.scene != "boot":
		for l in [game.hud.pick_tip, game.hud.msg, game.hud.mode_tip, game.hud.hint]:
			if l.is_visible_in_tree() and not seen.contains(l.text):
				seen += l.text + " | "


func poke(at: Vector2):
	await click(at, true, true, true)


func middle() -> Vector2:
	return game.screen.size / 2


func who(i: int) -> Vector2:             # the middle of a dancer
	return game.cam.unproject_position(game.dancers[i].position + Vector3(0, 0.8, 0))


## From a name's or a picture's whole area that answers to a finger, found by feeling for it: [wide, high] in mm
func _area(name_: String, from: Vector2) -> Vector2:
	var out := Vector2.ZERO
	for d in [Vector2.RIGHT, Vector2.DOWN]:
		for s in [-1.0, 1.0]:
			var p := from
			while game.hud.hit(p) == name_ and game.screen.safe.has_point(p):
				p += d * s * 2.0
			out += d * absf((p - from).dot(d))
	return out / mm


func _big(name_: String, at: Vector2):
	var a := _area(name_, at)
	check(game.hud.hit(at) == name_ and minf(a.x, a.y) >= 8.9, "%s: %.0f x %.0f mm to tap" % [name_, a.x, a.y])


func _inside(what: String, all: Array):
	var bad_ := all.filter(func(c): return c.is_visible_in_tree() and not game.screen.safe.grow(2).encloses(c.get_global_rect()))
	check(bad_.is_empty(), "%s: all clear of the camera, corners and edges %s" % [what, bad_.map(func(c): return c.get_global_rect())])


func _sizes():
	for i in 4:
		_big("who%d" % i, who(i))
		check(game.hud.hit(mid(game.hud.names[i])) == "who%d" % i, "  and the name under it")
	for i in 2:
		_big("tune%d" % i, mid(game.hud.tiles[i]))
	var gap: float = (game.hud.tiles[1].get_global_rect().position.x - game.hud.tiles[0].get_global_rect().end.x) / mm
	check(gap > 1.5, "the music is %.1f mm apart" % gap)
	_inside("the first screen", game.hud.names + game.hud.tiles)
	await poke(who(2))
	check(game.scene == "mode" and game.sel == 2, "a tap on Beep")
	await wait(0.5)
	for i in 3:
		_big("mode%d" % i, mid(game.hud.plates[i]))
	_big("back", mid(game.hud.back))
	_inside("what to play", game.hud.plates + [game.hud.back])
	await poke(mid(game.hud.back))
	check(game.scene == "pick", "the way back")
	await wait(0.5)


func _music():
	# the built-in tunes only, as on a new phone
	check(game.songs.files.is_empty() and not game.ours, "a phone without songs starts on the party tunes")
	await poke(mid(game.hud.tiles[1]))
	check(not game.songs.picking and ear.heard[-1] == Lines.ADD_TAP and game.hud.msg.text != "", "one tap on our music only asks: " + game.hud.msg.text)
	_inside("  the words", [game.hud.msg, game.hud.pick_tip] if game.screen.small else [])
	await wait(0.2)
	if opt.has("out"):
		await snap("our-music")
	await poke(mid(game.hud.tiles[0]))
	check(not game.ours and game.hud.msg.text == "", "and the party tunes come back")
	await poke(mid(game.hud.tiles[1]))
	await wait(0.4)
	await poke(who(0))
	await wait(0.5)
	await poke(mid(game.hud.plates[1]))
	await wait(0.5)
	check(game.scene == "dance" and game.sound.playing, "with our music chosen but none there, the party tune plays")
	await poke(mid(game.hud.back))
	await wait(0.5)
	# the picker, opened and closed again with nothing chosen
	game.row = 1
	game.ours = true
	game.songs.picking = true
	await poke(who(1))
	check(game.scene == "pick", "nothing happens behind the picker")
	game.songs._chosen(PackedStringArray())
	check(not game.ours and not game.songs.picking and game.hud.msg.text == "", "closed with nothing chosen: back to the party tunes")
	await wait(0.5)


## The whole of freeze dance, with nothing but fingers, in all the wrong ways
func _round():
	await touch(0, who(3), true)         # down on Pip, and off over the others
	await slide(0, who(3), who(0))
	await touch(0, who(0), false)
	check(game.scene == "mode" and game.sel == 3, "a finger that slides off still chose Pip, and nothing else")
	await wait(0.5)
	await touch(0, mid(game.hud.plates[0]), true)
	await touch(1, mid(game.hud.plates[2]), true)
	check(game.scene == "dance" and game.mode == 0, "two fingers at once: the first counts")
	await touch(0, mid(game.hud.plates[0]), false)
	await touch(1, mid(game.hud.plates[2]), false)
	check(ear.heard[-1] == "Dance!", "it dances")
	await poke(middle())
	check(game.scene == "dance", "a tap while dancing changes nothing")
	Engine.time_scale = 4.0
	game.sound.music.pitch_scale = 4.0
	var falls := 0
	for i in 7:
		if not await until(func(): return game.scene == "freeze", 30):
			break
		check(not game.sound.playing, "freeze %d: the music stops" % (i + 1)) if i == 0 else null
		await wait(1.0)
		if i == 1:                       # a thumb at the very edge isn't a tap
			await poke(Vector2(3, game.screen.size.y / 2))
			check(game.hero.wobble <= 0.0, "the hand holding the phone doesn't make anybody wobble")
			await touch(4, game.screen.safe.end - Vector2(300, 60), true)
			check(game.hero.wobble > 0.0, "a tap does")
			await touch(5, middle(), true)          # the palm stays there from now on
			falls += 1
		await until(func(): return game.scene != "freeze", 30)
	check(game.scene == "bow" and game.round_n == 7 and falls == 1, "to the end with a palm resting: %d stars" % game.round_n)
	await until(func(): return game.scene == "sleep", 30)
	await wait(2.0)
	Engine.time_scale = 1.0
	game.sound.music.pitch_scale = 1.0
	await poke(middle())
	check(game.scene == "pick", "a tap plays again, in spite of the palm")
	await touch(4, middle(), false)
	await touch(5, middle(), false, true)
	check(game.scene == "pick", "lifting it does nothing")
	await wait(0.5)


func _dj():
	await poke(who(0))
	await wait(0.5)
	await poke(mid(game.hud.plates[1]))
	await wait(0.9)
	await touch(0, middle(), true)
	await touch(1, middle() + Vector2(200, 0), true)
	check(game.scene == "freeze", "DJ: both hands at once stop the music once")
	await touch(0, middle(), false)
	await touch(1, middle() + Vector2(200, 0), false)
	await wait(0.9)
	await poke(game.cam.unproject_position(game.desk.global_position + Vector3(0, 0.7, 0)))
	check(game.scene == "dance" and game.round_n == 1, "a tap on the red button starts it")
	await touch(0, middle(), true, true)
	await wait(0.8)
	await touch(0, middle(), true, true)
	check(game.scene == "dance", "a touch the phone takes away isn't a tap")
	await _gesture("dance")


## A swipe from the edge, which the phone cancels, and then Back
func _gesture(from: String):
	check(game.scene == from, "in " + from)
	var a := Vector2(2, game.screen.size.y / 2)
	await touch(0, a, true)
	await slide(0, a, a + Vector2(200, 0))
	check(game.scene == from, "  the swipe itself does nothing")
	await touch(0, a + Vector2(200, 0), false, true)
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await wait(0.1)
	check(game.scene == "pick" and not game.sound.playing and not get_tree().paused, "  the back gesture, from " + from)
	await wait(0.5)


func _exercise():
	await poke(who(1))
	await wait(0.5)
	await _gesture("mode")
	await poke(who(1))
	await wait(0.5)
	await poke(mid(game.hud.plates[2]))
	check(game.scene == "ex" and ear.heard[-1] == "March on the spot!", "exercise")
	var n: int = ear.heard.size()
	check(await until(func(): return game.counted == 4, 60), "it counts")
	# put away in the middle of counting
	var b: float = game.beat()
	await _put_away(func(): return game.scene == "ex" and game.counted == 4)
	check(absf(game.beat() - b) < 2.5, "  it goes on from the same place in the tune: %.1f beats on" % (game.beat() - b))
	await poke(middle())
	check(await until(func(): return game.scene == "rest", 90), "and it's finished after that")
	var counts: Array = ear.heard.slice(n).filter(func(l): return l in Lines.COUNT)
	check(counts == Lines.COUNT.slice(0, game.ex.reps), "every number once, in order: %s" % [counts])
	check(await until(func(): return game.scene == "ex" and game.round_n == 1, 60), "and the next one comes by itself")
	await _gesture("ex")


func _put_away(same: Callable):
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
	var t: float = game.clock
	await get_tree().create_timer(1.5).timeout
	check(get_tree().paused and game.clock == t, "put away: time stands still")
	check(game.sound.music.stream_paused or not game.sound.music.playing or not game.sound.music.can_process(), "  the music too")
	check(not ear.player.playing and not ear.busy() and game.sound.players.all(func(p): return not p.playing), "  and nobody speaks")
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_RESUMED)
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	await wait(0.15)
	check(not get_tree().paused and same.call(), "  back again, where it was")


func _away():
	# in the middle of a song, in a freeze, and at the end
	await poke(who(0))
	await wait(0.5)
	await poke(mid(game.hud.plates[0]))
	await wait(1.5)
	await _put_away(func(): return game.scene == "dance")
	check(game.sound.playing and game.sound.music.playing and not game.sound.music.stream_paused, "  with the music")
	game.freeze()
	await wait(0.5)
	await _put_away(func(): return game.scene == "freeze")
	check(await until(func(): return game.scene == "dance", 10), "  and the freeze ends by itself")
	# a call comes in over the game
	await wait(0.5)
	game.away.busy = true
	await get_tree().create_timer(0.3).timeout
	check(get_tree().paused and game.away.pane.is_visible_in_tree(), "a call: everything stands still, with a sign to go on")
	if opt.has("out"):
		await RenderingServer.frame_post_draw
		album.call = get_viewport().get_texture().get_image()
	await poke(middle())
	await wait(0.1)
	check(not get_tree().paused and not game.away.pane.visible and game.scene == "dance" and game.sound.music.playing, "  a tap goes on")
	game.away.busy = true
	await get_tree().create_timer(0.3).timeout
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await get_tree().create_timer(0.3).timeout
	check(game.scene == "pick" and not get_tree().paused, "  and Back still leaves")
	game.away.busy = false
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_RESUMED)
	await wait(0.5)
	check(game.scene == "pick" and not game.sound.playing and not get_tree().paused, "put away on the first screen: nothing changes")
	# the family's own songs
	var at := OS.get_user_data_dir().path_join("touch-song.ogg")
	var keep := ProjectSettings.globalize_path("user://songs")
	if DirAccess.dir_exists_absolute(keep):
		print("      there are songs here already, so our music isn't tried")
		return
	FileAccess.open(at, FileAccess.WRITE).store_buffer(load("res://baked/tune_pip.res").get_meta("ogg"))      # the app has no art/
	game.songs.picking = true
	game.songs._chosen(PackedStringArray([at]))
	await wait(0.5)
	check(game.ours and game.songs.files.size() == 1, "a song of our own")
	await poke(who(0))
	await wait(0.5)
	await poke(mid(game.hud.plates[1]))
	await wait(1.0)
	await _put_away(func(): return game.scene == "dance")
	check(game.songs.playing and game.songs.player.playing and not game.sound.playing, "  our song goes on")
	await _gesture("dance")
	await poke(mid(game.hud.tiles[0]))
	check(not game.ours, "back to the party tunes")
	await poke(mid(game.hud.tiles[1]))
	check(ear.heard[-1] == Lines.OURS and not game.songs.picking, "our music again: " + game.hud.msg.text)
	await poke(mid(game.hud.tiles[0]))
	game.songs._empty(keep)
	game.songs.look()
	DirAccess.remove_absolute(at)


## The long words keep clear of the way back, and turned the other way up it moves clear of the camera
func _shapes():
	await wait(0.5)
	await poke(who(0))
	await wait(0.5)
	await poke(mid(game.hud.plates[1]))
	await wait(0.5)
	var back: Rect2 = game.hud.back.get_global_rect()
	var bad_ := []
	for m in game.Moves.STATUES + game.Moves.DANCES + game.Moves.EXERCISES + [{say = "You did it! Take a bow!"}, {say = "Phew! Rest time, Stomper"}, {say = "Next: Touch your toes"}]:
		for ice in [true, false]:
			game.hud.say(m.say, ice)
			var wide: float = game.hud.font.get_string_size(m.say, HORIZONTAL_ALIGNMENT_LEFT, -1, game.hud.say_size).x * game.hud.say_at.scale.x * game.hud.play.scale.x
			if game.screen.size.x / 2 - wide / 2 < back.end.x or wide > game.screen.safe.size.x:
				bad_.append(m.say)
	check(bad_.is_empty(), "all the big words fit, clear of the way back %s" % [bad_])
	var c: PackedStringArray = str(opt.get("cut", "0,0,0,0")).split(",")
	if c[0] != c[2]:
		game.screen.opt.cut = ",".join([c[2], c[1], c[0], c[3]])
		await wait(0.8)
		check(game.hud.back.get_global_rect() != back and game.screen.safe.grow(1).encloses(game.hud.back.get_global_rect()), "turned the other way up, the way back moves clear of the camera")
	await poke(mid(game.hud.back))
	await wait(0.3)
	# a keyboard or a controller joins in
	var was := seen
	await tap(KEY_RIGHT)
	check(not game.tapping and game.hud.pick_tip.text.contains("OK"), "with a keyboard, the words are the ones for that")
	await wait(0.5)
	await poke(Vector2(game.screen.size.x / 2, game.screen.safe.position.y + 30))
	check(game.tapping and game.hud.pick_tip.text.contains("Tap"), "and back as soon as a finger is used")
	seen = was


## A phone that turns out too slow gets a simpler picture, one level at a time
func _slow():
	var q: Node = game.quality
	if opt.has("level"):
		q.rough = 9
		q.rest()
		check(q.level == opt.level, "a level that was asked for stays")
		return
	q.use("full")
	q.steps = true
	var went := []
	for i in 3:
		q.rough = 4
		q.rest()
		went.append(q.level)
		await wait(0.2)
	check(went == ["medium", "low", "low"], "too slow: %s" % [went])
	q.rough = 3
	q.use("full")
	q.rest()
	check(q.level == "full", "a hitch or two changes nothing")
