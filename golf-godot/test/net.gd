extends "res://test/kit.gd"
## Test only: fetching the courses must never hold up the picture, whatever the server does: answer, say nothing at all,
## or stop half way. It runs a server of its own.   -- real: also the real file on GitHub, which needs the network

class Host extends RefCounted:
	var tcp := TCPServer.new()
	var how := "good"
	var body := PackedByteArray()
	var quit := false
	var asked := 0
	var thread := Thread.new()

	func start():
		tcp.listen(0, "127.0.0.1")
		thread.start(_run)

	func url() -> String:
		return "http://127.0.0.1:%d/levels.md" % tcp.get_local_port()

	func stop():
		quit = true
		thread.wait_to_finish()
		tcp.stop()

	func _run():
		var open_ := []
		while not quit:
			OS.delay_msec(5)
			if tcp.is_connection_available():
				open_.append([tcp.take_connection(), "", how, Time.get_ticks_msec()])
			for c in open_:
				c[0].poll()
				if Time.get_ticks_msec() - c[3] > 8000:      # hang up in the end, so that a game that waits fails this test
					c[0].disconnect_from_host()
				if c[2] == "silent" or c[1] == "done" or c[0].get_status() != StreamPeerTCP.STATUS_CONNECTED:
					continue
				var n: int = c[0].get_available_bytes()
				if n:
					c[1] += c[0].get_utf8_string(n)
				if c[1].contains("\r\n\r\n"):
					asked += 1
					c[1] = "done"
					c[0].put_data(("HTTP/1.1 200 OK\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % body.size()).to_utf8_buffer())
					c[0].put_data(body if c[2] == "good" else body.slice(0, body.size() / 2))

var last := 0
var longest := 0.0


func _process(dt):
	super(dt)
	var t := Time.get_ticks_usec()
	if last:
		longest = maxf(longest, (t - last) / 1000.0)
	last = t


func worst(secs: float) -> float:
	longest = 0.0
	await wait(secs)
	return longest


func _ready():
	await open()
	await wait(1.0)
	var base := await worst(2.0)
	print("      longest frame with no fetch: %.1f ms" % base)
	var most := maxf(60.0, base * 2.5)
	var host := Host.new()
	host.body = FileAccess.get_file_as_bytes("res://levels.md")
	host.start()
	game.LIVE = host.url()
	game.live = true
	var had: String = game.LV.text
	for how in ["silent", "half"]:
		host.how = how
		game._fetch()
		var a := await worst(3.4)
		var b := await worst(2.2)
		check(maxf(a, b) < most, "%s: longest frame %.1f ms while waiting, %.1f ms as it gives up" % [how, a, b])
		check(game.LV.text == had and game.save.levels() == "", "and the courses stay as they were")
	host.how = "good"
	host.body = had.replace("Hello hole", "Newer hole").to_utf8_buffer()
	game._fetch()
	var c := await worst(2.0)
	check(c < most and game.LV.courses[0].holes[0].title == "Newer hole", "good: longest frame %.1f ms, and the new course is there" % c)
	if opt.has("real"):
		game.LIVE = "https://raw.githubusercontent.com/funny-monkey-games/games/main/golf-godot/levels.md"
		for i in 4:
			game._fetch()
			print("      the real one: longest frame %.1f ms" % await worst(2.0))
	# leaving in the middle of it
	for how in ["silent", "half"]:
		host.how = how
		game._fetch()
		await wait(0.7)
		var from := Time.get_ticks_usec()
		main.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
		var ms := (Time.get_ticks_usec() - from) / 1000.0
		check(ms < 200.0, "%s: leaving takes %.0f ms" % [how, ms])
		ear.queue_free()
		await start()
		await wait(0.5)
		game.live = true
	game.live = false
	host.stop()
	finish()
