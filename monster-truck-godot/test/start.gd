extends Node
## Test only: how long the game takes to start, frame by frame. Run with an empty XDG_DATA_HOME and MESA_SHADER_CACHE_DISABLE=true
## for a first start, with nothing remembered from before. -- secs=8

var t0 := Time.get_ticks_usec()
var last := 0
var long := []
var n := 0


func _ready():
	load("res://scripts/save.gd").path = "user://test-start.json"
	last = Time.get_ticks_usec()
	print("START engine ready at %d ms" % (last / 1000))
	var g: Node = load("res://main.tscn").instantiate()
	print("START scene loaded at %d ms" % Time.get_ticks_msec())
	add_child(g)
	print("START scene set up at %d ms" % Time.get_ticks_msec())
	last = Time.get_ticks_usec()


func _process(_dt):
	var t := Time.get_ticks_usec()
	n += 1
	if t - last > 40000:
		long.append("frame %d at %d ms: %d ms" % [n, t / 1000, (t - last) / 1000])
	last = t
	if t - t0 > 9000000:
		print("START long frames: ", "\n  ".join(long))
		get_tree().quit()
