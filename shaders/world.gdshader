shader_type spatial;
render_mode specular_disabled, cull_back;
#include "comic.gdshaderinc"
#include "haze.gdshaderinc"
// COLOR.a says what the surface is: 1 plain, .9 paving, .75 brick, .65 windowed facade,
// .5 window glass, .43 shop window, 0.35 tinted paint, .275 lamp-lit board, .2 lamp or neon, .12 traffic light.
// Facades: UV is metres along and up the wall, UV2.x is the style, UV2.y a per-building seed.
uniform vec3 tint : source_color = vec3(1.0);
uniform float inside = 0.0;
varying vec3 wp;
varying flat vec3 at;      // where a traffic light stands and which way it looks
global uniform float u_signal;
varying vec3 wn;

float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }

varying flat float flat_light;   // shop windows are lit from inside: no shadows fall on them
varying flat vec4 inst;   // parked cars carry their paint colour per instance
void vertex() {
	inst = INSTANCE_CUSTOM;
	flat_light = COLOR.a > 0.4 && COLOR.a < 0.45 ? 1.0 : 0.0;
	at = vec3(MODEL_MATRIX[3].xz, abs(MODEL_MATRIX[0].x) > abs(MODEL_MATRIX[0].z) ? 0.0 : 1.0);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// 1 inside [a, b] of a repeating cell, softened to the pixel footprint
float slot(float x, float a, float b, float fw) {
	return clamp((x - a) / fw + 0.5, 0.0, 1.0) * clamp((b - x) / fw + 0.5, 0.0, 1.0);
}

void fragment() {
	vec3 c = COLOR.rgb;
	float k = COLOR.a;
	float glow = 0.0;
	vec3 lit = vec3(1.0, 0.80, 0.42);
	float night = u_night * (1.0 - inside);
	if (k > 0.6 && k < 0.7) {
		int st = int(UV2.x + 0.5);
		float seed = floor(UV2.y * 97.0 + 0.5);
		vec2 cell = vec2(3.2, 3.6); vec2 a = vec2(0.26, 0.24), b = vec2(0.74, 0.80);
		if (st == 1) { cell = vec2(2.4, 3.8); a = vec2(0.05, 0.16); b = vec2(0.95, 1.0); }          // curtain wall
		else if (st == 2) { cell = vec2(2.6, 3.7); a = vec2(0.28, 0.0); b = vec2(0.80, 0.74); }     // deco piers
		else if (st == 3) { cell = vec2(2.9, 3.3); a = vec2(0.30, 0.26); b = vec2(0.70, 0.80); }    // sash windows
		else if (st == 4) { cell = vec2(5.2, 5.0); a = vec2(0.10, 0.22); b = vec2(0.90, 0.86); }    // mill windows
		else if (st == 5) { cell = vec2(9.0, 3.6); a = vec2(0.02, 0.34); b = vec2(0.98, 0.90); }    // ribbon windows
		vec2 q = UV / cell;
		vec2 id = floor(q); vec2 f = fract(q);
		vec2 fw = max(fwidth(q), vec2(1e-4));
		float up = step(0.0, q.y);                                                               // the shop floor has no windows of its own
		float w = slot(f.x, a.x, b.x, fw.x) * slot(f.y, a.y, b.y, fw.y) * up;
		float small = smoothstep(0.35, 0.9, max(fw.x, fw.y));
		w = mix(w, (b.x - a.x) * (b.y - a.y) * up, small);
		float r = h21(id + seed * 7.0);
		// glass: sky bands with a slanted glint, cooler higher up
		vec2 g = (f - a) / (b - a);
		vec3 glass = mix(vec3(0.27, 0.52, 0.66), vec3(0.62, 0.86, 0.90), smoothstep(0.0, 160.0, wp.y) * 0.6 + r * 0.25);
		float slant = fract(wp.y * 0.013 + (wp.x + wp.z) * 0.017 + UV2.y);
		glass = mix(glass, vec3(0.92, 0.98, 0.95), step(0.80, slant) * step(slant, 0.90) * 0.75 + step(0.93, slant) * step(slant, 0.96) * 0.6);
		glass = mix(glass, glass * 0.72, step(g.y, 0.18) * (1.0 - small));
		if (st == 3 || st == 4) {
			float bar = slot(fract(g.x * (st == 4 ? 4.0 : 1.0) + 0.5), 0.44, 0.56, fw.x * 4.0) + slot(fract(g.y * (st == 4 ? 3.0 : 2.0) + 0.0), 0.46, 0.54, fw.y * 4.0);
			glass = mix(glass, c * 0.55, clamp(bar, 0.0, 1.0) * (1.0 - small));
		}
		float on = step(0.52, h21(id + seed * 3.0 + 411.0));
		vec3 nightglass = mix(vec3(0.10, 0.13, 0.27), mix(lit, vec3(0.62, 0.90, 0.92), step(0.85, r)), mix(on, 0.45, small));
		glass = mix(glass, nightglass, night);
		// ink frame, sill and floor line
		float frame = slot(f.x, a.x - 0.035, b.x + 0.035, fw.x) * slot(f.y, a.y - 0.05, b.y + 0.035, fw.y) * (1.0 - small) * up;
		vec3 wall = c;
		if (st == 2) { wall = mix(c * 0.80, c, step(a.x, 0.0) + (1.0 - slot(f.x, a.x, b.x, fw.x))); wall = mix(c, wall, up); }
		if (st == 0 || st == 3) { wall = mix(wall, c * 1.14, slot(f.y, a.y - 0.12, a.y - 0.05, fw.y) * slot(f.x, a.x - 0.07, b.x + 0.07, fw.x) * (1.0 - small) * up); }
		if (UV2.y > 0.5 && st == 3) { // drawn bricks, only a few, the way an inker hints at them
			vec2 bq = UV / vec2(0.62, 0.27); float row = floor(bq.y); bq.x += mod(row, 2.0) * 0.5;
			float patchy = step(0.60, h21(floor(UV / vec2(1.6, 1.1)) + seed)); vec2 bf = fract(bq); vec2 bw = fwidth(bq);
			float ln = max(1.0 - slot(bf.x, 0.06, 0.94, bw.x), 1.0 - slot(bf.y, 0.12, 0.88, bw.y)) * smoothstep(0.5, 0.2, max(bw.x, bw.y));
			wall = mix(wall, c * 0.72, ln * patchy);
		}
		c = mix(mix(wall, c * 0.40, frame), glass, w);
		glow = w * night * mix(on, 0.45, small);
	} else if (k > 0.7 && k < 0.8) {
		vec2 u = abs(wn.y) > 0.6 ? wp.xz : vec2(abs(wn.x) > 0.6 ? wp.z : wp.x, wp.y);
		vec2 bq = u / vec2(0.50, 0.22); float row = floor(bq.y); bq.x += mod(row, 2.0) * 0.5;
		float patchy = step(0.58, h21(floor(u / vec2(1.5, 0.88)))); vec2 bf = fract(bq); vec2 bw = fwidth(bq);
		float ln = max(1.0 - slot(bf.x, 0.06, 0.94, bw.x), 1.0 - slot(bf.y, 0.12, 0.88, bw.y)) * smoothstep(0.5, 0.2, max(bw.x, bw.y));
		c = mix(c, c * 0.70, ln * patchy);
	} else if (k > 0.85 && k < 0.95) {
		vec2 q = wp.xz / 2.2; vec2 f = fract(q); vec2 fw = fwidth(q);
		float ln = max(1.0 - slot(f.x, 0.018, 0.982, fw.x), 1.0 - slot(f.y, 0.018, 0.982, fw.y)) * smoothstep(0.5, 0.1, max(fw.x, fw.y));
		c = mix(c, c * 0.78, ln);
		c *= 1.0 - 0.07 * step(0.7, h21(floor(q)));
	} else if (k > 0.45 && k < 0.55) {
		float r = h21(floor(wp.xz * 0.45) + floor(wp.y / 1.7));
		float slant = fract((wp.x + wp.z) * 0.21 + wp.y * 0.33);
		c = mix(c, vec3(0.95, 1.0, 0.97), step(0.72, slant) * step(slant, 0.88) * 0.7);
		float on = step(0.45, r) * night;
		c = mix(mix(c, vec3(0.12, 0.15, 0.30), night), lit, on);
		glow = on;
	} else if (k > 0.4 && k < 0.45) {
		float slant = fract((wp.x + wp.z) * 0.16 + wp.y * 0.26);
		c = mix(c, vec3(0.95, 1.0, 0.97), (step(0.70, slant) * step(slant, 0.83) + step(0.87, slant) * step(slant, 0.90)) * 0.55);
		c = mix(c, vec3(1.0, 0.84, 0.50), night); glow = night;
	} else if (k > 0.3 && k < 0.4) {
		c *= (dot(inst.rgb, vec3(1.0)) > 0.05 ? inst.rgb : tint);
	} else if (k > 0.25 && k < 0.3) {
		glow = 0.5 * u_night;
	} else if (k < 0.15) {   // the same sum as Traffic.light()
		float t = mod(u_signal + (floor(at.x / 88.0) + floor(at.y / 88.0)) * 3.0 + at.z * 9.0, 18.0);
		float want = t < 7.0 ? 2.0 : t < 8.6 ? 1.0 : 0.0;       // green, amber, red
		float lamp = c.r < 0.5 ? 2.0 : c.g > 0.5 ? 1.0 : 0.0;
		float on = step(abs(want - lamp), 0.5);
		c = mix(c * 0.20 + vec3(0.03), c, on); glow = on;
	} else if (k < 0.25) {
		glow = mix(0.35, 1.0, u_night);
	}
	if (k > 0.6 || (k > 0.3 && k < 0.4)) { if (inside < 0.5) { c = weathered(c, wp, wn.y); } }
	ALBEDO = haze(c, wp, CAMERA_POSITION_WORLD, 1.0 - inside);
	EMISSION = ALBEDO * glow * 0.95;
	ROUGHNESS = 1.0;
}

void light() {
	float b = flat_light > 0.5 ? 0.55 : comic_band(dot(NORMAL, LIGHT), ATTENUATION, FRAGCOORD.xy, u_dot);
	DIFFUSE_LIGHT += LIGHT_COLOR * b * 0.3183;
}
