extends Control
## The parrot who brings the clues. It's a 3D bird in a little window of its own, so that it can fly over the sea and the map
## alike, and sit on the map's edge. While it sits still its window is only drawn now and then, which saves the TV work.

const Facts := preload("res://scripts/facts.gd")
const Store := preload("res://scripts/store.gd")
const World := preload("res://scripts/world.gd")
const Thing := preload("res://scripts/thing.gd")
const UI := preload("res://scripts/ui.gd")
const SIZE := 170.0

var perch := Vector2(30, 716)            # where it sits on the map
var vp := SubViewport.new()
var bird: Thing
var pic := TextureRect.new()
var shadow := Panel.new()
var flying := false
var fast := false
var path := []                           # where it's flying, as corners of its box on the stage
var t := 0.0
var secs := 0.0
var ease_ := []
var here := Vector2(1800, -200)
var up := 0.0                            # hopping
var tilt := 0.0
var side := 1.0                          # 1 looks right, -1 left
var idle := 0


func _init():
	mouse_filter = MOUSE_FILTER_IGNORE
	vp.size = Vector2i(320, 320)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	bird = Thing.new("parrot", Store.maker("sea_art", "parrot"), Facts.parrot_life(false), Basis.IDENTITY, 1.0, false)
	vp.add_child(bird)
	var cam := Camera3D.new()
	cam.fov = 12.0
	vp.add_child(cam)
	cam.position = Vector3(0.0, 0.9, 6.75)
	cam.look_at_from_position(cam.position, Vector3(0, 0, 0))
	shadow.size = Vector2(130, 36) * UI.S
	shadow.add_theme_stylebox_override("panel", UI.plate(Color("1f4a50", 0.28), Color.TRANSPARENT, 0, 18))
	add_child(shadow)
	pic.texture = vp.get_texture()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.size = Vector2.ONE * SIZE * 1.42 * UI.S
	pic.pivot_offset = pic.size / 2
	pic.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(pic)
	visible = false


func flap(on: bool, quick := false):
	flying = on
	fast = quick
	var life := Facts.parrot_life(on)
	if quick:
		life[1][Facts.WING].w = 21.0
	bird.both(&"at", life[0])
	bird.both(&"how", life[1])
	bird.both(&"rest", life[2])


func carry(on: bool):
	UI.still(self, "carry")
	bird.move(Facts.CARRY, Vector3.ZERO, 0.0 if on else 1.0)


## It lets go of the map, which falls to the bottom of the screen
func drop():
	UI.tween(self, "carry").tween_method(func(u: float): bird.move(Facts.CARRY, Vector3(0, -70 * u * u, 0), smoothstep(0.55, 1.0, u)), 0.0, 1.0, 0.26)


## Turn round, the way a bird does
func face(left: bool):
	var to := -1.0 if left else 1.0
	if to != side:
		UI.tween(self, "face").tween_property(self, "side", to, 0.16)


func fly(points: Array, time: float, curve := [0.42, 0.0, 0.58, 1.0]):
	path = points
	secs = time
	ease_ = curve
	t = 0.0
	visible = true


func at(p: Vector2):
	path = []
	here = p


func hop():
	var tw := UI.tween(self, "hop")
	for s in [[26.0, -0.10, 0.16], [0.0, 0.0, 0.18], [14.0, 0.07, 0.16], [0.0, 0.0, 0.18]]:
		tw.tween_property(self, "up", s[0], s[2]).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if s[0] else Tween.EASE_IN)
		tw.parallel().tween_property(self, "tilt", s[1], s[2])


func _process(dt: float):
	if not visible:
		if vp.render_target_update_mode != SubViewport.UPDATE_DISABLED:
			vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	var high := 0.0
	var lean := 0.0
	if path:
		t += dt
		var u: float = load("res://scripts/sailing.gd").Glide.curve_at(ease_, clampf(t / secs, 0, 1))
		var n := path.size() - 1
		var i := mini(int(u * n), n - 1)
		var f := u * n - i
		var was := here
		# a smooth curve through the points
		here = path[i].cubic_interpolate(path[i + 1], path[maxi(i - 1, 0)], path[mini(i + 2, n)], f)
		high = clampf((560.0 - here.y) / 400.0, 0, 1)
		if dt > 0.0:
			lean = clampf((here.y - was.y) / dt * 0.0005, -0.35, 0.35) * -side
		if t >= secs:
			here = path[n]
			path = []
	var busy: bool = flying or not path.is_empty() or up > 0.0 or (has_meta("face") and get_meta("face").is_running()) or (has_meta("carry") and get_meta("carry") is Tween)
	idle += 1
	if busy or idle % 5 == 0:             # sitting still, it only blinks and nods
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	bird.rotation = Vector3(0, (1.0 - side) * PI / 2 + 0.22 * side, 0)
	pic.scale = Vector2.ONE * (1.0 + 0.32 * high)
	pic.rotation = tilt * side + lean
	pic.position = (here + Vector2(SIZE, SIZE) / 2 - Vector2(0, up)) * UI.S - pic.pivot_offset
	shadow.visible = high > 0.02
	shadow.position = (here + Vector2(70, 130 + 150 * high)) * UI.S
	shadow.modulate.a = 0.4 + 0.6 * high
