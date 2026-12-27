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
// how much of a pixel fw wide, d from the middle of a stripe 2w wide, is painted
float ln(float d, float w, float fw) { return clamp((min(d + fw * 0.5, w) - max(d - fw * 0.5, -w)) / fw, 0.0, 1.0); }
float past(float d, float fw) { return clamp(d / fw + 0.5, 0.0, 1.0); }
void fragment() {
	vec2 q = mod(wp.xz, pitch) - pitch * 0.5;     // distance from the road centre lines at half pitch
	vec2 fw = max(fwidth(wp.xz), vec2(0.002));
	vec3 asphalt = vec3(0.36, 0.34, 0.45);
	vec3 c = asphalt * (1.0 + 0.07 * step(0.72, h21(floor(wp.xz / 3.1))));
	float inX = step(abs(q.x), road), inZ = step(abs(q.y), road);
	float cross_ = inX * inZ;
	vec3 white = vec3(0.93, 0.91, 0.84), yellow = vec3(0.97, 0.76, 0.25);
	// along-z streets (centre x = 0) and along-x streets: each edge is softened only by its own direction's pixels
	for (int i = 0; i < 2; i++) {
		float a = i == 0 ? q.x : q.y; float b = i == 0 ? q.y : q.x; float al = i == 0 ? wp.z : wp.x; float on = i == 0 ? inX : inZ;
		float fa = i == 0 ? fw.x : fw.y; float fb = i == 0 ? fw.y : fw.x;
		float out_ = past(abs(b) - road - 5.6, fb) * on;
		c = mix(c, yellow, min(ln(a - 0.17, 0.075, fa) + ln(a + 0.17, 0.075, fa), 1.0) * out_);
		float dash = mix(ln(abs(fract(al / 6.0) - 0.5) * 6.0, 1.65, fb), 0.55, smoothstep(1.5, 5.0, fb));
		c = mix(c, white, ln(abs(a) - 3.5, 0.08, fa) * dash * out_);
		float zone = on * past(abs(b) - road - 1.0, fb) * past(road + 4.0 - abs(b), fb);
		float bars = mix(past(abs(fract(a / 1.25) - 0.5) * 1.25 - 0.30, fa), 0.52, smoothstep(0.5, 1.2, fa));
		c = mix(c, white, zone * bars);
		c = mix(c, white, ln(abs(b) - road - 4.9, 0.16, fb) * on * step(0.0, a * sign(b)));
	}
	c = weathered(c, wp, 1.0);
	ALBEDO = haze(c, wp, CAMERA_POSITION_WORLD, 1.0);
	ROUGHNESS = 1.0;
}
void light() {
	float b = comic_band(dot(NORMAL, LIGHT), ATTENUATION, FRAGCOORD.xy, u_dot);
	DIFFUSE_LIGHT += LIGHT_COLOR * b * 0.3183;
}
