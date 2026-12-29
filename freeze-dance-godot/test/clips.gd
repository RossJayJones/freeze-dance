extends SceneTree
## Test only: makes a folder like letter-sounds/ with beeps in place of recordings, as long as the words would take, after a
## little silence as a real one would have.  godot --headless --path . --script res://test/clips.gd -- <folder>

const Lines := preload("res://scripts/lines.gd")


func _init():
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out.path_join("clips/phrases"))
	var list := []
	for l in Lines.every():
		var id := "freeze-%d" % list.size()
		list.append({id = id, game = "freeze-dance-godot", text = l})
		var data := PackedByteArray()
		var n := int((0.35 + l.length() * 0.05) * 22050)
		data.resize((n + 3300) * 2)
		for i in n:
			data.encode_s16((i + 3300) * 2, int(6000 * sin(i * (0.09 + list.size() % 7 * 0.01))))
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.mix_rate = 22050
		w.data = data
		w.save_to_wav(out.path_join("clips/phrases/" + id + ".wav"))
	var f := FileAccess.open(out.path_join("phrases.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({groups = [{phrases = list}]}))
	f.close()
	print("%d beeps" % list.size())
	quit()
