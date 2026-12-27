// Drawn comic effects: stars, dots, flying lines, beams, cones of air. One shader does them all, so the
// first punch never waits for a new one to be compiled.
#include "res://shaders/comic.gdshaderinc"
uniform int kind = 0;
uniform float k : hint_range(0.0, 1.0) = 0.0;     // how far through its life
uniform float seed = 0.0;
uniform float len = 1.0;                          // beams: how long in metres
uniform vec4 c1 : source_color = vec4(1.0);       // outer
uniform vec4 c2 : source_color = vec4(1.0);       // middle
uniform vec4 c3 : source_color = vec4(1.0);       // core

float h1(float n) { return fract(sin(n * 127.1 + seed * 311.7) * 43758.5453); }

vec4 pop(vec2 uv, vec2 frag, float rim) {
	vec2 p = uv * 2.0 - 1.0; float r = length(p); float a = atan(p.y, p.x) / TAU + 0.5;
	if (kind == 0) {          // impact star: leaps out, then opens from the middle
		float n = 11.0 + floor(seed * 6.0); float t = a * n; float f = abs(fract(t) - 0.5) * 2.0;
		float tip = mix(0.62, 1.0, h1(mod(floor(t), n))); float g = 1.0 - pow(1.0 - min(k * 3.5, 1.0), 3.0);
		float edge = tip * mix(1.0, 0.40, pow(f, 0.65)) * g; float d = r / max(edge, 0.001);
		float gone = smoothstep(0.35, 1.0, k) * 1.05; if (d > 1.0 || d < gone || gone > 0.66) { return vec4(0.0); }      // never thin enough to turn into scribble
		vec3 c = d < 0.42 ? c3.rgb : c2.rgb;
		if (d > 0.60) { c = mix(c2.rgb, c1.rgb, d > 0.80 ? 1.0 : comic_dots(frag, u_dot * 1.4, (d - 0.60) * 4.2)); }
		return vec4(c, 1.0);
	}
	if (kind == 1) {          // a disc of printed dots
		float m = (1.0 - r) * 1.25 * (1.0 - k * k); return vec4(c1.rgb, comic_dots(frag, u_dot * 2.0, m) * step(0.02, m));
	}
	if (kind == 2) {          // lines flying outward
		float n = 26.0; float t = a * n; float i = mod(floor(t), n); float h = h1(i); if (h < 0.30) { return vec4(0.0); }
		float r0 = mix(0.12, 0.92, 1.0 - pow(1.0 - k, 2.4)) + h * 0.10; float l = mix(0.50, 0.06, k) * (0.4 + h);
		float q = (r - r0) / l; if (q < 0.0 || q > 1.0 || r > 1.0) { return vec4(0.0); }
		return vec4(h > 0.7 ? c2.rgb : c1.rgb, step(abs(fract(t) - 0.5), 0.30 * h * (1.0 - q)));
	}
	if (kind == 3) {          // a mark left on the ground or a wall
		float t = a * 15.0; float f = abs(fract(t) - 0.5) * 2.0; float e = mix(0.95, 0.60, f) * mix(0.72, 1.0, h1(mod(floor(t), 15.0))) * (1.0 - smoothstep(0.86, 1.0, k)) * min(k * 60.0, 1.0);
		if (r > e) { return vec4(0.0); }
		return vec4(mix(c1.rgb, c2.rgb, comic_dots(frag, u_dot * 1.4, 1.15 - r / max(e, 0.001) * 1.3)), 1.0);
	}
	if (kind == 4) {          // beam
		float v = uv.y * len; float e = 0.55 + 0.45 * abs(fract(v * 0.9 - TIME * 11.0 + seed) - 0.5) * 2.0 * (0.7 + 0.3 * h1(floor(v * 0.9 - TIME * 11.0 + seed)));
		float x = abs(p.x) / e; if (x > 1.0) { return vec4(0.0); }
		return vec4(x < 0.30 ? c3.rgb : x < 0.62 ? c2.rgb : c1.rgb, 1.0);
	}
	if (kind == 5) {          // four-pointed glint
		float g = 1.0 - pow(abs(k * 2.0 - 1.0), 2.0); float s = sqrt(abs(p.x)) + sqrt(abs(p.y)); float d = s / max(g, 0.01);
		if (d > 0.98) { return vec4(0.0); }
		return vec4(d < 0.62 ? c3.rgb : c1.rgb, 1.0);
	}
	if (kind == 6) {          // bubble of squeezed air, solid at the rim and dotted inside
		float m = rim > mix(0.80, 0.97, k) ? 1.0 : comic_dots(frag, u_dot * 2.0, (rim - 0.25) * (1.0 - k));
		return vec4(c1.rgb, m);
	}
	if (kind == 7) {          // drawn ring, ink on both sides
		float e = mix(0.52, 1.0, 1.0 - pow(1.0 - k, 3.0)); float w = mix(0.17, 0.02, k); float x = abs(r - e * 0.86) / w; if (x > 0.5 || k > 0.97) { return vec4(0.0); }
		return vec4(x > 0.5 - 0.016 / w ? vec3(0.075, 0.055, 0.11) : r > e * 0.86 ? c1.rgb : c2.rgb, 1.0);
	}
	if (kind == 8) {          // cone of cold air or squeezed wind: dots with streaks rushing along it
		float v = uv.y; if (v < k * 1.3 - 0.3 || (k > 0.0 && v > 0.12 + k * 5.0)) { return vec4(0.0); }
		float t = uv.x * 26.0; float i = floor(t); float s = fract(v * 1.4 - TIME * (2.4 + h1(i + 3.0) * 1.6) + h1(i));
		if (h1(i + 5.0) > 0.22 && s < 0.40 && abs(fract(t) - 0.5) < 0.42 * s / 0.40 * (1.0 - v * 0.55)) { return vec4(h1(i + 9.0) > 0.4 ? c3.rgb : c2.rgb, 1.0); }
		return vec4(c2.rgb, comic_dots(frag, u_dot * 1.6, (0.14 + 0.42 * (1.0 - rim)) * smoothstep(1.0, 0.55, v) * (1.0 - k)));
	}
	return vec4(c1.rgb, 1.0);
}
