extends RefCounted
## All that's remembered between runs: whether the music is on.

static var path := "user://helicopter-rescue.json"      # tests point this somewhere else


static func music() -> bool:
	if not FileAccess.file_exists(path):
		return true
	var j := JSON.new()                  # quieter than parse_string if the file is damaged
	if j.parse(FileAccess.get_file_as_string(path)) != OK or not j.data is Dictionary:
		return true
	return j.data.get("music", true) != false


static func write(on: bool):
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({music = on}))
