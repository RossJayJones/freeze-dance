extends SceneTree
## Gathers the family's recordings into baked/voice.res, for scripts/speech.gd. Run by tools/voice.sh, which gives the
## folder they're in, the list of phrases, and where to put the result. They're a person's own voice: git ignores baked/,
## and nothing with them in it may be published.

const Speech := preload("res://scripts/speech.gd")
const Lines := preload("res://scripts/lines.gd")
const GAME := "road-builder-godot"   # other games have lines with the same words, and their own recordings of them


func _init():
	var args := OS.get_cmdline_user_args()
	var ours := {}
	for l in Lines.every() + Lines.optional():
		ours[Speech.key(l)] = l
	var lines := {}
	var listed := {}
	var list = JSON.parse_string(FileAccess.get_file_as_string(args[1]))
	for g in (list.groups if list is Dictionary else []):
		for p in g.phrases:
			if p.game != GAME:
				continue
			var key := Speech.key(p.text)
			listed[key] = 1
			if not ours.has(key):
				print("the game never says \"%s\" (%s)" % [p.text, p.id])
			var path := args[0].path_join("phrases/" + p.id + ".wav")
			if FileAccess.file_exists(path):
				var clip := AudioStreamWAV.load_from_file(path)
				if clip and clip.get_length() > 0.1:
					lines[key] = clip
				else:
					print("can't use " + path)
	var gone := ours.keys().filter(func(k): return not listed.has(k))
	if gone:
		print("not on the recorder's list yet: %d of this game's %d lines, all of which are in bake/lines.txt" % [gone.size(), ours.size()])
	var err := _list()
	if lines:
		var r := Resource.new()
		r.set_meta("lines", lines)
		DirAccess.make_dir_recursive_absolute(args[2].get_base_dir())
		err = ResourceSaver.save(r, args[2])
	print("recorded: %d of %d lines%s" % [lines.size(), listed.size(), "" if err == OK else ", but saving failed: %d" % err])
	quit(err)


## Everything there is to record, for whoever fills in the recorder's list. The most heard come first.
func _list() -> int:
	var f := FileAccess.open("res://bake/lines.txt", FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string("\n".join(Lines.every() + Lines.optional()) + "\n")
	return OK
