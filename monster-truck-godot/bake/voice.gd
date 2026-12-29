extends SceneTree
## Gathers the family's recordings into baked/voice.res, for scripts/speech.gd. Run by tools/voice.sh, which gives the
## folder they're in, and the list of phrases. They're a person's own voice: git ignores baked/, and nothing with them in
## it may be published.

const Speech := preload("res://scripts/speech.gd")


func _init():
	var folder := OS.get_cmdline_user_args()[0]
	var letters := {}
	var lines := {}
	for c in "abcdefghijklmnopqrstuvwxyz":
		var clip := read(folder.path_join(c + ".wav"))
		if clip:
			letters[c] = clip
	var listed := 0
	var list = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[1]))
	for g in (list.groups if list is Dictionary else []):
		for p in g.phrases:
			if p.game == "monster-truck-godot":
				listed += 1
				var clip := read(folder.path_join("phrases/" + p.id + ".wav"))
				if clip:
					lines[Speech.key(p.text)] = clip
	var r := Resource.new()
	r.set_meta("letters", letters)
	r.set_meta("lines", lines)
	DirAccess.make_dir_recursive_absolute("res://baked")
	var err := ResourceSaver.save(r, "res://baked/voice.res") if letters or lines else OK
	print("recorded: %d of 26 letters, %d of %d phrases%s" % [letters.size(), lines.size(), listed, "" if err == OK else ", but saving failed: %d" % err])
	quit(err)


func read(path: String) -> AudioStreamWAV:
	return AudioStreamWAV.load_from_file(path) if FileAccess.file_exists(path) else null
