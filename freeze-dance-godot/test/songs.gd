extends "res://test/kit.gd"
## Test only: "Our music", with songs made up here. Three good ones, a broken one, and something that isn't music.


func _ready():
	var at := OS.get_user_data_dir().path_join("test-songs")
	DirAccess.make_dir_recursive_absolute(at)
	var Songs = load("res://scripts/songs.gd")
	var keep := ProjectSettings.globalize_path("user://songs")
	var aside := keep + "-aside"
	if DirAccess.dir_exists_absolute(keep):
		DirAccess.rename_absolute(keep, aside)
	for i in 3:
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.mix_rate = 22050
		var d := PackedByteArray()
		d.resize(22050 * 2 * 4)
		for k in 22050 * 4:
			d.encode_s16(k * 2, int(5000 * sin(k * 0.05 * (i + 1))))
		w.data = d
		w.save_to_wav(at.path_join("song %d.wav" % i))
	DirAccess.copy_absolute("res://art/standin/pip.ogg", at.path_join("good.ogg"))
	for bad_ in ["broken.mp3", "notes.txt"]:
		var f := FileAccess.open(at.path_join(bad_), FileAccess.WRITE)
		f.store_string("this isn't music at all")
		f.close()
	await open()
	await wait(0.6)
	var all := PackedStringArray()
	for f in ["song 0.wav", "broken.mp3", "song 1.wav", "good.ogg", "notes.txt", "song 2.wav"]:
		all.append(at.path_join(f))
	game.songs.picking = true
	game.songs._chosen(all)
	check(game.songs.files.size() == 5 and game.ours, "the music files are copied, and chosen: %d" % game.songs.files.size())
	await wait(0.3)
	if opt.has("out"):
		await snap("songs")
	await wait(0.3)
	game.songs.at = 1                    # the broken one
	await tap(KEY_ENTER)
	await wait(0.6)
	await tap(KEY_RIGHT)
	await tap(KEY_ENTER)
	await wait(0.6)
	check(game.scene == "dance" and game.songs.playing and game.songs.player.playing and not game.sound.playing, "our song plays, not the party tune")
	check(game.songs.files.size() == 4, "the broken one is left out")
	var b: float = game.beat()
	await wait(2.0)
	check(absf(game.beat() - b - 2.0 * 124 / 60.0) < 0.3, "danced at Biscuit's own tempo")
	await tap(KEY_ENTER)
	await wait(0.2)
	var p: float = game.songs.player.get_playback_position()
	check(game.scene == "freeze" and game.songs.player.stream_paused, "it stops for a freeze")
	await wait(0.8)
	await tap(KEY_ENTER)
	await wait(0.2)
	check(game.songs.player.playing and game.songs.player.get_playback_position() >= p - 0.05, "and carries on from there")
	var was: int = game.songs.at
	await wait(3.0)
	check(game.songs.at != was and game.songs.player.playing, "the next one follows by itself")
	await tap(KEY_ESCAPE)
	await wait(0.5)
	check(not game.songs.playing, "Back stops it")
	main.queue_free()
	await wait(0.2)
	await start()
	check(game.songs.files.size() == 5 and game.ours, "they're still there next time")
	await tap(KEY_DOWN)
	check(ear.heard[-1] == "Our music!", ear.heard[-1])
	# exercise with our music
	await tap(KEY_UP)
	await wait(0.4)
	await tap(KEY_ENTER)
	await wait(0.5)
	await tap(KEY_RIGHT)
	await tap(KEY_RIGHT)
	await tap(KEY_ENTER)
	check(await until(func(): return game.counted == 4, 15) and game.songs.playing, "exercises count along with it")
	await tap(KEY_ESCAPE)
	await wait(0.5)
	# nothing but rubbish
	game.songs._chosen(PackedStringArray([at.path_join("broken.mp3")]))
	await wait(0.5)
	await tap(KEY_ENTER)
	await wait(0.5)
	await tap(KEY_ENTER)
	await wait(0.5)
	check(game.scene == "dance" and game.sound.playing, "if none will play, the party tune does")
	await tap(KEY_ESCAPE)
	await wait(0.4)
	game.songs._chosen(PackedStringArray([at.path_join("notes.txt")]))
	check(game.hud.msg.text != "", "and it says so: " + game.hud.msg.text)
	game.songs._empty(keep)
	game.songs._empty(at)
	if DirAccess.dir_exists_absolute(aside):
		DirAccess.rename_absolute(aside, keep)
	finish()
