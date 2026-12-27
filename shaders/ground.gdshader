shader_type spatial;
render_mode specular_disabled;
#include "comic.gdshaderinc"
#include "haze.gdshaderinc"
// Streets are drawn from world position: asphalt, lane paint and crosswalks on the city grid.
uniform float pitch = 88.0;
uniform float road = 7.0;      // half width
uniform vec2 extent = vec2(572.0, 484.0);
varying vec3 wp;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float ln(float d, float w, float fw) { return clamp((w - abs(d)) / fw + 0.5, 0.0, 1.0); }
void fragment() {
	vec2 q = mod(wp.xz, pitch) - pitch * 0.5;     // distance from the road centre lines at half pitch
	vec2 fw = max(fwidth(wp.xz), vec2(0.002));
	float f1 = max(fw.x, fw.y);
	vec3 asphalt = vec3(0.36, 0.34, 0.45);
	vec3 c = asphalt * (1.0 + 0.07 * step(0.72, h21(floor(wp.xz / 3.1))));
	float inX = step(abs(q.x), road), inZ = step(abs(q.y), road);
	float cross_ = inX * inZ;
	vec3 white = vec3(0.93, 0.91, 0.84), yellow = vec3(0.97, 0.76, 0.25);
	float fadeout = smoothstep(1.2, 0.3, f1);
	// along-z streets (centre x = 0) and along-x streets
	for (int i = 0; i < 2; i++) {
		float a = i == 0 ? q.x : q.y; float b = i == 0 ? q.y : q.x; float al = i == 0 ? wp.z : wp.x; float on = i == 0 ? inX : inZ;
		float out_ = clamp(abs(b) - road - 5.2, 0.0, 1.0) * on;
		c = mix(c, yellow, max(ln(a - 0.17, 0.07, f1), ln(a + 0.17, 0.07, f1)) * out_ * fadeout);
		c = mix(c, white, ln(abs(a) - 3.5, 0.075, f1) * step(0.45, fract(al / 6.0)) * out_ * fadeout);
		float zone = on * step(road + 1.0, abs(b)) * step(abs(b), road + 4.0);
		c = mix(c, white, zone * smoothstep(0.35, 0.35 + f1, abs(fract(a / 1.25) - 0.5) * 1.25 + 0.05) * mix(0.55, 1.0, fadeout));
		c = mix(c, white, ln(abs(b) - road - 4.9, 0.16, f1) * on * step(0.0, a * sign(b)) * fadeout);
	}
	ALBEDO = haze(c, wp, CAMERA_POSITION_WORLD, 1.0);
	ROUGHNESS = 1.0;
}
void light() {
	float b = comic_band(dot(NORMAL, LIGHT), ATTENUATION, FRAGCOORD.xy, u_dot);
	DIFFUSE_LIGHT += LIGHT_COLOR * b * 0.3183;
}
