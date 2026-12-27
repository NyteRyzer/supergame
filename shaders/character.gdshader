shader_type spatial;
render_mode specular_disabled, cull_back;
#include "comic.gdshaderinc"

// COLOR.rgb palette colour, COLOR.a below 0.5 means the area glows.
// UV2.x marks the front of the head, where the face is printed.
uniform sampler2D faces : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 face_cell = vec2(0.0, 0.0);
uniform float wear : hint_range(0.0, 1.0) = 0.0;   // suit damage
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec3 flash_color : source_color = vec3(1.0, 0.98, 0.9);
uniform float rim = 0.55;
uniform float fade = 1.0;
varying vec3 rest;

float hash3(vec3 p) { return fract(sin(dot(p, vec3(12.99, 78.23, 37.72))) * 43758.55); }
float noise3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1,0,0)), f.x), mix(hash3(i + vec3(0,1,0)), hash3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0,0,1)), hash3(i + vec3(1,0,1)), f.x), mix(hash3(i + vec3(0,1,1)), hash3(i + vec3(1,1,1)), f.x), f.y), f.z);
}

varying vec3 paint;
void vertex() {
	rest = VERTEX;
	paint = COLOR.rgb;
}

void fragment() {
	if (fade < 0.99) {
		vec2 g = fract(FRAGCOORD.xy / 4.0);
		if (length(g - 0.5) > fade * 0.75) { discard; }
	}
	vec3 c = paint;
	if (UV2.x > 0.5 && UV.x > 0.0 && UV.x < 1.0 && UV.y > 0.0 && UV.y < 1.0) {
		vec4 f = texture(faces, (face_cell + clamp(UV, 0.004, 0.996)) / vec2(5.0, 4.0));
		c = mix(c, f.rgb, f.a);
	}
	if (wear > 0.01 && UV2.x < 0.01) {
		float n = noise3(rest * 17.0) * 0.65 + noise3(rest * 41.0) * 0.35;
		float t = wear * 0.62;
		c = mix(c, c * 0.35 + vec3(0.05, 0.03, 0.04), smoothstep(t + 0.05, t - 0.02, n));
		c = mix(c, vec3(0.07, 0.05, 0.09), step(abs(n - t - 0.045), 0.010) * step(0.05, wear));
	}
	float fres = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = mix(c, flash_color, flash);
	float glow = step(COLOR.a, 0.5);
	EMISSION = c * glow * 1.1 + flash_color * flash * 0.6;
	// a graphic rim, brighter at night so figures always read against the city
	EMISSION += c * step(0.70, fres) * step(0.15, NORMAL.y) * rim * mix(0.18, 0.55, u_night);
	ROUGHNESS = 1.0;
}

void light() {
	float b = comic_band(dot(NORMAL, LIGHT), ATTENUATION, FRAGCOORD.xy, u_dot);
	DIFFUSE_LIGHT += LIGHT_COLOR * b * 0.3183;
}
