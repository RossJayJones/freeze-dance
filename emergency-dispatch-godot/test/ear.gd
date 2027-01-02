extends Node
## Test only: stands in for the voice. Remembers what was said and when, and takes as long over it as the real one.

signal spoke(secs: float)
var app: Object
var until := 0
var clips := false
var heard := []          # [words, ms]


func say(text: String):
	heard.append([text, Time.get_ticks_msec()])
	until = Time.get_ticks_msec() + 700 + text.length() * 62
	spoke.emit((until - Time.get_ticks_msec()) / 1000.0)


func hush():
	until = 0


func left() -> float:
	return 0.0


func busy() -> bool:
	return Time.get_ticks_msec() < until


func words(from := 0) -> Array:
	return heard.slice(from).map(func(h): return h[0])


func said(part: String, from := 0) -> bool:
	return heard.slice(from).any(func(h): return part in h[0])
