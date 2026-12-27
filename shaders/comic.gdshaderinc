// Shared comic-print lighting: flat cel bands with Ben-Day dots in the half-tone.
global uniform float u_night;
global uniform float u_dot;      // halftone cell size in pixels
global uniform vec3 u_shadow;    // tint printed into shaded areas

float comic_dots(vec2 frag, float cell, float amount) {
	// 45 degree screen. amount 0 = no ink, 1 = solid.
	vec2 p = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * frag / cell;
	vec2 g = fract(p) - 0.5;
	float r = sqrt(clamp(amount, 0.0, 1.0)) * 0.74;
	float aa = 0.9 / cell;
	return 1.0 - smoothstep(r - aa, r + aa, length(g));
}

// How much light prints here: 1 lit, 0 shade, dots in between.
float comic_band(float nl, float atten, vec2 frag, float cell) {
	float l = clamp(nl, 0.0, 1.0) * atten;
	float ink = smoothstep(0.42, 0.06, l);
	if (ink > 0.93) { return 0.0; }
	if (ink < 0.03) { return 1.0; }
	return 1.0 - comic_dots(frag, cell, ink);
}
