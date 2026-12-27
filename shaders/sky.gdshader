shader_type sky;
render_mode use_half_res_pass;
global uniform float u_night;
global uniform vec3 u_haze;
global uniform float u_dot;
global uniform float u_drift;
global uniform vec4 u_air;
// A printed sky: flat bands, Ben-Day clouds, a hard-edged sun, and drawn stars at night.
uniform vec3 top : source_color = vec3(0.16, 0.50, 0.78);
uniform vec3 mid : source_color = vec3(0.45, 0.76, 0.86);
uniform vec3 cloud : source_color = vec3(1.0, 0.97, 0.88);
uniform vec3 cloud_shade : source_color = vec3(0.72, 0.82, 0.90);
uniform vec3 sun : source_color = vec3(1.0, 0.86, 0.42);
uniform vec3 sun_dir = vec3(0.4, 0.6, 0.5);
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
vec2 h22(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
// round bumps packed side by side: the scalloped edge of a drawn cloud
float bumps(vec2 p) {
	vec2 i = floor(p), f = fract(p); float m = 1.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 g = vec2(float(x), float(y)); vec2 q = g + h22(i + g) * 0.8 + 0.1 - f; m = min(m, dot(q, q)); }
	return 1.0 - m;
}
float puffs(vec2 p) {
	float b = n2(p * 0.62) * 0.60 + n2(p * 1.5 + 7.3) * 0.16;
	if (b > 0.36 - 0.34 * u_air.w) { b += bumps(p * 2.6) * 0.24 * smoothstep(0.30 - 0.34 * u_air.w, 0.42 - 0.34 * u_air.w, b); }      // below that no bump can reach high enough to be cloud
	return b;
}
void sky() {
	vec3 d = EYEDIR;
	float y = max(d.y, 0.0);
	float g = pow(y, 0.55);
	float s = floor(g * 9.0 + 0.5) / 9.0;
	vec3 c = mix(u_haze, mid, clamp(s * 2.6, 0.0, 1.0));
	c = mix(c, top, clamp((s - 0.35) * 1.7, 0.0, 1.0));
	vec3 sd = normalize(sun_dir);
	float sa = dot(d, sd);
	// halo rings then the disc
	c = mix(c, sun, (step(0.985, sa) * 0.28 + step(0.992, sa) * 0.25) * (1.0 - u_air.w));
	c = mix(c, mix(sun, vec3(1.0, 0.98, 0.86), 0.55), step(0.9962, sa) * (1.0 - u_air.w * 0.8));
	if (d.y > 0.015) {
		vec2 u = d.xz / (d.y + 0.16) * 1.15 + vec2(u_drift, 0.0);
		float n = puffs(u);
		float cover = mix(0.60, 0.26, u_air.w); float n_up = n > cover - 0.04 ? puffs(u - normalize(sd.xz + 0.001) * 0.17) : n; float w = clamp(fwidth(n), 0.0005, 0.03); float fade = smoothstep(0.03, 0.12, d.y);
		float m = smoothstep(-w, w, n - cover) * fade;
		float sh = smoothstep(-w, w, cover + 0.035 - n_up) * step(n, cover + 0.13);      // a second row of bumps down the side away from the sun
		c = mix(c, mix(cloud, cloud_shade, sh), m);
		c = mix(c, cloud_shade * 0.42, (1.0 - smoothstep(w * 1.8, w * 3.0, n - cover)) * smoothstep(-w, 0.0, n - cover) * fade * 0.75);      // inked edge, the same width all over
	}
	if (u_night > 0.01 && d.y > 0.0) {
		vec2 st = d.xz / (d.y + 0.35) * 26.0; vec2 id = floor(st); vec2 f = fract(st) - 0.5; float r = h21(id);
		vec2 o = (vec2(h21(id + 3.1), h21(id + 7.7)) - 0.5) * 0.6; f = abs(f - o);
		float spark = step(0.90, r) * step(f.x * f.y * 90.0 + max(f.x, f.y) * (1.6 + 3.0 * h21(id + 1.3)), 0.34);
		c = mix(c, vec3(1.0, 0.96, 0.80), spark * u_night * (1.0 - u_air.w) * smoothstep(0.02, 0.2, d.y));
	}
	COLOR = mix(c, u_haze, u_air.x * (1.0 - 0.55 * smoothstep(0.1, 0.9, y)));
}
