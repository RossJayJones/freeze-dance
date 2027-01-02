extends Node
## The three sirens, on a bus of their own with a limiter. tools/sirens.py makes the loops.
##
## A burst starts the moment OK goes down. It lasts as long as OK is held, but at least LEAST, so that a quick tap is a
## nice sound too, and at most CAP. Then it stays quiet until OK is let go and pressed again.

## How loud the sirens are beside everything else, in dB. This is the one to turn when there's music (stage 3): they
## should sit a little below it.
const LEVEL := -9.0
const BUS := "Siren"
const FADE := 0.045                      # seconds, on the way out. The way in is part of the sound: see loop() in sound.gd
const CAP := 3.0
const LEAST := 0.6
## Some remotes send the letting go together with the press, however long OK is really held. Then nobody can tell how long
## to sound it, so it sounds for this long.
const BLIND := 1.5
const INSTANT := 0.04                    # seconds: no finger is this quick

var loops := {}
var players := [AudioStreamPlayer.new(), AudioStreamPlayer.new()]
var on := false                          # sounding, and not on its way out
var down := false                        # somebody is holding it
var t := 0.0                             # how long this burst has been going
var until := 0.0                         # and how long it goes on at least
var blind := false                       # the last press was let go at once
var started_us := 0                      # when Godot was last asked to start one
var bursts := 0
signal quiet(secs: float)


func _ready():
	if AudioServer.get_bus_index(BUS) < 0:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, BUS)
		AudioServer.set_bus_send(i, "Master")
		AudioServer.set_bus_volume_db(i, LEVEL)
		var limit := AudioEffectHardLimiter.new()
		limit.ceiling_db = -3.0
		AudioServer.add_bus_effect(i, limit)
	for p in players:
		p.bus = BUS
		add_child(p)


## OK has gone down
func press(kind: String):
	down = true
	# pressed again while it's sounding: the same burst carries on, unless it's half over. Then a new one begins
	if on and (t < CAP / 2 or blind):
		until = maxf(until, minf(t + LEAST, CAP))
	else:
		_begin(kind, LEAST)


## OK was let go, after so many seconds
func release(held: float):
	if not down:
		return
	down = false
	blind = held < INSTANT
	if blind and on:
		until = maxf(until, minf(BLIND, CAP))


## A short burst that nobody holds
func burst(kind: String, secs: float):
	down = false
	_begin(kind, secs)


func stop():
	down = false
	if on:
		_end()


func _begin(kind: String, least: float):
	_end(false)
	players.reverse()
	var p: AudioStreamPlayer = players[0]
	p.stream = loops[kind]
	p.volume_linear = 1.0
	p.play()
	started_us = Time.get_ticks_usec()
	on = true
	t = 0.0
	until = least
	bursts += 1


func _end(tell := true):
	if on and tell:
		quiet.emit(t)
	on = false


func _process(dt: float):
	if on:
		t += dt
		# the fade comes before the limit, so that it's quiet by then
		if t >= CAP - FADE or (not down and t >= until):
			_end()
	if not on:
		_fade(players[0], dt)
	_fade(players[1], dt)


func _fade(p: AudioStreamPlayer, dt: float):
	if not p.playing:
		return
	p.volume_linear = move_toward(p.volume_linear, 0.0, minf(dt, 0.05) / FADE)
	if p.volume_linear <= 0.001:
		p.stop()
