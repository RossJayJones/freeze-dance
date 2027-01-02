extends RefCounted
## The flat drawings: the words' pictures, the buttons' and the Funny Monkey's. They're SVG files in art/:
## words/ and icons/ are edited directly, and tools/art.mjs makes intro/ from shared/funny-monkey/. They're turned into pictures once, by bake/bake.gd.

const Store := preload("res://scripts/store.gd")
const FIRST := ["mud", "pig", "tub", "cup", "cat", "dog", "hen", "bag", "box", "hat", "bus", "sun"]   # those in the first version: see save.gd
const WORDS := FIRST + ["frog", "band", "ham", "nut", "nuts", "the", "is", "his", "puts", "in"]
const PLAIN := ["the", "is", "his", "puts", "in"]   # nobody can draw these, so the word itself is shown instead
const ICONS := ["trophy", "coin", "garage", "jobs", "ear", "tick", "play", "again", "lamp", "lamp_off", "badge_spin", "badge_wheelie", "badge_flip",
	"pattern_plain", "pattern_flames", "pattern_lightning", "pattern_stripes", "pattern_stars",
	"paint_red", "paint_blue", "paint_green", "paint_orange", "paint_purple", "paint_black", "rims_yellow", "rims_silver", "rims_red", "rims_blue",
	"pattern_blocks", "pattern_shark", "pattern_dragon", "paint_pink", "paint_gold", "rims_spikes", "rims_glow",
	"top_none", "top_flag", "top_siren", "top_crown", "trail_none", "trail_bubbles", "trail_stars", "trail_rainbow", "trick"]


static func word(w: String) -> Texture2D:
	if w in PLAIN:
		return null
	return Store.thing("word_" + w, func(): return draw("words/" + w, 330))


static func icon(k: String) -> Texture2D:
	return Store.thing("icon_" + k, func(): return draw("icons/" + k, 200 if k.begins_with("badge") else 160))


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
