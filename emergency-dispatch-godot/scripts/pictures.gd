extends RefCounted
## The flat pictures: the photographs of the calls in art/photos, and the Funny Monkey's layers in art/intro, which are SVG
## files. They're turned into textures once, by bake/bake.gd, as sharp as a 1080 screen shows them.

const Store := preload("res://scripts/store.gd")
const PHOTO := Vector2i(629, 360)        # as big as it's ever shown, with a bit to spare


## The picture of a call, by the name of its place, or of the duck or the frog. tools/photos.sh takes it, from the 3D
static func photo(place: String) -> Texture2D:
	return Store.thing("photo_" + place, func():
		var file := "res://art/photos/%s.png" % place
		var im: Image
		if FileAccess.file_exists(file):
			im = Image.load_from_file(file)
		else:                                # it hasn't been taken yet
			im = Image.create(PHOTO.x, PHOTO.y, false, Image.FORMAT_RGB8)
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
