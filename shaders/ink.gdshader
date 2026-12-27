shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled, blend_mix;
// The ink pass. Raw depth is linear in screen space across any flat surface, so its second
// difference is zero on planes and spikes at silhouettes and creases: exactly where ink goes.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 ink_color : source_color = vec3(0.075, 0.055, 0.11);
uniform float width = 1.6;
uniform float impact : hint_range(0.0, 1.0) = 0.0;   // inverted two-tone hit frame
uniform float hit : hint_range(0.0, 1.0) = 0.0;      // wedges of ink rushing out of a hit
uniform vec2 hit_at = vec2(0.5);
uniform float hit_seed = 0.0;
uniform float speed : hint_range(0.0, 1.0) = 0.0;    // radial speed lines
uniform vec3 speed_tint : source_color = vec3(1.0);
uniform vec2 focus = vec2(0.5);
uniform float misprint = 0.0;
uniform float blue : hint_range(0.0, 1.0) = 0.0;     // Blueprint sight: the city as a technical drawing

void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }

float raw(vec2 uv) { return texture(depth, uv).r; }

void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	float s = width * VIEWPORT_SIZE.y / 1080.0;
	float c = raw(SCREEN_UV);
	vec2 dx = vec2(px.x * s, 0.0), dy = vec2(0.0, px.y * s);
	float l = raw(SCREEN_UV - dx), r = raw(SCREEN_UV + dx), u = raw(SCREEN_UV - dy), d = raw(SCREEN_UV + dy);
	vec2 dg = px * s * 0.7;
	float a = raw(SCREEN_UV - dg), b = raw(SCREEN_UV + dg);
	float e1 = raw(SCREEN_UV + vec2(dg.x, -dg.y)), e2 = raw(SCREEN_UV + vec2(-dg.x, dg.y));
	float ref = max(max(c, max(l, r)), max(u, d)) + 1e-7;
	float k = max(max(abs(l + r - 2.0 * c), abs(u + d - 2.0 * c)), max(abs(a + b - 2.0 * c), abs(e1 + e2 - 2.0 * c))) / ref;
	// raw is near/z, so 1/ref grows with distance: thin the ink out far away
	float far = clamp(ref * 420.0, 0.0, 1.0);
	float edge = smoothstep(0.012, 0.040, k) * mix(0.30, 1.0, sqrt(far));
	vec3 col = texture(screen, SCREEN_UV).rgb;
	if (misprint > 0.01) {
		col.r = texture(screen, SCREEN_UV + vec2(px.x * misprint, 0.0)).r;
		col.b = texture(screen, SCREEN_UV - vec2(px.x * misprint, 0.0)).b;
	}
	col = mix(col, ink_color, edge);
	if (speed > 0.01) {
		vec2 q = (SCREEN_UV - focus) * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0);
		float ang = atan(q.y, q.x) * 24.0;
		float id = floor(ang);
		float h = fract(sin(id * 91.7 + floor(TIME * 14.0) * 13.1) * 4375.5);
		float line = step(0.52, h) * smoothstep(0.5, 0.0, abs(fract(ang) - 0.5) * (1.6 + h));
		float reach = mix(1.05, 0.34 + h * 0.25, speed);
		col = mix(col, speed_tint, step(reach, length(q)) * step(0.42, line) * 0.9 * min(speed * 2.0, 1.0));
	}
	if (impact > 0.01) {
		float lum = dot(col, vec3(0.35, 0.5, 0.15));
		vec3 two = mix(vec3(1.0, 0.97, 0.88), vec3(0.06, 0.03, 0.10), step(0.30, lum) * (1.0 - edge));
		col = mix(col, two, impact);
	}
	if (hit > 0.01) {
		vec2 q = (SCREEN_UV - hit_at) * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0);
		float ang = (atan(q.y, q.x) / 6.28318 + 0.5) * 44.0; float h = fract(sin(floor(ang) * 91.7 + hit_seed * 57.0) * 4375.5);
		float open = length(q) - 0.24 - h * 0.30 - (1.0 - hit) * 0.9;      // they fly off the edge of the page
		if (h > 0.38 && abs(fract(ang) - 0.5) < clamp(open * 0.9, 0.0, 0.40)) { col = impact > 0.01 ? vec3(1.0, 0.82, 0.25) : ink_color; }
	}
	if (blue > 0.01) {
		vec2 cell = abs(fract(FRAGCOORD.xy / 48.0) - 0.5);
		float grid = step(0.485, max(cell.x, cell.y)) * 0.10;
		float fine = smoothstep(0.004, 0.020, k);
		vec3 bp = mix(vec3(0.07, 0.24, 0.46) + dot(col, vec3(0.3)) * vec3(0.05, 0.14, 0.18), vec3(0.88, 0.97, 1.0), clamp(fine * 0.95 + grid, 0.0, 1.0));
		col = mix(col, bp, blue);
	}
	ALBEDO = col;
}
