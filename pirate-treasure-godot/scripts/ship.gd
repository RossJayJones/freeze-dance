extends Node3D
## The ship seen from above, with whatever sail, flag and paint it has on. Its bow is at -z. spin turns it, and bump and bob
## are its little lurches, so that each can go on without minding the others.

const Facts := preload("res://scripts/facts.gd")
const Store := preload("res://scripts/store.gd")
const World := preload("res://scripts/world.gd")
const Thing := preload("res://scripts/thing.gd")
const UI := preload("res://scripts/ui.gd")
const NEAR := 0.045                      # nothing ever hides the ship

var tall := false                        # as on the My ship screen: the sail hangs from the mast
var spin := Node3D.new()
var bump := Node3D.new()
var bob := Node3D.new()
var parts := {}
var look := {}
var wake: Thing
var cannon: Thing
var going := 0.0                         # how much of the wake shows
var go := false
var roll := 0.0
var clock := 0.0


func _init(tall_ := false):
	tall = tall_
	add_child(spin)
	spin.add_child(bump)
	bump.add_child(bob)
	if not tall:
		wake = Thing.new("wake", Store.maker("sea_art", "wake"), Facts.water_life(), World.flat(), 1.0, false)
		spin.add_child(wake)
		cannon = Thing.new("cannon", Store.maker("sea_art", "cannon"), [], World.flat(), 1.0, false)
		cannon.near(NEAR)
		cannon.visible = false
		bump.add_child(cannon)


static func part(row: String, id: String, tall_: bool) -> Array:
	var end := "_tall" if tall_ else ""
	match row:
		"hull": return ["hull_" + id + end, Store.maker("sea_art", "hull", [id, tall_])]
		"sail": return ["sail_" + id + end, Store.maker("sea_art", "sail" + end, [id])]
	return ["flag_" + id + end, Store.maker("sea_art", "flag" + end, [id])]


func wear(l: Dictionary):
	for row in ["hull", "sail", "flag"]:
		if look.get(row, "") == l[row]:
			continue
		if parts.has(row):
			parts[row].queue_free()
		var p := part(row, l[row], tall)
		var t := Thing.new(p[0], p[1], Facts.ship_life(), World.flat(), 1.0, not tall)
		if not tall:
			t.near(NEAR)
		bob.add_child(t)
		parts[row] = t
	look = l.duplicate()


func face(deg: float):
	spin.rotation.y = -deg_to_rad(deg)


## A nudge forward along the bow, as when it runs into something
func nudge(px: float, secs: float):
	var tw := UI.tween(bump)
	bump.position = Vector3.ZERO
	tw.tween_property(bump, "position:z", -px / World.T, secs * 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(bump, "position:z", 0.0, secs * 0.65).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)


func wobble(degs: Array, secs: float):
	var tw := UI.tween(bump, "turn")
	for d in degs + [0.0]:
		tw.tween_property(bump, "rotation:y", deg_to_rad(d), secs / (degs.size() + 1)).set_trans(Tween.TRANS_SINE)


func _process(dt: float):
	clock += dt
	bob.rotation.z = sin(clock * 1.7) * 0.045
	bob.rotation.x = sin(clock * 1.27) * 0.02
	if wake:
		var g := move_toward(going, float(go), dt / 0.35)
		if g != going:
			going = g
			wake.visible = g > 0.0
			wake.move(Facts.NAIL, Vector3.ZERO, 1.0 - g)
