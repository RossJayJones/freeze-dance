// The little life in things: heads nod, tails wag, flags wave, eyes blink. A thing's mesh is in up to 8 parts (UV.x), and
// each moves by itself, here, so the game does nothing for it from one frame to the next. See LIFE in scripts/art.gd.
uniform vec4 at[8];       // where a part turns, and how far, in radians
uniform vec4 how[8];      // the line it turns about, and how fast. Nothing: it stays still. A speed below 0: it rises and sinks
uniform vec4 shift[8];    // moved this far along, and made this much smaller, by the game
uniform float rest[8];    // turned this far to begin with
uniform float phase = 0.0;

vec3 turn_(vec3 p, vec3 k, float a) {
	float c = cos(a), s = sin(a);
	return p * c + cross(k, p) * s + k * dot(k, p) * (1.0 - c);
}

void live(inout vec3 p, inout vec3 n, vec2 part) {
	int b = int(part.x + 0.5);
	vec4 q = at[b], h = how[b];
	if (part.y > 0.0) {                       // cloth: waves, more the further it is from its pole
		p += h.xyz * part.y * sin(TIME * h.w + phase + dot(p, q.xyz));
	} else {
		if (b == 2) {                         // eyes: a blink now and then, and they follow the head
			float t = fract(TIME * 0.21 + phase * 0.37);
			p.y = mix(q.y, p.y, clamp(abs(t - 0.5) * 90.0 - 0.6, 0.12, 1.0));
			q = at[1];
			h = how[1];
			b = 1;
		}
		if (h.w > 0.0) {
			float a = rest[b] + q.w * sin(TIME * h.w + phase);
			p = turn_(p - q.xyz, h.xyz, a) + q.xyz;
			n = turn_(n, h.xyz, a);
		} else if (h.w < 0.0) {
			float t = fract(TIME * -h.w + phase + q.w);
			float up = smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.46, 0.60, t));
			p.y = q.y + (p.y - q.y) * mix(0.25, 1.0, up) - (1.0 - up) * 26.0;
			p.x += sin(TIME * 2.2 + q.w * 9.0) * (p.y - q.y) * 0.07;
		}
	}
	p = (p - q.xyz) * (1.0 - shift[b].w) + q.xyz + shift[b].xyz;
}
