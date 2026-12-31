extends RefCounted
## Cartoon motion as short lists of poses: [when 0..1, along, up, turn in degrees, wide, high]


## The pose at t, slowing down towards the end
static func at(frames: Array, t: float) -> Array:
	t = 1.0 - (1.0 - t) * (1.0 - t)
	for i in frames.size() - 1:
		if t <= frames[i + 1][0]:
			var u: float = (t - frames[i][0]) / (frames[i + 1][0] - frames[i][0])
			var p := []
			for j in 5:
				p.append(lerpf(frames[i][j + 1], frames[i + 1][j + 1], u))
			return p
	return frames[-1].slice(1)


## Back and forth, -1 to 1, easing at both ends; ms is the time one way
static func swing(clock: float, ms: float, delay := 0.0) -> float:
	return -cos((clock * 1000.0 + delay) / ms * PI)


## CSS's cubic-bezier(x1, y1, x2, y2), which the line uses to overshoot a little
static func bezier(t: float, b: Array) -> float:
	if t >= 1.0:
		return 1.0
	var lo := 0.0
	var hi := 1.0
	for i in 16:
		var m := (lo + hi) / 2
		if 3 * (1 - m) * (1 - m) * m * b[0] + 3 * (1 - m) * m * m * b[2] + m * m * m < t:
			lo = m
		else:
			hi = m
	var u := (lo + hi) / 2
	return 3 * (1 - u) * (1 - u) * u * b[1] + 3 * (1 - u) * u * u * b[3] + u * u * u


## Part of the way from one place to another, k being 0 to 1
static func mix(a: Transform3D, b: Transform3D, k: float) -> Transform3D:
	return Transform3D(a.basis.x.lerp(b.basis.x, k), a.basis.y.lerp(b.basis.y, k), a.basis.z.lerp(b.basis.z, k), a.origin.lerp(b.origin, k))
