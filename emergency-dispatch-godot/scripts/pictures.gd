extends RefCounted
## The pictures: SVG files in art/pics, all our own, and the Funny Monkey's layers in art/intro. They're turned into
## textures once, by bake/bake.gd, as sharp as a 1080 screen shows them.

const Store := preload("res://scripts/store.gd")
const SHARP := 1.2                       # dots to a unit: the stage is 1600 wide and the TV 1920
## Name: how wide it's ever shown, in units. A second name is the file, when it isn't the same, and then the paint it gets
const PICS := {
	fire = [440], ambulance = [400], police = [380], wheel = [80], lamp = [44], glow = [120],
	car_yellow = [220, "car", "#f2b632"], car_green = [220, "car", "#7cc08a"], van_purple = [250, "van", "#b79ae0"], bus_orange = [380, "bus", "#f08c4a"],
	shop1 = [300], tower = [220], home = [280], school = [380], tree = [170], cloud = [260], hills = [900],
	house = [500], flame = [120], mum = [110], dad = [110], kid = [110], drop = [40], puff = [150],
	phone = [420], handset = [440], play = [260], again = [200], remote = [260], ok = [110], star = [200], banana = [120], arcs = [100],
	call_house_fire = [1180]}


static func pic(k: String) -> Texture2D:
	return Store.thing("pic_" + k, func():
		var p: Array = PICS[k]
		return draw("pics/" + (p[1] if p.size() > 1 else k), int(p[0] * SHARP), p[2] if p.size() > 2 else ""))


## A picture as a sprite so many units wide. Its place is its middle, or the middle of its bottom edge if it stands on something
static func sprite(k: String, wide: float, stands := false) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = pic(k)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.scale = Vector2.ONE * wide / s.texture.get_width()
	if stands:
		s.offset.y = -s.texture.get_height() / 2.0
	return s


static func intro_layers() -> Dictionary:
	return Store.thing("intro_layers", func(): return JSON.parse_string(FileAccess.get_file_as_string("res://art/intro/layers.json")))


## A layer of the intro, as wide as it is on a 1920 screen
static func intro(name: String, wide: int) -> Texture2D:
	return Store.thing("intro_" + name, func(): return draw("intro/" + name, wide))


## The badge again, with a round hole where the monkey's window is: 139 of the badge's 240 in radius
static func ring(badge: Texture2D) -> Texture2D:
	return Store.thing("intro_ring", func():
		var im := badge.get_image()
		im.clear_mipmaps()
		var c := im.get_width() / 2.0
		for y in im.get_height():
			for x in im.get_width():
				var d := Vector2(x + 0.5 - c, y + 0.5 - c).length() - 139.0 / 240.0 * c
				if d < 0.5:
					var p := im.get_pixel(x, y)
					p.a *= clampf(d + 0.5, 0.0, 1.0)
					im.set_pixel(x, y, p)
		im.generate_mipmaps()
		return ImageTexture.create_from_image(im))


## An SVG file's text. Where a drawing says <put pic= x= y= scale= />, another drawing goes there
static func _svg(file: String) -> String:
	var s := FileAccess.get_file_as_string("res://art/%s.svg" % file)
	for m in RegEx.create_from_string('<put pic="(\\w+)" x="([-\\d.]+)" y="([-\\d.]+)" scale="([\\d.]+)"/>').search_all(s):
		var other := _svg("pics/" + m.get_string(1))
		var inside := other.substr(other.find(">") + 1).replace("</svg>", "")
		s = s.replace(m.get_string(), '<g transform="translate(%s %s) scale(%s)">%s</g>' % [m.get_string(2), m.get_string(3), m.get_string(4), inside])
	return s


## An SVG as a picture so many pixels wide
static func draw(file: String, wide: int, paint := "") -> Texture2D:
	var s := _svg(file)
	if paint:
		s = s.replace("#c0ffee", paint)
	var at := s.find('viewBox="') + 9
	var vb := s.substr(at, s.find('"', at) - at).split_floats(" ")
	s = s.replace("<svg ", '<svg width="%f" height="%f" ' % [vb[2], vb[3]])
	var im := Image.new()
	# drawn at twice the size and halved, which is smoother
	im.load_svg_from_string(s, wide * 2.0 / vb[2])
	im.convert(Image.FORMAT_RGBA8)
	im.fix_alpha_edges()
	im.resize(im.get_width() / 2, im.get_height() / 2, Image.INTERPOLATE_BILINEAR)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)
