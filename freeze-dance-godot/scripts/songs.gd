extends Node
## The family's own songs. They're chosen with the device's own file picker, copied into the game's own folder, and never
## leave it. Nobody knows their tempo, so everyone dances at the dancer's own.
##
## On Android the app does the picking, the copying and the playing (android-tv/GodotApp.java), so any kind of file the TV
## knows will do. On a computer Godot does it, with mp3, ogg and wav.

const DIR := "user://songs"
const KINDS := ["mp3", "ogg", "wav"]
const LOUD := 0.8

var app: Object
var files := []
var at := 0
var player := AudioStreamPlayer.new()
var playing := false
var loaded := -1
var volume := 1.0
var dip_t := -1.0
var duck := 0.0
var hushed := 1.0
var picking := false
var panel: FileDialog                    # for a computer without a file picker of its own
var asked := 0.0
var told := -1.0
signal changed                           # new songs
signal copying                           # they're on their way
signal broken                            # none of them will play
signal closed                            # the picker went away with nothing chosen


func _ready():
	add_child(player)
	player.finished.connect(_ended)
	look()
	picking = app != null and app.pickState() > 1      # Android closed the game while the picker was open, and started it again


## Can songs be chosen here at all?
func possible() -> bool:
	return app.canPick() if app else true


func look():
	files.clear()
	loaded = -1
	var d := DirAccess.open(DIR)
	if d:
		for f in d.get_files():
			if app or f.get_extension().to_lower() in KINDS:
				files.append(DIR.path_join(f))
	files.sort()
	at = randi() % files.size() if files else 0


func pick():
	if picking:
		return
	picking = true
	if app:
		app.pick()
		return
	var kinds := PackedStringArray(["*.mp3,*.ogg,*.wav;Music"])
	if DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		if DisplayServer.file_dialog_show("Choose your music", OS.get_system_dir(OS.SYSTEM_DIR_MUSIC), "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILES, kinds, func(ok: bool, paths: PackedStringArray, _i: int): _chosen(paths if ok else PackedStringArray())) == OK:
			return
	panel = FileDialog.new()
	panel.access = FileDialog.ACCESS_FILESYSTEM
	panel.file_mode = FileDialog.FILE_MODE_OPEN_FILES
	panel.filters = kinds
	panel.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_MUSIC)
	panel.files_selected.connect(_chosen)
	panel.canceled.connect(func(): _chosen(PackedStringArray()))
	add_child(panel)
	panel.popup_centered(Vector2i(1200, 800))


## Copy them in, in place of the ones before. The old ones go only once the new ones are safely there.
func _chosen(paths: PackedStringArray):
	picking = false
	if panel:
		panel.queue_free()
		panel = null
	if paths.is_empty():
		closed.emit()
		return
	var fresh := DIR + "-new"
	_empty(fresh)
	DirAccess.make_dir_recursive_absolute(fresh)
	var n := 0
	for p in paths:
		if p.get_extension().to_lower() in KINDS and DirAccess.copy_absolute(p, fresh.path_join("%03d.%s" % [n, p.get_extension().to_lower()])) == OK:
			n += 1
	if n == 0:
		_empty(fresh)
		broken.emit()
		return
	stop()
	player.stream = null
	_empty(DIR)
	DirAccess.rename_absolute(fresh, DIR)
	look()
	changed.emit()


func _empty(dir: String):
	var d := DirAccess.open(dir)
	if d:
		for f in d.get_files():
			d.remove(f)
		DirAccess.remove_absolute(dir)


# ---------------------------------------------------------------- playing

func start(k := 1.0):
	if files.is_empty():
		return
	volume = k
	dip_t = -1.0
	hushed = 1.0
	playing = true
	told = -1.0
	if app:
		app.songPlay(ProjectSettings.globalize_path(files[at]), LOUD * volume)
		return
	if loaded != at:
		var s := _load(files[at])
		if s == null:
			_bad()
			return
		player.stream = s
		loaded = at
		player.play()
	else:
		player.stream_paused = false
		if not player.playing:
			player.play()
	player.volume_db = linear_to_db(LOUD * volume)


static func _load(path: String) -> AudioStream:
	var loud := Engine.print_error_messages
	Engine.print_error_messages = false
	var s: AudioStream
	match path.get_extension().to_lower():
		"mp3": s = AudioStreamMP3.load_from_file(path)
		"ogg": s = AudioStreamOggVorbis.load_from_file(path)
		"wav": s = AudioStreamWAV.load_from_file(path)
	Engine.print_error_messages = loud
	return s if s and s.get_length() > 0.2 else null


## This one won't play: leave it out from now on
func _bad():
	files.remove_at(at)
	loaded = -1
	playing = false
	if files.is_empty():
		broken.emit()
		return
	at = at % files.size()
	start(volume)


func _ended():
	if not playing:
		return
	loaded = -1
	at = (at + 1) % files.size()
	start(volume)


func stop():
	playing = false
	if app:
		app.songPause()
	elif player.playing:
		player.stream_paused = true


## The whole game stands still (away.gd). Godot's own player does too, but Android's has to be told.
func pause():
	if app and playing:
		app.songPause()


func carry_on():
	if app and playing:
		app.songPlay(ProjectSettings.globalize_path(files[at]), LOUD * volume)


func dip():
	dip_t = 0.0


func _process(dt: float):
	if picking and app:
		asked += dt
		if asked > 0.25:
			asked = 0.0
			match app.pickState():
				0:
					picking = false
					closed.emit()
				2:
					picking = false
					look()
					changed.emit()
				3:
					picking = false
					broken.emit()
				4: copying.emit()
	if not playing:
		return
	if app:
		match app.songState():
			1: _ended()
			2: _bad()
	if not playing:
		return
	duck = maxf(0.0, duck - dt)
	hushed = move_toward(hushed, 0.40 if duck > 0.0 else 1.0, dt * (5.0 if duck > 0.0 else 1.6))
	var k := 1.0
	if dip_t >= 0.0:
		dip_t += dt
		k = clampf(maxf(1.0 - dip_t / 0.12, (dip_t - 0.75) / 0.15), 0.06, 1.0)
		if dip_t > 0.9:
			dip_t = -1.0
	var v := LOUD * volume * hushed * k
	if absf(v - told) > 0.004:
		told = v
		if app:
			app.songVolume(v)
		else:
			player.volume_db = linear_to_db(maxf(v, 0.0005))
