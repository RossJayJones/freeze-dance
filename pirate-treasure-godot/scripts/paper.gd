extends RefCounted
## The paint and the paper: two small pictures made in code that join up at their edges

static func _noise(size: int, freq: float, seed_: int, oct: int) -> Image:
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_octaves = oct
	return n.get_seamless_image(size, size, false, false, 0.25, true)


## For the sea: broad washes in red, brush strokes that run across in green
static func paint() -> ImageTexture:
	var wash := _noise(256, 0.012, 3, 4)
	var dab := _noise(256, 0.03, 9, 3)
	var out := Image.create(256, 256, false, Image.FORMAT_RGB8)
	for y in 256:
		for x in 256:
			var s := 0.0
			for i in 5:                   # smeared sideways, like a flat brush
				s += dab.get_pixel(posmod(x + i * 5 - 10, 256), posmod(y * 2, 256)).r / 5
			out.set_pixel(x, y, Color(wash.get_pixel(x, y).r, s, 0))
	out.generate_mipmaps()
	return ImageTexture.create_from_image(out)


static func grain() -> ImageTexture:
	var fine := _noise(256, 0.22, 5, 2)
	var soft := _noise(256, 0.03, 8, 3)
	var out := Image.create(256, 256, false, Image.FORMAT_L8)
	for y in 256:
		for x in 256:
			var v := fine.get_pixel(x, y).r * 0.55 + soft.get_pixel(x, y).r * 0.45
			out.set_pixel(x, y, Color(v, v, v))
	out.generate_mipmaps()
	return ImageTexture.create_from_image(out)
