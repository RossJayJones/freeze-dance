extends RefCounted
## The flat pictures: PNG files in art/flat (drawn by tools/icons.mjs) and art/pics (the voxel models, photographed by
## bake/pics.tscn), and the Funny Monkey's layers in art/intro (SVG files, copied by tools/art.mjs). They're turned into
## textures once, by bake/bake.gd.

const Store := preload("res://scripts/store.gd")
const FLAT := ["pad", "eye", "ok", "tile", "flag", "flag_done", "flag_off", "slot", "star_off", "play", "roll", "fly", "prints"]
const PICS := ["ball0", "ball1", "star", "putter", "iron", "driver", "wedge", "fox0", "fox1", "bear0", "bear1", "rabbit0", "rabbit1", "penguin0", "penguin1", "card_putter", "card_iron", "card_driver"]


static func pic(k: String) -> Texture2D:
	return Store.thing("pic_" + k, func():
		var im := Image.new()
		var file := "res://art/%s/%s.png" % ["flat" if k in FLAT else "pics", k]
		if im.load_png_from_buffer(FileAccess.get_file_as_bytes(file)) != OK:
			im = Image.create(8, 8, false, Image.FORMAT_RGBA8)      # only while bake/pics.tscn is making it
		im.convert(Image.FORMAT_RGBA8)
		im.fix_alpha_edges()
		im.generate_mipmaps()
		return ImageTexture.create_from_image(im))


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


## An SVG as a picture so many pixels wide
static func draw(file: String, wide: int) -> Texture2D:
	var s := FileAccess.get_file_as_string("res://art/%s.svg" % file)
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
