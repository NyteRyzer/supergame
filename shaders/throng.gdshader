shader_type spatial;
render_mode specular_disabled, cull_disabled;
#include "comic.gdshaderinc"
#include "haze.gdshaderinc"
// Everybody too far off to need a skeleton. Each walks round a block on a number: where they were at noon, plus how fast they go.
// UV is the part and which side of the body it is on; the palette has a column for each look and a row for each part.
uniform float clock = 0.0;
uniform sampler2D pal : filter_nearest, repeat_disable;
varying flat vec3 paint;
varying vec3 wp;
vec2 round_block(float s, float w) {
	float l = 2.0 * w; float q = mod(s, 4.0 * l); float k = floor(q / l); float a = q - k * l - w;
	return k < 0.5 ? vec2(a, -w) : k < 1.5 ? vec2(w, a) : k < 2.5 ? vec2(-a, w) : vec2(-w, -a);
}
void vertex() {
	vec4 me = INSTANCE_CUSTOM; int who = int(me.w + 0.5); int part = int(UV.x + 0.5); float side = UV.y;
	vec4 more = texelFetch(pal, ivec2(max(who, 0), 7), 0);
	bool gone = me.w < -0.5 || (part == 8 && more.r < 0.5) || (part == 9 && more.g < 0.5) || (part == 10 && more.b < 0.5);
	float s = me.x + me.y * clock; vec2 a = round_block(s, me.z); vec2 d = normalize(round_block(s + sign(me.y) * 0.8, me.z) - a);
	float ph = s * 4.4 / max(1.0, abs(me.y) * 0.62); vec3 v = VERTEX; vec3 n = NORMAL;
	bool leg = part == 2 || part == 4 || part == 6; bool arm = part == 5 || part == 7;
	if (leg || arm) {
		float run = clamp(abs(me.y) * 0.36, 0.3, 0.95); float t = side * sin(ph) * (leg ? run : -run * 0.8); float h = leg ? 0.88 : 1.38; float c = cos(t), e = sin(t);
		v.y -= h; v.yz = vec2(v.y * c - v.z * e, v.y * e + v.z * c); v.y += h; n.yz = vec2(n.y * c - n.z * e, n.y * e + n.z * c);
	}
	v.y += abs(cos(ph)) * 0.03; v *= 0.90 + more.a * 0.14;
	vec3 f = vec3(d.x, 0.0, d.y); vec3 r = vec3(-f.z, 0.0, f.x);
	v = r * v.x + vec3(0.0, v.y, 0.0) - f * v.z; NORMAL = r * n.x + vec3(0.0, n.y, 0.0) - f * n.z;
	VERTEX = gone ? vec3(0.0) : v + vec3(a.x, 0.15, a.y);
	int row = part == 7 ? 0 : part == 8 ? 3 : part == 9 ? 2 : part;
	paint = part == 10 ? vec3(0.85, 0.40, 0.18) : texelFetch(pal, ivec2(max(who, 0), row), 0).rgb;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() { ALBEDO = haze(paint, wp, CAMERA_POSITION_WORLD, 1.0); ROUGHNESS = 1.0; if (!FRONT_FACING) NORMAL = -NORMAL; }
void light() { DIFFUSE_LIGHT += LIGHT_COLOR * comic_band(dot(NORMAL, LIGHT), ATTENUATION, FRAGCOORD.xy, u_dot) * 0.3183; }
