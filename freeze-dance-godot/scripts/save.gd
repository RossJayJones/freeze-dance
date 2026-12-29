extends RefCounted
## What's remembered between runs: which dancer, and whether the party tunes or their own songs. Anything damaged or
## missing falls back to Biscuit and the party tunes.

static var path := "user://freeze-dance.json"    # tests point this somewhere else before they start the game


static func read() -> Dictionary:
	var d = null
	if FileAccess.file_exists(path):
		var j := JSON.new()
		if j.parse(FileAccess.get_file_as_string(path)) == OK:
			d = j.data
	if not d is Dictionary:
		d = {}
	var s = d.get("dancer")
	return {dancer = clampi(int(s), 0, 3) if s is float and is_finite(s) else 0, ours = d.get("ours") is bool and d.ours}


static func write(dancer: int, ours: bool):
	var t := path + ".new"
	var f := FileAccess.open(t, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({dancer = dancer, ours = ours}))
	f.close()
	DirAccess.rename_absolute(t, path)   # so a power cut never leaves half a file
