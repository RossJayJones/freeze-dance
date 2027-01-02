extends SceneTree
## Gathers the family's recordings into baked/voice.res, for scripts/speech.gd. Run by tools/voice.sh, which gives the
## folder they're in, and the list of phrases. They're a person's own voice: git ignores baked/, and nothing with them in
## it may be published.

const Speech := preload("res://scripts/speech.gd")


func _init():
	var args := OS.get_cmdline_user_args()
	var lines := {}
	var listed := 0
	var list = JSON.parse_string(FileAccess.get_file_as_string(args[1])) if FileAccess.file_exists(args[1]) else null
	for g in (list.groups if list is Dictionary else []):
		for p in g.phrases:
			if p.game == "emergency-dispatch-godot":
				listed += 1
				var file: String = args[0].path_join("phrases/" + p.id + ".wav")
				if FileAccess.file_exists(file):
					var clip := AudioStreamWAV.load_from_file(file)
					if clip:
						lines[Speech.key(p.text)] = clip
	var wanted := {}
	for l in FileAccess.get_file_as_string("res://bake/lines.txt").split("\n", false):
		wanted[Speech.key(l)] = l
	var out: String = args[2] if args.size() > 2 else "res://baked/voice.res"
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	var r := Resource.new()
	r.set_meta("lines", lines)
	var err := ResourceSaver.save(r, out) if lines else OK
	print("recorded: %d of %d phrases listed for this game%s" % [lines.size(), listed, "" if err == OK else ", but saving failed: %d" % err])
	if listed:
		var gone := wanted.keys().filter(func(k): return not lines.has(k))
		if gone:
			print("the machine's voice still says: ", ", ".join(gone.map(func(k): return wanted[k])))
		var odd := lines.keys().filter(func(k): return not wanted.has(k))
		if odd:
			print("recorded, but the game never says: ", ", ".join(odd))
	quit(err)
