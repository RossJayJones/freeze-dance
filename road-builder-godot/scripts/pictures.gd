extends RefCounted
## The flat pictures: photographs of the models (art/pics, taken by tools/pics.sh), and drawings, the buttons' and the Funny Monkey's. They're SVG files in art/: icons/ are edited directly, and tools/art.mjs makes intro/ from shared/funny-monkey/. They're turned into pictures once, by bake/bake.gd.

const Store := preload("res://scripts/store.gd")
const ICONS := ["play", "music", "pad_square", "lock", "star", "garage", "tick", "voice"]
const PICS := ["medal_bridge", "medal_dirt", "medal_hammer", "medal_key", "gem", "hat", "paint_0", "paint_1", "paint_2", "paint_3", "paint_4", "paint_5", "paint_6",
	"hat_0", "hat_1", "hat_2", "hat_3", "hat_4", "horn_0", "horn_1", "horn_2", "horn_3", "horn_4", "road_0", "road_1", "road_2", "road_3", "size_0", "size_1"]


static func icon(k: String) -> Texture2D:
	return Store.thing("icon_" + k, func(): return draw("icons/" + k, 160))


static func pic(k: String) -> Texture2D:
	return Store.thing("pic_" + k, func():
		var im := Image.load_from_file("res://art/pics/%s.png" % k)
		im.fix_alpha_edges()
		im.generate_mipmaps()
		return ImageTexture.create_from_image(im))


static func intro_layers() -> Dictionary:
	return Store.thing("intro_layers", func(): return JSON.parse_string(FileAccess.get_file_as_string("res://art/intro/layers.json")))


## A layer of the intro, as wide as it is on a 1920 screen
static func intro(name: String, wide: int) -> Texture2D:
	return Store.thing("intro_" + name, func(): return draw("intro/" + name, wide, false))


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


## An SVG as a picture so many pixels wide, with a little room round it for outlines that spill over the edge
static func draw(file: String, wide: int, room := true) -> Texture2D:
	var s := FileAccess.get_file_as_string("res://art/%s.svg" % file)
	var at := s.find('viewBox="') + 9
	var vb := s.substr(at, s.find('"', at) - at).split_floats(" ")
	if room:
		var m: float = vb[2] * 0.05
		s = s.substr(0, at) + "%f %f %f %f" % [vb[0] - m, vb[1] - m, vb[2] + 2 * m, vb[3] + 2 * m] + s.substr(s.find('"', at))
		vb[2] += 2 * m
		vb[3] += 2 * m
	s = s.replace("<svg ", '<svg width="%f" height="%f" ' % [vb[2], vb[3]])
	var im := Image.new()
	# drawn at twice the size and halved, which is smoother
	im.load_svg_from_string(s, wide * 2.0 / vb[2])
	im.convert(Image.FORMAT_RGBA8)
	im.fix_alpha_edges()
	im.resize(im.get_width() / 2, im.get_height() / 2, Image.INTERPOLATE_BILINEAR)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


## The font, read as it is
static func face(path: String) -> FontFile:
	var f := FontFile.new()
	f.data = FileAccess.get_file_as_bytes(path)
	return f
