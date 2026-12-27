shader_type spatial;
render_mode specular_disabled, shadows_disabled;
#include "comic.gdshaderinc"
#include "haze.gdshaderinc"
// Flat inked water: two tones, short white wave strokes, a glitter path toward the sun.
uniform vec3 deep : source_color = vec3(0.09, 0.40, 0.52);
uniform vec3 shallow : source_color = vec3(0.16, 0.56, 0.62);
varying vec3 wp;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = n2(wp.xz * 0.02 + TIME * 0.03) * 0.6 + n2(wp.xz * 0.07 - TIME * 0.05) * 0.4;
	vec3 c = mix(deep, shallow, step(0.52, n));
	float fw = max(fwidth(wp.x), fwidth(wp.z));
	vec2 g = wp.xz * vec2(0.10, 0.42) + vec2(TIME * 0.12, 0.0);
	vec2 id = floor(g); float r = h21(id);
	float wave = step(0.80, r) * smoothstep(0.10, 0.06, abs(fract(g.y) - 0.5 + 0.10 * sin(fract(g.x) * 6.283))) * step(0.12, fract(g.x)) * step(fract(g.x), 0.5 + r * 0.4);
	c = mix(c, vec3(0.80, 0.95, 0.93), wave * smoothstep(1.6, 0.4, fw));
	c = mix(c, c * vec3(0.30, 0.33, 0.55), u_night);
	ALBEDO = haze(c, wp, CAMERA_POSITION_WORLD, 1.0);
}
void light() { DIFFUSE_LIGHT += LIGHT_COLOR * 0.3183 * 0.8; }
