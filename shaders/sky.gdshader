shader_type sky;
render_mode use_half_res_pass;
global uniform float u_night;
global uniform vec3 u_haze;
global uniform float u_dot;
// A printed sky: flat bands, Ben-Day clouds, a hard-edged sun, and drawn stars at night.
uniform vec3 top : source_color = vec3(0.16, 0.50, 0.78);
uniform vec3 mid : source_color = vec3(0.45, 0.76, 0.86);
uniform vec3 cloud : source_color = vec3(1.0, 0.97, 0.88);
uniform vec3 cloud_shade : source_color = vec3(0.72, 0.82, 0.90);
uniform vec3 sun : source_color = vec3(1.0, 0.86, 0.42);
uniform vec3 sun_dir = vec3(0.4, 0.6, 0.5);
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float puffs(vec2 p) { return n2(p) * 0.52 + n2(p * 2.1 + 7.3) * 0.28 + n2(p * 4.4 + 3.1) * 0.20; }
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
	c = mix(c, sun, step(0.985, sa) * 0.28 + step(0.992, sa) * 0.25);
	c = mix(c, mix(sun, vec3(1.0, 0.98, 0.86), 0.55), step(0.9962, sa));
	if (d.y > 0.015) {
		vec2 u = d.xz / (d.y + 0.16) * 1.15 + vec2(TIME * 0.004, 0.0);
		float n = puffs(u);
		float n_up = puffs(u - d.xz * 0.0 + normalize(sd.xz + 0.001) * 0.10);
		float cover = 0.56;
		float m = smoothstep(cover, cover + 0.008, n) * smoothstep(0.03, 0.14, d.y);
		vec3 cc = mix(cloud, cloud_shade, smoothstep(0.0, 0.02, n_up - n + 0.005));
		c = mix(c, cc, m);
		c = mix(c, cloud_shade * 0.55, smoothstep(0.010, 0.0, abs(n - cover)) * smoothstep(0.05, 0.16, d.y) * 0.5);
	}
	if (u_night > 0.01 && d.y > 0.0) {
		vec2 st = d.xz / (d.y + 0.35) * 26.0; vec2 id = floor(st); vec2 f = fract(st) - 0.5; float r = h21(id);
		vec2 o = (vec2(h21(id + 3.1), h21(id + 7.7)) - 0.5) * 0.6; f = abs(f - o);
		float spark = step(0.90, r) * step(f.x * f.y * 90.0 + max(f.x, f.y) * (1.6 + 3.0 * h21(id + 1.3)), 0.34);
		c = mix(c, vec3(1.0, 0.96, 0.80), spark * u_night * smoothstep(0.02, 0.2, d.y));
	}
	COLOR = c;
}
